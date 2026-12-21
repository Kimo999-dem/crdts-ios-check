import 'package:flutter/material.dart';

import '../../../config/api_config.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/favorite_stores.dart';
import '../../../services/store_service.dart';
import '../../../shared/arabic_digits.dart';
import '../../../shared/business_labels.dart';

/// Store card of «اكتشف» (Figma stores-discover-v2): the cover inset in a
/// white card with a heart on it, then the square logo, name and
/// «category · city», the customer's points here, and tags for what the
/// store runs (gift cards, memberships, offers, rewards).
class DiscoverStoreCard extends StatelessWidget {
  final StoreItem store;
  final VoidCallback? onTap;

  const DiscoverStoreCard({super.key, required this.store, this.onTap});

  static const _orange = Color(0xFFF7681A);
  static const _cream = Color(0xFFFFF4E0);

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final tags = _tags(isAr);
    final points = store.myPoints;

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.authFormCardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _cover(),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 12, 10, 6),
              child: Row(
                children: [
                  _logo(),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _metaLine(isAr),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (points != null && points > 0) ...[
                    const SizedBox(width: 8),
                    _pointsPill(context, points, isAr),
                  ],
                ],
              ),
            ),
            if (tags.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
                child: Wrap(spacing: 6, runSpacing: 6, children: tags),
              ),
          ],
        ),
      ),
    );
  }

  /// «مطاعم · القاهرة» — the subcategory (or category) and the city.
  String _metaLine(bool isAr) {
    final kind = labelFor(
      kBusinessCategoryLabels,
      (store.subcategory ?? '').isNotEmpty ? store.subcategory : store.category,
      isAr,
    );
    final city = labelFor(kGovernorateLabels, store.city, isAr);
    final parts = [kind, city].where((p) => p.isNotEmpty).toList();
    return parts.isEmpty ? (isAr ? 'متجر' : 'Store') : parts.join(' · ');
  }

  List<Widget> _tags(bool isAr) => [
    if (store.giftCardsCount > 0)
      _Tag(
        icon: Image.asset(
          'assets/pics/gifts.png',
          width: 11,
          height: 11,
          color: _orange,
        ),
        label: isAr ? 'كروت هدايا' : 'Gift cards',
      ),
    if (store.membershipsCount > 0)
      _Tag(
        icon: const Icon(
          Icons.workspace_premium_outlined,
          size: 11,
          color: _orange,
        ),
        label: isAr ? 'اشتراكات' : 'Memberships',
      ),
    if (store.offersCount > 0)
      _Tag(
        icon: const Icon(Icons.percent_rounded, size: 11, color: _orange),
        label: isAr ? 'عروض' : 'Offers',
      ),
    if (store.rewardsCount > 0)
      _Tag(
        icon: const Icon(Icons.star_border_rounded, size: 12, color: _orange),
        label: isAr ? 'مكافآت' : 'Rewards',
      ),
  ];

  Widget _pointsPill(BuildContext context, int points, bool isAr) {
    return Container(
      height: 26,
      padding: const EdgeInsetsDirectional.only(start: 4, end: 10),
      decoration: BoxDecoration(
        color: _cream,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset('assets/pics/coin.png', width: 18, height: 18),
          const SizedBox(width: 4),
          Text(
            isAr ? '${localizeNumber(context, points)} نقطة' : '$points pts',
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _cover() {
    final cover = store.coverUrl;
    final hasCover = cover != null && cover.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: 92,
        child: Stack(
          fit: StackFit.expand,
          children: [
            hasCover
                ? Image.network(
                    ApiConfig.assetUrl(cover),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _coverFallback(),
                  )
                : _coverFallback(),
            PositionedDirectional(
              top: 10,
              end: 10,
              child: _FavoriteButton(storeId: store.id),
            ),
          ],
        ),
      ),
    );
  }

  Widget _coverFallback() =>
      Image.asset('assets/pics/place.png', fit: BoxFit.cover);

  Widget _logo() {
    final logo = store.logoUrl;
    final hasLogo = logo != null && logo.isNotEmpty;
    return Container(
      width: 40,
      height: 40,
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.authFormCardBorder),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: hasLogo
            ? Image.network(
                ApiConfig.assetUrl(logo),
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => _logoFallback(),
              )
            : _logoFallback(),
      ),
    );
  }

  /// No logo: the store's first letter on cream, as in the design.
  Widget _logoFallback() {
    final letter = store.name.isNotEmpty ? store.name.characters.first : '?';
    return Container(
      color: _cream,
      alignment: Alignment.center,
      child: Text(
        letter,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w700,
          color: _orange,
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  final Widget icon;
  final String label;

  const _Tag({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.authFormCardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          icon,
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

/// The heart in the cover's corner. It sits inside the card's tap target, so
/// it takes its own taps instead of opening the store.
class _FavoriteButton extends StatelessWidget {
  final String storeId;

  const _FavoriteButton({required this.storeId});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return ValueListenableBuilder<Set<String>>(
      valueListenable: FavoriteStores.ids,
      builder: (_, ids, _) {
        final fav = ids.contains(storeId);
        return Semantics(
          button: true,
          label: isAr
              ? (fav ? 'إزالة من المفضلة' : 'إضافة للمفضلة')
              : (fav ? 'Remove from favorites' : 'Add to favorites'),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => FavoriteStores.toggle(storeId),
            child: Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Icon(
                fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                size: 16,
                color: fav ? DiscoverStoreCard._orange : AppColors.textPrimary,
              ),
            ),
          ),
        );
      },
    );
  }
}
