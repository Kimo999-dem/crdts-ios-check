import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../main_widgets/themes/themes.dart';

/// Wallet tile: art on the far side (left in Arabic), the value and label
/// stacked on the leading side (right in Arabic). Mirrors with the locale.
class WalletTileCard extends StatelessWidget {
  final String asset;
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool fullWidth;

  const WalletTileCard({
    super.key,
    required this.asset,
    required this.label,
    required this.value,
    this.onTap,
    this.fullWidth = false,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            // Value and label on the leading side (right in Arabic).
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            // Art on the far side (left in Arabic).
            // a wide SVG (the Crdts Network art) gets more width at the same height
            asset.endsWith('.svg')
                ? SvgPicture.asset(asset, width: 70, height: 44, fit: BoxFit.contain)
                : Image.asset(
                    asset,
                    width: 44,
                    height: 44,
                    filterQuality: FilterQuality.high,
                  ),
          ],
        ),
      ),
    );
  }
}
