import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:thredo/model/list_page.dart';
import 'package:thredo/view/wishlist/cubit/wish_list_cubit.dart';
import 'package:thredo/view/wishlist/cubit/wish_list_state.dart';

/// Render unknown membership as a read/retry action, never as an unsaved item.
class WishlistButton extends StatelessWidget {
  const WishlistButton({
    super.key,
    required this.cubit,
    required this.productId,
    required this.size,
    required this.padding,
    required this.decoration,
    required this.emptyColor,
    this.savedColor = Colors.red,
  });

  final WishListCubit cubit;
  final String? productId;
  final double size;
  final double padding;
  final BoxDecoration decoration;
  final Color emptyColor;
  final Color savedColor;

  @override
  Widget build(BuildContext context) {
    final id = recordId(productId);
    if (id == null) return const SizedBox.shrink();
    return BlocBuilder<WishListCubit, WishListState>(
      bloc: cubit,
      builder: (context, state) {
        if (!cubit.isSessionActive) return const SizedBox.shrink();
        final saved = cubit.isSaved(id);
        final retry = state is WishListErrorState;
        final busy = cubit.isPending(id) || state is WishListLoadingState || state is WishListInitialState;
        return Semantics(
          button: true,
          enabled: !busy,
          label: retry ? 'Reload wishlist' : saved ? 'Remove from wishlist' : 'Save to wishlist',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              if (busy) return;
              if (retry) {
                cubit.getWishList();
              } else {
                cubit.setSaved(id, saved: !saved);
              }
            },
            child: Container(
              padding: EdgeInsets.all(padding),
              decoration: decoration,
              child: busy
                  ? SizedBox.square(
                      dimension: size,
                      child: CircularProgressIndicator(color: emptyColor, strokeWidth: 2),
                    )
                  : Icon(
                      retry ? Icons.refresh : saved ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                      size: size,
                      color: saved && !retry ? savedColor : emptyColor,
                    ),
            ),
          ),
        );
      },
    );
  }
}
