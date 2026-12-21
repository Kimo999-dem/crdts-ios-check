import 'package:flutter/material.dart';

import '../../../../config/api_config.dart';
import '../../../../shared/arabic_digits.dart';

/// Shared colours of the gift card system (Figma «تفاصيل سيستم بطاقات الهدايا»).
class GiftCardColors {
  static const ink = Color(0xFF151512);
  static const yellow = Color(0xFFFFE133);
  static const orange = Color(0xFFF7681A);
  static const cream = Color(0xFFFFF3C9);
  static const muted = Color(0xFF77776B);
  static const line = Color(0xFFECEDE8);
  static const page = Color(0xFFFAFAF7);
}

/// Reads the wallet row of one owned gift card (`GET /my-wallet/gift-cards`).
class OwnedGiftCard {
  final Map<String, dynamic> raw;
  const OwnedGiftCard(this.raw);

  String get id => '${raw['id'] ?? ''}';
  String get code => '${raw['code'] ?? ''}';
  String get title => '${raw['title'] ?? raw['template_name'] ?? ''}'.trim();
  String get storeName => '${raw['business_name'] ?? ''}'.trim();
  String? get storeLogo => _url(raw['business_logo']);
  String? get image => _url(raw['template_image']);
  double get value => _num(raw['value']);
  double get remaining => _num(raw['remaining_value']);
  DateTime? get expiresAt => DateTime.tryParse('${raw['expires_at'] ?? ''}');
  DateTime? get lastUsedAt => DateTime.tryParse('${raw['last_used_at'] ?? ''}');

  bool get isExpired =>
      expiresAt != null && expiresAt!.isBefore(DateTime.now());

  /// Spent, redeemed or expired — anything the customer can no longer use.
  bool get isUsed =>
      _num(raw['is_redeemed']) == 1 ||
      remaining <= 0 ||
      ('${raw['status'] ?? 'active'}' != 'active') ||
      isExpired;

  /// «ZW28 8Z2H D5U8» — the code in groups of four.
  String get groupedCode {
    final c = code.replaceAll(' ', '');
    final parts = <String>[];
    for (var i = 0; i < c.length; i += 4) {
      parts.add(c.substring(i, i + 4 > c.length ? c.length : i + 4));
    }
    return parts.join('  ');
  }

  static double _num(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

  static String? _url(dynamic v) {
    final s = '${v ?? ''}'.trim();
    if (s.isEmpty || s == 'null') return null;
    if (s.startsWith('http')) return ApiConfig.assetUrl(s);
    return '${ApiConfig.serverUrl}${s.startsWith('/') ? '' : '/'}$s';
  }
}

/// Locale-aware money: «٢٥٠٫٠٠ ج.م» / «250.00 EGP».
String giftMoney(BuildContext context, double v, {bool decimals = true}) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final n = decimals ? v.toStringAsFixed(2) : v.toStringAsFixed(0);
  return isAr ? '${toArabicDigits(n.replaceAll('.', '٫'))} ج.م' : '$n EGP';
}

/// Locale-aware digits for any short text (dates, counts).
String giftDigits(BuildContext context, String s) =>
    Localizations.localeOf(context).languageCode == 'ar'
    ? toArabicDigits(s)
    : s;

/// «12/27» for an expiry date.
String giftExpiry(BuildContext context, DateTime d) => giftDigits(
  context,
  '${d.month.toString().padLeft(2, '0')}/${(d.year % 100).toString().padLeft(2, '0')}',
);

/// The gift card itself. Active cards carry the template photo (or the
/// yellow/orange artwork when there is none); used cards are greyed out with
/// the «تم الاستخدام» stamp, or the lock overlay in the list ([lockOverlay]).
class GiftCardVisual extends StatelessWidget {
  final OwnedGiftCard card;
  final bool lockOverlay;
  final VoidCallback? onCopy;

  const GiftCardVisual({
    super.key,
    required this.card,
    this.lockOverlay = false,
    this.onCopy,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final used = card.isUsed;

    Widget body = AspectRatio(
      aspectRatio: 1.62,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(
              color: used ? const Color(0xFF55554F) : GiftCardColors.ink,
            ),
            _Artwork(image: card.image, used: used),
            // The faint ring behind the details.
            Positioned(
              top: -60,
              left: isAr ? -10 : null,
              right: isAr ? null : -10,
              child: Container(
                width: 230,
                height: 230,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.05),
                    width: 26,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              child: _Details(card: card, used: used, onCopy: onCopy),
            ),
            if (used && !lockOverlay) const Center(child: _UsedStamp()),
            if (used && lockOverlay) const _LockOverlay(),
          ],
        ),
      ),
    );

    if (used) {
      body = ColorFiltered(
        colorFilter: const ColorFilter.matrix(<double>[
          0.45, 0.45, 0.1, 0, 0, //
          0.45, 0.45, 0.1, 0, 0, //
          0.45, 0.45, 0.1, 0, 0, //
          0, 0, 0, 1, 0,
        ]),
        child: body,
      );
    }
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: body,
    );
  }
}

