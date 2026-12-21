import 'package:flutter/material.dart';

import '../../../../config/api_config.dart';
import '../../../../shared/arabic_digits.dart';
import '../../gift_cards/widgets/gift_card_visual.dart' show GiftCardColors;
import '../../widgets/expiry_note.dart' show expiryDate;

/// What a gift from a game or from the store is, read from the wallet's gift row (`GET /my-wallet/game-gifts`).
class GameGift {
  final Map<String, dynamic> raw;
  const GameGift(this.raw);

  String get id => '${raw['id'] ?? ''}';
  String get type => '${raw['prize_type'] ?? ''}'.toLowerCase();
  double get value => double.tryParse('${raw['prize_value'] ?? 0}') ?? 0;
  String get storeName => '${raw['business_name'] ?? ''}'.trim();
  String get storeLogo => '${raw['business_logo'] ?? ''}'.trim();
  String get businessId => '${raw['business_id'] ?? ''}';
  String get code => '${raw['claim_code'] ?? ''}'.trim();
  String? get voucherId => raw['claimed_voucher_id']?.toString();

  /// A play that won nothing («حظ أوفر»): never shown.
  bool get lost {
    if (const {'', 'nothing', 'try_again', 'none'}.contains(type)) return true;
    return raw['won'] != null && '${raw['won']}' != '1' && raw['won'] != true;
  }

  /// A whole product: it waits for the customer to press «استمتع» to be collected. Vouchers, discounts and gift cards
  /// reach the wallet by themselves (they still show in «متاح» until they are used).
  bool get isProduct => raw['kind'] == 'product' || type == 'free_product';

  bool get used => raw['voucher_used'] == 1 || raw['voucher_used'] == true;

  bool get claimed => raw['claimed_voucher_id'] != null || raw['claimed_gift_card_id'] != null;

  /// Where the free product came from: a game (default), a reward or a partnership.
  String get source => '${raw['source'] ?? 'game'}';

  /// A free product the store offers that is not earned yet: shown, with what is still needed.
  bool get locked => raw['locked'] == true;

  /// A free product not used yet. The page and the wallet's count show free products only.
  bool get available => isProduct && !used && !locked;

  String name(bool isAr) {
    final ar = '${raw['prize_name_ar'] ?? ''}'.trim();
    final en = '${raw['prize_name'] ?? ''}'.trim();
    return ar.isNotEmpty ? ar : (en.isNotEmpty ? en : (isAr ? 'هدية' : 'Gift'));
  }

  DateTime? get date => DateTime.tryParse('${raw['created_at'] ?? ''}');

  /// When this free product ends (the store's validity period), if it has one.
  String? get expiresAt => raw['expires_at'] == null ? null : '${raw['expires_at']}';
}

String _num(BuildContext c, num v) {
  final s = v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2);
  return Localizations.localeOf(c).languageCode == 'ar' ? toArabicDigits(s) : s;
}

/// The big line of a ticket: what the gift is worth.
String giftValueText(BuildContext context, GameGift g) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final v = _num(context, g.value);
  switch (g.type) {
    case 'points':
      return isAr ? '$v نقطة' : '$v points';
    case 'cashback':
      return isAr ? '$v ج.م كاش باك' : '$v EGP cashback';
    case 'discount':
      return isAr ? 'خصم $v٪' : '$v% off';
    case 'gift_card':
    case 'giftcard':
      return isAr ? 'بطاقة هدية $v ج.م' : 'Gift card $v EGP';
    case 'voucher':
      return g.value > 0 ? (isAr ? 'قسيمة $v ج.م' : 'Voucher $v EGP') : g.name(isAr);
    default:
      return g.name(isAr);
  }
}

/// One gift as a black card, like the rewards page: art, value, name · store, a status pill and, for a product that is
/// still to be enjoyed, the action. History cards (added by themselves, or already used) go grey with a stamp.
class GameGiftTicket extends StatelessWidget {
  final GameGift gift;
  final VoidCallback? onEnjoy;
  const GameGiftTicket({super.key, required this.gift, this.onEnjoy});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final open = gift.available;
    final subtle = Colors.white.withValues(alpha: 0.6);
    final value = giftValueText(context, gift);
    final name = gift.name(isAr);
    final d = gift.date;
    final dateText = d == null ? '' : '${_num(context, d.day)}/${_num(context, d.month)}/${_num(context, d.year)}';

