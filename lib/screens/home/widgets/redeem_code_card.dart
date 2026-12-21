import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../services/redeem_code_service.dart';
import '../../discover/store_detail/widgets/store_design.dart';

/// The code a store's website is waiting for: it appears on the home as soon as the customer asks for it at the store's
/// checkout (a push tells them too), shows the store, the code and the minutes left, and disappears when it expires.
class RedeemCodeCard extends StatefulWidget {
  /// Replace the request (tests).
  final Future<RedeemCodeInfo?> Function()? loader;

  const RedeemCodeCard({super.key, this.loader});

  @override
  State<RedeemCodeCard> createState() => _RedeemCodeCardState();
}

class _RedeemCodeCardState extends State<RedeemCodeCard> with WidgetsBindingObserver {
  RedeemCodeInfo? _info;
  // counted down here (not read off the clock) so the card ends exactly when its seconds do
  int _left = 0;
  Timer? _tick;
  Timer? _poll;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    RedeemCodeService.refreshSignal.addListener(_load);
    _load();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _info == null) return;
      setState(() {
        _left -= 1;
        if (_left <= 0) _info = null;
      });
    });
    // A code asked for while the home is open (the push may not arrive at once).
    _poll = Timer.periodic(const Duration(seconds: 8), (_) => _load());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    RedeemCodeService.refreshSignal.removeListener(_load);
    _tick?.cancel();
    _poll?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load();
  }

  Future<void> _load() async {
    final info = await (widget.loader ?? RedeemCodeService.fetchActive)();
    if (!mounted) return;
    setState(() {
      _info = info;
      _left = info?.secondsLeft ?? 0;
    });
  }

  @override
  Widget build(BuildContext context) {
    final info = _info;
    if (info == null || _left <= 0) return const SizedBox.shrink();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final left = _left;
    final mm = (left ~/ 60).toString();
    final ss = (left % 60).toString().padLeft(2, '0');
    return Container(
      key: const Key('redeem-code-card'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: StoreDesign.yellow, borderRadius: BorderRadius.circular(24)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAr ? 'كود استخدام رصيدك' : 'Your balance code',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: StoreDesign.ink),
          ),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'اكتبه في موقع ${info.businessName.isEmpty ? 'المتجر' : info.businessName} علشان تستخدم نقاطك وكاش باكك'
                : 'Enter it on ${info.businessName.isEmpty ? 'the store' : info.businessName}\'s website to use your points and cashback',
            style: const TextStyle(fontSize: 13, color: StoreDesign.sub, height: 1.4),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: Text(
                  info.code,
                  key: const Key('redeem-code-value'),
                  textDirection: TextDirection.ltr,
                  style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 6, color: StoreDesign.ink),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(14)),
                child: Text('$mm:$ss', key: const Key('redeem-code-left'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: StoreDesign.ink)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          GestureDetector(
            key: const Key('redeem-code-copy'),
            onTap: () => Clipboard.setData(ClipboardData(text: info.code)),
            behavior: HitTestBehavior.opaque,
            child: Text(
              isAr ? 'نسخ الكود' : 'Copy the code',
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: StoreDesign.ink, decoration: TextDecoration.underline),
            ),
          ),
        ],
      ),
    );
  }
}
