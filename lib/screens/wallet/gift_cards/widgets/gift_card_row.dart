import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/wallet_service.dart';
import '../../widgets/store_logo.dart';

class GiftCardRow extends StatelessWidget {
  final Map<String, dynamic> item;
  const GiftCardRow({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final remaining = WalletService.toDouble(item['remaining_value']);
    final redeemed = item['is_redeemed'] == 1 || item['is_redeemed'] == true;
    final code = item['code']?.toString() ?? '';
    // A card that cannot pay any more (redeemed, expired, no balance) has
    // nothing to scan, so the QR affordance is hidden for it.
    final scannable =
        code.isNotEmpty && !redeemed && WalletService.isUsableGiftCard(item);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: redeemed
              ? [AppColors.textHint, AppColors.textSecondary]
              : [AppColors.primary, AppColors.primaryLight],
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              StoreLogo(logoUrl: item['business_logo'] as String?, size: 36),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  (item['title'] as String?) ?? '',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.white,
                  ),
                ),
              ),
              if (scannable) ...[
                GestureDetector(
                  onTap: () => _showQr(context, code),
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: AppColors.white.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.qr_code_2,
                      size: 18,
                      color: AppColors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
              const Icon(Icons.card_giftcard, color: AppColors.white),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            code,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              letterSpacing: 2,
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${t.tr('wallet_remaining')}: ${remaining.toStringAsFixed(2)} ${t.tr('wallet_egp')}',
                style: const TextStyle(fontSize: 13, color: AppColors.white),
              ),
              Text(
                redeemed ? t.tr('wallet_used') : t.tr('wallet_active'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.white,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The raw gift-card code is what the POS scanner feeds into the redeem
  /// flow, so that is exactly what the QR encodes.
  void _showQr(BuildContext context, String code) {
    final t = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.tr('gift_card_qr_title'),
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: QrImageView(
                  key: ValueKey('gift-card-qr-$code'),
                  data: code,
                  version: QrVersions.auto,
                  size: 200,
                  backgroundColor: AppColors.white,
                  semanticsLabel: 'QR $code',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                code,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                t.tr('gift_card_qr_hint'),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: AppColors.textHint),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
