import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../services/loyalty_card_service.dart';
import '../../../services/socket_service.dart';
import 'loyalty_redeem_screen.dart';
import 'loyalty_pass_screen.dart';
import 'loyalty_widgets.dart';

/// Figma 02 «بطاقة الولاء»: the store, the stamp card, the gift it leads to,
/// how it works, and the button that opens the scanner. A finished card swaps
/// the button for the gift screen.
class LoyaltyCardScreen extends StatefulWidget {
  final LoyaltyCard card;
  const LoyaltyCardScreen({super.key, required this.card});

  @override
  State<LoyaltyCardScreen> createState() => _LoyaltyCardScreenState();
}

class _LoyaltyCardScreenState extends State<LoyaltyCardScreen> {
  late LoyaltyCard _card = widget.card;

  @override
  void initState() {
    super.initState();
    // The store pressing «تم» reaches the card at once: the bonus circle appears.
    SocketService.connect();
    SocketService.socket.on('loyalty-cards-change', _onChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('loyalty-cards-change', _onChange);
    SocketService.disconnect();
    super.dispose();
  }

  void _onChange(dynamic _) {
    if (mounted) _refresh();
  }

  /// Opens a share's link and tells the store the customer is on it. The link
  /// opens whatever the request does, so a bad connection never stops them.
  Future<void> _share(LoyaltyShare share) async {
    final uri = Uri.tryParse(share.url);
    final request = LoyaltyCardService.openShare(share.id);
    if (uri != null) {
      try {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } catch (_) {}
    }
    await request;
    await _refresh();
  }

  /// The bouncing circle: the customer shows their code and the cashier's scan adds the stamps the store confirmed.
  Future<void> _bonus() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => LoyaltyPassScreen(program: _card, bonus: true),
      ),
    );
    await _refresh();
  }

  Future<void> _scan() async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => LoyaltyPassScreen(program: _card)),
    );
    await _refresh();
  }

  /// The card as the server has it now (a scan may have stamped it).
  Future<void> _refresh() async {
    final cards = await LoyaltyCardService.myCards();
    if (!mounted || cards == null) return;
    for (final c in cards) {
      if (c.programId == _card.programId) {
        setState(() => _card = c);
        return;
      }
    }
  }

  Future<void> _gift() async {
    await openLoyaltyGift(context, _card);
    await _refresh();
  }

  String _footer(BuildContext c) {
    final r = _card;
    if (r.minHoursBetween > 0 && r.maxStampsPerDay <= 1) {
      return lcTr(c, 'lc_foot_one', {
        'h': r.minHoursBetween,
        'd': r.cardValidDays,
      });
    }
    if (r.maxStampsPerDay > 1) {
      return lcTr(c, 'lc_foot_many', {
        'n': r.maxStampsPerDay,
        'd': r.cardValidDays,
      });
    }
    return lcTr(c, 'lc_foot_nogap', {'d': r.cardValidDays});
  }

  @override
  Widget build(BuildContext context) {
    final card = _card;
    final qty = card.rewardQuantity > 1
        ? lcTr(context, 'lc_qty_many', {'n': card.rewardQuantity})
        : lcTr(context, 'lc_qty_one');
    return LcScaffold(
      title: lcTr(context, 'lc_title'),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            card.isComplete
                ? LcButton(
                    key: const Key('lc-gift'),
                    label: lcTr(context, 'lc_done_cta'),
                    icon: Icons.card_giftcard_rounded,
                    onTap: _gift,
                  )
                : LcButton(
                    key: const Key('lc-scan'),
                    label: lcTr(context, 'lc_scan_cta'),
                    icon: Icons.qr_code_scanner_rounded,
                    onTap: _scan,
                  ),
            const SizedBox(height: 8),
            Text(
              _footer(context),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 10.5, color: LC.muted),
            ),
          ],
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: LC.yellow,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: LC.ink, width: 1.5),
                ),
                child: card.storeLogo != null && card.storeLogo!.isNotEmpty
                    ? Image.network(
                        card.storeLogo!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            const Icon(Icons.storefront_rounded, color: LC.ink),
                      )
                    : const Icon(Icons.storefront_rounded, color: LC.ink),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      card.storeName.isEmpty ? card.name : card.storeName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: LC.ink,
                      ),
                    ),
                    Text(
                      lcTr(context, 'lc_store_sub'),
                      style: const TextStyle(fontSize: 11, color: LC.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LcStampCard(card: card, onShare: _share, onBonus: _bonus),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: LC.line),
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: LC.cream,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child:
                      card.rewardImage != null && card.rewardImage!.isNotEmpty
                      ? Image.network(
                          card.rewardImage!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Icon(
                            Icons.card_giftcard_rounded,
                            color: LC.ink,
                          ),
                        )
                      : const Icon(Icons.card_giftcard_rounded, color: LC.ink),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lcTr(context, 'lc_reward_label'),
                        style: const TextStyle(fontSize: 11, color: LC.muted),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        card.rewardLabel,
                        key: const Key('lc-reward-label'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w900,
                          color: LC.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      lcTr(context, 'lc_free'),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: LC.orange,
                      ),
                    ),
                    Text(
                      qty,
                      style: const TextStyle(fontSize: 10.5, color: LC.muted),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            lcTr(context, 'lc_how_title'),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w900,
              color: LC.ink,
            ),
          ),
          const SizedBox(height: 10),
          LcNote(
            icon: Icons.qr_code_scanner_rounded,
            title: lcTr(context, 'lc_how_scan_title'),
            sub: lcTr(context, 'lc_how_scan_sub'),
          ),
          const SizedBox(height: 10),
          LcNote(
            icon: Icons.card_giftcard_rounded,
            title: lcTr(context, 'lc_how_gift_title'),
            sub: lcTr(context, 'lc_how_gift_sub', {'n': card.stampsRequired}),
          ),
        ],
      ),
    );
  }
}
