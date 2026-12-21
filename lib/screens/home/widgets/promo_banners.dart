import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/store_service.dart';
import '../../discover/discover_screen.dart';
import '../my_stores_screen.dart';

/// Two wide promo banners that sit under the explore grid.
///
/// The first leads into Discover; the second is a placeholder that shows a
/// "coming soon" sheet.
class PromoBanners extends StatelessWidget {
  final ValueChanged<StoreItem>? onStoreSelected;

  /// Switch the shell to its Discover tab. When null (e.g. this widget used
  /// outside the shell) the screen is pushed instead.
  final VoidCallback? onGoToDiscover;

  const PromoBanners({super.key, this.onStoreSelected, this.onGoToDiscover});

  void _openDiscover(BuildContext context) {
    final goToTab = onGoToDiscover;
    if (goToTab != null) {
      goToTab();
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => DiscoverScreen(
          onStoreSelected: (store) {
            Navigator.of(context).pop();
            onStoreSelected?.call(store);
          },
        ),
      ),
    );
  }

  /// Opens the stores this customer has visited before. The store they pick is
  /// handed back to the shell, which shows it in place of the tab.
  void _openMyStores(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MyStoresScreen(
          onStoreSelected: (store) => onStoreSelected?.call(store),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Column(
      children: [
        _PromoCard(
          asset: 'assets/pics/discover2.png',
          background: const Color(0xFFFFF5D3),
          title: t.tr('home_promo_discover_title'),
          body: t.tr('home_promo_discover_body'),
          cta: t.tr('home_promo_discover_cta'),
          ctaStyle: _PromoCtaStyle.button,
          arrow: isAr ? Icons.arrow_back : Icons.arrow_forward,
          padding: const EdgeInsets.all(16),
          imageSize: 80,
          onTap: () => _openMyStores(context),
        ),
        const SizedBox(height: 20),
        _PromoCard(
          asset: 'assets/pics/rewards.png',
          background: AppColors.white,
          title: t.tr('home_promo_rewards_title'),
          body: t.tr('home_promo_rewards_body'),
          cta: t.tr('home_promo_rewards_cta'),
          ctaStyle: _PromoCtaStyle.link,
          arrow: isAr ? Icons.arrow_back : Icons.arrow_forward,
          // Same destination as the cream card: switch the shell to its
          // Discover tab instead of opening the "coming soon" sheet.
          onTap: () => _openDiscover(context),
        ),
      ],
    );
  }
}

enum _PromoCtaStyle { button, link }

class _PromoCard extends StatelessWidget {
  final String asset;
  final Color background;
  final String title;
  final String body;
  final String cta;
  final _PromoCtaStyle ctaStyle;
  final IconData arrow;
  final VoidCallback onTap;
  final EdgeInsets padding;
  final double imageSize;

  const _PromoCard({
    required this.asset,
    required this.background,
    required this.title,
    required this.body,
    required this.cta,
    required this.ctaStyle,
    required this.arrow,
    required this.onTap,
    this.padding = const EdgeInsets.all(16),
    this.imageSize = 64,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            // Text block takes the rest of the row; the art sits on the far
            // side (left in Arabic, right in English) automatically.
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    body,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ctaStyle == _PromoCtaStyle.button
                      ? _CtaButton(label: cta, arrow: arrow)
                      : _CtaLink(label: cta, arrow: arrow),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Image.asset(
              asset,
              width: imageSize,
              height: imageSize,
              filterQuality: FilterQuality.high,
            ),
          ],
        ),
      ),
    );
  }
}

class _CtaButton extends StatelessWidget {
  final String label;
  final IconData arrow;

  const _CtaButton({required this.label, required this.arrow});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.black,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(arrow, size: 16, color: AppColors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _CtaLink extends StatelessWidget {
  final String label;
  final IconData arrow;

  const _CtaLink({required this.label, required this.arrow});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(arrow, size: 16, color: AppColors.accent),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppColors.accent,
          ),
        ),
      ],
    );
  }
}
