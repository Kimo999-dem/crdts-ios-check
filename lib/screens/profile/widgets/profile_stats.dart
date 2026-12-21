import 'package:flutter/material.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../l10n/app_localizations.dart';

class ProfileStats extends StatelessWidget {
  final Map<String, dynamic>? profile;

  const ProfileStats({super.key, this.profile});

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context).tr;
    final cashback = (profile?['cashback_balance'] ?? 0);
    final points = (profile?['points_balance'] ?? 0);

    final stats = [
      _StatItem(
        icon: Icons.account_balance_wallet_outlined,
        value: '$cashback ج.م',
        label: tr('profile_wallet'),
      ),
      _StatItem(
        icon: Icons.stars_outlined,
        value: '$points',
        label: tr('profile_points'),
      ),
      _StatItem(
        icon: Icons.receipt_long_outlined,
        value: '0',
        label: tr('profile_orders'),
      ),
      _StatItem(
        icon: Icons.redeem_outlined,
        value: '0',
        label: tr('profile_gift_orders'),
      ),
    ];

    return SizedBox(
      height: 290,
      child: GridView.count(
        crossAxisCount: 2,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.1,
        children: stats.map((stat) {
          return Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: AppColors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(stat.icon, size: 24, color: AppColors.textPrimary),
                const SizedBox(height: 8),
                Text(
                  stat.value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  stat.label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }
}

class _StatItem {
  final IconData icon;
  final String value;
  final String label;

  const _StatItem({
    required this.icon,
    required this.value,
    required this.label,
  });
}
