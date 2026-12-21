import 'package:flutter/material.dart';

import '../../../services/loyalty_card_service.dart';
import 'loyalty_card_screen.dart';
import 'loyalty_redeem_screen.dart';
import 'loyalty_widgets.dart';

/// Replaces the result screen with the card, so "back" lands on the wallet
/// list rather than on the scanner.
void _toCard(BuildContext context, LoyaltyCard card) {
  Navigator.of(context).pushReplacement(
    MaterialPageRoute(builder: (_) => LoyaltyCardScreen(card: card)),
  );
}

Widget _footer(Widget button) =>
    Padding(padding: const EdgeInsets.fromLTRB(18, 8, 18, 14), child: button);

/// Figma 04 «تم تسجيل الزيارة»: the visit was counted.
class LoyaltyStampAddedScreen extends StatelessWidget {
  final LoyaltyCard card;

  /// Extra stamps collected from a share (0 for a normal visit stamp).
  final int bonus;
  const LoyaltyStampAddedScreen({super.key, required this.card, this.bonus = 0});

  @override
  Widget build(BuildContext context) {
    final gap = card.minHoursBetween;
    return LcScaffold(
      title: lcTr(context, 'lc_added_title'),
      bottom: _footer(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LcButton(
              key: const Key('lc-added-cta'),
              label: lcTr(context, 'lc_added_cta'),
              onTap: () => _toCard(context, card),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
              child: Text(
                lcTr(context, 'lc_back_store'),
                style: const TextStyle(color: LC.muted, fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        children: [
          const Center(child: LcBadge(icon: Icons.check_rounded)),
          const SizedBox(height: 22),
          Text(
            bonus > 0
                ? lcTr(context, 'lc_bonus_added_heading', {'n': bonus})
                : lcTr(context, 'lc_added_heading'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: LC.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            lcTr(context, 'lc_added_sub', {'n': card.stamps}),
            key: const Key('lc-added-sub'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: LC.muted),
          ),
          const SizedBox(height: 18),
          LcStampCard(card: card),
          const SizedBox(height: 14),
          LcNote(
            icon: Icons.verified_outlined,
            title: lcTr(context, 'lc_added_confirm_title', {
              'store': card.storeName,
            }),
            sub: gap > 0
                ? lcTr(context, 'lc_added_confirm_sub', {'h': gap})
                : lcTr(context, 'lc_added_confirm_sub_nogap'),
          ),
        ],
      ),
    );
  }
}

/// Figma 05 «مكافأتك جاهزة»: the card filled up.
class LoyaltyCompleteScreen extends StatelessWidget {
  final LoyaltyCard card;
  const LoyaltyCompleteScreen({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    return LcScaffold(
      title: lcTr(context, 'lc_done_title'),
      bottom: _footer(
        LcButton(
          key: const Key('lc-done-cta'),
          label: lcTr(context, 'lc_done_cta'),
          icon: Icons.card_giftcard_rounded,
          onTap: () => openLoyaltyGift(context, card, replace: true),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        children: [
          const Center(child: LcBadge(icon: Icons.card_giftcard_rounded)),
          const SizedBox(height: 22),
          Text(
            lcTr(context, 'lc_done_heading', {'n': card.stampsRequired}),
            key: const Key('lc-done-heading'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: LC.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            lcTr(context, 'lc_done_sub'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12.5, color: LC.muted),
          ),
          const SizedBox(height: 18),
          LcStampCard(card: card),
          const SizedBox(height: 14),
          LcNote(
            icon: Icons.schedule_rounded,
            title: lcTr(context, 'lc_done_valid', {'d': card.rewardValidDays}),
            sub: card.restartAfterReward
                ? lcTr(context, 'lc_done_restart')
                : lcTr(context, 'lc_done_no_restart'),
          ),
        ],
      ),
    );
  }
}

/// Figma 07 «زيارتك مسجلة»: the same visit was scanned twice.
class LoyaltyCountedScreen extends StatelessWidget {
  final LoyaltyCard? card;
  final DateTime? nextStampAt;
  const LoyaltyCountedScreen({super.key, this.card, this.nextStampAt});

  @override
  Widget build(BuildContext context) {
    final c = card;
    final wait = nextStampAt?.difference(DateTime.now());
    final nextSub = wait != null && !wait.isNegative
        ? lcTr(context, 'lc_counted_next_sub_time', {
            't': lcWait(context, wait),
          })
        : lcTr(context, 'lc_counted_next_sub', {'h': c?.minHoursBetween ?? 0});
    final remaining = c?.remaining ?? 0;
    final progress = c == null
        ? ''
        : remaining == 1
        ? lcTr(context, 'lc_counted_progress_one', {
            'a': c.stamps,
            'b': c.stampsRequired,
          })
        : lcTr(context, 'lc_counted_progress', {
            'a': c.stamps,
            'b': c.stampsRequired,
            'n': remaining,
          });
    return LcScaffold(
      title: lcTr(context, 'lc_counted_title'),
      bottom: _footer(
        LcButton(
          key: const Key('lc-counted-cta'),
          label: lcTr(context, 'lc_counted_cta'),
          onTap: () {
            if (c != null) {
              _toCard(context, c);
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
        children: [
          const Center(child: LcBadge(icon: Icons.schedule_rounded)),
          const SizedBox(height: 22),
          Text(
            lcTr(context, 'lc_counted_heading'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: LC.ink,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            lcTr(context, 'lc_counted_sub'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: LC.muted,
            ),
          ),
          const SizedBox(height: 18),
          LcNote(
            icon: Icons.event_repeat_rounded,
            title: lcTr(context, 'lc_counted_next_title'),
            sub: nextSub,
          ),
          if (c != null) ...[
            const SizedBox(height: 10),
            LcNote(
              icon: Icons.card_giftcard_rounded,
              title: lcTr(context, 'lc_counted_reward'),
              sub: progress,
            ),
          ],
        ],
      ),
    );
  }
}
