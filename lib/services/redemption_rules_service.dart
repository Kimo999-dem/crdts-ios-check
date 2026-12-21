import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

/// Controls whether vouchers, cashback, points and offers can be used (and
/// combined) together for the active business. Mirrors the dashboard
/// "Redemption Combinations" settings page and updates in realtime.
class RedemptionRulesService {
  static String get _base => ApiConfig.baseUrl;

  static const Map<String, bool> defaults = {
    'voucher': true,
    'cashback': true,
    'points': true,
    'offer': true,
  };

  /// Global cap on how many vouchers can be combined in one order.
  /// 0 means unlimited (infinite).
  static int defaultMaxVouchersPerOrder = 0;

  static Future<Map<String, dynamic>> get([String? businessId]) async {
    try {
      final token = await getToken();
      final uri = Uri.parse(
        '$_base/redemption-rules',
      ).replace(queryParameters: {'businessId': ?businessId});
      final res = await http.get(
        uri,
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );
      if (res.statusCode != 200) {
        return {
          ...Map.from(defaults),
          'max_vouchers_per_order': defaultMaxVouchersPerOrder,
        };
      }
      final decoded = jsonDecode(res.body);
      final data = decoded is Map && decoded['data'] is Map
          ? decoded['data'] as Map
          : decoded;
      bool flag(dynamic v) => v == true || v == 1 || v == 'true' || v == '1';
      final maxRaw = data['max_vouchers_per_order'];
      final max = (maxRaw is int
          ? maxRaw
          : int.tryParse(maxRaw?.toString() ?? '') ?? 0);
      return {
        'voucher': flag(data['voucher']),
        'cashback': flag(data['cashback']),
        'points': flag(data['points']),
        'offer': flag(data['offer']),
        'max_vouchers_per_order': max > 0 ? max : 0,
      };
    } catch (_) {
      return {
        ...Map.from(defaults),
        'max_vouchers_per_order': defaultMaxVouchersPerOrder,
      };
    }
  }
}
