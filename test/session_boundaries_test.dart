import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/localization/locale_cubit.dart';
import 'package:thredo/main.dart' show AppDiagnostics, MyApp, rootNavigatorKey;
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/model/header_image_response.dart';
import 'package:thredo/model/login_response.dart';
import 'package:thredo/model/thread_match_response.dart';
import 'package:thredo/res/image.dart';
import 'package:thredo/res/strings.dart';
import 'package:thredo/utils/app_utils.dart';
import 'package:thredo/utils/color_parser.dart';
import 'package:thredo/utils/header_images_store.dart';
import 'package:thredo/utils/numeric_value.dart';
import 'package:thredo/utils/shared_preference_util.dart';
import 'package:thredo/utils/web_uri.dart';
import 'package:thredo/view/login/login_screen.dart';
import 'package:thredo/view/wishlist/cubit/wish_list_cubit.dart';

import 'support/audit_fixture.dart';

/// Allows deletion and simulates a platform write that did not persist.
class _DroppedWriteStore extends MapBase<String, String> {
  @override
  String? operator [](Object? key) => null;

  @override
  void operator []=(String key, String value) {
    // The next read deliberately remains empty to exercise readback rejection.
    attemptedWrite = true;
  }

  bool attemptedWrite = false;

  @override
  Iterable<String> get keys => const <String>[];

  @override
  String? remove(Object? key) => null;

  @override
  void clear() => attemptedWrite = false;
}

/// Deliberately has no network fallback. A request can only reach the callback.
class _LocalAdapter implements HttpClientAdapter {
  _LocalAdapter(this.respond);

