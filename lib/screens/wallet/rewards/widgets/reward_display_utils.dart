import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';

String rewardDisplayName(Map<String, dynamic> reward) {
  return reward['name']?.toString() ?? reward['description']?.toString() ?? '';
}

String rewardDisplayValue(Map<String, dynamic> reward, AppLocalizations t) {
  final rewardType = reward['reward_type']?.toString();
  final discountType = reward['discount_type']?.toString();
  final discountValue = reward['discount_value'];

  if (discountType == 'free_product' || rewardType == 'freebie') {
    return t.tr('reward_type_freebie');
  }
  if (discountType == 'free_shipping') {
    return t.tr('rewards_free_shipping');
  }
  if (discountType == 'fixed_discount' ||
      discountType == 'fixed' ||
      discountType == 'fee_waiver') {
    return '${discountValue ?? 0} ${t.tr('wallet_egp')}';
  }
  if (discountType == 'percentage_discount' || discountType == 'percentage') {
    return '${discountValue ?? 0}%';
  }
  if (discountType == 'cashback_percentage') {
    return '${discountValue ?? 0}% ${t.tr('reward_type_cashback')}';
  }
  if (discountType == 'cashback_fixed' || rewardType == 'cashback') {
    return '${discountValue ?? reward['value'] ?? 0} ${t.tr('wallet_egp')} ${t.tr('reward_type_cashback')}';
  }
  if (discountValue != null && discountValue != 0) {
    return discountValue.toString();
  }
  return '';
}

String rewardTriggerLabel(Map<String, dynamic> reward, AppLocalizations t) {
  switch (reward['trigger_type']?.toString()) {
    case 'first_order':
      return t.tr('rewards_trigger_first');
    case 'second_order':
      return t.tr('rewards_trigger_second');
    case 'third_order':
      return t.tr('rewards_trigger_third');
    case 'value_order':
      return t.tr('rewards_trigger_value_order');
    case 'bulk_purchase':
      return t.tr('rewards_trigger_bulk');
    case 'any_order':
      return t.tr('rewards_trigger_any');
    case 'registration':
      return t.tr('rewards_trigger_registration');
    case 'cashback':
      return t.tr('rewards_trigger_cashback');
    case 'profile':
      return t.tr('rewards_trigger_profile');
    case 'birthday':
      return t.tr('rewards_trigger_birthday');
    default:
      return '';
  }
}

Color rewardStatusColor(String? status) {
  switch (status) {
    case 'active':
      return AppColors.successGreen;
    case 'granted':
      return AppColors.accentLight;
    case 'used':
      return AppColors.grey;
    case 'expired':
      return AppColors.red;
    default:
      return AppColors.info;
  }
}

String rewardStatusText(String? status, AppLocalizations t) {
  switch (status) {
    case 'active':
      return t.tr('wallet_active');
    case 'granted':
      return t.tr('gift_available');
    case 'used':
      return t.tr('wallet_used');
    case 'expired':
      return t.tr('wallet_expired');
    default:
      return '';
  }
}

String formatRewardDate(dynamic date) {
  if (date == null) return '';
  final parsed = DateTime.tryParse(date.toString());
  if (parsed == null) return date.toString();
  final y = parsed.year.toString();
  final m = parsed.month.toString().padLeft(2, '0');
  final d = parsed.day.toString().padLeft(2, '0');
  final h = (parsed.hour % 12 == 0 ? 12 : parsed.hour % 12).toString().padLeft(
    2,
    '0',
  );
  final min = parsed.minute.toString().padLeft(2, '0');
  final ampm = parsed.hour < 12 ? 'AM' : 'PM';
  return '$y/$m/$d $h:$min $ampm';
}
