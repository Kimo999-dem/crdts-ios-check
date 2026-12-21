import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/wallet_service.dart';
import '../../widgets/store_logo.dart';

class TierRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const TierRow({super.key, required this.item});

  Color _parseColor(String? hex) {
    if (hex == null || hex.isEmpty) return AppColors.accent;
    var h = hex.replaceAll('#', '');
    if (h.length == 6) h = 'FF$h';
    final v = int.tryParse(h, radix: 16);
    return v != null ? Color(v) : AppColors.accent;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final points = WalletService.toInt(item['points_balance']);
    final current = item['current_tier'] as Map<String, dynamic>?;
    final next = item['next_tier'] as Map<String, dynamic>?;

    final currentName = current == null
        ? '-'
        : (isAr ? (current['name_ar'] ?? current['name']) : current['name'])
                  ?.toString() ??
              '-';
    final tierColor = _parseColor(current?['color'] as String?);

    double progress = 1;
    String progressLabel = t.tr('wallet_max_tier');
    if (next != null) {
      final nextMin = WalletService.toInt(next['min_points']);
      final currentMin = current != null
          ? WalletService.toInt(current['min_points'])
          : 0;
      final span = (nextMin - currentMin).clamp(1, 1 << 30);
      progress = ((points - currentMin) / span).clamp(0.0, 1.0);
      final remaining = (nextMin - points).clamp(0, 1 << 30);
      final nextName =
          (isAr ? (next['name_ar'] ?? next['name']) : next['name'])
              ?.toString() ??
          '';
      progressLabel = t
          .tr('wallet_points_to_next')
          .replaceAll('{points}', remaining.toString())
          .replaceAll('{tier}', nextName);
    }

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
      child: Column(
        children: [
          Row(
            children: [
              StoreLogo(logoUrl: item['business_logo'] as String?),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (item['business_name'] as String?) ?? '',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${t.tr('wallet_current_tier')}: $currentName',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: tierColor,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '$points ${t.tr('wallet_points_unit')}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: AppColors.divider,
              valueColor: AlwaysStoppedAnimation<Color>(tierColor),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: Text(
              progressLabel,
              style: const TextStyle(
                fontSize: 11,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
