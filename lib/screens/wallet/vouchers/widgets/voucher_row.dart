import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/wallet_service.dart';
import '../../widgets/store_logo.dart';

/// One voucher exactly as the "فاوتشراتي" page shows it: which store it came
/// from, its title, when it expires and how much it is worth — the code itself
/// stays out of the list and lives in the QR sheet behind a tap.
/// Only a live voucher (not used, not expired, with a code) opens that sheet;
/// used / expired cards are faded and inert.
class VoucherRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback? onTap;

  const VoucherRow({super.key, required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    final title = (item['title'] as String?) ?? '';
    final isPercentage =
        item['is_percentage'] == 1 || item['is_percentage'] == true;
    final value = WalletService.toDouble(item['discount_value']);
    final valueStr = isPercentage
        ? '${_amount(value)}%'
        : '${_amount(value)} ${t.tr('wallet_egp')}';
    final code = (item['code'] as String?) ?? '';
    final isUsed = item['is_used'] == 1 || item['is_used'] == true;
    final expiresAt = item['expires_at'] as String?;
    final expires = expiresAt != null ? DateTime.tryParse(expiresAt) : null;
    final expired = expires != null && expires.isBefore(DateTime.now());
    final dead = isUsed || expired;
    final live = !dead && code.isNotEmpty;

    final storeName = (item['business_name'] as String?) ?? '';
    final dateStr = expires != null
        ? '${expires.day}/${expires.month}/${expires.year}'
        : '';
    final covers = (item['description'] as String?) ?? '';
    final subtitle = [
      if (covers.isNotEmpty && item['source'] == 'partner_deal') covers,
      if (storeName.isNotEmpty) storeName,
      if (dateStr.isNotEmpty) '${t.tr('wallet_expires')} $dateStr',
    ].join(' • ');

    // The card says what the voucher is worth; a dead one says why it is dead.
    Widget trailing;
    if (isUsed) {
      trailing = _statusChip(t.tr('wallet_used'), AppColors.textSecondary);
    } else if (expired) {
      trailing = _statusChip(t.tr('wallet_expired'), AppColors.error);
    } else if (value > 0) {
      trailing = _amountPill(valueStr);
    } else {
      trailing = _statusChip(t.tr('wallet_active'), AppColors.success);
    }

    final card = Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dead ? AppColors.backgroundLight : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: dead
            ? []
            : [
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: dead ? AppColors.textHint : AppColors.textPrimary,
                  ),
                ),
                if (subtitle.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(width: 8),
          trailing,
        ],
      ),
    );

    if (!live || onTap == null) return card;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: card,
    );
  }

  /// 10 → "10", 12.5 → "12.5" — no trailing ".0" noise on round values.
  String _amount(double v) =>
      v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

  /// Filled pill for the amount, so the live card reads as tappable.
  Widget _amountPill(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: AppColors.white,
        ),
      ),
    );
  }

  Widget _statusChip(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }
}
