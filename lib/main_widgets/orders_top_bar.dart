import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'themes/themes.dart';

/// Header used by the redesigned orders screen: the page title on the leading
/// side and the brand lockup on the trailing side — the mirror image of
/// [AppHeader], which carries the greeting.
class OrdersTopBar extends StatelessWidget {
  const OrdersTopBar({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return SizedBox(
      width: double.infinity,
      child: Row(
        children: [
          const SizedBox(width: 20),
          Text(
            t.tr('orders_title_short'),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const Spacer(),
          const _BrandMark(),
          const SizedBox(width: 20),
        ],
      ),
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Image.asset(
            'assets/pics/Fav.png',
            width: 24,
            height: 24,
            filterQuality: FilterQuality.high,
          ),
          const SizedBox(width: 5),
          Text(
            AppLocalizations.of(context).tr('home_brand'),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: 0.5,
            ),
          ),
        ],
      ),
    );
  }
}
