import 'package:crdts/main_widgets/themes/themes.dart';
import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../config/api_config.dart';

class WalletHeaderCard extends StatelessWidget {
  final int totalPoints;
  final List<String> storeLogos;

  const WalletHeaderCard({
    super.key,
    required this.totalPoints,
    this.storeLogos = const [],
  });

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context).tr;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.blueAccent, AppColors.infoDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.blueAccent.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            tr('wallet_total_points'),
            style: TextStyle(
              fontSize: 16,
              color: AppColors.white.withValues(alpha: 0.9),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '$totalPoints',
            style: const TextStyle(
              fontSize: 40,
              fontWeight: FontWeight.bold,
              color: AppColors.white,
            ),
          ),
          if (storeLogos.isNotEmpty) ...[
            const SizedBox(height: 16),
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: storeLogos.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: AppColors.white.withValues(alpha: 0.6),
                      width: 1.5,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: storeLogos[i].isNotEmpty
                      ? Image.network(
                          ApiConfig.assetUrl(storeLogos[i]),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.store,
                            size: 18,
                            color: AppColors.infoDeep,
                          ),
                        )
                      : const Icon(
                          Icons.store,
                          size: 18,
                          color: AppColors.infoDeep,
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
