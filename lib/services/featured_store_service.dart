import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'store_service.dart';

class FeaturedStore {
  final String id;
  final String name;
  final String? logoUrl;
  final String? coverUrl;
  final String? slug;
  final String? city;
  final String? description;
  final int customerCount;
  final int offerCount;

  FeaturedStore({
    required this.id,
    required this.name,
    this.logoUrl,
    this.coverUrl,
    this.slug,
    this.city,
    this.description,
    this.customerCount = 0,
    this.offerCount = 0,
  });

  factory FeaturedStore.fromJson(Map<String, dynamic> json) {
    return FeaturedStore(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      logoUrl: json['logo_url']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      slug: json['slug']?.toString(),
      city: json['city']?.toString(),
      description: json['description']?.toString(),
      customerCount: json['customer_count'] is int
          ? json['customer_count']
          : int.tryParse(json['customer_count']?.toString() ?? '0') ?? 0,
      offerCount: json['offer_count'] is int
          ? json['offer_count']
          : int.tryParse(json['offer_count']?.toString() ?? '0') ?? 0,
    );
  }

  StoreItem toStoreItem() {
    return StoreItem(
      id: id,
      name: name,
      description: description,
      logoUrl: logoUrl,
      coverUrl: coverUrl,
      city: city,
      slug: slug,
    );
  }
}

class FeaturedStoreService {
  static Future<List<FeaturedStore>> fetch() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/public/featured-stores'),
    );
    if (res.statusCode != 200)
      throw Exception('Failed to load featured stores');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => FeaturedStore.fromJson(e)).toList();
  }
}
