import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class MembershipBenefits {
  final bool subscribed;
  final String planName;
  final double discountPercent;
  final double discountMaxPerOrder;
  final bool freeShipping;
  final double freeShippingMinOrder;

  MembershipBenefits({
    required this.subscribed,
    required this.planName,
    required this.discountPercent,
    required this.discountMaxPerOrder,
    required this.freeShipping,
    required this.freeShippingMinOrder,
  });

  static double _d(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;

  factory MembershipBenefits.fromJson(Map<String, dynamic> j) =>
      MembershipBenefits(
        subscribed: j['subscribed'] == true,
        planName: j['plan_name']?.toString() ?? '',
        discountPercent: _d(j['discount_percent']),
        discountMaxPerOrder: _d(j['discount_max_per_order']),
        freeShipping: j['free_shipping'] == true || j['free_shipping'] == 1,
        freeShippingMinOrder: _d(j['free_shipping_min_order']),
      );

  /// Membership discount for a given subtotal (capped by max per order).
  double discountFor(double subtotal) {
    if (discountPercent <= 0) return 0;
    double d = subtotal * discountPercent / 100;
    if (discountMaxPerOrder > 0 && d > discountMaxPerOrder)
      d = discountMaxPerOrder;
    return (d * 100).roundToDouble() / 100;
  }
}

class MembershipBenefitsService {
  static String get _base => ApiConfig.baseUrl;

  static Future<MembershipBenefits?> get(String businessId) async {
    try {
      final token = await getToken();
      if (token == null) return null;
      final res = await http.get(
        Uri.parse('$_base/my-membership-benefits?businessId=$businessId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body) as Map<String, dynamic>;
      if (j['subscribed'] != true) return null;
      return MembershipBenefits.fromJson(j);
    } catch (_) {
      return null;
    }
  }
}
