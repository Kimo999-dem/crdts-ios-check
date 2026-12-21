import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class PlatformBanner {
  final String id;
  final String title;
  final String titleAr;
  final String? description;
  final String? descriptionAr;
  final String? imageUrl;
  final String? linkUrl;
  final String linkType;
  final String? linkId;
  final String? badgeText;
  final String? badgeTextAr;
  final int sortOrder;
  final bool isActive;

  PlatformBanner({
    required this.id,
    required this.title,
    required this.titleAr,
    this.description,
    this.descriptionAr,
    this.imageUrl,
    this.linkUrl,
    this.linkType = 'store',
    this.linkId,
    this.badgeText,
    this.badgeTextAr,
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory PlatformBanner.fromJson(Map<String, dynamic> json) {
    return PlatformBanner(
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      titleAr: json['title_ar']?.toString() ?? json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      descriptionAr: json['description_ar']?.toString(),
      imageUrl: json['image_url']?.toString(),
      linkUrl: json['link_url']?.toString(),
      linkType: json['link_type']?.toString() ?? 'store',
      linkId: json['link_id']?.toString(),
      badgeText: json['badge_text']?.toString(),
      badgeTextAr: json['badge_text_ar']?.toString(),
      sortOrder: json['sort_order'] is int
          ? json['sort_order']
          : int.tryParse(json['sort_order']?.toString() ?? '0') ?? 0,
      isActive: json['is_active'] == true,
    );
  }
}

class PlatformBannerService {
  static Future<List<PlatformBanner>> fetch() async {
    final token = await getToken();
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/platform_banners'),
      headers: token != null ? {'Authorization': 'Bearer $token'} : {},
    );
    if (res.statusCode != 200) throw Exception('Failed to load banners');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => PlatformBanner.fromJson(e)).toList();
  }
}
