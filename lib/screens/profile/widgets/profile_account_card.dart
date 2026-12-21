import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../shared/arabic_digits.dart';
import '../../wallet/wallet_screen.dart';

/// The profile's own account card — the home balance widget stays for the home
/// screen; this one carries the profile artwork and the three wallet counters.
class ProfileAccountCard extends StatelessWidget {
  final int rewards;
  final int vouchers;
  final int giftCards;

  const ProfileAccountCard({
    super.key,
    required this.rewards,
    required this.vouchers,
    required this.giftCards,
  });

  static const _ink = Color(0xFF151512);
  static const _yellow = Color(0xFFFFE133);
  static const _muted = Color(0xFFB9B9AE);
  static const _strip = Color(0xFF26261F);

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _ink,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'حساب واحد، مناحل كتير'
                          : 'One account, many perks',
                      style: const TextStyle(fontSize: 10, color: _yellow),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAr
                          ? 'كل مكافآتك\nفي مكان واحد.'
                          : 'All your rewards\nin one place.',
                      style: const TextStyle(
                        fontSize: 20,
                        height: 1.25,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isAr
                          ? 'رصيدك ومكافآت مستفيدة لكل متجر'
                          : 'Your balance and rewards across every store',
                      style: const TextStyle(fontSize: 11, color: _muted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              SvgPicture.asset(
                'assets/pics/profile_square.svg',
                width: 86,
                height: 72,
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: _strip,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                _stat(context, rewards, isAr ? 'مكافآت' : 'Rewards'),
                _divider(),
                _stat(context, vouchers, isAr ? 'قسيمة' : 'Vouchers'),
                _divider(),
                _stat(context, giftCards, isAr ? 'كروت هدايا' : 'Gift cards'),
              ],
            ),
          ),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () => Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const WalletScreen())),
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                color: _yellow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.arrow_back, size: 16, color: _ink),
                  const SizedBox(width: 8),
                  Text(
                    isAr ? 'افتح ماي كريدتس' : 'Open My Crdts',
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: _ink,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider() =>
      Container(width: 1, height: 26, color: const Color(0x33FFFFFF));

  Widget _stat(BuildContext context, int value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(
            localizeNumber(context, value),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: _yellow,
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(fontSize: 10, color: _muted)),
        ],
      ),
    );
  }
}
