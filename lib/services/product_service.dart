import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'offer_service.dart';

class ProductCategoryItem {
  final String id;
  final String name;
  final String? nameAr;
  final String slug;
  final String? icon;
  final String? imageUrl;
  final int sortOrder;

  ProductCategoryItem({
    required this.id,
    required this.name,
    this.nameAr,
    required this.slug,
    this.icon,
    this.imageUrl,
    this.sortOrder = 0,
  });

  factory ProductCategoryItem.fromJson(Map<String, dynamic> json) {
    return ProductCategoryItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameAr: json['name_ar']?.toString(),
      slug: json['slug']?.toString() ?? '',
      icon: json['icon']?.toString(),
      imageUrl: json['image_url']?.toString(),
      sortOrder: json['sort_order'] is int
          ? json['sort_order'] as int
          : int.tryParse(json['sort_order']?.toString() ?? '0') ?? 0,
    );
  }
}

class ProductItem {
  final String id;
  final String name;
  final String? nameAr;
  final String? description;
  final double price;
  final String? categorySlug;
  final String? imageUrl;
  final int stockQuantity;
  final int? pointsPrice;
  final bool allowPointsPurchase;
  final bool allowPartialPoints;
  final int? maxPointsDiscountPercent;

  /// Whether the admin enabled referral for this product. If false, the
  /// referral box on the product detail page stays hidden.
  final bool allowReferral;

  /// كود الإحالة الخاص بالمنتج نفسه (وليس كود العميل) — `products.referral_code`
  /// يتولد للمنتجات المفعّلة للإحالة. الرابط: https://crdts.app/ref/<الكود>.
  final String referralCode;

  // Active offer applied to this product (linked via offer_products).
  final String? offerId;
  final String? offerTitle;
  final String? offerDiscountType;
  final double? offerDiscountValue;

  ProductItem({
    required this.id,
    required this.name,
    this.nameAr,
    this.description,
    required this.price,
    this.categorySlug,
    this.imageUrl,
    this.stockQuantity = 0,
    this.pointsPrice,
    this.allowPointsPurchase = false,
    this.allowPartialPoints = false,
    this.maxPointsDiscountPercent,
    this.allowReferral = false,
    this.referralCode = '',
    this.offerId,
    this.offerTitle,
    this.offerDiscountType,
    this.offerDiscountValue,
  });

  bool get hasOffer =>
      offerId != null && offerDiscountValue != null && offerDiscountValue! > 0;

  /// Discount percentage to show as a badge (e.g. 20 for "20% OFF").
  int get discountPercent {
    if (!hasOffer) return 0;
    if (offerDiscountType == 'fixed') {
      if (price <= 0) return 0;
      return ((offerDiscountValue! / price) * 100).round();
    }
    return offerDiscountValue!.round();
  }

  /// The price after applying the product's offer.
  double get discountedPrice {
    if (!hasOffer) return price;
    if (offerDiscountType == 'fixed') {
      return (price - offerDiscountValue!).clamp(0, price);
    }
    return (price * (1 - offerDiscountValue! / 100)).clamp(0, price);
  }

  ProductItem copyWithOffer(OfferItem offer) => ProductItem(
    id: id,
    name: name,
    nameAr: nameAr,
    description: description,
    price: price,
    categorySlug: categorySlug,
    imageUrl: imageUrl,
    stockQuantity: stockQuantity,
    pointsPrice: pointsPrice,
    allowPointsPurchase: allowPointsPurchase,
    allowPartialPoints: allowPartialPoints,
    maxPointsDiscountPercent: maxPointsDiscountPercent,
    allowReferral: allowReferral,
    referralCode: referralCode,
    offerId: offer.id,
    offerTitle: offer.title,
    offerDiscountType: offer.discountType,
    offerDiscountValue: offer.discountValue,
  );

  ProductItem copyWithoutOffer() => ProductItem(
    id: id,
    name: name,
    nameAr: nameAr,
    description: description,
    price: price,
    categorySlug: categorySlug,
    imageUrl: imageUrl,
    stockQuantity: stockQuantity,
    pointsPrice: pointsPrice,
    allowPointsPurchase: allowPointsPurchase,
    allowPartialPoints: allowPartialPoints,
    maxPointsDiscountPercent: maxPointsDiscountPercent,
    allowReferral: allowReferral,
    referralCode: referralCode,
  );

