import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/wallet_service.dart';

void showOwnedGiftCardDetails(BuildContext context, OwnedGiftCardGroup group) {
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => OwnedGiftCardDetailsScreen(group: group)),
  );
}

class OwnedGiftCardGroup {
  final Map<String, dynamic> representative;
  final List<Map<String, dynamic>> cards;
  final int count;

  OwnedGiftCardGroup({required this.representative, required this.cards})
    : count = cards.length;

  String get templateId => (representative['template_id'] ?? '').toString();
  String get name =>
      (representative['template_name']?.toString() ??
              representative['title']?.toString() ??
              '')
          .toString();
  String? get imageUrl {
    final raw = representative['template_image']?.toString();
    if (raw != null && raw.isNotEmpty) return ApiConfig.assetUrl(raw);
    return null;
  }

  String? get description => representative['template_description']?.toString();
  String? get category => representative['category']?.toString();
  double get value => _toDouble(representative['value']);

  /// Index of the tier whose PRICE matches the amount paid for this card.
  /// This is the "active" denomination. Returns -1 if no match.
  int get activeTierIndex {
    for (int i = 0; i < prices.length && i < presetAmounts.length; i++) {
      final price = double.tryParse(prices[i]) ?? -1;
      if ((price - value).abs() < 0.01) return i;
    }
    // Fallback: match by loaded amount
    for (int i = 0; i < presetAmounts.length; i++) {
      final amt = double.tryParse(presetAmounts[i]) ?? -1;
      if ((amt - value).abs() < 0.01) return i;
    }
    return -1;
  }

  List<String> get presetAmounts => _parseArr(representative['preset_amounts']);
  List<String> get prices => _parseArr(representative['prices']);
  List<LinkedRef> get linkedProducts =>
      _parseRefs(representative['linked_product_names']);
  List<LinkedRef> get linkedOffers =>
      _parseRefs(representative['linked_offer_titles']);
}

double _toDouble(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v) ?? 0;
  return 0;
}

List<String> _parseArr(dynamic v) {
  if (v is List) return v.map((e) => e?.toString() ?? '').toList();
  if (v is String && v.isNotEmpty) {
    try {
      final d = jsonDecode(v);
      if (d is List) return d.map((e) => e?.toString() ?? '').toList();
    } catch (_) {}
  }
  return [];
}

class LinkedRef {
  final String id;
  final String name;
  final String? imageUrl;
  const LinkedRef({required this.id, required this.name, this.imageUrl});
}

List<LinkedRef> _parseRefs(dynamic v) {
  LinkedRef toRef(dynamic e) {
    final m = e as Map<String, dynamic>;
    final raw = m['image_url']?.toString();
    return LinkedRef(
      id: m['id']?.toString() ?? '',
      name: m['name']?.toString() ?? '',
      imageUrl: raw != null && raw.isNotEmpty ? ApiConfig.assetUrl(raw) : null,
    );
  }

  if (v is List) return v.where((e) => e != null).map(toRef).toList();
  if (v is String && v.isNotEmpty) {
    try {
      final d = jsonDecode(v);
      if (d is List) return d.where((e) => e != null).map(toRef).toList();
    } catch (_) {}
  }
  return [];
}

class OwnedGiftCardDetailsScreen extends StatelessWidget {
  final OwnedGiftCardGroup group;

  const OwnedGiftCardDetailsScreen({super.key, required this.group});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isRTL = t.locale.languageCode == 'ar';

