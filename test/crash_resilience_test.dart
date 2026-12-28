import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/localization/locale_cubit.dart';
import 'package:thredo/main.dart' show MyApp;
import 'package:thredo/model/banner_response.dart';
import 'package:thredo/model/category_list_response.dart';
import 'package:thredo/model/color_list_response.dart';
import 'package:thredo/model/company_list_response.dart';
import 'package:thredo/model/company_reviews_response.dart';
import 'package:thredo/model/login_response.dart';
import 'package:thredo/model/materials_list_response.dart';
import 'package:thredo/model/product_list_response.dart';
import 'package:thredo/model/wish_list_response.dart';
import 'package:thredo/view/company/shade_cards_gallery_screen.dart';
import 'package:thredo/view/productDetail/ar_match_screen.dart';
import 'package:thredo/view/productDetail/cubit/product_detail_cubit.dart';
import 'package:thredo/view/productDetail/cubit/product_detail_state.dart';
import 'package:thredo/view/wishlist/cubit/wish_list_cubit.dart';
import 'package:thredo/view/wishlist/cubit/wish_list_state.dart';
import 'package:thredo/widget/text_widget.dart';

import 'support/audit_fixture.dart';

class _StubHttpClientAdapter implements HttpClientAdapter {
  _StubHttpClientAdapter(this.handler);

  final Future<ResponseBody> Function(RequestOptions options) handler;

