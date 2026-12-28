import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:thredo/utils/shared_preference_util.dart';

/// Only the unauthenticated sign-in artwork can use the public cache. All
/// other remote media is private until the server defines its access policy.
class AppCacheManager {
  AppCacheManager._();

  static final publicImages = CacheManager(Config('threado_public_headers'));
  static final _privateName = RegExp(r'^threado_images_[0-9a-f]{24}$');
  static SessionImageCache? _active;
  static bool _initialized = false;

  static void initialize() {
    if (_initialized) return;
    _initialized = true;
    SharedPreferenceUtil.sessionChanges.addListener(_rotate);
    unawaited(_sweep());
  }

  static SessionImageCache get instance {
    initialize();
    return _active ??= SessionImageCache._(_newName());
  }

  static String _newName() {
    final random = Random.secure();
    return 'threado_images_${List.generate(12, (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0')).join()}';
  }

  static void _rotate() {
    final previous = _active;
    _active = null;
    if (previous == null) return;
    // ResizeImage can retain a second decoded copy. Disk entries for public
    // headers and bundled assets stay intact across this memory-only purge.
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    previous.retire();
  }

  static Future<void> _sweep() async {
    // Only remove the former mixed cache and our own abandoned temporary
    // namespaces. Never interpret a persisted metadata path as a deletion target.
    try {
      final legacy = File(p.join((await getApplicationSupportDirectory()).path, 'customCacheKey.json'));
      if (await legacy.exists()) await legacy.delete();
    } catch (error) {
      reportFailure('legacy index cleanup', error);
    }
    try {
      final root = await getTemporaryDirectory();
      await for (final entry in root.list(followLinks: false)) {
        if (entry is! Directory) continue;
        final name = p.basename(entry.path);
        if (name == 'customCacheKey' || _privateName.hasMatch(name)) {
          await _removeFolder(name);
        }
      }
    } catch (error) {
      reportFailure('cache sweep', error);
    }
  }

  static Future<void> _removeFolder(String name) async {
    if (name == _active?.namespace || (name != 'customCacheKey' && !_privateName.hasMatch(name))) return;
    try {
      final dir = Directory(p.join((await getTemporaryDirectory()).path, name));
      if (await FileSystemEntity.type(dir.path, followLinks: false) == FileSystemEntityType.directory) {
        await dir.delete(recursive: true);
      }
    } on PathNotFoundException {
      // Another cleanup already removed this temporary namespace.
      return;
    } catch (error) {
      reportFailure('private cleanup', error);
    }
  }

  static void reportFailure(String operation, Object error) {
    debugPrint('Media $operation failed (${error.runtimeType}).');
  }
}

/// One throwaway disk namespace and one in-memory index per session.
/// Names are random, independent of the user, token and secure storage link.
class SessionImageCache extends CacheManager {
  SessionImageCache._(this.namespace)
    : super(
        Config(
          namespace,
          stalePeriod: const Duration(days: 30),
          maxNrOfCacheObjects: 2000,
          repo: _SessionIndex(namespace),
          fileService: _SessionFileService(),
        ),
      );

  final String namespace;
  bool _retired = false;
  int _pending = 0;
  bool _disposed = false;

  String keyFor(String url) => '$namespace:$url';
  bool get isActive => !_retired && SharedPreferenceUtil.isAuthenticated;

  void retire() {
    _retired = true;
    unawaited(_cleanup());
  }

  Future<void> _cleanup() async {
    await AppCacheManager._removeFolder(namespace);
    if (_pending == 0 && !_disposed) {
      _disposed = true;
      try {
        await dispose();
      } catch (error) {
        AppCacheManager.reportFailure('index cleanup', error);
      }
    }
  }

  void _finished() {
    _pending--;
    // A transfer can finish after the first purge. Its files can never enter
    // the next session's namespace, and are swept again on completion.
    if (_retired && _pending == 0) unawaited(_cleanup());
  }

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) async* {
    if (!isActive) throw StateError('Inactive media session');
    _pending++;
    try {
      final stream = super.getFileStream(url, key: keyFor(url), headers: headers, withProgress: withProgress);
      await for (final event in stream.timeout(const Duration(seconds: 45))) {
        if (!isActive) throw StateError('Inactive media session');
        yield event;
      }
    } catch (error) {
      if (isActive) AppCacheManager.reportFailure('load', error);
      throw StateError('Image unavailable');
    } finally {
      _finished();
    }
  }

  @override
  Future<FileInfo> downloadFile(String url, {String? key, Map<String, String>? authHeaders, bool force = false}) async {
    if (!isActive) throw StateError('Inactive media session');
    _pending++;
    try {
      final result = await super
          .downloadFile(url, key: keyFor(url), authHeaders: authHeaders, force: force)
          .timeout(const Duration(seconds: 45));
      if (!isActive) throw StateError('Inactive media session');
      return result;
    } finally {
      _finished();
    }
  }
}

