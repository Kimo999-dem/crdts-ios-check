import 'dart:async';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../services/loyalty_card_service.dart';
import '../../../services/socket_service.dart';
import 'loyalty_result_screens.dart';
import 'loyalty_widgets.dart';

/// «اعرض الكود للكاشير»: the customer's own QR. The cashier scans it from the dashboard's cashier tab and the
/// stamp is taken there (the customer no longer scans the store's code). The code renews itself before it
/// expires, and when the store stamps a card the matching result screen opens by itself.
class LoyaltyPassScreen extends StatefulWidget {
  /// The card the customer came from (only used to say which store).
  final LoyaltyCard? program;

  /// Replaces the request that gets the code (tests).
  final Future<LoyaltyPass?> Function()? loader;

  /// Replaces the request that reads the customer's cards (tests).
  final Future<List<LoyaltyCard>?> Function()? cardsLoader;

  /// Opened from the bonus circle: the cashier's scan collects the share stamps the store confirmed.
  final bool bonus;

  const LoyaltyPassScreen({super.key, this.program, this.loader, this.cardsLoader, this.bonus = false});

  @override
  State<LoyaltyPassScreen> createState() => _LoyaltyPassScreenState();
}

class _LoyaltyPassScreenState extends State<LoyaltyPassScreen> {
  LoyaltyPass? _pass;
  bool _failed = false;
  Timer? _renew;
  Timer? _poll;
  Map<String, int> _baseline = {};
  bool _done = false;

  @override
  void initState() {
    super.initState();
    _loadPass();
    _snapshot();
    SocketService.connect();
    SocketService.socket.on('loyalty-cards-change', _onChange);
    // The socket tells us at once; this is the net under it, for a connection that dropped.
    _poll = Timer.periodic(const Duration(seconds: 5), (_) => _checkStamp());
  }

  @override
  void dispose() {
    _renew?.cancel();
    _poll?.cancel();
    SocketService.socket.off('loyalty-cards-change', _onChange);
    SocketService.disconnect();
    super.dispose();
  }

  Future<List<LoyaltyCard>?> _cards() =>
      (widget.cardsLoader ?? LoyaltyCardService.myCards)();

  Future<void> _loadPass() async {
    final pass = await (widget.loader ?? LoyaltyCardService.pass)();
    if (!mounted) return;
    setState(() {
      _pass = pass ?? _pass;
      _failed = pass == null && _pass == null;
    });
    _renew?.cancel();
    // A new code a little before the old one stops working; a failed request tries again soon.
    final wait = pass == null
        ? const Duration(seconds: 6)
        : pass.expiresAt.difference(DateTime.now()) - const Duration(seconds: 15);
    _renew = Timer(wait.isNegative ? const Duration(seconds: 5) : wait, _loadPass);
  }

  /// What every card had when the screen opened, to tell a new stamp from an old one.
  Future<void> _snapshot() async {
    final cards = await _cards();
    if (!mounted || cards == null) return;
    _baseline = {for (final c in cards) c.programId: c.stamps};
  }

  void _onChange(dynamic _) => _checkStamp();

  Future<void> _checkStamp() async {
    if (_done) return;
    final cards = await _cards();
    if (!mounted || cards == null || _done) return;
    for (final c in cards) {
      final before = _baseline[c.programId] ?? 0;
      if (c.stamps > before || (c.isComplete && !_baseline.containsKey(c.programId))) {
        _done = true;
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => c.isComplete
                ? LoyaltyCompleteScreen(card: c)
                : LoyaltyStampAddedScreen(card: c),
          ),
        );
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.program?.storeName ?? '';
    return LcScaffold(
      title: lcTr(context, 'lc_pass_title'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        children: [
          Text(
            lcTr(context, 'lc_pass_heading'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: LC.ink),
          ),
          const SizedBox(height: 4),
          Text(
            lcTr(context, widget.bonus ? 'lc_pass_sub_bonus' : 'lc_pass_sub'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: LC.muted),
          ),
          const SizedBox(height: 18),
          Center(
            child: Container(
              key: const Key('lc-pass-card'),
              width: 280,
              height: 280,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: LC.ink, width: 2),
              ),
              child: _pass != null
                  ? QrImageView(
                      key: const Key('lc-pass-qr'),
                      data: _pass!.code,
                      version: QrVersions.auto,
                      backgroundColor: Colors.white,
                      errorCorrectionLevel: QrErrorCorrectLevel.M,
                    )
                  : Center(
                      child: _failed
                          ? Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  lcTr(context, 'lc_pass_failed'),
                                  key: const Key('lc-pass-failed'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12, color: LC.muted),
                                ),
                                const SizedBox(height: 10),
                                LcButton(label: lcTr(context, 'lc_retry'), outlined: true, onTap: _loadPass),
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 3, color: LC.ink)),
                                const SizedBox(height: 10),
                                Text(lcTr(context, 'lc_pass_loading'), style: const TextStyle(fontSize: 12, color: LC.muted)),
                              ],
                            ),
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            lcTr(context, 'lc_pass_renews'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: LC.muted),
          ),
          const SizedBox(height: 18),
          LcNote(
            icon: Icons.verified_outlined,
            title: lcTr(context, 'lc_pass_note_title'),
            sub: store.isEmpty
                ? lcTr(context, 'lc_pass_note_sub')
                : '${lcTr(context, 'lc_pass_note_sub')} ($store)',
          ),
        ],
      ),
    );
  }
}
