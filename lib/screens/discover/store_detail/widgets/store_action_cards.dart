import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';

/// DEAD CODE — nothing imports this widget.
///
/// The live storefront action tiles are built inline by
/// `_buildActionCards` in `store_detail_screen.dart`, which uses the artwork
/// assets (contact.png / rate.png / place.png) instead of Material icons. Kept
/// only in case it is wanted again; do not edit expecting the store page to
/// change.
class StoreActionCards extends StatelessWidget {
  const StoreActionCards({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    final actions = [
      _ActionData(
        Icons.card_giftcard_outlined,
        t.tr('store_action_rewards'),
        t.tr('store_action_rewards_sub'),
      ),
      _ActionData(
        Icons.business_outlined,
        t.tr('store_action_branches'),
        t.tr('store_action_branches_sub'),
      ),
      _ActionData(
        Icons.star_outline,
        t.tr('store_action_reviews'),
        t.tr('store_action_reviews_sub'),
      ),
      _ActionData(
        Icons.phone_outlined,
        t.tr('store_action_contact'),
        t.tr('store_action_contact_sub'),
      ),
    ];

    return SizedBox(
      height: 180,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: actions.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) =>
            SizedBox(width: 160, child: _buildCard(actions[i])),
      ),
    );
  }

  Widget _buildCard(_ActionData data) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(data.icon, size: 22, color: AppColors.accent),
          ),
          const SizedBox(height: 12),
          Text(
            data.title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            data.subtitle,
            style: const TextStyle(fontSize: 11, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }
}

class _ActionData {
  final IconData icon;
  final String title;
  final String subtitle;

  const _ActionData(this.icon, this.title, this.subtitle);
}
