import 'package:flutter/material.dart';
import '../../../config/api_config.dart';
import '../../../main_widgets/themes/themes.dart';

/// Circular store logo with fallback icon.
class StoreLogo extends StatelessWidget {
  final String? logoUrl;
  final double size;

  const StoreLogo({super.key, this.logoUrl, this.size = 48});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.backgroundLight,
        shape: BoxShape.circle,
      ),
      clipBehavior: Clip.antiAlias,
      child: logoUrl != null && logoUrl!.isNotEmpty
          ? Image.network(
              ApiConfig.assetUrl(logoUrl!),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.store, color: AppColors.textHint),
            )
          : const Icon(Icons.store, color: AppColors.textHint),
    );
  }
}
