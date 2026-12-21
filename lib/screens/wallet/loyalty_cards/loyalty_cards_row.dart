import 'package:flutter/material.dart';

import '../../../main_widgets/themes/themes.dart';
import 'loyalty_widgets.dart';

/// The full-width wallet row that opens the loyalty cards: a yellow stamp
/// badge, the title with its one-line pitch, and the number of cards (or a
/// «start» pill when there are none yet).
class LoyaltyCardsRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final int count;
  final String countLabel;
  final String startLabel;
  final VoidCallback onTap;

  const LoyaltyCardsRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.count,
    required this.countLabel,
    required this.startLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('wallet-loyalty-cards-row'),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: LC.yellow,
                shape: BoxShape.circle,
                border: Border.all(color: LC.ink, width: 1.5),
              ),
              child: const Icon(Icons.card_giftcard_rounded, color: LC.ink),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: count > 0 ? LC.ink : LC.yellow,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                count > 0
                    ? countLabel.replaceAll('{n}', lcDigits(context, count))
                    : startLabel,
                key: const Key('wallet-loyalty-cards-count'),
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: count > 0 ? Colors.white : LC.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
