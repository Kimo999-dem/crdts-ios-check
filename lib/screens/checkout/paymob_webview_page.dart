import 'dart:async';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/paymob_service.dart';

class PaymobWebViewPage extends StatefulWidget {
  final String businessId;
  final String clientSecret;
  final String orderId;
  final String redirectUrl;

  const PaymobWebViewPage({
    super.key,
    required this.businessId,
    required this.clientSecret,
    required this.orderId,
    required this.redirectUrl,
  });

  @override
  State<PaymobWebViewPage> createState() => _PaymobWebViewPageState();
}

class _PaymobWebViewPageState extends State<PaymobWebViewPage> {
  late final WebViewController _controller;
  Timer? _timer;
  int _elapsed = 0;
  bool _confirmed = false;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _loading = p < 100);
          },
          onNavigationRequest: (request) => NavigationDecision.navigate,
        ),
      )
      ..loadRequest(Uri.parse(widget.redirectUrl));
    _poll();
  }

  void _poll() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 2), (_) async {
      _elapsed += 2;
      var paid = false;
      try {
        final v = await PaymobService.verify(
          widget.businessId,
          widget.clientSecret,
        );
        paid = v['paid'] == true;
      } catch (_) {
        paid = false;
      }
      if (!mounted) return;
      if (paid) {
        _confirmed = true;
        _timer?.cancel();
        try {
          await PaymobService.confirmOrder(
            businessId: widget.businessId,
            orderId: widget.orderId,
            clientSecret: widget.clientSecret,
          );
        } catch (_) {}
        if (mounted) Navigator.of(context).pop(true);
        return;
      }
      if (_elapsed >= 180) {
        _timer?.cancel();
        if (mounted) Navigator.of(context).pop(false);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _close() async {
    if (_confirmed) {
      Navigator.of(context).pop(true);
      return;
    }
    final t = AppLocalizations.of(context);
    final cancel = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t.tr('checkout_paymob_cancel_title')),
        content: Text(t.tr('checkout_paymob_cancel_body')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(t.tr('checkout_keep_paying')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(t.tr('checkout_paymob_cancel')),
          ),
        ],
      ),
    );
    if (cancel == true && mounted) {
      Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _close();
      },
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          title: Text(
            t.tr('checkout_paymob'),
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          leading: IconButton(icon: const Icon(Icons.close), onPressed: _close),
        ),
        body: Stack(
          children: [
            WebViewWidget(controller: _controller),
            if (_loading)
              const ColoredBox(
                color: Colors.white,
                child: SkeletonDetail(heroHeight: 120),
              ),
          ],
        ),
      ),
    );
  }
}
