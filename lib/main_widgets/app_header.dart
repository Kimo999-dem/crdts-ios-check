import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'themes/themes.dart';
import '../providers/cart_provider.dart';
import '../services/notification_store.dart';

/// A greeting reads better with one name: "Karim Samir" becomes "Karim" and
/// "كريم سمير" becomes "كريم". Everything before the first run of whitespace
/// is the first name; a single-word name is already one.
String firstNameOf(String fullName) {
  final trimmed = fullName.trim();
  if (trimmed.isEmpty) return '';
  return trimmed.split(RegExp(r'\s+')).first;
}

/// Home app bar: greeting on the leading side, brand + notification + cart
/// on the trailing side.
///
/// In Arabic the greeting lands on the right and the brand on the left; in
/// English it mirrors. That happens for free — `MaterialApp` already wraps
/// the tree in the right `Directionality` for the active locale, so a plain
/// `Row` flips on its own. No manual RTL branching here.
class AppHeader extends StatelessWidget {
  final String userName;
  final VoidCallback onProfileTap;
  final VoidCallback onNotificationTap;
  final VoidCallback onCartTap;

  /// Optional second line under the greeting («اكتشف متاجر بتكافئك»).
  final String? subtitle;

  const AppHeader({
    super.key,
    this.userName = '',
    required this.onProfileTap,
    required this.onNotificationTap,
    required this.onCartTap,
    this.subtitle,
  });

  String _greeting(AppLocalizations l10n) {
    final name = firstNameOf(userName);
    if (name.isEmpty) return l10n.tr('home_hello');
    return l10n.tr('home_greeting').replaceAll('{name}', name);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final greetingStyle = Theme.of(context).textTheme.titleMedium;

    return SizedBox(
      width: double.infinity,
      child: Row(
        // No horizontal padding of its own: the screen (Scaffold body) already
        // insets the header, and doubling it pushed the mark away from the edge.
        children: [
          // The mark leads the greeting, in both directions.
          const _BrandMark(),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onProfileTap,
            behavior: HitTestBehavior.opaque,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _greeting(l10n),
                  style: greetingStyle?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          const Spacer(),
          ValueListenableBuilder<int>(
            valueListenable: NotificationStore.instance.unreadCount,
            builder: (ctx, count, _) => _BadgeIcon(
              icon: Icons.notifications_outlined,
              count: count,
              onPressed: onNotificationTap,
            ),
          ),
          const SizedBox(width: 8),
          ListenableBuilder(
            listenable: CartProvider.of(context),
            builder: (ctx, _) {
              final count = CartProvider.of(ctx).totalCount;
              return _BadgeIcon(
                icon: Icons.shopping_cart_outlined,
                count: count,
                onPressed: onCartTap,
              );
            },
          ),
        ],
      ),
    );
  }
}

/// The app mark at the head of the greeting. The wordmark was dropped — the
/// icon alone carries the brand here.
class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      'assets/pics/Fav.png',
      width: 26,
      height: 26,
      filterQuality: FilterQuality.high,
    );
  }
}

class _IconSquare extends StatelessWidget {
  final IconData icon;
  final VoidCallback onPressed;

  const _IconSquare({required this.icon, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, size: 20, color: AppColors.accent),
      ),
    );
  }
}

class _BadgeIcon extends StatelessWidget {
  final IconData icon;
  final int count;
  final VoidCallback onPressed;

  const _BadgeIcon({
    required this.icon,
    required this.count,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        _IconSquare(icon: icon, onPressed: onPressed),
        if (count > 0)
          Positioned(
            top: -4,
            right: -4,
            child: Container(
              padding: const EdgeInsets.all(4),
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              decoration: const BoxDecoration(
                color: AppColors.error,
                shape: BoxShape.circle,
              ),
              child: Text(
                '$count',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: AppColors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
