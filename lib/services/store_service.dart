import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class StoreItem {
  final String id;
  final String name;
  final String? description;
  final String? category;
  final String? logoUrl;
  final String? coverUrl;
  final String? city;
  final String? address;
  final String? slug;
  final String? phone;
  final String? primaryColor;
  final String? email;
  final String? whatsapp;
  final String? website;
  final String? instagram;
  final String? twitter;
  final int offersCount;

  /// Subcategory key (e.g. `restaurants`) — the «اكتشف» chips filter on it.
  final String? subcategory;

  // What the store runs, for the tags on its «اكتشف» card.
  final int giftCardsCount;
  final int membershipsCount;
  final int rewardsCount;

  /// Points the signed-in customer holds here; null when signed out.
  final int? myPoints;
  final String? welcomeMessage;

  StoreItem({
    required this.id,
    required this.name,
    this.description,
    this.category,
    this.logoUrl,
    this.coverUrl,
    this.city,
    this.address,
    this.slug,
    this.phone,
    this.primaryColor,
    this.email,
    this.whatsapp,
    this.website,
    this.instagram,
    this.twitter,
    this.offersCount = 0,
    this.subcategory,
    this.giftCardsCount = 0,
    this.membershipsCount = 0,
    this.rewardsCount = 0,
    this.myPoints,
    this.welcomeMessage,
  });

  /// MySQL sends COUNT/SUM as numbers or strings depending on the type.
  static int? _int(dynamic v) => v == null
      ? null
      : (v is num ? v.toInt() : num.tryParse(v.toString())?.toInt());

  factory StoreItem.fromJson(Map<String, dynamic> json) {
    return StoreItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      category: json['category']?.toString(),
      logoUrl: json['logo_url']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      city: json['city']?.toString(),
      address: json['address']?.toString(),
      slug: json['slug']?.toString(),
      phone: json['phone']?.toString(),
      primaryColor: json['primary_color']?.toString(),
      email: json['email']?.toString(),
      whatsapp: json['whatsapp']?.toString(),
      website: json['website']?.toString(),
      instagram: json['instagram']?.toString(),
      twitter: json['twitter']?.toString(),
      offersCount: _int(json['offers_count']) ?? 0,
      subcategory: json['subcategory']?.toString(),
      giftCardsCount: _int(json['gift_cards_count']) ?? 0,
      membershipsCount: _int(json['memberships_count']) ?? 0,
      rewardsCount: _int(json['rewards_count']) ?? 0,
      myPoints: _int(json['my_points']),
      welcomeMessage: json['welcome_message']?.toString(),
    );
  }
}

class StoreService {
  static Future<StoreItem> fetchById(String id) async {
    final token = await getToken();
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/businesses/$id'),
      headers: token != null ? {'Authorization': 'Bearer $token'} : {},
    );
    if (res.statusCode != 200) throw Exception('Failed to load store');
    final decoded = jsonDecode(res.body);
    final data = decoded is Map ? (decoded['data'] ?? decoded) : decoded;
    return StoreItem.fromJson(data);
  }

  static Future<List<StoreItem>> fetch({
    String? category,
    String? search,
    int page = 1,
    int limit = 50,
  }) async {
    final token = await getToken();
    final params = <String, String>{
      'page': page.toString(),
      'limit': limit.toString(),
    };
    if (category != null && category.isNotEmpty) {
      params['category'] = category;
    }
    if (search != null && search.isNotEmpty) {
      params['search'] = search;
    }
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/businesses',
    ).replace(queryParameters: params);
    final res = await http.get(
      uri,
      headers: token != null ? {'Authorization': 'Bearer $token'} : {},
    );
    if (res.statusCode != 200) throw Exception('Failed to load stores');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => StoreItem.fromJson(e)).toList();
  }
}
