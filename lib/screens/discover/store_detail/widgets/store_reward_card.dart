import 'package:flutter/material.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../config/api_config.dart';

enum RewardCardButtonStyle { black, cream, link, none }

class RewardBadge {
  final String label;
  final Color color;
  final Color background;
  const RewardBadge(
    this.label,
    this.color, [
    this.background = kBrandYellowSoft,
  ]);
}

/// The brand yellow used across the loyalty surfaces.
const Color kBrandYellow = Color(0xFFFFE133);
const Color kBrandYellowSoft = Color(0xFFFFF2C6);
const Color kBrandYellowInk = Color(0xFF8A6D00);

/// Content card for the store-detail screen: a soft badge on its own line,
/// the copy on the start side, the artwork on the end side, and a
/// full-width action button underneath.
class StoreRewardCard extends StatelessWidget {
  final IconData icon;
  final String? leadingImage;
  final String? imageUrl;
  final String title;
  final String subtitle;
  final RewardBadge? badge;
  final String? buttonLabel;
  final RewardCardButtonStyle buttonStyle;
  final VoidCallback? onPressed;
  final bool dashedHighlight;

  const StoreRewardCard({
    super.key,
    required this.icon,
    this.leadingImage,
    this.imageUrl,
    required this.title,
    required this.subtitle,
    this.badge,
    this.buttonLabel,
    this.buttonStyle = RewardCardButtonStyle.none,
    this.onPressed,
    this.dashedHighlight = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badge != null) ...[
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: _badgeChip(),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _buildLeading(),
            ],
          ),
          if (buttonStyle != RewardCardButtonStyle.none &&
              buttonLabel != null) ...[
            const SizedBox(height: 14),
            _buildButton(),
          ],
        ],
      ),
    );
  }

  Widget _badgeChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: badge!.background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        badge!.label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          color: badge!.color,
        ),
      ),
    );
  }

  Widget _buildLeading() {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Image.network(
          ApiConfig.assetUrl(imageUrl!),
          width: 56,
          height: 56,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _iconBox(),
        ),
      );
    }
    return _iconBox();
  }

  Widget _iconBox() {
    return Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: kBrandYellow.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(14),
      ),
      child: leadingImage != null
          ? Image.asset(
              leadingImage!,
              width: 36,
              height: 36,
              fit: BoxFit.contain,
            )
          : Icon(icon, size: 26, color: AppColors.accent),
    );
  }

  Widget _buildButton() {
    switch (buttonStyle) {
      case RewardCardButtonStyle.black:
        return _button(Colors.black, Colors.white);
      case RewardCardButtonStyle.cream:
        return _button(kBrandYellowSoft, AppColors.textPrimary);
      case RewardCardButtonStyle.link:
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: GestureDetector(
            onTap: onPressed,
            child: Text(
              buttonLabel!,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.amberDark,
              ),
            ),
          ),
        );
      case RewardCardButtonStyle.none:
        return const SizedBox.shrink();
    }
  }

  Widget _button(Color bg, Color fg) {
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          buttonLabel!,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}

/// Product tile for the store grid: the photo on top, then the name, then the
/// price, then the action. Two tiles sit side by side per row.
class StoreProductCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? imageUrl;
  final RewardBadge? badge;
  final String buttonLabel;
  final RewardCardButtonStyle buttonStyle;
  final VoidCallback? onPressed;

  /// Shown under the price, clipped to two lines.
  final String? description;

  /// Pre-formatted lines about paying with points (max discount, then the
  /// points price). Empty when the product cannot be bought with points.
  final List<String> pointsLines;

  const StoreProductCard({
    super.key,
    required this.title,
    required this.subtitle,
    this.imageUrl,
    this.badge,
    required this.buttonLabel,
    this.buttonStyle = RewardCardButtonStyle.black,
    this.onPressed,
    this.description,
    this.pointsLines = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 1.25,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (imageUrl != null && imageUrl!.isNotEmpty)
                    Image.network(
                      ApiConfig.assetUrl(imageUrl!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _artFallback(),
                    )
                  else
                    _artFallback(),
                  if (badge != null)
                    PositionedDirectional(
                      top: 6,
                      start: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: badge!.background,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badge!.label,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: badge!.color,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: AppColors.accent,
              ),
            ),
          ),
          const SizedBox(height: 10),
          if (description != null && description!.trim().isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                description!.trim(),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.35,
                  color: AppColors.textHint,
                ),
              ),
            ),
            const SizedBox(height: 8),
          ],
          for (final line in pointsLines)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  line,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: AppColors.accent,
                  ),
                ),
              ),
            ),
          if (pointsLines.isNotEmpty) const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _button(),
          ),
        ],
      ),
    );
  }

  Widget _artFallback() {
    return Container(
      color: kBrandYellow.withValues(alpha: 0.16),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        size: 26,
        color: AppColors.accent,
      ),
    );
  }

  Widget _button() {
    final bg = buttonStyle == RewardCardButtonStyle.cream
        ? kBrandYellowSoft
        : Colors.black;
    final fg = buttonStyle == RewardCardButtonStyle.cream
        ? AppColors.textPrimary
        : Colors.white;
    return GestureDetector(
      onTap: onPressed,
      child: Container(
        width: double.infinity,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          buttonLabel,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: fg,
          ),
        ),
      ),
    );
  }
}