  factory ProductItem.fromJson(Map<String, dynamic> json) {
    return ProductItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameAr: json['name_ar']?.toString(),
      description: json['description']?.toString(),
      price: json['price'] is num
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price']?.toString() ?? '0') ?? 0,
      categorySlug: json['category']?.toString(),
      imageUrl: json['image_url']?.toString(),
      stockQuantity: json['stock_quantity'] is int
          ? json['stock_quantity'] as int
          : (int.tryParse(json['stock_quantity']?.toString() ?? '0') ?? 0),
      pointsPrice: json['points_price'] is int
          ? json['points_price'] as int
          : (json['points_price'] != null
                ? int.tryParse(json['points_price'].toString())
                : null),
      allowPointsPurchase:
          json['allow_points_purchase'] == 1 ||
          json['allow_points_purchase'] == true,
      allowPartialPoints:
          json['allow_partial_points'] == 1 ||
          json['allow_partial_points'] == true,
      maxPointsDiscountPercent: json['max_points_discount_percent'] is int
          ? json['max_points_discount_percent'] as int
          : (json['max_points_discount_percent'] != null
                ? int.tryParse(json['max_points_discount_percent'].toString())
                : null),
      allowReferral:
          json['referral_enabled'] == 1 || json['referral_enabled'] == true,
      referralCode: json['referral_code']?.toString() ?? '',
      offerId: json['offer_id']?.toString(),
      offerTitle: json['offer_title']?.toString(),
      offerDiscountType: json['offer_discount_type']?.toString(),
      offerDiscountValue: json['offer_discount_value'] is num
          ? (json['offer_discount_value'] as num).toDouble()
          : (json['offer_discount_value'] != null
                ? double.tryParse(json['offer_discount_value'].toString())
                : null),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'name_ar': nameAr,
    'description': description,
    'price': price,
    'category': categorySlug,
    'image_url': imageUrl,
    'stock_quantity': stockQuantity,
    'points_price': pointsPrice,
    'allow_points_purchase': allowPointsPurchase,
    'allow_partial_points': allowPartialPoints,
    'max_points_discount_percent': maxPointsDiscountPercent,
    'offer_id': offerId,
    'offer_title': offerTitle,
    'offer_discount_type': offerDiscountType,
    'offer_discount_value': offerDiscountValue,
    'referral_enabled': allowReferral,
    'referral_code': referralCode,
  };
}

class PointsSettingsItem {
  final double defaultPointValue;
  final double pointsPerCurrency;

  PointsSettingsItem({
    this.defaultPointValue = 0.1,
    this.pointsPerCurrency = 10,
  });

  factory PointsSettingsItem.fromJson(Map<String, dynamic> json) {
    return PointsSettingsItem(
      defaultPointValue: json['default_point_value'] is num
          ? (json['default_point_value'] as num).toDouble()
          : double.tryParse(json['default_point_value']?.toString() ?? '0.1') ??
                0.1,
      pointsPerCurrency: json['points_per_currency'] is num
          ? (json['points_per_currency'] as num).toDouble()
          : double.tryParse(json['points_per_currency']?.toString() ?? '10') ??
                10,
    );
  }
}

class ProductService {
  static String get _base => ApiConfig.baseUrl;

  static Future<List<ProductCategoryItem>> fetchCategories(
    String businessId,
  ) async {
    // ?all=1 mirrors the dashboard's Categories page, image included — a
    // category the merchant has not toggled active yet still belongs to the
    // catalogue and must be selectable on the storefront.
    final res = await http.get(
      Uri.parse('$_base/public/product-categories/$businessId?all=1'),
    );
    if (res.statusCode != 200) throw Exception('Failed to load categories');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => ProductCategoryItem.fromJson(e)).toList();
  }

  static Future<List<ProductItem>> fetchProducts(String businessId) async {
    final res = await http.get(Uri.parse('$_base/public/products/$businessId'));
    if (res.statusCode != 200) throw Exception('Failed to load products');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    final products = data.map((e) => ProductItem.fromJson(e)).toList();

    // Attach active offers. ONLY offers explicitly linked to a product
    // (via offer_products) apply to it — an unlinked offer must NOT blanket
    // every product (matches web storefront behavior). For each product we
    // pick the linked offer that grants the biggest discount.
    try {
      final offers = await OfferService.fetchByBusiness(businessId);
      if (offers.isNotEmpty) {
        final productOffers = <String, List<OfferItem>>{};
        for (final o in offers) {
          for (final pid in o.productIds) {
            productOffers.putIfAbsent(pid, () => []).add(o);
          }
        }
        return products.map((p) {
          // The product's own page shows an offer only while the product sits inside the offer's minimum / maximum.
          final candidates = [...(productOffers[p.id] ?? <OfferItem>[]).where((o) => !o.usedUp && o.coversProductPrice(p.price))];
          if (candidates.isEmpty) return p;
          candidates.sort(
            (a, b) => b.discountFor(p.price).compareTo(a.discountFor(p.price)),
          );
          return p.copyWithOffer(candidates.first);
        }).toList();
      }
    } catch (_) {
      // Offers are optional; ignore failures and return products as-is.
    }
    return products;
  }

  static Future<PointsSettingsItem?> fetchPointsSettings(
    String businessId,
  ) async {
    try {
      final res = await http.get(
        Uri.parse('$_base/public/points-settings/$businessId'),
      );
      if (res.statusCode != 200) return null;
      // The row itself, `{data: [row]}`, a list, or nothing (a store with no settings): never throws on those.
      final decoded = jsonDecode(res.body);
      Map? row;
      if (decoded is Map) {
        final data = decoded['data'];
        if (data is List && data.isNotEmpty && data.first is Map) {
          row = data.first as Map;
        } else if (data == null && decoded.containsKey('points_per_currency')) {
          row = decoded;
        }
      } else if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
        row = decoded.first as Map;
      }
      return row == null
          ? null
          : PointsSettingsItem.fromJson(Map<String, dynamic>.from(row));
    } catch (_) {
      return null;
    }
  }
}