    final pill = open
        ? (isAr ? 'جاهزة' : 'Ready')
        : gift.locked
        ? (isAr ? 'لسه' : 'Locked')
        : gift.used
            ? (isAr ? 'مستخدمة' : 'Used')
            : (isAr ? 'تمت الإضافة' : 'Added');
    final hint = gift.locked
        ? '${gift.raw['hint'] ?? ''}'
        : open
        ? (gift.claimed
            ? (isAr ? 'جاهزة للاستلام بالكود أو الـ QR' : 'Ready with the code or the QR')
            : (isAr ? 'اضغط استمتع عشان تاخدها' : 'Press enjoy to get it'))
        : gift.used
            ? (isAr ? 'اتستخدمت' : 'Already used')
            : (isAr ? 'اتضافت لمحفظتك تلقائي' : 'Added to your wallet automatically');

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        key: Key('gift-ticket-${gift.id}'),
        decoration: BoxDecoration(
          color: open ? GiftCardColors.ink : const Color(0xFF55554F),
          borderRadius: BorderRadius.circular(20),
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -40,
              top: -40,
              child: Container(
                width: 120,
                height: 120,
                decoration: BoxDecoration(
                  color: GiftCardColors.yellow.withValues(alpha: open ? 1 : 0.25),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        padding: const EdgeInsets.all(6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: GiftCardColors.cream, borderRadius: BorderRadius.circular(14)),
                        child: Image.asset('assets/pics/gifts.png'),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 2),
                            Text(
                              [if (value != name) name, if (gift.storeName.isNotEmpty) gift.storeName].join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: open ? GiftCardColors.yellow : subtle, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      if (gift.storeLogo.isNotEmpty) ...[
                        CircleAvatar(radius: 11, backgroundColor: Colors.white, backgroundImage: NetworkImage(ApiConfig.assetUrl(gift.storeLogo))),
                        const SizedBox(width: 8),
                      ],
                      Expanded(
                        child: Text(
                          [hint, if (dateText.isNotEmpty) dateText].join(' · '),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: subtle, fontSize: 11),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: BoxDecoration(color: open ? GiftCardColors.orange : const Color(0xFF9A9A92), shape: BoxShape.circle),
                            ),
                            const SizedBox(width: 5),
                            Text(pill, style: const TextStyle(color: GiftCardColors.ink, fontSize: 11, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (gift.expiresAt != null && open) ...[
                    const SizedBox(height: 10),
                    Row(
                      key: Key('gift-expiry-${gift.id}'),
                      children: [
                        const Icon(Icons.schedule_rounded, size: 14, color: GiftCardColors.yellow),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            '${isAr ? 'تنتهي في' : 'Expires at'} ${expiryDate(context, gift.expiresAt)}',
                            style: const TextStyle(color: GiftCardColors.yellow, fontSize: 11.5, fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (open && onEnjoy != null) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 42,
                      child: ElevatedButton(
                        key: Key('gift-enjoy-${gift.id}'),
                        onPressed: onEnjoy,
                        style: ElevatedButton.styleFrom(
                          padding: EdgeInsets.zero,
                          backgroundColor: GiftCardColors.yellow,
                          foregroundColor: GiftCardColors.ink,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: Text(isAr ? 'استمتع بالهدية' : 'Enjoy the gift', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (!open && !gift.locked)
              Positioned.fill(
                child: Center(
                  child: Transform.rotate(
                    angle: -0.2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                      decoration: BoxDecoration(border: Border.all(color: GiftCardColors.yellow, width: 2.5), borderRadius: BorderRadius.circular(8)),
                      child: Text(
                        gift.used ? (isAr ? 'تم الاستخدام' : 'USED') : (isAr ? 'تمت الإضافة' : 'ADDED'),
                        style: const TextStyle(color: GiftCardColors.yellow, fontSize: 20, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
