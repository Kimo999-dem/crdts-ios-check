import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../../main_widgets/app_toast.dart';
import '../../gift_cards/widgets/gift_card_visual.dart' show GiftCardColors;
import 'game_gift_ticket.dart';

/// The bottom sheet behind a free-product gift: its QR and its code (what the cashier scans or types), and one button,
/// «أضف إلى السلة», that takes the gift to the store's checkout.
Future<void> showGameGiftProductSheet(
  BuildContext context, {
  required GameGift gift,
  required VoidCallback onAddToCart,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (_) => GameGiftProductSheet(gift: gift, onAddToCart: onAddToCart),
  );
}

class GameGiftProductSheet extends StatelessWidget {
  final GameGift gift;
  final VoidCallback onAddToCart;
  const GameGiftProductSheet({super.key, required this.gift, required this.onAddToCart});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final bottom = MediaQuery.of(context).padding.bottom;
    final code = gift.code;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, 20 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(child: Container(width: 40, height: 4, decoration: BoxDecoration(color: GiftCardColors.line, borderRadius: BorderRadius.circular(2)))),
          const SizedBox(height: 18),
          Text(gift.name(isAr), textAlign: TextAlign.center, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: GiftCardColors.ink)),
          if (gift.storeName.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(gift.storeName, textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, color: GiftCardColors.muted)),
          ],
          const SizedBox(height: 18),
          if (code.isNotEmpty) ...[
            Center(
              child: Container(
                key: const Key('gift-qr'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: GiftCardColors.line)),
                child: QrImageView(data: code, size: 170, padding: EdgeInsets.zero),
              ),
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(color: GiftCardColors.page, borderRadius: BorderRadius.circular(14), border: Border.all(color: GiftCardColors.line)),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      code,
                      key: const Key('gift-code'),
                      textAlign: TextAlign.center,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(fontSize: 22, letterSpacing: 3, fontWeight: FontWeight.w900, color: GiftCardColors.ink),
                    ),
                  ),
                  IconButton(
                    tooltip: isAr ? 'نسخ الكود' : 'Copy the code',
                    icon: const Icon(Icons.copy_rounded, size: 20),
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      if (context.mounted) AppToast.show(context, isAr ? 'تم نسخ الكود' : 'Code copied');
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isAr ? 'اعرض الكود أو الـ QR على الكاشير، أو أضفها لسلتك.' : 'Show the code or the QR to the cashier, or add it to your cart.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: GiftCardColors.muted),
            ),
          ] else if (gift.source == 'game')
            Text(isAr ? 'جاري تجهيز الكود…' : 'Preparing the code…', textAlign: TextAlign.center, style: const TextStyle(color: GiftCardColors.muted)),
          const SizedBox(height: 18),
          SizedBox(
            height: 50,
            child: ElevatedButton.icon(
              key: const Key('gift-add-to-cart'),
              onPressed: () {
                Navigator.of(context).pop();
                onAddToCart();
              },
              icon: const Icon(Icons.shopping_bag_outlined, size: 20),
              label: Text(isAr ? 'أضف إلى السلة' : 'Add to cart', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900)),
              style: ElevatedButton.styleFrom(
                padding: EdgeInsets.zero,
                backgroundColor: GiftCardColors.ink,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
