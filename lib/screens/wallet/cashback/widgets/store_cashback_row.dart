import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/wallet_service.dart';
import '../../widgets/store_logo.dart';

class StoreCashbackRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback? onTap;
  const StoreCashbackRow({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cashback = WalletService.toDouble(item['cashback']);
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
            if (onTap != null)
              const Icon(Icons.chevron_left, color: AppColors.textHint)
            else
              Text(
                '${cashback.toStringAsFixed(2)} ${t.tr('wallet_egp')}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.success,
                ),
              ),
            if (onTap != null)
              Text(
                '${cashback.toStringAsFixed(2)} ${t.tr('wallet_egp')}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.success,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
