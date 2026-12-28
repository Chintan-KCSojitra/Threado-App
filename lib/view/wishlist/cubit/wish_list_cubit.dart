import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/api/dio_helper.dart';
import 'package:thredo/app_config.dart';
import 'package:thredo/base/session_bound_cubit.dart';
import 'package:thredo/model/list_page.dart';
import 'package:thredo/model/wish_list_response.dart';
import 'package:thredo/utils/helper.dart';
import 'package:thredo/utils/shared_preference_util.dart';
import 'package:thredo/view/wishlist/cubit/wish_list_state.dart';

class WishListCubit extends Cubit<WishListState> with SessionBoundCubit<WishListState> {
  WishListCubit() : super(WishListInitialState());

  static WishListCubit? _shared;

  /// Home, reels and saved items must all observe the same account snapshot.
  static WishListCubit get forSession {
    final current = _shared;
    if (current != null && current.isSessionActive) return current;
    final cubit = WishListCubit();
    SharedPreferenceUtil.sessionChanges.addListener(cubit._endSession);
    return _shared = cubit;
  }

  void _endSession() {
    _items = const {};
    _pending.clear();
    if (!isClosed) emit(WishListInitialState());
    unawaited(close());
  }

  @override
  Future<void> close() {
    SharedPreferenceUtil.sessionChanges.removeListener(_endSession);
    if (identical(this, _shared)) _shared = null;
    return super.close();
  }

  Map<String, WishListData> _items = const {};
  final _pending = <String>{};
  Future<void> _tail = Future.value();
  Future<void>? _refresh;

  List<WishListData> get wishListData => isSessionActive ? _items.values.toList(growable: false) : const [];
  bool isSaved(String id) => isSessionActive && _items.containsKey(id);
  bool isPending(String id) => _pending.contains(id);

  Future<void> ensureLoaded() => state is WishListInitialState ? getWishList() : _tail;

  // Keep reads and write confirmations ordered. A queued action may never
  // acquire the credentials of the next account.
  Future<void> _enqueue(Future<void> Function() action) {
    final result = _tail.then((_) async {
      if (isSessionActive) await action();
    });
    return _tail = result.catchError((Object error) {
      if (isSessionActive) emit(WishListErrorState());
    });
  }

  Future<void> getWishList() {
    if (!isSessionActive) return Future.value();
    return _refresh ??= _enqueue(() async {
      emit(WishListLoadingState());
      final loaded = await _readSnapshot();
      if (isSessionActive) emit(loaded ? WishListSuccessState() : WishListErrorState());
    }).whenComplete(() => _refresh = null);
  }

  Future<bool> _readSnapshot() async {
    try {
      final items = <String, WishListData>{};
      var page = 1;
      while (isSessionActive) {
        final result = await DioHelper.getData(
          url: ApiConfig.getWishListEP,
          query: page == 1 ? null : {'page': page},
          isHeader: true,
          forceRefresh: true,
        );
        if (!isSessionActive) return false;
        final response = ListPage.read(result.statusCode, result.data, page: page);
        final previous = items.length;
        for (final row in response.rows) {
          final item = WishListData.fromJson(row);
          final product = row['product'];
          final nested = product is Map ? recordId(product['id']) : null;
          final id = recordId(row['product_id']) ?? nested;
          if (id == null || (nested != null && nested != id)) return false;
          item.productId = id;
          items.putIfAbsent(id, () => item);
        }
        final next = response.nextPage;
        if (next == null) {
          _items = items;
          return true;
        }
        if (items.length == previous) return false;
        page = next;
      }
    } catch (_) {
      // Keep the last snapshot visible, but do not invert unknown membership.
      return false;
    }
    return false;
  }

  Future<void> setSaved(String productId, {required bool saved}) async {
    final id = recordId(productId);
    if (!isSessionActive || id == null || state is! WishListSuccessState || isSaved(id) == saved || !_pending.add(id)) {
      return;
    }
    emit(WishListSuccessState());
    try {
      await _enqueue(() async {
        if (state is! WishListSuccessState || isSaved(id) == saved) return;
        var accepted = false;
        try {
          final result = saved
              ? await DioHelper.postData(url: ApiConfig.addToWishListEP, data: {'product_id': id}, isHeader: true)
              : await DioHelper.deleteData(url: '${ApiConfig.getWishListEP}${Uri.encodeComponent(id)}', isHeader: true);
          final body = result.data;
          accepted =
              (result.statusCode == 200 || result.statusCode == (saved ? 201 : 204)) &&
              (body is! Map || !body.containsKey('success') || body['success'] == true);
        } catch (_) {
          // A timeout may have happened after the server committed the write.
          accepted = false;
        }
        if (!isSessionActive) return;
        final loaded = await _readSnapshot();
        if (!isSessionActive) return;
        emit(loaded ? WishListSuccessState() : WishListErrorState());
        if (!loaded || !accepted || isSaved(id) != saved) {
          showMessage(message: 'Could not confirm the wishlist change. Refresh and check before trying again.');
        }
      });
    } finally {
      _pending.remove(id);
      if (isSessionActive && state is WishListSuccessState) emit(WishListSuccessState());
    }
  }
}
