import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../main_widgets/app_toast.dart';

void showRewardClaimCodeSheet(
  BuildContext context, {
  required String code,
  required String rewardName,
  required String valueText,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) => RewardClaimCodeSheet(
      code: code,
      rewardName: rewardName,
      valueText: valueText,
    ),
  );
}

class RewardClaimCodeSheet extends StatelessWidget {
  final String code;
  final String rewardName;
  final String valueText;

  const RewardClaimCodeSheet({
    super.key,
    required this.code,
    required this.rewardName,
    required this.valueText,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Padding(
      padding: EdgeInsets.fromLTRB(24, 12, 24, 24 + bottomInset),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: AppColors.grey300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            t.tr('reward_claim_title'),
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            rewardName,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 14, color: AppColors.grey700),
          ),
          if (valueText.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              valueText,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: AppColors.accentLight,
              ),
            ),
          ],
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.grey300),
            ),
            child: QrImageView(
              data: code,
              version: QrVersions.auto,
              size: 200,
              backgroundColor: AppColors.white,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.grey300),
                ),
                child: Text(
                  code,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: code));
                  AppToast.snack(
                    context,
                    SnackBar(content: Text(t.tr('reward_claim_copied'))),
                  );
                },
                icon: const Icon(Icons.copy, size: 20),
                tooltip: t.tr('reward_claim_copy'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            t.tr('reward_claim_instructions'),
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: AppColors.grey600),
          ),
        ],
      ),
    );
  }
}
