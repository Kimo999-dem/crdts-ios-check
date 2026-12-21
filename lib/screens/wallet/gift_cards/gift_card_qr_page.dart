import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'gift_cards_screen.dart' show giftCardAppBar;
import 'owned_gift_card_page.dart';
import 'widgets/gift_card_visual.dart';

/// «استخدم بطاقتك» — Figma 04: the card, the available-balance chip and the
/// QR of the card code for the cashier to scan.
class GiftCardQrPage extends StatelessWidget {
  final OwnedGiftCard card;
  const GiftCardQrPage({super.key, required this.card});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(context, isAr ? 'استخدم بطاقتك' : 'Use your card'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            isAr ? 'هديتك جاهزة للاستخدام' : 'Your gift is ready to use',
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: GiftCardColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'وري الكود للكاشير وقت الدفع'
                : 'Show the code to the cashier at checkout',
            style: const TextStyle(fontSize: 12, color: GiftCardColors.muted),
          ),
          const SizedBox(height: 14),
          GiftCardVisual(card: card),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            decoration: giftPanel(),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: GiftCardColors.cream,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isAr
                        ? 'الرصيد المتاح ${giftMoney(context, card.remaining, decimals: false)}'
                        : 'Available ${giftMoney(context, card.remaining, decimals: false)}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: GiftCardColors.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                QrImageView(
                  data: card.code,
                  size: 190,
                  backgroundColor: Colors.white,
                  eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square,
                    color: GiftCardColors.ink,
                  ),
                  dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: GiftCardColors.ink,
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isAr
                      ? 'امسح الكود لخصم قيمة مشترياتك'
                      : 'Scan to pay with this card',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: GiftCardColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr
                      ? 'الخصم بيتم من رصيد البطاقة لدى المتجر'
                      : 'The amount comes off the card balance at the store',
                  style: const TextStyle(
                    fontSize: 11,
                    color: GiftCardColors.muted,
                  ),
                ),
                const SizedBox(height: 10),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    card.groupedCode,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.4,
                      color: GiftCardColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GiftCreamNote(
            icon: Icons.qr_code_2_rounded,
            title: isAr
                ? 'الاستخدام في ${card.storeName}'
                : 'Use at ${card.storeName}',
            body: isAr
                ? 'الكاشير بيمسح الكود ويحدد قيمة الخصم، وتقدر تتابع رصيدك المتبقي من صفحة البطاقة.'
                : 'The cashier scans the code and sets the amount; follow your remaining balance on the card page.',
          ),
          const SizedBox(height: 22),
          GiftBlackButton(
            label: isAr ? 'العودة للبطاقة' : 'Back to card',
            onTap: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}
