import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class CashbackService {
  static String get _base => ApiConfig.baseUrl;

  /// Customer's cashback balance + per-order spend cap (0 = unlimited) +
  /// `allowed` (1 / 0): cashback can only be spent while the store runs a
  /// live cashback campaign.
  static Future<Map<String, double>> balance(String businessId) async {
    const none = {
      'balance': 0.0,
      'max_per_order': 0.0,
      'allowed': 0.0,
      'max_order_percent': 0.0,
      'min_order_amount': 0.0,
      'allow_with_voucher': 1.0,
    };
    try {
      final token = await getToken();
      if (token == null) return none;
      final res = await http.get(
        Uri.parse('$_base/my-cashback-balance?businessId=$businessId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode != 200) return none;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      double d(dynamic v) =>
          v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;
      return {
        'balance': d(j['balance']),
        'max_per_order': d(j['max_per_order']),
        'allowed': j['allowed'] == true ? 1 : 0,
        // Store redemption rules (dashboard → cashback → قواعد الاستخدام).
        'max_order_percent': d(j['max_order_percent']),
        'min_order_amount': d(j['min_order_amount']),
        'allow_with_voucher': j['allow_with_voucher'] == false ? 0 : 1,
      };
    } catch (_) {
      return none;
    }
  }

  /// Preview how much cashback an order of [subtotal] (with [items]) would earn.
  static Future<double> preview(
    String businessId,
    double subtotal, {
    List<Map<String, dynamic>> items = const [],
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/public/cashback-preview/$businessId'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'subtotal': subtotal, 'items': items}),
      );
      if (res.statusCode != 200) return 0;
      final decoded = jsonDecode(res.body);
      final cb = decoded is Map ? decoded['cashback'] : null;
      if (cb is num) return cb.toDouble();
      return double.tryParse(cb?.toString() ?? '0') ?? 0;
    } catch (_) {
      return 0;
    }
  }
}
