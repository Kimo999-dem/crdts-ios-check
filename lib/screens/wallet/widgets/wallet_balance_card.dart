import 'package:flutter/material.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../shared/arabic_digits.dart';

/// The wallet's top card (design «استخدم رصيدك», 01-Wallet): the pitch, the wallet art, how many rewards / vouchers / gift
/// cards the customer holds, and the «استخدم رصيدك» button that opens the three-step flow.
class WalletBalanceCard extends StatelessWidget {
  final int rewards;
  final int vouchers;
  final int giftCards;
  final VoidCallback onUseBalance;

  const WalletBalanceCard({super.key, required this.rewards, required this.vouchers, required this.giftCards, required this.onUseBalance});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    Widget count(int n, String label) => Expanded(
      child: Column(
        children: [
          Text(localizeNumber(context, n), style: const TextStyle(color: Color(0xFFFFE235), fontSize: 16, fontWeight: FontWeight.w900)),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: AppColors.white54, fontSize: 10.5)),
        ],
      ),
    );
    return Container(
      key: const Key('wallet-hero'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(color: const Color(0xFF1F1E18), borderRadius: BorderRadius.circular(24)),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(isAr ? 'حساب واحد، متاجر كتير' : 'One account, many stores', style: const TextStyle(color: Color(0xFFFFE235), fontSize: 11, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 6),
                    Text(isAr ? 'كل مكافآتك\nفي مكان واحد.' : 'All your rewards\nin one place.', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900, height: 1.25)),
                    const SizedBox(height: 6),
                    Text(isAr ? 'رصيد ومكافآت مستقلة لكل متجر' : 'Each store keeps its own balance and rewards', style: const TextStyle(color: AppColors.white54, fontSize: 11)),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Image.asset('assets/pics/wallet2.png', width: 96, height: 96, fit: BoxFit.contain, filterQuality: FilterQuality.high),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            key: const Key('wallet-hero-counts'),
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                count(rewards, isAr ? 'مكافآت' : 'Rewards'),
                Container(width: 1, height: 28, color: Colors.white.withValues(alpha: 0.12)),
                count(vouchers, isAr ? 'قسيمة' : 'Vouchers'),
                Container(width: 1, height: 28, color: Colors.white.withValues(alpha: 0.12)),
                count(giftCards, isAr ? 'كروت هدايا' : 'Gift cards'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            key: const Key('wallet-use-balance'),
            behavior: HitTestBehavior.opaque,
            onTap: onUseBalance,
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: const Color(0xFFFFE235), borderRadius: BorderRadius.circular(14)),
              child: Row(
                children: [
                  const Icon(Icons.qr_code_2_rounded, size: 20, color: Color(0xFF1F1E18)),
                  Expanded(
                    child: Text(AppLocalizations.of(context).tr('wallet_use_balance'), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Color(0xFF1F1E18), fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                  Icon(isAr ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded, size: 18, color: const Color(0xFF1F1E18)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Slim card showing how many rewards are available. Only rendered when the
/// customer actually has rewards, so the wallet never shows a zero advert.
class WalletRewardsStrip extends StatelessWidget {
  final int rewards;

  const WalletRewardsStrip({super.key, required this.rewards});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3D6),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          // Copy on the leading side, art on the far side.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t
                      .tr('wallet_rewards_waiting')
                      .replaceAll('{count}', localizeNumber(context, rewards)),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  t.tr('wallet_rewards_browse'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset(
            'assets/pics/rewards.png',
            width: 56,
            height: 56,
            filterQuality: FilterQuality.high,
          ),
        ],
      ),
    );
  }
}
