import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/token_storage.dart';
import '../providers/cart_provider.dart';

/// Tells the store about a cart the customer got to (past the delivery page) so it can follow it up if the
/// order is never placed. A placed order removes it on the server, so nothing has to be cleaned up here.
class AbandonedCartService {
  AbandonedCartService._();

  /// The lines the server stores: name, variant, quantity and the unit price actually charged.
  static List<Map<String, dynamic>> lines(CartService cart) => [
    for (final i in cart.items)
      {
        'name': (i.product.nameAr?.trim().isNotEmpty ?? false)
            ? i.product.nameAr
            : i.product.name,
        'qty': i.quantity,
        'price': i.isFreebie ? 0 : i.product.discountedPrice,
      },
  ];

  /// Best effort: it never throws and never delays the customer.
  static Future<void> capture(CartService cart) async {
    try {
      final businessId = cart.businessId;
      if (businessId == null || cart.isEmpty) return;
      final token = await getToken();
      if (token == null) return;
      await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/my-wallet/abandoned-cart'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'business_id': businessId,
              'items': lines(cart),
              'value': cart.totalPrice,
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {
      // the cart simply is not reported
    }
  }
}
