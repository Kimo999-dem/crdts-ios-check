import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/app_toast.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../providers/cart_provider.dart';
import '../../../services/product_service.dart';
import 'widgets/freebie_product_picker_sheet.dart';

/// A reward that is a whole free product. It lives on the free-gifts page and nowhere else.
bool isFreeProductReward(Map<String, dynamic> reward) {
  final data = (reward['reward'] as Map<String, dynamic>?) ?? reward;
  return data['discount_type'] == 'free_product' || data['reward_type'] == 'freebie';
}

/// Puts the reward's free product in the cart. With several products to choose from, the customer picks one first.
/// Returns false when there was nothing to add.
Future<bool> addFreeProductToCart(BuildContext context, Map<String, dynamic> reward, {String? businessId}) async {
  final data = (reward['reward'] as Map<String, dynamic>?) ?? reward;
  final bizId = reward['business_id']?.toString() ?? data['business_id']?.toString() ?? businessId;
  final choices = freebieChoicesFromReward(reward);
  if (bizId == null || bizId.isEmpty || choices.isEmpty) return false;

  var added = false;
  void add(FreebieChoice choice) {
    final name = choice.name.isNotEmpty ? choice.name : (data['product_name']?.toString() ?? data['name']?.toString() ?? '');
    CartProvider.of(context).add(
      ProductItem(id: choice.id, name: name, price: choice.price, imageUrl: choice.imageUrl, stockQuantity: 999),
      1,
      bizId,
      isFreebie: true,
    );
    added = true;
    final t = AppLocalizations.of(context);
    AppToast.snack(
      context,
      SnackBar(
        content: Text(t.tr('reward_free_added_to_cart').replaceAll('{name}', name)),
        backgroundColor: AppColors.successGreen,
        action: SnackBarAction(label: t.tr('reward_view_cart'), textColor: AppColors.white, onPressed: () => Navigator.of(context).pushNamed('/cart')),
      ),
    );
  }

  if (choices.length == 1) {
    add(choices.first);
  } else {
    await showFreebieProductPicker(context, products: choices, onSelected: add);
  }
  return added;
}
