import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/wallet_service.dart';
import '../../widgets/store_logo.dart';

class StorePointsRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const StorePointsRow({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final points = WalletService.toInt(item['points']);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          StoreLogo(logoUrl: item['business_logo'] as String?),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              (item['business_name'] as String?) ?? '',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                points.toString(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
              Text(
                t.tr('wallet_points_unit'),
                style: const TextStyle(fontSize: 11, color: AppColors.textHint),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
