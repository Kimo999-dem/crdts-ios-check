import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';

/// A product a freebie reward can offer. When a reward carries more than one
/// product the customer picks the one that goes into the cart.
class FreebieChoice {
  final String id;
  final String name;
  final String? imageUrl;
  final double price;

  const FreebieChoice({
    required this.id,
    required this.name,
    this.imageUrl,
    this.price = 0,
  });
}

/// Reads the free products of a reward payload.
///
/// The backend sends `product_ids` (the list) and `freebie_products` (the
/// list with names/images). Older rewards only have the single `product_id`.
List<FreebieChoice> freebieChoicesFromReward(Map<String, dynamic> reward) {
  final rewardData = reward['reward'] as Map<String, dynamic>?;
  final data = rewardData ?? reward;

  final choices = <FreebieChoice>[];
  final rawProducts = data['freebie_products'];
  if (rawProducts is List) {
    for (final item in rawProducts) {
      if (item is! Map) continue;
      final map = Map<String, dynamic>.from(item);
      final id = map['id']?.toString() ?? '';
      if (id.isEmpty) continue;
      final rawPrice = map['price'];
      choices.add(
        FreebieChoice(
          id: id,
          name: map['name']?.toString() ?? '',
          imageUrl: map['image_url']?.toString(),
          price: rawPrice is num
              ? rawPrice.toDouble()
              : double.tryParse(rawPrice?.toString() ?? '') ?? 0,
        ),
      );
    }
  }
  if (choices.isNotEmpty) return choices;

  // Fallback: the ids alone.
  final ids = <String>[];
  final rawIds = data['product_ids'];
  if (rawIds is List) {
    ids.addAll(rawIds.map((e) => e.toString()).where((e) => e.isNotEmpty));
  } else if (rawIds is String && rawIds.trim().isNotEmpty) {
    ids.addAll(
      rawIds.split(',').map((e) => e.trim()).where((e) => e.isNotEmpty),
    );
  }
  final singleId = data['product_id']?.toString() ?? '';
  if (ids.isEmpty && singleId.isNotEmpty) ids.add(singleId);
  if (ids.isEmpty) return const [];

  final name = data['product_name']?.toString();
  final image = data['product_image']?.toString();
  return ids
      .map((id) => FreebieChoice(id: id, name: name ?? '', imageUrl: image))
      .toList();
}

/// Opens the picker. [onSelected] receives the product the customer chose.
Future<void> showFreebieProductPicker(
  BuildContext context, {
  required List<FreebieChoice> products,
  required ValueChanged<FreebieChoice> onSelected,
}) {
  return showModalBottomSheet<FreebieChoice>(
    context: context,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (ctx) =>
        FreebieProductPickerSheet(products: products, onSelected: onSelected),
  );
}

/// Lets the customer choose which of the reward's products is added to the
/// cart as the free item.
class FreebieProductPickerSheet extends StatelessWidget {
  final List<FreebieChoice> products;
  final ValueChanged<FreebieChoice> onSelected;

  const FreebieProductPickerSheet({
    super.key,
    required this.products,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;
    final screenHeight = MediaQuery.of(context).size.height;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.75),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              t.tr('reward_free_picker_title'),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text(
              t.tr('reward_free_picker_subtitle'),
              style: const TextStyle(fontSize: 13, color: AppColors.grey700),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: products.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final choice = products[index];
                  return InkWell(
                    onTap: () {
                      Navigator.of(context).pop(choice);
                      onSelected(choice);
                    },
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.grey300),
                      ),
                      child: Row(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: choice.imageUrl != null
                                ? Image.network(
                                    ApiConfig.assetUrl(choice.imageUrl!),
                                    width: 52,
                                    height: 52,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.redeem,
                                      size: 44,
                                      color: AppColors.accentLight,
                                    ),
                                  )
                                : const Icon(
                                    Icons.redeem,
                                    size: 44,
                                    color: AppColors.accentLight,
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  choice.name,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (choice.price > 0)
                                  Text(
                                    '${choice.price.toStringAsFixed(2)} ${t.tr('wallet_egp')}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.grey600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            t.tr('reward_free_picker_choose'),
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: AppColors.accent,
                            ),
                          ),
                          Icon(
                            Directionality.of(context) == TextDirection.rtl
                                ? Icons.chevron_left
                                : Icons.chevron_right,
                            size: 20,
                            color: AppColors.grey600,
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
