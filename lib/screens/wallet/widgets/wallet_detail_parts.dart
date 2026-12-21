import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../main_widgets/themes/themes.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';
import '../../../utils/number_format.dart';
import 'store_logo.dart';

/// Black points-balance card used at the top of every wallet detail page.
class WalletPageBalanceCard extends StatelessWidget {
  final String label;
  final String value;
  final String asset;
  final String unit;

  const WalletPageBalanceCard({
    super.key,
    required this.label,
    required this.value,
    required this.asset,
    this.unit = '',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.black,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          // Copy on the leading side (right in Arabic).
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontSize: 12, color: AppColors.amber),
                ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                          height: 1.1,
                        ),
                      ),
                    ),
                    if (unit.isNotEmpty) ...[
                      const SizedBox(width: 5),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(
                          unit,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.white70,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (asset.endsWith('.svg'))
            SvgPicture.asset(asset, width: 120, height: 74, fit: BoxFit.contain)
          else
            Image.asset(
              asset,
              width: 74,
              height: 74,
              fit: BoxFit.contain,
              filterQuality: FilterQuality.high,
            ),
        ],
      ),
    );
  }
}

/// Per-store card: logo + store name on top, then the points figure, then a
/// cream "collect" button. Used by every wallet detail page so they all look
/// the same.
class WalletStoreCard extends StatelessWidget {
  final String storeName;
  final String? logoUrl;
  final String balanceLabel;
  final String balanceValue;
  final String pointsValue;
  final String pointsUnit;
  final String asset;
  final String buttonLabel;
  final VoidCallback? onButtonTap;
  final VoidCallback? onTap;

  const WalletStoreCard({
    super.key,
    required this.storeName,
    this.logoUrl,
    required this.balanceLabel,
    required this.balanceValue,
    required this.pointsValue,
    this.pointsUnit = '',
    required this.asset,
    required this.buttonLabel,
    this.onButtonTap,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ---- store identity ----
            Row(
              children: [
                StoreLogo(logoUrl: logoUrl),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    storeName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, thickness: 1, color: AppColors.divider),
            const SizedBox(height: 14),

            // ---- balance + points ----
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Image.asset(asset, width: 34, height: 34),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        balanceLabel,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        balanceValue,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppColors.accent,
                          height: 1.1,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // ---- cream collect button ----
            SizedBox(
              width: double.infinity,
              height: 40,
              child: Material(
                color: const Color(0xFFFFF5D3),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: onButtonTap,
                  child: Center(
                    child: Text(
                      buttonLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom black button: "use your balance in store".
class WalletUseBalanceButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;

  const WalletUseBalanceButton({super.key, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: Material(
          color: AppColors.black,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: onTap,
            child: Center(
              child: Text(
                label,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Formats [count] for a wallet detail page: Arabic-Indic under Arabic.
String walletNumber(BuildContext context, num count, {int decimals = 0}) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final text = decimals > 0
      ? count.toStringAsFixed(decimals)
      : WalletService.toInt(count).toString();
  final formatted = formatCompactNumber(text, isArabic: isAr);
  return isAr ? localizeNumber(context, WalletService.toInt(count)) : formatted;
}
