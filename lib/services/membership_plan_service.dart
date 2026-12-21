import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class MembershipPlanItem {
  final String id;
  final String businessId;
  final String name;
  final String? nameAr;
  final String? description;
  final String? imageUrl;
  final String? category;
  final double price;
  final String currency;
  final String billingCycle;
  final double? setupFee;
  final int? trialDays;
  final Map<String, dynamic> features;

  MembershipPlanItem({
    required this.id,
    required this.businessId,
    required this.name,
    this.nameAr,
    this.description,
    this.imageUrl,
    this.category,
    required this.price,
    this.currency = 'EGP',
    this.billingCycle = 'monthly',
    this.setupFee,
    this.trialDays,
    this.features = const {},
  });

  factory MembershipPlanItem.fromJson(Map<String, dynamic> json) {
    return MembershipPlanItem(
      id: json['id']?.toString() ?? '',
      businessId: json['business_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameAr: json['name_ar']?.toString(),
      description: json['description']?.toString(),
      imageUrl: json['image_url']?.toString(),
      category: json['category']?.toString(),
      price: json['price'] is num
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      currency: json['currency']?.toString() ?? 'EGP',
      billingCycle: json['billing_cycle']?.toString() ?? 'monthly',
      setupFee: json['setup_fee'] is num
          ? (json['setup_fee'] as num).toDouble()
          : (json['setup_fee'] != null
                ? double.tryParse(json['setup_fee'].toString())
                : null),
      trialDays: json['trial_days'] is int
          ? json['trial_days'] as int
          : (json['trial_days'] != null
                ? int.tryParse(json['trial_days'].toString())
                : null),
      features: _parseFeatures(json['features']),
    );
  }

  static Map<String, dynamic> _parseFeatures(dynamic raw) {
    if (raw == null) return {};
    dynamic value = raw;
    if (value is String) {
      try {
        value = jsonDecode(value);
      } catch (_) {
        return {};
      }
    }
    if (value is Map) {
      return Map<String, dynamic>.from(value);
    }
    return {};
  }
}

class MembershipPlanService {
  static String get _base => ApiConfig.baseUrl;

  static Future<List<MembershipPlanItem>> fetchByBusiness(
    String businessId,
  ) async {
    final res = await http.get(
      Uri.parse('$_base/public/membership-plans/$businessId'),
    );
    if (res.statusCode != 200)
      throw Exception('Failed to load membership plans');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => MembershipPlanItem.fromJson(e)).toList();
  }
}