/// The start-side artwork: the template photo fading into the card, or the
/// Figma yellow + orange discs when the template has no photo.
class _Artwork extends StatelessWidget {
  final String? image;
  final bool used;
  const _Artwork({required this.image, required this.used});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final start = isAr ? Alignment.centerLeft : Alignment.centerRight;
    final end = isAr ? Alignment.centerRight : Alignment.centerLeft;
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final h = box.maxHeight;
        if (image != null) {
          return Stack(
            fit: StackFit.expand,
            children: [
              Align(
                alignment: start,
                child: SizedBox(
                  width: w * 0.55,
                  height: h,
                  child: Image.network(
                    image!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: start,
                    end: end,
                    colors: [
                      GiftCardColors.ink.withValues(alpha: 0.1),
                      GiftCardColors.ink.withValues(alpha: 0.85),
                      GiftCardColors.ink,
                    ],
                    stops: const [0, 0.5, 0.62],
                  ),
                ),
              ),
            ],
          );
        }
        final side = isAr ? 'left' : 'right';
        Positioned disc(double top, double size, Color c) => Positioned(
          top: top,
          left: side == 'left' ? -size * 0.3 : null,
          right: side == 'right' ? -size * 0.3 : null,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(color: c, shape: BoxShape.circle),
          ),
        );
        return Stack(
          children: [
            disc(-h * 0.35, h * 0.85, GiftCardColors.yellow),
            disc(h * 0.38, h * 1.05, GiftCardColors.orange),
          ],
        );
      },
    );
  }
}

class _Details extends StatelessWidget {
  final OwnedGiftCard card;
  final bool used;
  final VoidCallback? onCopy;
  const _Details({required this.card, required this.used, this.onCopy});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    const white = Colors.white;
    final subtle = Colors.white.withValues(alpha: 0.6);
    final expiry = card.expiresAt;
    final usedOn = card.lastUsedAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Store logo + card name (end side), contactless mark (start side).
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          textDirection: isAr ? TextDirection.ltr : TextDirection.rtl,
          children: [
            Icon(Icons.contactless_outlined, color: white, size: 22),
            const Spacer(),
            Column(
              crossAxisAlignment: isAr
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: [
                Text(
                  card.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAr
                      ? 'كارت هدية · ${card.storeName}'
                      : 'Gift card · ${card.storeName}',
                  style: TextStyle(
                    color: used ? subtle : GiftCardColors.yellow,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 8),
            _StoreLogo(url: card.storeLogo),
          ],
        ),
        const SizedBox(height: 6),
        Align(
          alignment: isAr ? Alignment.centerRight : Alignment.centerLeft,
          child: const _Chip(),
        ),
        const Spacer(),
        // Code + copy chip.
        Row(
          children: [
            Expanded(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  card.groupedCode,
                  textAlign: isAr ? TextAlign.right : TextAlign.left,
                  maxLines: 1,
                  style: TextStyle(
                    color: used ? subtle : white,
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.6,
                    decoration: used ? TextDecoration.lineThrough : null,
                    decorationColor: subtle,
                  ),
                ),
              ),
            ),
            if (!used && onCopy != null) ...[
              const SizedBox(width: 8),
              GestureDetector(
                onTap: onCopy,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isAr ? 'نسخ' : 'Copy',
                        style: const TextStyle(
                          color: white,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.copy_rounded,
                        size: 13,
                        color: GiftCardColors.yellow,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 10),
        // Balance (end) · status pill + expiry (start).
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  isAr ? 'الرصيد المتبقي' : 'Remaining balance',
                  style: TextStyle(color: subtle, fontSize: 10.5),
                ),
                const SizedBox(height: 2),
                Text(
                  giftMoney(context, card.remaining),
                  style: const TextStyle(
                    color: white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                _StatusPill(used: used),
                const SizedBox(height: 4),
                if (used && usedOn != null)
                  Text(
                    isAr
                        ? 'استُخدم في ${giftDigits(context, '${usedOn.day}/${usedOn.month}/${usedOn.year}')}'
                        : 'Used on ${usedOn.day}/${usedOn.month}/${usedOn.year}',
                    style: TextStyle(color: subtle, fontSize: 10.5),
                  )
                else if (!used && expiry != null)
                  Text(
                    isAr
                        ? 'صالح حتى ${giftExpiry(context, expiry)}'
                        : 'Valid until ${giftExpiry(context, expiry)}',
                    style: TextStyle(color: subtle, fontSize: 10.5),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _StoreLogo extends StatelessWidget {
  final String? url;
  const _StoreLogo({required this.url});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(3),
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: ClipOval(
        child: url == null
            ? const Icon(Icons.storefront, size: 20, color: GiftCardColors.ink)
            : Image.network(
                url!,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.storefront,
                  size: 20,
                  color: GiftCardColors.ink,
                ),
              ),
      ),
    );
  }
}

/// The gold EMV chip.
class _Chip extends StatelessWidget {
  const _Chip();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 34,
      height: 26,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFE27A), Color(0xFFE8B931)],
        ),
      ),
      child: CustomPaint(painter: _ChipLines()),
    );
  }
}