    return Directionality(
      textDirection: isRTL ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: kPageBackground,
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Icon(
                        isRTL ? Icons.arrow_forward : Icons.arrow_back,
                        color: AppColors.textPrimary,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        t.tr('gift_card_page_title'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                  children: [
                    if (group.imageUrl != null && group.imageUrl!.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.network(
                          group.imageUrl!,
                          height: 170,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _placeholder(170),
                        ),
                      )
                    else
                      _placeholder(170),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            group.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${t.tr('gift_card_order_quantity')}: ${group.count}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (group.category != null && group.category!.isNotEmpty)
                      Text(
                        group.category!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            group.activeTierIndex >= 0
                                ? '${t.tr('gift_card_active_tier')}: ${group.presetAmounts[group.activeTierIndex]} ${t.tr('wallet_egp')}'
                                : '${t.tr('gift_card_active_tier')}: ${group.value.toStringAsFixed(0)} ${t.tr('wallet_egp')}',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${t.tr('gift_card_paid_price')}: ${group.value.toStringAsFixed(0)} ${t.tr('wallet_egp')}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${t.tr('gift_card_order_cards_count_label')}: ${group.count}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (group.description != null &&
                        group.description!.isNotEmpty) ...[
                      Text(
                        group.description!,
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (group.presetAmounts.isNotEmpty) ...[
                      Text(
                        t.tr('gift_card_denominations'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ...group.presetAmounts.asMap().entries.map((e) {
                            final price = e.key < group.prices.length
                                ? group.prices[e.key]
                                : '';
                            final isActive = e.key == group.activeTierIndex;
                            return Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: isActive
                                    ? AppColors.primary
                                    : AppColors.backgroundLight,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isActive
                                      ? AppColors.primary
                                      : AppColors.divider,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    price.isNotEmpty
                                        ? '${e.value} EGP · $price EGP'
                                        : '${e.value} EGP',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: isActive
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: isActive
                                          ? AppColors.textOnPrimary
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                  if (isActive) ...[
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.check_circle,
                                      size: 14,
                                      color: AppColors.textOnPrimary,
                                    ),
                                  ],
                                ],
                              ),
                            );
                          }),
                          if (group.activeTierIndex < 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 8,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: AppColors.primary),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${group.value.toStringAsFixed(0)} EGP',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.textOnPrimary,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Icon(
                                    Icons.check_circle,
                                    size: 14,
                                    color: AppColors.textOnPrimary,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],
                    if (group.linkedProducts.isNotEmpty) ...[
                      Text(
                        t.tr('gift_card_included_products'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...group.linkedProducts.map((p) => _linkedItem(p)),
                      const SizedBox(height: 16),
                    ],
                    if (group.linkedOffers.isNotEmpty) ...[
                      Text(
                        t.tr('gift_card_included_offers'),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      ...group.linkedOffers.map((p) => _linkedItem(p)),
                      const SizedBox(height: 16),
                    ],
                    const Divider(height: 1, color: AppColors.divider),
                    const SizedBox(height: 14),
                    Text(
                      t.tr('gift_card_codes'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ...group.cards.map((c) {
                      final code = c['code']?.toString() ?? '';
                      final redeemed =
                          c['is_redeemed'] == 1 || c['is_redeemed'] == true;
                      // Only a card that can still pay gets a scannable QR:
                      // the POS refuses a redeemed / expired / empty card.
                      final scannable =
                          code.isNotEmpty &&
                          !redeemed &&
                          WalletService.isUsableGiftCard(c);
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: redeemed
                              ? AppColors.textHint.withValues(alpha: 0.1)
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: AppColors.divider),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    code,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      letterSpacing: 2,
                                      color: redeemed
                                          ? AppColors.textHint
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  redeemed
                                      ? t.tr('wallet_used')
                                      : t.tr('wallet_active'),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                    color: redeemed
                                        ? AppColors.textHint
                                        : AppColors.success,
                                  ),
                                ),
                              ],
                            ),
                            if (scannable) ...[
                              const SizedBox(height: 10),
                              Center(
                                child: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: AppColors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: AppColors.divider,
                                    ),
                                  ),
                                  child: QrImageView(
                                    key: ValueKey('gift-card-qr-$code'),
                                    data: code,
                                    version: QrVersions.auto,
                                    size: 150,
                                    backgroundColor: AppColors.white,
                                    semanticsLabel: 'QR $code',
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Center(
                                child: Text(
                                  t.tr('gift_card_qr_hint'),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: AppColors.textHint,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _linkedItem(LinkedRef ref) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: ref.imageUrl != null && ref.imageUrl!.isNotEmpty
                ? Image.network(
                    ref.imageUrl!,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _placeholder(40),
                  )
                : _placeholder(40),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              ref.name,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _placeholder(double s) {
    return Container(
      width: s,
      height: s,
      color: AppColors.primary.withValues(alpha: 0.08),
      child: const Icon(
        Icons.card_giftcard,
        color: AppColors.primary,
        size: 40,
      ),
    );
  }
}
