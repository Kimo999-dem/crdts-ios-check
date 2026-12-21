import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class PartnershipItem {
  final String id;
  final String? description;
  final double? pointsExchangeRate;
  final String businessId;
  final String partnerBusinessId;
  final PartnershipBusiness business;
  final PartnershipBusiness partnerBusiness;

  PartnershipItem({
    required this.id,
    this.description,
    this.pointsExchangeRate,
    required this.businessId,
    required this.partnerBusinessId,
    required this.business,
    required this.partnerBusiness,
  });

  factory PartnershipItem.fromJson(Map<String, dynamic> json) {
    return PartnershipItem(
      id: json['id']?.toString() ?? '',
      description: json['description']?.toString(),
      pointsExchangeRate: _toDouble(json['points_exchange_rate']),
      businessId: json['business_id']?.toString() ?? '',
      partnerBusinessId: json['partner_business_id']?.toString() ?? '',
      business: PartnershipBusiness.fromJson(json['business'] ?? {}),
      partnerBusiness: PartnershipBusiness.fromJson(
        json['partner_business'] ?? {},
      ),
    );
  }
}

class PartnershipBusiness {
  final String id;
  final String name;
  final String? logoUrl;
  final String? slug;

  PartnershipBusiness({
    required this.id,
    required this.name,
    this.logoUrl,
    this.slug,
  });

  factory PartnershipBusiness.fromJson(Map<String, dynamic> json) {
    return PartnershipBusiness(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      logoUrl: json['logo_url']?.toString(),
      slug: json['slug']?.toString(),
    );
  }
}

class PartnershipCampaign {
  final String id;
  final String title;
  final String? description;
  final String rewardType;
  final double rewardValue;
  final String? triggerCondition;
  final double? triggerValue;
  final double? minOrderValue;
  final String status;
  final int usageCount;

  PartnershipCampaign({
    required this.id,
    required this.title,
    this.description,
    required this.rewardType,
    required this.rewardValue,
    this.triggerCondition,
    this.triggerValue,
    this.minOrderValue,
    required this.status,
    this.usageCount = 0,
  });

  factory PartnershipCampaign.fromJson(Map<String, dynamic> json) {
    return PartnershipCampaign(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      rewardType: json['reward_type']?.toString() ?? 'points',
      rewardValue: _toDouble(json['reward_value']) ?? 0,
      triggerCondition: json['trigger_condition']?.toString(),
      triggerValue: _toDouble(json['trigger_value']),
      minOrderValue: _toDouble(json['min_order_value']),
      status: json['status']?.toString() ?? 'active',
      usageCount: json['usage_count'] as int? ?? 0,
    );
  }
}

class PartnershipService {
  /// Fetch active partnerships for a business (public, no auth required)
  static Future<List<PartnershipItem>> fetchByBusiness(
    String businessId,
  ) async {
    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/partnerships/public?business_id=$businessId&limit=10',
      );
      final res = await http.get(uri);
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List items = decoded is List ? decoded : (decoded['data'] ?? []);
      return items.map((e) => PartnershipItem.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }

  /// Fetch active campaigns for a specific partnership (public, no auth required)
  static Future<List<PartnershipCampaign>> fetchCampaigns(
    String partnershipId,
  ) async {
    try {
      final uri = Uri.parse(
        '${ApiConfig.baseUrl}/partnerships/public/$partnershipId',
      );
      final res = await http.get(uri);
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List campaigns = decoded['campaigns'] ?? [];
      return campaigns.map((e) => PartnershipCampaign.fromJson(e)).toList();
    } catch (_) {
      return [];
    }
  }
}

double? _toDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString());
}
