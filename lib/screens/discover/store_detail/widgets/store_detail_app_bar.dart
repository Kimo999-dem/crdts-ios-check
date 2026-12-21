import 'package:flutter/material.dart';
import 'icon_square.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../providers/cart_provider.dart';

class StoreDetailAppBar extends StatelessWidget {
  final VoidCallback onBack;

  const StoreDetailAppBar({super.key, required this.onBack});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(start: 15, end: 15, top: 8),
      child: Row(
        children: [
          IconSquare(icon: Icons.arrow_back_ios_new, onTap: onBack),
          const Spacer(),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconSquare(icon: Icons.notifications_outlined, onTap: () {}),
              const SizedBox(width: 8),
              ListenableBuilder(
                listenable: CartProvider.of(context),
                builder: (ctx, _) {
                  final count = CartProvider.of(ctx).totalCount;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      IconSquare(
                        icon: Icons.shopping_cart_outlined,
                        onTap: () => Navigator.of(ctx).pushNamed('/cart'),
                      ),
                      if (count > 0)
                        Positioned(
                          top: -4,
                          right: -4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            constraints: const BoxConstraints(
                              minWidth: 18,
                              minHeight: 18,
                            ),
                            decoration: const BoxDecoration(
                              color: AppColors.error,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '$count',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
