import 'package:flutter/material.dart';

import '../../../services/loyalty_card_service.dart';
import 'loyalty_redeem_screen.dart';
import 'loyalty_pass_screen.dart';
import 'loyalty_widgets.dart';

/// Shown after an order is rated: «سجّل حضورك». One card of the store shows
/// as the full stamp card; several show as a list. The button opens the
/// loyalty scanner, and «ارجع للمتجر» leaves.
class LoyaltyCheckinScreen extends StatelessWidget {
  final List<LoyaltyCard> cards;

  /// Where «ارجع للمتجر» goes. Defaults to the app's first screen.
  final VoidCallback? onBackToStore;

  const LoyaltyCheckinScreen({
    super.key,
    required this.cards,
    this.onBackToStore,
  });

  void _back(BuildContext context) {
    if (onBackToStore != null) {
      onBackToStore!();
    } else {
      Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  void _checkIn(BuildContext context, LoyaltyCard? card) {
    if (card != null && card.isComplete) {
      openLoyaltyGift(context, card);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoyaltyPassScreen(program: card ?? cards.first),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final single = cards.length == 1;
    final card = cards.first;
    final store = card.storeName;
    final allDone = single && card.isComplete;
    return LcScaffold(
      title: lcTr(context, 'lc_checkin_title'),
      onBack: () => _back(context),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LcButton(
              key: const Key('lc-checkin-cta'),
              label: lcTr(
                context,
                allDone ? 'lc_checkin_gift' : 'lc_checkin_cta',
              ),
              icon: allDone
                  ? Icons.card_giftcard_rounded
                  : Icons.qr_code_scanner_rounded,
              onTap: () => _checkIn(context, single ? card : null),
            ),
            const SizedBox(height: 10),
            LcButton(
              key: const Key('lc-checkin-back'),
              label: lcTr(context, 'lc_checkin_back'),
              outlined: true,
              onTap: () => _back(context),
            ),
          ],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        children: [
          const Center(child: LcBadge(icon: Icons.verified_rounded, size: 96)),
          const SizedBox(height: 18),
          Text(
            lcTr(
              context,
              single ? 'lc_checkin_heading_one' : 'lc_checkin_heading_many',
            ),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
              color: LC.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            single
                ? lcTr(context, 'lc_checkin_sub_one')
                : lcTr(context, 'lc_checkin_sub_many', {
                    'n': cards.length,
                    'store': store,
                  }),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: LC.muted,
            ),
          ),
          const SizedBox(height: 18),
          if (single)
            LcStampCard(card: card)
          else
            for (final c in cards) ...[
              _CardTile(card: c, onTap: () => _checkIn(context, c)),
              const SizedBox(height: 12),
            ],
        ],
      ),
    );
  }
}

/// One card in the several-cards list: colour, name, a row of dots for the
/// stamps and the count.
class _CardTile extends StatelessWidget {
  final LoyaltyCard card;
  final VoidCallback onTap;
  const _CardTile({required this.card, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final sub = card.isComplete
        ? lcTr(context, 'lc_checkin_gift_ready')
        : card.stamps == 0
        ? lcTr(context, 'lc_checkin_new')
        : lcTr(context, 'lc_checkin_stamps', {
            'a': card.stamps,
            'b': card.stampsRequired,
          });
    return GestureDetector(
      key: Key('lc-checkin-${card.programId}'),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: card.color,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: LC.ink, width: 2),
          boxShadow: const [BoxShadow(color: LC.ink, offset: Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    card.title.isEmpty ? card.name : card.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: LC.ink,
                    ),
                  ),
                ),
                Icon(
                  lcIsAr(context)
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: LC.ink,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              card.rewardLabel,
              style: const TextStyle(fontSize: 11.5, color: LC.ink),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < card.stampsRequired; i++)
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i < card.stamps
                          ? LC.ink
                          : Colors.white.withValues(alpha: 0.6),
                      border: Border.all(color: LC.ink, width: 1.2),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              sub,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: LC.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
