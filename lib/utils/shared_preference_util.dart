import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thredo/model/login_response.dart';

import '../res/strings.dart';

class SharedPreferenceUtil {
  SharedPreferenceUtil._();

  static const _limit = Duration(seconds: 4);
  static const _recordKey = 'threado.session.v2';
  static const _bindingKey = 'threado.session.binding';
  static const _secure = FlutterSecureStorage(
    iOptions: IOSOptions(accessibility: KeychainAccessibility.unlocked_this_device),
  );
  static const _legacy = FlutterSecureStorage();
  static final _instance = SharedPreferenceUtil._();
  static SharedPreferences? _prefs;
  static LoginData? _user;
  static String? _binding;
  static bool _ready = false;
  static Future<SharedPreferenceUtil>? _initializing;
  static Future<void> _storageTail = Future<void>.value();
  static final _generation = ValueNotifier<int>(0);

  static int get generation => _generation.value;
  static ValueListenable<int> get sessionChanges => _generation;
  static bool get isAuthenticated => _user != null;
  static String? get sessionBinding => _binding;
  static bool isInitialized() => _ready;

  // Snapshot the identity before notifying HTTP and media consumers. A session
  // is invalid immediately, even if revoking the persistent record takes time.
  static void _publish(LoginData? user, String? binding) {
    _user = user;
    _binding = binding;
    _generation.value++;
  }

  static Future<T> _serialized<T>(Future<T> Function() operation) {
    final next = _storageTail.then((_) => operation());
    // Failure belongs to this caller. Subsequent cleanup must still run.
    _storageTail = next.then<void>(
      (_) {},
      onError: (Object error) {
        debugPrint('Session storage operation failed (${error.runtimeType}).');
      },
    );
    return next;
  }

  static Future<SharedPreferenceUtil> getInstance() {
    if (_ready) return Future.value(_instance);
    final start = generation;
    return _initializing ??= _serialized(() => _initialize(start)).whenComplete(() {
      _initializing = null;
    });
  }

  static Future<SharedPreferences> _preferences() async =>
      _prefs ??= await SharedPreferences.getInstance().timeout(_limit);

  static Future<SharedPreferenceUtil> _initialize(int start) async {
    if (_ready || generation != start) return _instance;
    final retry = _prefs != null;
    final prefs = await _preferences();
    // SharedPreferences updates its in-memory map before the platform write
    // finishes. A failed migration must not turn that map into proof of login.
    if (retry) await prefs.reload().timeout(_limit);
    if (generation != start) return _instance;
    final link = prefs.get(_bindingKey);
    final raw = await _secure.read(key: _recordKey).timeout(_limit);
    final record = _decode(raw);
    LoginData? restored;
    String? binding;
    if (link is String && link.isNotEmpty && record?['binding'] == link) {
      final data = LoginData.fromJson(record?['user']);
      if (data.hasUsableSession) {
        restored = data;
        binding = link;
      }
    } else if (link == null && prefs.get(kPrefIsLogin) == true) {
      // Only an internally consistent secure pair can migrate automatically.
      // Restored plaintext preferences alone cannot authenticate a device.
      final values = await Future.wait([
        _legacy.read(key: kPrefUserData).timeout(_limit),
        _legacy.read(key: kPrefDeviceToken).timeout(_limit),
      ]);
      final data = LoginData.fromJson(_decode(values.first));
      if (data.hasUsableSession && values.last == data.accessToken) {
        try {
          binding = await _writeVerified(prefs, data, () => generation == start);
          restored = data;
        } catch (_) {
          // Keep the legacy pair until a new record has actually committed.
          await _invalidateRecord(prefs);
          rethrow;
        }
      }
    }

    if (restored == null && (link != null || raw != null)) {
      await _invalidateRecord(prefs);
    }
    await _removeLegacy(prefs);
    if (generation != start) return _instance;
    _ready = true;
    if (restored != null) _publish(restored, binding);
    return _instance;
  }

