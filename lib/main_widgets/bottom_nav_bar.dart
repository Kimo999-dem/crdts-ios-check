import 'package:flutter/material.dart';
import '../l10n/app_localizations.dart';
import 'themes/themes.dart';

class BottomNavBar extends StatelessWidget {
  final int? activeIndex;
  final ValueChanged<int> onTap;

  const BottomNavBar({
    super.key,
    this.activeIndex,
    required this.onTap,
  });

  static const _tabs = [
    _TabData('assets/pics/home.png', 'tab_home'),
    _TabData('assets/pics/orders.png', 'tab_orders'),
    _TabData('assets/pics/Fav.png', 'tab_wallet'),
    _TabData('assets/pics/discover.png', 'tab_discover'),
    _TabData('assets/pics/profile.png', 'tab_profile'),
  ];

  /// The middle tab is the brand mark in a dark disc that straddles the bar.
  static const _centerIndex = 2;
  static const _discSize = 56.0;

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    // SafeArea outside the pill: the system nav bar inset then stays
    // transparent instead of extending the white box, which is what used to
    // push the labels far away from the bottom edge.
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 10),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 16,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Stack(
          // The disc is painted half above the bar, so the stack must not clip.
          clipBehavior: Clip.none,
          children: [
            Padding(
              // The top inset is the part of the disc that hangs inside the bar.
              // The bottom is only what Arabic descenders need, so the labels
              // sit right on the pill's edge.
              padding: const EdgeInsets.only(top: 14, bottom: 6, left: 6, right: 6),
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final tab = _tabs[i];
                  final active = activeIndex == i;
                  final isCenter = i == _centerIndex;
                  return Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // The middle slot is held open for the disc, which the
                          // Stack paints over the bar's edge. 20 = the icon
                          // height, so the labels share one baseline.
                          if (isCenter)
                            const SizedBox(height: 20)
                          else
                            ImageIcon(
                              AssetImage(tab.imageAsset),
                              color: active
                                  ? AppColors.accent
                                  : AppColors.textSecondary,
                              size: 20,
                            ),
                          const SizedBox(height: 5),
                          Text(
                            loc.tr(tab.labelKey),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isCenter ? 11.5 : 11,
                              fontWeight: active || isCenter
                                  ? FontWeight.w700
                                  : FontWeight.w400,
                              color: active
                                  ? AppColors.accent
                                  : (isCenter
                                        ? AppColors.textPrimary
                                        : AppColors.textSecondary),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
            Positioned(
              // Most of the disc stays inside the bar; only its crown rises over
              // the edge, so it still reads as part of the icon row.
              top: -18,
              left: 0,
              right: 0,
              child: Center(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onTap(_centerIndex),
                  child: Container(
                    width: _discSize,
                    height: _discSize,
                    decoration: const BoxDecoration(
                      color: AppColors.authCardDark,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Image.asset(
                      _tabs[_centerIndex].imageAsset,
                      width: 34,
                      height: 34,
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

class _TabData {
  final String imageAsset;
  final String labelKey;

  const _TabData(this.imageAsset, this.labelKey);
}