class _ChipLines extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = const Color(0xFFB98A12).withValues(alpha: 0.7)
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(0, s.height / 3), Offset(s.width, s.height / 3), p);
    canvas.drawLine(
      Offset(0, s.height * 2 / 3),
      Offset(s.width, s.height * 2 / 3),
      p,
    );
    canvas.drawLine(Offset(s.width / 2, 0), Offset(s.width / 2, s.height), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _StatusPill extends StatelessWidget {
  final bool used;
  const _StatusPill({required this.used});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: used ? const Color(0xFF9A9A92) : GiftCardColors.orange,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            used ? (isAr ? 'مُستخدم' : 'Used') : (isAr ? 'نشط' : 'Active'),
            style: const TextStyle(
              color: GiftCardColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

/// The yellow «تم الاستخدام» stamp across a used card.
class _UsedStamp extends StatelessWidget {
  const _UsedStamp();

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Transform.rotate(
      angle: -0.2,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          border: Border.all(color: GiftCardColors.yellow, width: 2.5),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          isAr ? 'تم الاستخدام' : 'USED',
          style: const TextStyle(
            color: GiftCardColors.yellow,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

/// List-style used state: dark veil, lock disc and «استخدمت بالكامل».
class _LockOverlay extends StatelessWidget {
  const _LockOverlay();

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      color: Colors.black.withValues(alpha: 0.45),
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: Color(0xFFFFF3C9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lock_outline_rounded,
              color: GiftCardColors.ink,
              size: 22,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            isAr ? 'استخدمت بالكامل' : 'Fully used',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isAr ? 'الرصيد المتبقي صفر' : 'No balance left',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}

/// The yellow card + dark card illustration used on the gift card screens,
/// with an optional orange badge ([badge]: send arrow or check).
class GiftCardsIllustration extends StatelessWidget {
  final double width;
  final IconData? badge;
  const GiftCardsIllustration({super.key, this.width = 80, this.badge});

  @override
  Widget build(BuildContext context) {
    final h = width * 0.7;
    return SizedBox(
      width: width,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: width * 0.22,
            top: 0,
            child: _miniCard(width * 0.72, h * 0.62, GiftCardColors.yellow),
          ),
          Positioned(
            left: 0,
            top: h * 0.3,
            child: _miniCard(width * 0.72, h * 0.62, GiftCardColors.ink),
          ),
          if (badge != null)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: width * 0.36,
                height: width * 0.36,
                decoration: BoxDecoration(
                  color: GiftCardColors.orange,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Icon(badge, color: Colors.white, size: width * 0.2),
              ),
            ),
        ],
      ),
    );
  }

  Widget _miniCard(double w, double h, Color c) {
    final dark = c == GiftCardColors.ink;
    return Container(
      width: w,
      height: h,
      padding: EdgeInsets.all(w * 0.1),
      decoration: BoxDecoration(
        color: c,
        borderRadius: BorderRadius.circular(w * 0.1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            width: w * 0.22,
            height: h * 0.12,
            color: dark ? Colors.white : GiftCardColors.ink,
          ),
          SizedBox(height: h * 0.08),
          Container(
            width: w * 0.5,
            height: h * 0.08,
            color: dark ? Colors.white54 : GiftCardColors.ink,
          ),
        ],
      ),
    );
  }
}
