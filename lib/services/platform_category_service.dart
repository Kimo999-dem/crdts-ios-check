import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class PlatformCategory {
  final String id;
  final String name;
  final String nameAr;
  final String? categoryKey;
  final String? imageUrl;
  final String bgColor;
  final int sortOrder;
  final bool isActive;

  PlatformCategory({
    required this.id,
    required this.name,
    required this.nameAr,
    this.categoryKey,
    this.imageUrl,
    this.bgColor = 'bg-gray-50',
    this.sortOrder = 0,
    this.isActive = true,
  });

  factory PlatformCategory.fromJson(Map<String, dynamic> json) {
    return PlatformCategory(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      nameAr: json['name_ar']?.toString() ?? json['name']?.toString() ?? '',
      categoryKey: json['category_key']?.toString(),
      imageUrl: json['image_url']?.toString(),
      bgColor: json['bg_color']?.toString() ?? 'bg-gray-50',
      sortOrder: json['sort_order'] is int
          ? json['sort_order']
          : int.tryParse(json['sort_order']?.toString() ?? '0') ?? 0,
      isActive: json['is_active'] == true,
    );
  }
}

class PlatformCategoryService {
  static Future<List<PlatformCategory>> fetch() async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/app-platform-categories'),
    );
    if (res.statusCode != 200) throw Exception('Failed to load categories');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => PlatformCategory.fromJson(e)).toList();
  }
}
