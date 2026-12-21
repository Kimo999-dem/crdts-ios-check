import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class OfferItem {
  final String id;
  final String businessId;
  final String title;
  final String? description;
  final String discountType;
  final double discountValue;
  final double? minPurchase;

  /// The most that may be sold at the offer price; past it the offer stops and the rest goes at the regular price.
  final double? maxPurchase;
  final String? imageUrl;
  final DateTime? startDate;
  final DateTime? endDate;
  final int usageLimitPerUser;
  final int? maxUsage;
  final int usageCount;
  final List<String> productIds;

  /// How many times the signed-in customer already used this offer (the server counts their orders).
  final int usedByMe;

  OfferItem({
    required this.id,
    required this.businessId,
    required this.title,
    this.description,
    required this.discountType,
    required this.discountValue,
    this.minPurchase,
    this.maxPurchase,
    this.imageUrl,
    this.startDate,
    this.endDate,
    this.usageLimitPerUser = 0,
    this.maxUsage,
    this.usageCount = 0,
    this.productIds = const [],
    this.usedByMe = 0,
  });

  /// This customer reached the store's limit for them (e.g. «مرة واحدة لكل عميل»).
  bool get usedByMeUp => usageLimitPerUser > 0 && usedByMe >= usageLimitPerUser;

  /// Everyone together used it as many times as the store allows.
  bool get usedUpByAll => maxUsage != null && maxUsage! > 0 && usageCount >= maxUsage!;

  /// The offer can no longer discount anything for this customer.
  bool get usedUp => usedByMeUp || usedUpByAll;

  factory OfferItem.fromJson(Map<String, dynamic> json) {
    final maxUsage = json['max_usage'] != null
        ? (json['max_usage'] is int
              ? json['max_usage'] as int
              : int.tryParse(json['max_usage'].toString()))
        : null;
    final usageCount = json['usage_count'] is int
        ? json['usage_count'] as int
        : (int.tryParse(json['usage_count']?.toString() ?? '0') ?? 0);
    final usageLimitPerUser = json['usage_limit_per_user'] != null
        ? (json['usage_limit_per_user'] is int
              ? json['usage_limit_per_user'] as int
              : int.tryParse(json['usage_limit_per_user'].toString()) ?? 0)
        : 0;
    return OfferItem(
      id: json['id']?.toString() ?? '',
      businessId: json['business_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      discountType: json['discount_type']?.toString() ?? 'percentage',
      discountValue: (json['discount_value'] is num
          ? (json['discount_value'] as num).toDouble()
          : double.tryParse(json['discount_value']?.toString() ?? '0') ?? 0),
      minPurchase: json['min_purchase'] != null
          ? (json['min_purchase'] is num
                ? (json['min_purchase'] as num).toDouble()
                : double.tryParse(json['min_purchase'].toString()))
          : null,
      maxPurchase: json['max_purchase'] != null
          ? (json['max_purchase'] is num
                ? (json['max_purchase'] as num).toDouble()
                : double.tryParse(json['max_purchase'].toString()))
          : null,
      imageUrl: json['image_url']?.toString(),
      startDate: json['start_date'] != null
          ? DateTime.tryParse(json['start_date'].toString())
          : null,
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'].toString())
          : null,
      usageLimitPerUser: usageLimitPerUser,
      maxUsage: maxUsage,
      usageCount: usageCount,
      productIds: (json['product_ids']?.toString() ?? '')
          .split(',')
          .where((s) => s.trim().isNotEmpty)
          .toList(),
      usedByMe: json['used_by_me'] is int
          ? json['used_by_me'] as int
          : int.tryParse(json['used_by_me']?.toString() ?? '0') ?? 0,
    );
  }

  /// The price one unit costs under this offer.
  double unitPrice(double price) => discountType == 'fixed'
      ? (price - discountValue).clamp(0, price).toDouble()
      : (price * (1 - discountValue / 100)).clamp(0, price).toDouble();

  /// Whether a single product at [price] is inside what the offer covers: it reaches the minimum purchase and one unit
  /// at the offer price fits under the maximum (a minimum or maximum of 0 / none is open).
  bool coversProductPrice(double price) {
    if (minPurchase != null && minPurchase! > 0 && price < minPurchase!) return false;
    if (maxPurchase != null && maxPurchase! > 0 && unitPrice(price) > maxPurchase!) return false;
    return true;
  }

  /// Discount amount this offer would grant for the given subtotal.
  double discountFor(double subtotal) {
    // The maximum purchase is how much the offer covers: the part of the cart past it is not discounted.
    final covered = (maxPurchase != null && maxPurchase! > 0 && subtotal > maxPurchase!) ? maxPurchase! : subtotal;
    if (discountType == 'fixed') {
      return discountValue > covered ? covered : discountValue;
    }
    return covered * (discountValue / 100);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'business_id': businessId,
    'title': title,
    'description': description,
    'discount_type': discountType,
    'discount_value': discountValue,
    'min_purchase': minPurchase,
    'max_purchase': maxPurchase,
    'image_url': imageUrl,
    'start_date': startDate?.toIso8601String(),
    'end_date': endDate?.toIso8601String(),
    'usage_limit_per_user': usageLimitPerUser,
    'max_usage': maxUsage,
    'usage_count': usageCount,
    'product_ids': productIds.join(','),
    'used_by_me': usedByMe,
  };
}

class OfferService {
  static Future<List<OfferItem>> fetchByBusiness(String businessId) async {
    // Signed in, the answer also says how many times this customer used each offer (used_by_me).
    final token = await getToken();
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/public/offers/$businessId'),
      headers: token == null ? null : {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) throw Exception('Failed to load offers');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => OfferItem.fromJson(e)).toList();
  }
}
