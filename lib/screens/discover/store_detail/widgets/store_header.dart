import 'package:flutter/material.dart';

import '../../../../config/api_config.dart';
import '../../../../shared/arabic_digits.dart';
import 'store_design.dart';

/// 7435 -> «٧٬٤٣٥» (Arabic) or «7,435».
String groupedNumber(BuildContext context, int value) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final raw = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    if (i > 0 && (raw.length - i) % 3 == 0) buf.write(isAr ? '٬' : ',');
    buf.write(raw[i]);
  }
  final s = (value < 0 ? '-' : '') + buf.toString();
  return isAr ? toArabicDigits(s) : s;
}

/// Top of the store page: back chevron, the 48px logo, name and «نوع · داخل
/// المتجر» on the start side, share and favourite squares on the other.
class StoreTopBar extends StatelessWidget {
  final String name;
  final String subtitle;
  final String? logoUrl;
  final bool favorite;
  final VoidCallback onBack;
  final VoidCallback onShare;
  final VoidCallback onFavorite;

  const StoreTopBar({
    super.key,
    required this.name,
    required this.subtitle,
    required this.logoUrl,
    required this.favorite,
    required this.onBack,
    required this.onShare,
    required this.onFavorite,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        GestureDetector(
          key: const Key('store-back'),
          onTap: onBack,
          behavior: HitTestBehavior.opaque,
          child: const SizedBox(
            width: 28,
            height: 48,
            child: Icon(Icons.chevron_right, size: 24, color: StoreDesign.ink),
          ),
        ),
        const SizedBox(width: 4),
        _logo(),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 21,
                  height: 1.25,
                  fontWeight: FontWeight.w700,
                  color: StoreDesign.ink,
                ),
              ),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  color: StoreDesign.muted,
                ),
              ),
            ],
          ),
        ),
        _square(
          key: const Key('store-favorite'),
          icon: favorite ? Icons.favorite : Icons.favorite_border,
          color: favorite ? StoreDesign.orange : StoreDesign.ink,
          onTap: onFavorite,
        ),
        const SizedBox(width: 6),
        _square(
          key: const Key('store-share'),
          icon: Icons.share_outlined,
          color: StoreDesign.ink,
          onTap: onShare,
        ),
      ],
    );
  }

  Widget _logo() {
    final has = logoUrl != null && logoUrl!.isNotEmpty;
    return Container(
      width: 48,
      height: 48,
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        color: StoreDesign.cream,
      ),
      child: has
          ? Image.network(
              ApiConfig.assetUrl(logoUrl!),
              width: 48,
              height: 48,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _initial(),
            )
          : _initial(),
    );
  }

  Widget _initial() => Text(
    name.isNotEmpty ? name.characters.first.toUpperCase() : '?',
    style: const TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      color: StoreDesign.brown,
    ),
  );

  Widget _square({
    required Key key,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: StoreDesign.page,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 17, color: color),
      ),
    );
  }
}

/// «٧٬٤٣٥ نقطة | ٣٩ زيارة» with the dark «زيارة المتجر» QR button.
class StorePointsStrip extends StatelessWidget {
  final int points;
  final int visits;
  final VoidCallback onVisit;

  const StorePointsStrip({
    super.key,
    required this.points,
    required this.visits,
    required this.onVisit,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: StoreDesign.strip,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Image.asset(
            'assets/pics/coin.png',
            width: 27,
            height: 27,
            fit: BoxFit.contain,
          ),
          const SizedBox(width: 8),
          Text(
            '${groupedNumber(context, points)} ${isAr ? 'نقطة' : 'points'}',
            key: const Key('store-points'),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: StoreDesign.ink,
            ),
          ),
          Container(
            width: 1,
            height: 16,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            color: StoreDesign.line,
          ),
          Text(
            '${localizeNumber(context, visits)} ${isAr ? 'زيارة' : 'visits'}',
            key: const Key('store-visits'),
            style: const TextStyle(fontSize: 12, color: StoreDesign.sub),
          ),
          const Spacer(),
          GestureDetector(
            key: const Key('store-visit-button'),
            onTap: onVisit,
            behavior: HitTestBehavior.opaque,
            child: Container(
              width: 90,
              height: 30,
              decoration: BoxDecoration(
                color: StoreDesign.ink,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.qr_code_scanner,
                    size: 14,
                    color: StoreDesign.yellow,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isAr ? 'زيارة المتجر' : 'Visit store',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
