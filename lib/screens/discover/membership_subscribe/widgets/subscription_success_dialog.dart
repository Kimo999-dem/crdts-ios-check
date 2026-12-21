import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';

void showSubscriptionSuccessDialog(BuildContext context, dynamic endDate) {
  final t = AppLocalizations.of(context);
  // A paid request has no dates yet: it starts (and its end is set) when the store approves the payment.
  final body = endDate == null
      ? t.tr('membership_success_pending')
      : t.tr('membership_success_body').replaceAll('{date}', _formatEndDate(endDate, t));
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (_) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          const Icon(Icons.check_circle, color: AppColors.success, size: 28),
          const SizedBox(width: 10),
          Expanded(child: Text(t.tr('membership_success_title'))),
        ],
      ),
      content: Text(body),
      actions: [
        ElevatedButton(
          onPressed: () {
            Navigator.of(context).pop(); // close dialog
            Navigator.of(
              context,
            ).pop(); // close subscribe screen (reveals sheet)
          },
          style: ElevatedButton.styleFrom(backgroundColor: AppColors.accent),
          child: Text(
            t.tr('membership_done'),
            style: const TextStyle(color: AppColors.white),
          ),
        ),
      ],
    ),
  );
}

String _formatEndDate(dynamic endDate, AppLocalizations t) {
  if (endDate == null) return t.tr('membership_no_expiry');
  final d = endDate is String ? DateTime.tryParse(endDate) : null;
  if (d == null) return endDate.toString();
  final day = d.day.toString().padLeft(2, '0');
  final month = d.month.toString().padLeft(2, '0');
  return '$day/$month/${d.year}';
}
