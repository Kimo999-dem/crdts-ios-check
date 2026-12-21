import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';

/// One row of the merchant's Banners tab (`store_banners`), as the public
/// storefront feed returns it: an image, and optionally what tapping it opens.
class StoreBannerItem {
  final String id;
  final String? imageUrl;
  final String linkType;
  final String? linkId;
  final String? linkLabel;
  final int sortOrder;

  StoreBannerItem({
    required this.id,
    this.imageUrl,
    this.linkType = 'none',
    this.linkId,
    this.linkLabel,
    this.sortOrder = 0,
  });

  factory StoreBannerItem.fromJson(Map<String, dynamic> json) {
    return StoreBannerItem(
      id: json['id']?.toString() ?? '',
      imageUrl: json['image_url']?.toString(),
      linkType: json['link_type']?.toString() ?? 'none',
      linkId: json['link_id']?.toString(),
      linkLabel: json['link_label']?.toString(),
      sortOrder: json['sort_order'] is int
          ? json['sort_order']
          : int.tryParse(json['sort_order']?.toString() ?? '0') ?? 0,
    );
  }
}

class StoreBannerService {
  static final Map<String, List<StoreBannerItem>> _cache = {};

  /// Last successful response per store, so a rebuilt widget paints instantly
  /// instead of collapsing to nothing while the request is in flight.
  static List<StoreBannerItem> cached(String businessId) =>
      _cache[businessId] ?? const [];

  /// Public feed — no token: banners are storefront content, and the generic
  /// `store_banners` endpoint answers only to a staff token.
  static Future<List<StoreBannerItem>> fetch(String businessId) async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/public/store-banners/$businessId'),
    );
    if (res.statusCode != 200) throw Exception('Failed to load banners');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    final rows = data
        .whereType<Map<String, dynamic>>()
        .map(StoreBannerItem.fromJson)
        .toList();
    _cache[businessId] = rows;
    return rows;
  }
}