  @override
  Future<ResponseBody> fetch(RequestOptions options, Stream<Uint8List>? requestStream, Future<void>? cancelFuture) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

Widget _wrapWithApp(Widget child) => BlocProvider(
  create: (_) => LocaleCubit(),
  child: MyApp(home: child),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(AuditFixture.install);
  setUp(AuditFixture.bindChannels);
  tearDownAll(AuditFixture.dispose);
  group('Model fromJson safety', () {
    test('CompanyListResponse handles null, non-map, and mixed list items', () {
      final nullParsed = CompanyListResponse.fromJson(null);
      expect(nullParsed.data, isNull);

      final invalidParsed = CompanyListResponse.fromJson('not-a-map');
      expect(invalidParsed.data, isNull);

      final mixed = CompanyListResponse.fromJson({
        'success': 'true',
        'data': [
          'invalid-entry',
          {
            'id': 123,
            'name': 456,
            'shade_card_enabled': 'true',
            'average_rating': '4.5',
            'review_count': '12',
            'shade_cards': [
              'bad-card',
              {'id': 1, 'name': 99, 'image_url': 'https://example.com/card.jpg'},
            ],
            'reviews': ['bad-review'],
          },
        ],
        'pagination': {'page': '2', 'has_next': 'true'},
      });

      expect(mixed.success, isTrue);
      expect(mixed.data, hasLength(1));
      final company = mixed.data!.first;
      expect(company.id, '123');
      expect(company.name, '456');
      expect(company.shadeCardEnabled, isTrue);
      expect(company.averageRating, 4.5);
      expect(company.reviewCount, 12);
      expect(company.shadeCards, hasLength(1));
      expect(company.shadeCards!.first.id, '1');
      expect(company.shadeCards!.first.name?.toString(), '99');
      expect(mixed.pagination?.page, 2);
      expect(mixed.pagination?.hasNext, isTrue);
    });

    test(
      'WishListResponse, ProductListResponse, CategoryListResponse, LoginResponse, and filter models handle malformed JSON',
      () {
        final wish = WishListResponse.fromJson({'success': true, 'data': null});
        expect(wish.success, isTrue);
        expect(wish.data, isNull);

        final wishItem = WishListData.fromJson({'id': 9, 'product_id': 42, 'product': 'not-a-map'});
        expect(wishItem.id, '9');
        expect(wishItem.productId, '42');
        expect(wishItem.product, isNull);

        final products = ProductListResponse.fromJson({
          'data': [
            {
              'id': 7,
              'price': '149.25',
              'materials': ['invalid'],
              'colors': ['invalid'],
              'images': ['invalid'],
              'videos': ['invalid'],
            },
          ],
        });
        expect(products.data, hasLength(1));
        expect(products.data!.first.id, '7');
        expect(products.data!.first.price, 149.25);
        expect(products.data!.first.materials, isEmpty);

        final categories = CategoryListResponse.fromJson({
          'data': [
            {'id': 3, 'is_active': 'true'},
          ],
          'pagination': {'page': '3', 'per_page': '20', 'has_next': 'false'},
        });
        expect(categories.data, hasLength(1));
        expect(categories.data!.first.isActive, isTrue);
        expect(categories.pagination?.page, 3);
        expect(categories.pagination?.perPage, 20);

        final login = LoginResponse.fromJson({
          'success': true,
          'data': {'user_id': 88, 'phone': 9876543210},
        });
        expect(login.data?.userId, '88');
        expect(login.data?.phone, '9876543210');

        final banners = BannerResponse.fromJson({
          'data': [
            'bad',
            {'id': 1, 'is_active': 'true'},
          ],
        });
        expect(banners.data, hasLength(1));

        final colors = ColorListResponse.fromJson({
          'data': [
            'bad',
            {'id': 11, 'name': 123},
          ],
        });
        expect(colors.data, hasLength(1));

        final materials = MaterialsListResponse.fromJson({
          'data': [
            'bad',
            {'id': 12, 'name': 456},
          ],
        });
        expect(materials.data, hasLength(1));

        final reviews = CompanyReviewsResponse.fromJson({
          'data': [
            'bad',
            {'id': 1, 'rating': '5'},
          ],
        });
        expect(reviews.data, hasLength(1));
        expect(reviews.data!.first.rating, 5);
      },
    );
  });

  group('WishListCubit guards', () {
    late HttpClientAdapter originalAdapter;

    setUp(() {
      originalAdapter = DioHelper.dio.httpClientAdapter;
    });

    tearDown(() {
      DioHelper.dio.httpClientAdapter = originalAdapter;
    });

    test('getWishList rejects a null list without publishing an empty success', () async {
      DioHelper.dio.httpClientAdapter = _StubHttpClientAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({'success': true, 'data': null}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final cubit = WishListCubit();
      await cubit.getWishList();

      expect(cubit.wishListData, isEmpty);
      expect(cubit.state, isA<WishListErrorState>());
      await cubit.close();
    });

    test('getWishList does not throw StateError if cubit closes mid-request', () async {
      DioHelper.dio.httpClientAdapter = _StubHttpClientAdapter((options) async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return ResponseBody.fromString(
          jsonEncode({'success': true, 'data': []}),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

      final cubit = WishListCubit();
      final future = cubit.getWishList();
      await cubit.close();
      await future;
    });
  });

  group('Widget crash regressions', () {
    testWidgets('TextWidget handles null text without throwing', (tester) async {
      await tester.pumpWidget(_wrapWithApp(const Scaffold(body: TextWidget(text: null))));

      expect(find.text(''), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ShadeCardsGalleryScreen renders empty state cleanly', (tester) async {
      await tester.pumpWidget(_wrapWithApp(const ShadeCardsGalleryScreen(companyName: 'Threado Co', shadeCards: [])));
      await tester.pump();

      expect(find.text('THREADO CO'), findsOneWidget);
      expect(find.text('No shade cards available'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ShadeCardsGalleryScreen renders masonry cards with fallback assets cleanly', (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          ShadeCardsGalleryScreen(
            companyName: 'Threado Co',
            shadeCards: [
              ShadeCards(id: '1', name: 'Card One', imageUrl: ''),
              ShadeCards(id: '2', name: 'Card Two', imageUrl: ''),
              ShadeCards(id: '3', name: 'Card Three', imageUrl: ''),
              ShadeCards(id: '4', name: 'Card Four', imageUrl: ''),
            ],
          ),
        ),
      );
      await tester.pump();

      expect(find.text('THREADO CO'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ARMatchScreen renders shade card mode and handles missing camera plugin gracefully', (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          ARMatchScreen(
            productImageUrl: '',
            selectedShadeCard: ShadeCards(id: '1', name: 'Classic Cotton', imageUrl: ''),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Classic Cotton'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('ARMatchScreen renders with remote shade card image URL without crashing', (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(
          ARMatchScreen(
            productImageUrl: '',
            selectedShadeCard: ShadeCards(
              id: '2',
              name: 'Silk Royal',
              imageUrl: 'https://fixture.invalid/shade_card_2.jpg',
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('Silk Royal'), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('Media Reordering Tests', () {
    test('ProductListData.sortedMedia returns images first then videos', () {
      final rawJson = {
        'id': '1',
        'media': [
          {'id': 'v1', 'media_type': 'video', 'url': 'https://example.com/video1.mp4'},
          {'id': 'i1', 'media_type': 'image', 'url': 'https://example.com/image1.jpg'},
          {'id': 'v2', 'media_type': 'video', 'url': 'https://example.com/video2.mp4'},
          {'id': 'i2', 'media_type': 'image', 'url': 'https://example.com/image2.png'},
        ],
      };
      final product = ProductListData.fromJson(rawJson);
      final sorted = product.sortedMedia;
      expect(sorted.length, 4);
      expect(sorted[0].url, 'https://example.com/image1.jpg');
      expect(sorted[1].url, 'https://example.com/image2.png');
      expect(sorted[2].url, 'https://example.com/video1.mp4');
      expect(sorted[3].url, 'https://example.com/video2.mp4');
    });

    test('ProductDetailCubit initializes mediaList with images first then videos', () {
      final rawJson = {
        'id': '1',
        'media': [
          {'id': 'v1', 'media_type': 'video', 'url': 'https://example.com/video1.mp4'},
          {'id': 'i1', 'media_type': 'image', 'url': 'https://example.com/image1.jpg'},
        ],
      };
      final product = ProductListData.fromJson(rawJson);
      final cubit = ProductDetailCubit(product);
      final mediaList = cubit.dataState.mediaList;
      expect(mediaList.length, 2);
      expect(mediaList[0].type, ProductMediaType.image);
      expect(mediaList[0].url, 'https://example.com/image1.jpg');
      expect(mediaList[1].type, ProductMediaType.video);
      expect(mediaList[1].url, 'https://example.com/video1.mp4');
      cubit.close();
    });
  });
}
