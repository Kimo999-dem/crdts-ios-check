import 'package:flutter/material.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../l10n/app_localizations.dart';

/// The "complete your profile" card of the profile page.
///
/// The server owns the rules — `GET /api/auth/profile-completion` answers with
/// the four weighted steps, the percentage, the steps that are still missing
/// and (once it was granted) the store that granted the reward. This widget
/// only renders that answer:
///
///   identity — name + birthday            (25%)
///   photo    — profile photo              (25%)
///   phone    — phone number               (25%)
///   address  — address + governorate      (25%)
///
/// A step counts as done only when ALL of its fields are filled, so the
/// percentage can only be 0 / 25 / 50 / 75 / 100.
class ProfileCompletion extends StatelessWidget {
  /// The raw answer of `GET /api/auth/profile-completion`.
  final Map<String, dynamic>? completion;

  /// Opens the profile edit page.
  final VoidCallback onEditProfile;

  const ProfileCompletion({
    super.key,
    this.completion,
    required this.onEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context).tr;
    final data = completion;
    if (data == null) return const SizedBox.shrink();

    final percent = (data['percent'] as num?)?.toInt() ?? 0;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final steps = (data['steps'] as List?) ?? const [];

    final missing = <String>[];
    final doneLabels = <String>[];
    for (final raw in steps) {
      if (raw is! Map) continue;
      final label = _stepLabel(raw, isAr);
      if (label.isEmpty) continue;
      if (raw['done'] == true) {
        doneLabels.add(label);
      } else {
        missing.add(label);
      }
    }

    final awarded = data['awarded'] as Map?;
    final storeName = awarded?['business_name']?.toString().trim() ?? '';
    // A finished profile only says so — no pitch, no button. The page shows
    // this state once per account and hides the card afterwards.
    final complete = percent >= 100;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accent.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  complete ? Icons.check_circle : Icons.auto_awesome,
                  size: 18,
                  color: complete ? AppColors.success : AppColors.accent,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tr(
                    complete
                        ? 'profile_complete_done'
                        : 'profile_complete_title',
                  ),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '$percent%',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: percent >= 100 ? AppColors.success : AppColors.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: AppColors.inputBorder,
              valueColor: AlwaysStoppedAnimation<Color>(
                percent >= 100 ? AppColors.success : AppColors.accent,
              ),
            ),
          ),
          if (!complete) ...[
            const SizedBox(height: 10),
            Text(
              tr('profile_complete_desc'),
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
          ],
          if (missing.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: missing
                  .map(
                    (label) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.4),
                        ),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.circle_outlined,
                            size: 12,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            label,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          if (storeName.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              tr(
                'profile_complete_reward_from',
              ).replaceAll('{store}', storeName),
              style: const TextStyle(fontSize: 12, color: AppColors.textHint),
            ),
          ],
          if (!complete) ...[
            const SizedBox(height: 14),
            GestureDetector(
              onTap: onEditProfile,
              child: Container(
                width: double.infinity,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.black,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  tr('profile_complete_action'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.white,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// The step label in the active language.
  String _stepLabel(Map<dynamic, dynamic> step, bool isAr) {
    final ar = step['label_ar']?.toString().trim() ?? '';
    final en = step['label_en']?.toString().trim() ?? '';
    final picked = isAr ? (ar.isNotEmpty ? ar : en) : (en.isNotEmpty ? en : ar);
    if (picked.isNotEmpty) return picked;
    return step['key']?.toString().trim() ?? '';
  }
}
