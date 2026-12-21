import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import 'reward_display_utils.dart';

class RewardStatusChip extends StatelessWidget {
  final String? status;
  final double fontSize;

  const RewardStatusChip({super.key, required this.status, this.fontSize = 12});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: rewardStatusColor(status).withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        rewardStatusText(status, t),
        style: TextStyle(
          color: rewardStatusColor(status),
          fontWeight: FontWeight.bold,
          fontSize: fontSize,
        ),
      ),
    );
  }
}
