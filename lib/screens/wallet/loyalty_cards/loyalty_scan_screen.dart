import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../main_widgets/app_toast.dart';
import '../../../services/loyalty_card_service.dart';
import 'loyalty_result_screens.dart';
import 'loyalty_widgets.dart';

/// Figma 03 «سجّل زيارتك»: the camera, a frame for the store's code and a
/// note. Whatever the server decides opens the matching result screen.
class LoyaltyScanScreen extends StatefulWidget {
  /// The card the customer came from (only used for the note's store name).
  final LoyaltyCard? program;

  /// Collects the extra stamps a store confirmed (the bonus circle) instead of
  /// logging a visit.
  final bool bonus;

  /// Replaces the camera (tests). It receives the callback to call with a code.
  final Widget Function(
    BuildContext context,
    void Function(String code) onCode,
  )?
  previewBuilder;

  const LoyaltyScanScreen({
    super.key,
    this.program,
    this.bonus = false,
    this.previewBuilder,
  });

  @override
  State<LoyaltyScanScreen> createState() => _LoyaltyScanScreenState();
}

class _LoyaltyScanScreenState extends State<LoyaltyScanScreen> {
  MobileScannerController? _controller;
  bool _busy = false;

  MobileScannerController get _scanner =>
      _controller ??= MobileScannerController();

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    for (final b in capture.barcodes) {
      final v = b.rawValue;
      if (v != null && v.isNotEmpty) {
        _submit(v);
        return;
      }
    }
  }

  Future<void> _fromGallery() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final capture = await _scanner.analyzeImage(picked.path);
    final code = capture?.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .firstOrNull;
    if (!mounted) return;
    if (code == null) {
      AppToast.show(context, lcTr(context, 'lc_scan_no_qr'), kind: AppToastKind.error);
      return;
    }
    _submit(code);
  }

  Future<void> _submit(String code) async {
    if (_busy) return;
    setState(() {
      _busy = true;
    });
    final result = await LoyaltyCardService.scan(code, bonus: widget.bonus);
    if (!mounted) return;
    final navigator = Navigator.of(context);
    switch (result.outcome) {
      case ScanOutcome.stamped:
        final card = result.card!;
        navigator.pushReplacement(
          MaterialPageRoute(
            builder: (_) => result.completed
                ? LoyaltyCompleteScreen(card: card)
                : LoyaltyStampAddedScreen(card: card, bonus: result.bonus),
          ),
        );
      case ScanOutcome.alreadyCounted:
        navigator.pushReplacement(
          MaterialPageRoute(
            builder: (_) => LoyaltyCountedScreen(
              card: result.card ?? widget.program,
              nextStampAt: result.nextStampAt,
            ),
          ),
        );
      case ScanOutcome.error:
        final key = 'lc_err_${result.error}';
        final text = lcTr(context, key);
        setState(() => _busy = false);
        AppToast.show(
          context,
          text == key ? lcTr(context, 'lc_err_generic') : text,
          kind: AppToastKind.error,
          duration: const Duration(seconds: 4),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.program?.storeName ?? '';
    return LcScaffold(
      title: lcTr(context, widget.bonus ? 'lc_bonus_scan_title' : 'lc_scan_title'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 16),
        children: [
          Text(
            lcTr(context, widget.bonus ? 'lc_bonus_scan_heading' : 'lc_scan_heading'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: LC.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            lcTr(context, widget.bonus ? 'lc_bonus_scan_sub' : 'lc_scan_sub'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: LC.muted),
          ),
          const SizedBox(height: 14),
          Container(
            height: 360,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: LC.ink,
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: LC.ink, width: 2),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                if (widget.previewBuilder != null)
                  widget.previewBuilder!(context, _submit)
                else
                  MobileScanner(controller: _scanner, onDetect: _onDetect),
                IgnorePointer(
                  child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: LC.yellow, width: 3),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      _busy
                          ? lcTr(context, 'lc_scan_checking')
                          : lcTr(context, 'lc_scan_hint'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: LcButton(
                  label: lcTr(context, 'lc_scan_flash'),
                  icon: Icons.flash_on_rounded,
                  outlined: true,
                  onTap: widget.previewBuilder != null
                      ? null
                      : () => _scanner.toggleTorch(),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: LcButton(
                  label: lcTr(context, 'lc_scan_gallery'),
                  icon: Icons.photo_outlined,
                  outlined: true,
                  onTap: widget.previewBuilder != null ? null : _fromGallery,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LcNote(
            icon: Icons.verified_outlined,
            title: lcTr(context, 'lc_scan_note_title'),
            sub: lcTr(context, 'lc_scan_note_sub', {'store': store}),
          ),
        ],
      ),
    );
  }
}
