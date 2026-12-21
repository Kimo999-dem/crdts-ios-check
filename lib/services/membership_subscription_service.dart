import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class MySubscriptionItem {
  final String id;
  final String planId;
  final String businessId;
  final String status;
  final String? endDate;
  final bool freeShipping;
  final double? freeShippingMinOrder;
  final String? planName;

  /// The store's free trial (one per customer per store, ever).
  final bool isTrial;

  MySubscriptionItem({
    required this.id,
    required this.planId,
    required this.businessId,
    required this.status,
    this.endDate,
    this.freeShipping = false,
    this.freeShippingMinOrder,
    this.planName,
    this.isTrial = false,
  });

  factory MySubscriptionItem.fromJson(Map<String, dynamic> json) {
    dynamic rawPlan = json['plan'];
    if (rawPlan is String) {
      try {
        rawPlan = jsonDecode(rawPlan);
      } catch (_) {
        rawPlan = null;
      }
    }
    final plan = rawPlan is Map ? rawPlan as Map<String, dynamic> : null;
    final freeShippingRaw = plan?['free_shipping'];
    final freeShipping =
        freeShippingRaw == 1 ||
        freeShippingRaw == true ||
        freeShippingRaw == 'true' ||
        freeShippingRaw == '1';
    final minOrder = plan != null && plan['free_shipping_min_order'] != null
        ? (plan['free_shipping_min_order'] is num
              ? (plan['free_shipping_min_order'] as num).toDouble()
              : double.tryParse(plan['free_shipping_min_order'].toString()))
        : null;
    final rawPlanName = plan != null
        ? ((plan['name_ar']?.toString().isNotEmpty == true
                  ? plan['name_ar']
                  : plan['name'])
              ?.toString())
        : null;
    return MySubscriptionItem(
      id: json['id']?.toString() ?? '',
      planId: (json['plan_id'] ?? plan?['id'])?.toString() ?? '',
      businessId: json['business_id']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      endDate: json['end_date']?.toString(),
      freeShipping: freeShipping,
      freeShippingMinOrder: minOrder,
      planName: rawPlanName,
      isTrial: json['is_trial'] == 1 || json['is_trial'] == true || json['is_trial']?.toString() == '1',
    );
  }
}

class MembershipSubscriptionService {
  static String get _base => ApiConfig.baseUrl;

  static Future<List<MySubscriptionItem>> fetchMine({
    String? businessId,
  }) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final uri = Uri.parse('$_base/my-subscriptions').replace(
      queryParameters: businessId != null && businessId.isNotEmpty
          ? {'businessId': businessId}
          : null,
    );
    final res = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) throw Exception('Failed to load subscriptions');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => MySubscriptionItem.fromJson(e)).toList();
  }

  static Future<void> cancel(String id) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final res = await http.post(
      Uri.parse('$_base/customer-subscriptions/$id/cancel'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) {
      String msg = 'Failed to cancel';
      try {
        final d = jsonDecode(res.body);
        if (d['error'] != null) msg = d['error'].toString();
      } catch (_) {}
      throw Exception(msg);
    }
  }
}