  static Map<String, dynamic>? _decode(String? value) {
    if (value == null || value.isEmpty) return null;
    try {
      final decoded = jsonDecode(value);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  static Future<void> _requireWrite(Future<bool> result) async {
    if (!await result.timeout(_limit)) throw StateError('Preferences write failed');
  }

  static Future<void> _removeLegacy(SharedPreferences prefs) async {
    await Future.wait([
      for (final key in [kPrefIsLogin, kPrefUserData, kPrefDeviceToken])
        if (prefs.containsKey(key)) _requireWrite(prefs.remove(key)),
      _legacy.delete(key: kPrefUserData).timeout(_limit),
      _legacy.delete(key: kPrefDeviceToken).timeout(_limit),
    ]);
  }

  static Future<void> _invalidateRecord(SharedPreferences prefs) async {
    await Future.wait([
      if (prefs.containsKey(_bindingKey)) _requireWrite(prefs.remove(_bindingKey)),
      _secure.delete(key: _recordKey).timeout(_limit),
    ]);
  }

  static Future<String> _writeVerified(SharedPreferences prefs, LoginData user, bool Function() active) async {
    if (!active()) throw StateError('Sign-in superseded');
    final random = Random.secure();
    final binding = base64Url.encode(List<int>.generate(24, (_) => random.nextInt(256)));
    final encoded = jsonEncode({'binding': binding, 'user': user.toJson()});
    await _secure.write(key: _recordKey, value: encoded).timeout(_limit);
    final verified = await _secure.read(key: _recordKey).timeout(_limit);
    if (verified != encoded || !active()) throw StateError('Unverified session');
    // The non-secret binding is the commit marker. An interrupted secure write
    // cannot be restored by an old login flag or an unrelated preferences copy.
    await _requireWrite(prefs.setString(_bindingKey, binding));
    if (!active()) throw StateError('Sign-in superseded');
    return binding;
  }

  static Future<bool> commitSession(
    LoginData user, {
    required int expectedGeneration,
    required bool Function() active,
  }) {
    final snapshot = LoginData.fromJson(user.toJson());
    bool current() => generation == expectedGeneration && !isAuthenticated && active();
    return _serialized(() async {
      if (!current() || !snapshot.hasUsableSession) return false;
      final prefs = await _preferences();
      if (!current()) return false;
      try {
        await _invalidateRecord(prefs);
        await _removeLegacy(prefs);
        final binding = await _writeVerified(prefs, snapshot, current);
        if (!current()) throw StateError('Sign-in superseded');
        _ready = true;
        _publish(snapshot, binding);
        return true;
      } catch (_) {
        await _invalidateRecord(prefs);
        rethrow;
      }
    });
  }

  static Future<bool> clearData() {
    _publish(null, null);
    return _serialized(() async {
      try {
        final prefs = await _preferences();
        await Future.wait([_invalidateRecord(prefs), _removeLegacy(prefs)]);
        return true;
      } catch (error) {
        debugPrint('Session cleanup incomplete (${error.runtimeType}).');
        return false;
      }
    });
  }

  static LoginData? getUserData() {
    final user = _user;
    return user == null ? null : LoginData.fromJson(user.toJson());
  }

  static Future<bool> putValue<T>(String key, T value) async {
    if ({kPrefDeviceToken, kPrefIsLogin, kPrefUserData, _bindingKey, _recordKey}.contains(key)) {
      throw ArgumentError('Session values must be written together');
    }
    try {
      final prefs = await _preferences();
      if (value is String) return await prefs.setString(key, value).timeout(_limit);
      if (value is bool) return await prefs.setBool(key, value).timeout(_limit);
      if (value is int) return await prefs.setInt(key, value).timeout(_limit);
      if (value is double) return await prefs.setDouble(key, value).timeout(_limit);
    } catch (error) {
      debugPrint('Preference write failed (${error.runtimeType}).');
    }
    return false;
  }

  static String getString(String key, {String defValue = ''}) {
    if (key == kPrefDeviceToken) return _user?.accessToken ?? defValue;
    if (key == kPrefUserData) return defValue;
    final value = _prefs?.get(key);
    return value is String ? value : defValue;
  }

  static bool getBool(String key, {bool defValue = false}) {
    if (key == kPrefIsLogin) return isAuthenticated;
    final value = _prefs?.get(key);
    return value is bool ? value : defValue;
  }
}