class _SessionFileService extends HttpFileService {
  final int _generation = SharedPreferenceUtil.generation;

  bool get _active => _generation == SharedPreferenceUtil.generation && SharedPreferenceUtil.isAuthenticated;

  @override
  Future<FileServiceResponse> get(String url, {Map<String, String>? headers}) {
    if (!_active) throw StateError('Inactive media session');
    var expired = false;
    return super
        .get(url, headers: headers)
        .then<FileServiceResponse>((response) async {
          if (expired || !_active) {
            await response.content.listen(null).cancel();
            throw StateError('Inactive media session');
          }
          return _SessionResponse(response, () => _active);
        })
        .timeout(
          const Duration(seconds: 30),
          onTimeout: () {
            expired = true;
            throw TimeoutException('Media request timed out');
          },
        );
  }
}

// The cache manager writes the response body after get() has completed.
// Stop that write if the session changes or the transfer stalls mid-stream.
class _SessionResponse implements FileServiceResponse {
  _SessionResponse(this._source, this._active);

  final FileServiceResponse _source;
  final bool Function() _active;

  @override
  Stream<List<int>> get content async* {
    await for (final chunk in _source.content.timeout(const Duration(seconds: 30))) {
      if (!_active()) throw StateError('Inactive media session');
      yield chunk;
    }
    if (!_active()) throw StateError('Inactive media session');
  }

  @override
  int? get contentLength => _source.contentLength;

  @override
  int get statusCode => _source.statusCode;

  @override
  DateTime get validTill => _source.validTill;

  @override
  String? get eTag => _source.eTag;

  @override
  String get fileExtension => _source.fileExtension;
}

/// Do not persist private URLs in application support files. The temporary
/// media files and this index have exactly the same session lifetime.
class _SessionIndex extends CacheInfoRepository {
  _SessionIndex(this._namespace);

  final String _namespace;
  final _items = <String, CacheObject>{};
  int _nextId = 0;
  bool _open = false;

  @override
  Future<bool> exists() async => _open;

  @override
  Future<bool> open() async => _open = true;

  @override
  Future<bool> close() async {
    _open = false;
    _items.clear();
    return true;
  }

  @override
  Future<void> deleteDataFile() async => _items.clear();

  @override
  Future<CacheObject?> get(String key) async => _items[key];

  @override
  Future<List<CacheObject>> getAllObjects() async => _items.values.toList();

  CacheObject _store(CacheObject item, bool touch) {
    final id = _items[item.key]?.id ?? ++_nextId;
    final indexed = CacheObject.fromMap(item.copyWith(id: id).toMap(setTouchedToNow: touch));
    _items[indexed.key] = indexed;
    return indexed;
  }

  @override
  Future<CacheObject> insert(CacheObject cacheObject, {bool setTouchedToNow = true}) async =>
      _store(cacheObject, setTouchedToNow);

  @override
  Future<int> update(CacheObject cacheObject, {bool setTouchedToNow = true}) async {
    if (!_items.containsKey(cacheObject.key)) return 0;
    _store(cacheObject, setTouchedToNow);
    return 1;
  }

  @override
  Future<CacheObject?> updateOrInsert(CacheObject cacheObject) async {
    if (!_open) {
      // The plugin may finish a disk write after the stream was cancelled.
      await AppCacheManager._removeFolder(_namespace);
      return null;
    }
    return _store(cacheObject, true);
  }

  @override
  Future<int> delete(int id) => deleteAll([id]);

  @override
  Future<int> deleteAll(Iterable<int> ids) async {
    final removing = ids.toSet();
    final before = _items.length;
    _items.removeWhere((_, item) => removing.contains(item.id));
    return before - _items.length;
  }

  @override
  Future<List<CacheObject>> getObjectsOverCapacity(int capacity) async {
    if (_items.length <= capacity) return [];
    final items = _items.values.toList()..sort((a, b) => _time(a).compareTo(_time(b)));
    return items.take(items.length - capacity).toList();
  }

  @override
  Future<List<CacheObject>> getOldObjects(Duration maxAge) async {
    final cutoff = DateTime.now().subtract(maxAge);
    return _items.values.where((item) => _time(item).isBefore(cutoff)).toList();
  }

  DateTime _time(CacheObject item) => item.touched ?? DateTime.fromMillisecondsSinceEpoch(0);
}