  final Future<ResponseBody> Function(RequestOptions request) respond;
  int calls = 0;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) {
    calls++;
    return respond(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _reply(int status, [Object? body]) => ResponseBody.fromString(
  jsonEncode(body ?? {'success': status == 200}),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
    'cache-control': ['public, max-age=3600'],
  },
);

LoginData _identity(String id) => LoginData(userId: id, accessToken: 'fixture-$id', tokenType: 'Bearer');

Future<bool> _signIn(String id) => SharedPreferenceUtil.commitSession(
  _identity(id),
  expectedGeneration: SharedPreferenceUtil.generation,
  active: () => true,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late HttpClientAdapter offline;
  late bool migrated;
  setUpAll(() async {
    await AuditFixture.install();
    offline = DioHelper.dio.httpClientAdapter;
    final prefs = await SharedPreferences.getInstance();
    migrated =
        SharedPreferenceUtil.getUserData()?.userId == 'fixture-a' &&
        SharedPreferenceUtil.sessionBinding != null &&
        !prefs.containsKey(kPrefIsLogin) &&
        !prefs.containsKey(kPrefDeviceToken) &&
        !prefs.containsKey(kPrefUserData);
  });
  setUp(AuditFixture.bindChannels);
  tearDownAll(AuditFixture.dispose);
  tearDown(() async {
    DioHelper.dio.httpClientAdapter = offline;
    HeaderImagesStore.setUrls(const []);
    await SharedPreferenceUtil.clearData();
  });

  group('Session storage', () {
    setUp(() async {
      expect(await SharedPreferenceUtil.clearData(), isTrue);
    });

    test('secure legacy pair migrates and logout retains global preferences only', () async {
      expect(migrated, isTrue);
      expect(await SharedPreferenceUtil.putValue(kPrefLanguageOnboardingComplete, true), isTrue);
      expect(await _signIn('a'), isTrue);
      final link = SharedPreferenceUtil.sessionBinding;
      final snapshot = SharedPreferenceUtil.getUserData()!;
      snapshot.userId = 'changed-by-caller';
      expect(SharedPreferenceUtil.getUserData()?.userId, 'a');
      expect(await SharedPreferenceUtil.clearData(), isTrue);
      expect(SharedPreferenceUtil.isAuthenticated, isFalse);
      expect(SharedPreferenceUtil.sessionBinding, isNull);
      expect(SharedPreferenceUtil.getUserData(), isNull);
      expect(SharedPreferenceUtil.getString(kPrefDeviceToken).isEmpty, isTrue);
      expect(SharedPreferenceUtil.getString(kPrefAppLocaleCode), 'en');
      expect(SharedPreferenceUtil.getBool(kPrefLanguageOnboardingComplete), isTrue);
      expect(await _signIn('b'), isTrue);
      expect(SharedPreferenceUtil.sessionBinding != link, isTrue);
    });

    test('malformed login values and abandoned verification cannot persist', () async {
      for (final invalid in <Object?>[null, '', '   ', 'null', 'undefined', 'two words', 1, false, [], {}]) {
        final body = LoginResponse.fromJson({
          'success': true,
          'data': {'user_id': 'a', 'access_token': invalid},
        });
        expect(
          await SharedPreferenceUtil.commitSession(
            body.data!,
            expectedGeneration: SharedPreferenceUtil.generation,
            active: () => true,
          ),
          isFalse,
        );
      }
      expect(LoginData(accessToken: 'fixture').hasUsableSession, isFalse);
      expect(LoginData(userId: 'a', accessToken: 'fixture', tokenType: 'Basic').hasUsableSession, isFalse);
      expect(LoginResponse.otpSent(200, {'success': false, 'message': 'rejected'}), isFalse);
      expect(LoginResponse.otpSent(500, {'success': true}), isFalse);
      expect(LoginResponse.otpSent(200, {}), isFalse);
      expect(LoginResponse.otpSent(200, {'message': 'Rejected'}), isFalse);
      expect(LoginResponse.otpSent(200, {'data': 'not accepted'}), isFalse);
      expect(LoginResponse.otpSent(429, {'success': true}), isFalse);
      expect(LoginResponse.otpSent(200, {'success': true}), isTrue);
      expect(LoginResponse.otpSent(201, {'success': true}), isTrue);
      expect(
        await SharedPreferenceUtil.commitSession(
          _identity('a'),
          expectedGeneration: SharedPreferenceUtil.generation,
          active: () => false,
        ),
        isFalse,
      );
      expect(SharedPreferenceUtil.isAuthenticated, isFalse);
    });

    test('a dropped secure write cannot publish a session or block the next attempt', () async {
      final store = _DroppedWriteStore();
      final generation = SharedPreferenceUtil.generation;
      FlutterSecureStorage.setMockInitialValues(store);
      try {
        await expectLater(_signIn('lost'), throwsStateError);
        expect(store.attemptedWrite, isTrue);
        expect(SharedPreferenceUtil.generation, generation);
        expect(SharedPreferenceUtil.isAuthenticated, isFalse);
        expect(SharedPreferenceUtil.sessionBinding, isNull);
        expect(SharedPreferenceUtil.getUserData(), isNull);
      } finally {
        FlutterSecureStorage.setMockInitialValues(<String, String>{});
      }
      expect(await _signIn('recovered'), isTrue);
      expect(SharedPreferenceUtil.getUserData()?.userId, 'recovered');
    });

    test('only one concurrent verification wins and a logged-out generation cannot commit', () async {
      final generation = SharedPreferenceUtil.generation;
      final outcomes = await Future.wait([_signIn('a'), _signIn('b')]);
      expect(outcomes, [true, false]);
      expect(SharedPreferenceUtil.getUserData()?.userId, 'a');
      await SharedPreferenceUtil.clearData();
      expect(
        await SharedPreferenceUtil.commitSession(_identity('a'), expectedGeneration: generation, active: () => true),
        isFalse,
      );
      expect(SharedPreferenceUtil.isAuthenticated, isFalse);
    });
  });

  group('Requests during sign-out', () {
    setUp(() async {
      await SharedPreferenceUtil.clearData();
      expect(await _signIn('a'), isTrue);
    });

    final cancelled = throwsA(isA<DioException>().having((e) => e.type, 'type', DioExceptionType.cancel));
    const limit = Duration(seconds: 3);
    const path = 'fixture/resource';

    for (final method in ['GET', 'POST', 'DELETE', 'multipart']) {
      test('$method cannot replay with a different identity or expire the new session', () async {
        final started = Completer<void>();
        final delayed = Completer<ResponseBody>();
        final adapter = _LocalAdapter((options) async {
          expect(options.uri.host, 'fixture.invalid');
          expect(options.method, method == 'multipart' ? 'POST' : method);
          expect(options.headers.containsKey(ApiConfig.authorizationTokenKey), isTrue);
          if (!started.isCompleted) started.complete();
          return delayed.future;
        });
        DioHelper.dio.httpClientAdapter = adapter;
        final operation = switch (method) {
          'GET' => DioHelper.getData(url: path, isHeader: true),
          'DELETE' => DioHelper.deleteData(url: path, isHeader: true),
          'multipart' => DioHelper.postData(
            url: path,
            isHeader: true,
            formData: FormData.fromMap({
              'sample': MultipartFile.fromBytes([1, 2], filename: 'fixture.bin'),
            }),
          ),
          _ => DioHelper.postData(url: path, isHeader: true, data: {'fixture': 'argument'}),
        };
        final settled = expectLater(operation, cancelled);
        try {
          await started.future.timeout(limit);
          await SharedPreferenceUtil.clearData();
          expect(await _signIn('b'), isTrue);
          await settled.timeout(limit);
        } finally {
          delayed.complete(_reply(401));
        }
        await Future<void>.delayed(Duration.zero);
        expect(adapter.calls, 1);
        expect(SharedPreferenceUtil.getUserData()?.userId, 'b');
      });
    }

    test('an old wishlist cannot receive or start work after switching accounts', () async {
      final started = Completer<void>();
      final delayed = Completer<ResponseBody>();
      final adapter = _LocalAdapter((_) async {
        if (!started.isCompleted) started.complete();
        return delayed.future;
      });
      DioHelper.dio.httpClientAdapter = adapter;
      final cubit = WishListCubit();
      addTearDown(cubit.close);
      final operation = cubit.getWishList();
      try {
        await started.future.timeout(limit);
        await SharedPreferenceUtil.clearData();
        expect(await _signIn('b'), isTrue);
      } finally {
        delayed.complete(
          _reply(200, {
            'success': true,
            'data': [
              {'id': 'private-a'},
            ],
          }),
        );
      }
      await operation.timeout(limit);
      await cubit.getWishList();
      expect(cubit.wishListData, isEmpty);
      expect(adapter.calls, 1);
    });

    test('a protected challenge settles once, signs out and prevents further dispatch', () async {
      final generation = SharedPreferenceUtil.generation;
      final adapter = _LocalAdapter((_) async => _reply(401));
      DioHelper.dio.httpClientAdapter = adapter;
      await expectLater(DioHelper.getData(url: path, isHeader: true).timeout(limit), cancelled);
      expect(SharedPreferenceUtil.generation, generation + 1);
      expect(SharedPreferenceUtil.isAuthenticated, isFalse);
      await expectLater(DioHelper.getData(url: path, isHeader: true), cancelled);
      expect(adapter.calls, 1);
    });

    test('public 401, protected 403 and a transport failure do not impersonate an expired session', () async {
      final adapter = _LocalAdapter((options) async {
        if (options.path == ApiConfig.sendOtpEP) {
          expect(options.headers.containsKey(ApiConfig.authorizationTokenKey), isFalse);
          return _reply(401);
        }
        if (options.path == path) return _reply(403);
        throw DioException.connectionError(requestOptions: options, reason: 'offline fixture');
      });
      DioHelper.dio.httpClientAdapter = adapter;
      final otp = await DioHelper.postData(url: ApiConfig.sendOtpEP).timeout(limit);
      expect(otp.statusCode, 401);
      final denied = await DioHelper.getData(url: path, isHeader: true).timeout(limit);
      expect(denied.statusCode, 403);
      await expectLater(
        DioHelper.getData(url: 'fixture/disconnect', isHeader: true).timeout(limit),
        throwsA(isA<DioException>()),
      );
      expect(adapter.calls, 3);
      expect(SharedPreferenceUtil.getUserData()?.userId, 'a');
    });

    test('debug output never contains request, response or identity markers', () async {
      final messages = <String>[];
      final original = debugPrint;
      debugPrint = (String? message, {int? wrapWidth}) => messages.add(message ?? '');
      addTearDown(() => debugPrint = original);
      final adapter = _LocalAdapter((options) async {
        if (options.method == 'GET') {
          throw DioException.connectionError(requestOptions: options, reason: 'private-failure-marker');
        }
        return _reply(200, {'detail': 'private-reply-marker'});
      });
      DioHelper.dio.httpClientAdapter = adapter;
      await DioHelper.postData(
        url: 'fixture/private-route-marker',
        data: {'input': 'private-input-marker'},
        isHeader: true,
      ).timeout(limit);
      await expectLater(
        DioHelper.getData(url: path, query: {'q': 'private-query-marker'}, isHeader: true).timeout(limit),
        throwsA(isA<DioException>()),
      );
      expect(adapter.calls, 2);
      final output = messages.join('\n');
      expect(output, contains('HTTP #'));
      expect(output.contains('private-') || output.contains('fixture-a'), isFalse);
    });

    test('a cacheable response to A never supplies an offline or missing response to B', () async {
      var offlineNow = false;
      final adapter = _LocalAdapter((options) async {
        if (offlineNow) throw DioException.connectionError(requestOptions: options, reason: 'offline fixture');
        if (SharedPreferenceUtil.getUserData()?.userId == 'a') return _reply(200, {'owner': 'a'});
        return _reply(404);
      });
      DioHelper.dio.httpClientAdapter = adapter;
      final first = await DioHelper.getData(url: path, isHeader: true);
      expect(first.data['owner'], 'a');
      await SharedPreferenceUtil.clearData();
      expect(await _signIn('b'), isTrue);
      offlineNow = true;
      await expectLater(DioHelper.getData(url: path, isHeader: true).timeout(limit), throwsA(isA<DioException>()));
      offlineNow = false;
      final missing = await DioHelper.getData(url: path, isHeader: true);
      expect(missing.statusCode, 404);
      expect(missing.data['owner'], isNull);
      expect(adapter.calls, 3);
    });
  });

  testWidgets('expiry after resume clears protected routes and shows one prompt', (tester) async {
    tester.view
      ..physicalSize = const Size(375, 812)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await SharedPreferenceUtil.clearData();
    expect(await _signIn('a'), isTrue);
    final generation = SharedPreferenceUtil.generation;
    await tester.pumpWidget(
      BlocProvider(
        create: (_) => LocaleCubit(),
        child: const MyApp(home: Scaffold(body: Text('private home'))),
      ),
    );
    await tester.pump();
    expect(find.text('private home'), findsOneWidget);
    rootNavigatorKey.currentState!.push<void>(
      MaterialPageRoute(builder: (_) => const Scaffold(body: Text('private detail'))),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('private detail'), findsOneWidget);
    for (final phase in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(phase);
    }
    await tester.pump();
    AppUtils.instance.handleUnauthenticatedSession(generation: generation);
    AppUtils.instance.handleUnauthenticatedSession(generation: generation);
    await tester.pump();
    await tester.pump();
    // Login runs repeating animations, so waiting for all frames to settle
    // cannot be used as a completion condition.
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Session Expired'), findsOneWidget);
    await tester.tap(find.text('OK'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('private home', skipOffstage: false), findsNothing);
    expect(find.text('private detail', skipOffstage: false), findsNothing);
    expect(rootNavigatorKey.currentState!.canPop(), isFalse);
    expect(SharedPreferenceUtil.isAuthenticated, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  test('diagnostics keep app frames and suppress unsafe text even when the reporter fails', () async {
    final logs = <String>[];
    final original = debugPrint;
    debugPrint = (String? message, {int? wrapWidth}) => logs.add(message ?? '');
    addTearDown(() => debugPrint = original);
    final diagnostics = AppDiagnostics();
    final stack = StackTrace.fromString(
      '#0      Fixture.run (package:thredo/main.dart:10:9)\n#1      External (file:///sentinel/private.dart:11:2)',
    );
    final error = StateError('sentinel');
    await diagnostics.capture(error, stack);
    var reports = 0;
    diagnostics.report = (summary, trace) {
      reports++;
      logs.add('$summary\n$trace');
      throw StateError('sentinel');
    };
    await diagnostics.capture(error, stack);
    diagnostics.report = (summary, trace) async {
      reports++;
      await diagnostics.capture(error, stack);
      throw StateError('sentinel');
    };
    await diagnostics.capture(error, stack, framework: true);
    expect(reports, 2);
    final captured = logs.join('\n');
    expect(captured, contains('StateError'));
    expect(captured, contains('package:thredo/main.dart:10:9'));
    expect(captured, isNot(contains('sentinel')));
  });

  test('review authors cannot fall back to private contact fields', () {
    final contactOnly = ReviewUser.fromJson({'phone': 'contact', 'email': 'private@fixture.invalid'});
    expect(contactOnly.displayName, isNull);
    expect(contactOnly.toJson().keys, unorderedEquals(['id', 'name']));
    expect(ReviewUser.fromJson({'name': 'private@fixture.invalid'}).displayName, isNull);
    expect(ReviewUser.fromJson({'name': '  Reviewer  '}).displayName, 'Reviewer');
  });

  test('invalid colors are identifiable, and valid RGB and ARGB keep their alpha', () {
    for (final value in <String?>[null, '', ' ', 'ZZZZZZ', '0xG00000', '#xyz', '##000000', '1234567']) {
      expect(parseHexColor(value), isNull);
    }
    expect(parseHexColor(' #001122 ')?.toARGB32(), 0xff001122);
    expect(parseHexColor('0x80001122')?.toARGB32(), 0x80001122);
    expect(parseHexColor('00000000')?.toARGB32(), 0);
  });

  test('confidence, ratings and counts distinguish malformed data from zero', () {
    for (final bad in <Object?>[null, 'NaN', double.nan, 'Infinity', double.negativeInfinity, -1, false, []]) {
      expect(MatchScore.fromJson({'confidence_pct': bad}).displayConfidence, isNull);
      expect(CompanyListData.fromJson({'average_rating': bad}).displayRating, isNull);
      expect(CompanyReview.fromJson({'rating': bad}).displayRating, isNull);
      expect(nonNegativeCount(bad), isNull);
    }
    expect(MatchScore.fromJson({'confidence_pct': '99.5'}).displayConfidence, 100);
    expect(MatchScore(confidencePct: 101).displayConfidence, isNull);
    expect(MatchScore(confidencePct: 0).displayConfidence, 0);
    expect(CompanyReview(rating: double.infinity).displayRating, isNull);
    expect(CompanyListData.fromJson({'average_rating': '4.5'}).displayRating, 4.5);
    expect(nonNegativeCount('2.5'), isNull);
    expect(nonNegativeCount('2'), 2);
  });

  test('only validated supplier links and known artwork reach the UI', () {
    const fields = ['website', 'facebook_url', 'instagram_url', 'linkedin_url', 'twitter_url', 'youtube_url'];
    for (final bad in <Object?>[
      null,
      1,
      false,
      [],
      {},
      ' ',
      'file:///tmp/image',
      '//relative',
      'https://user@fixture.invalid/',
      'https://bad host/',
      'https://fixture.invalid:99999',
    ]) {
      final company = CompanyListData.fromJson({for (final key in fields) key: bad});
      for (final key in fields) {
        expect(company.toJson()[key], isNull);
      }
      expect(headerSource(bad), isNull);
    }
    expect(supplierLink('fixture.invalid/page'), 'https://fixture.invalid/page');
    expect(headerSource('fixture.invalid/page'), isNull);
    expect(headerSource('assets/unknown.jpg'), isNull);
    const remote = 'https://fixture.invalid/header.jpg';
    final response = HeaderImageResponse.fromJson({
      'data': [null, ' ', {}, '/relative', remote, PNGImages.imgThread1],
    });
    expect(response.data, [remote, PNGImages.imgThread1]);
    HeaderImagesStore.setUrls([remote, 'assets/unknown.jpg']);
    expect(HeaderImagesStore.urls, [remote]);
    expect(HeaderImagesStore.displayImages, hasLength(3));
    expect(HeaderImagesStore.displayImages.first, remote);
    expect(HeaderImagesStore.displayImages.skip(1).every(headerAssets.contains), isTrue);
    HeaderImagesStore.setUrls(List.filled(20, remote));
    expect(HeaderImagesStore.urls, hasLength(10));
    HeaderImagesStore.setUrls(['assets/missing.jpg']);
    expect(HeaderImagesStore.hasData, isFalse);
    expect(HeaderImagesStore.displayImages.every(headerAssets.contains), isTrue);
  });
}
