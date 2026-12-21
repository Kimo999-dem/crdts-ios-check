import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../services/loyalty_card_service.dart';
import '../game_gifts/game_gifts_screen.dart';
import 'loyalty_widgets.dart';

/// Opens the gift of a finished card. The gift is a free product on the
/// free-gifts page (tap «استمتع» and it lands in the cart); an older card without one
/// falls back to the cashier code page.
Future<void> openLoyaltyGift(
  BuildContext context,
  LoyaltyCard card, {
  bool replace = false,
}) {
  final route = MaterialPageRoute<void>(
    builder: (_) => card.rewardGranted
        ? const GameGiftsScreen()
        : LoyaltyRedeemScreen(card: card),
  );
  final nav = Navigator.of(context);
  return replace ? nav.pushReplacement(route) : nav.push(route);
}

/// Figma 06 «استلام الهدية»: the one-time code the cashier enters (or scans) to
/// hand over the reward. The server issues the code on first open.
class LoyaltyRedeemScreen extends StatefulWidget {
  final LoyaltyCard card;
  const LoyaltyRedeemScreen({super.key, required this.card});

  @override
  State<LoyaltyRedeemScreen> createState() => _LoyaltyRedeemScreenState();
}

class _LoyaltyRedeemScreenState extends State<LoyaltyRedeemScreen> {
  LoyaltyCard? _card;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final id = widget.card.id;
    final result = id == null
        ? const RedeemResult(error: 'card_not_found')
        : await LoyaltyCardService.redeem(id);
    if (!mounted) return;
    setState(() {
      _card = result.card;
      _error = result.ok ? null : result.error;
      _loading = false;
    });
  }

  String _errorText(BuildContext c) {
    switch (_error) {
      case 'already_redeemed':
        return lcTr(c, 'lc_redeem_collected');
      case 'reward_expired':
        return lcTr(c, 'lc_redeem_expired');
      default:
        return lcTr(c, 'lc_redeem_error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = _card ?? widget.card;
    final code = card.redeemCode;
    return LcScaffold(
      title: lcTr(context, 'lc_redeem_title'),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        child: LcButton(
          key: const Key('lc-redeem-back'),
          label: lcTr(context, 'lc_redeem_back'),
          outlined: true,
          onTap: () => Navigator.of(context).maybePop(),
        ),
      ),
      child: _loading
          ? const SkeletonDetail(heroHeight: 160)
          : _error != null || code == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _errorText(context),
                      key: const Key('lc-redeem-error'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: LC.ink,
                      ),
                    ),
                    if (_error != 'already_redeemed' &&
                        _error != 'reward_expired')
                      TextButton(
                        onPressed: _load,
                        child: Text(lcTr(context, 'lc_retry')),
                      ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
              children: [
                Text(
                  lcTr(context, 'lc_redeem_heading'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: LC.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  lcTr(context, 'lc_redeem_sub'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12, color: LC.muted),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: card.color,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: LC.ink, width: 2),
                    boxShadow: const [
                      BoxShadow(color: LC.ink, offset: Offset(0, 5)),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: LC.ink,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          lcTr(context, 'lc_redeem_chip', {
                            'a': card.stampsRequired,
                            'b': card.stampsRequired,
                          }),
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: QrImageView(
                          data: code,
                          size: 180,
                          padding: EdgeInsets.zero,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          card.redeemCodeDisplay ?? code,
                          key: const Key('lc-redeem-code'),
                          style: const TextStyle(
                            fontSize: 26,
                            letterSpacing: 2,
                            fontWeight: FontWeight.w900,
                            color: LC.ink,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        lcTr(context, 'lc_reward_due'),
                        style: const TextStyle(fontSize: 11, color: LC.ink),
                      ),
                      Text(
                        card.rewardLabel,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: LC.ink,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                LcNote(
                  icon: Icons.lock_outline_rounded,
                  title: lcTr(context, 'lc_redeem_note_title'),
                  sub: lcTr(context, 'lc_redeem_note_sub'),
                ),
              ],
            ),
    );
  }
}
