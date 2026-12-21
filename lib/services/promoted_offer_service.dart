import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class PromotedOffer {
  final String id;
  final String offerId;
  final String sectionType;
  final int sortOrder;
  final bool isActive;
  final String title;
  final String? description;
  final String discountType;
  final double discountValue;
  final String? imageUrl;
  final String businessId;
  final String? businessName;
  final String? businessLogo;

  PromotedOffer({
    required this.id,
    required this.offerId,
    required this.sectionType,
    this.sortOrder = 0,
    this.isActive = true,
    required this.title,
    this.description,
    this.discountType = 'percentage',
    this.discountValue = 0,
    this.imageUrl,
    required this.businessId,
    this.businessName,
    this.businessLogo,
  });

  factory PromotedOffer.fromJson(Map<String, dynamic> json) {
    return PromotedOffer(
      id: json['id']?.toString() ?? '',
      offerId: json['offer_id']?.toString() ?? '',
      sectionType: json['section_type']?.toString() ?? 'flash_deals',
      sortOrder: json['sort_order'] is int
          ? json['sort_order']
          : int.tryParse(json['sort_order']?.toString() ?? '0') ?? 0,
      isActive: json['is_active'] == true,
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      discountType: json['discount_type']?.toString() ?? 'percentage',
      discountValue:
          (json['discount_value'] is num
                  ? json['discount_value']
                  : double.tryParse(json['discount_value']?.toString() ?? '0'))
              ?.toDouble() ??
          0,
      imageUrl: json['image_url']?.toString(),
      businessId: json['business_id']?.toString() ?? '',
      businessName: json['business_name']?.toString(),
      businessLogo: json['business_logo']?.toString(),
    );
  }
}

class PromotedOfferService {
  static Future<List<PromotedOffer>> fetch() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/public/promoted-offers'),
    );
    if (res.statusCode != 200)
      throw Exception('Failed to load promoted offers');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => PromotedOffer.fromJson(e)).toList();
  }
}
