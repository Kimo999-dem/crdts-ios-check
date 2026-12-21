import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class PaymobService {
  static String get _base => ApiConfig.baseUrl;

  /// Whether Paymob is configured for this business.
  static Future<bool> isConfigured(String businessId) async {
    try {
      final res = await http.get(
        Uri.parse('$_base/public/payment-provider/$businessId'),
      );
      if (res.statusCode != 200) return false;
      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return false;
      return decoded['configured'] == true;
    } catch (_) {
      return false;
    }
  }

  /// Create a Paymob Payment Intention and return the Unified Checkout URL.
  static Future<Map<String, dynamic>> createCheckout({
    required String businessId,
    required String orderId,
    required double amount,
    String? phone,
    String? email,
    String? firstName,
  }) async {
    final res = await http.post(
      Uri.parse('$_base/paymob/create-checkout'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'businessId': businessId,
        'order_id': orderId,
        'amount': amount,
        'customer': {
          'first_name': firstName ?? '',
          'phone': phone ?? '',
          'email': email ?? '',
        },
      }),
    );
    final decoded = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(
        decoded is Map
            ? (decoded['error']?.toString() ?? 'Paymob checkout failed')
            : 'Paymob checkout failed',
      );
    }
    return decoded is Map
        ? decoded.cast<String, dynamic>()
        : <String, dynamic>{};
  }

  /// Ask Paymob whether the intention was actually paid.
  static Future<Map<String, dynamic>> verify(
    String businessId,
    String clientSecret,
  ) async {
    final uri = Uri.parse('$_base/paymob/verify').replace(
      queryParameters: {
        'business_id': businessId,
        'client_secret': clientSecret,
      },
    );
    final res = await http.get(uri);
    final decoded = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(
        decoded is Map
            ? (decoded['error']?.toString() ?? 'Verify failed')
            : 'Verify failed',
      );
    }
    return decoded is Map
        ? decoded.cast<String, dynamic>()
        : <String, dynamic>{};
  }

  /// Mark the order confirmed (paid) — only when Paymob reports PAID.
  static Future<Map<String, dynamic>> confirmOrder({
    required String businessId,
    required String orderId,
    required String clientSecret,
  }) async {
    // POST /paymob/confirm-order is authenticated: the server marks a real order
    // as paid, so it must prove the caller owns that order. Sending only
    // Content-Type made every confirm return 401 "No token provided" and the
    // order stayed unpaid even though Paymob took the money.
    final token = await getToken();
    final res = await http.post(
      Uri.parse('$_base/paymob/confirm-order'),
      headers: {
        'Content-Type': 'application/json',
        if (token != null) 'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'business_id': businessId,
        'order_id': orderId,
        'client_secret': clientSecret,
      }),
    );
    final decoded = jsonDecode(res.body);
    if (res.statusCode != 200) {
      throw Exception(
        decoded is Map
            ? (decoded['error']?.toString() ?? 'Confirm failed')
            : 'Confirm failed',
      );
    }
    return decoded is Map
        ? decoded.cast<String, dynamic>()
        : <String, dynamic>{};
  }
}
