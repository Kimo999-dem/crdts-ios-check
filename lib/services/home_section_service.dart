import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class HomeSection {
  final String id;
  final String? sectionKey;
  final String sectionType;
  final String? title;
  final String? titleAr;
  final String? subtitle;
  final String? subtitleAr;
  final String? icon;
  final String? bgType;
  final String? bgValue;
  final int sortOrder;
  final bool isActive;
  final Map<String, dynamic> config;

  HomeSection({
    required this.id,
    this.sectionKey,
    required this.sectionType,
    this.title,
    this.titleAr,
    this.subtitle,
    this.subtitleAr,
    this.icon,
    this.bgType,
    this.bgValue,
    this.sortOrder = 0,
    this.isActive = true,
    this.config = const {},
  });

  factory HomeSection.fromJson(Map<String, dynamic> json) {
    dynamic rawConfig = json['config'];
    Map<String, dynamic> parsedConfig = {};
    if (rawConfig is String && rawConfig.isNotEmpty) {
      try {
        parsedConfig = jsonDecode(rawConfig);
      } catch (_) {}
    } else if (rawConfig is Map) {
      parsedConfig = Map<String, dynamic>.from(rawConfig);
    }
    return HomeSection(
      id: json['id']?.toString() ?? '',
      sectionKey: json['section_key']?.toString(),
      sectionType: json['section_type']?.toString() ?? 'banners',
      title: json['title']?.toString(),
      titleAr: json['title_ar']?.toString(),
      subtitle: json['subtitle']?.toString(),
      subtitleAr: json['subtitle_ar']?.toString(),
      icon: json['icon']?.toString(),
      bgType: json['bg_type']?.toString(),
      bgValue: json['bg_value']?.toString(),
      sortOrder: json['sort_order'] is int
          ? json['sort_order']
          : int.tryParse(json['sort_order']?.toString() ?? '0') ?? 0,
      isActive: json['is_active'] == true || json['is_active'] == 1,
      config: parsedConfig,
    );
  }

  String displayTitle(bool isAr) {
    if (isAr && titleAr != null && titleAr!.isNotEmpty) return titleAr!;
    if (title != null && title!.isNotEmpty) return title!;
    return '';
  }

  String? displaySubtitle(bool isAr) {
    if (isAr && subtitleAr != null && subtitleAr!.isNotEmpty) return subtitleAr;
    if (subtitle != null && subtitle!.isNotEmpty) return subtitle;
    return null;
  }
}

class HomeSectionService {
  static Future<List<HomeSection>> fetch() async {
    final token = await getToken();
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/home_sections?order=sort_order:asc'),
      headers: token != null ? {'Authorization': 'Bearer $token'} : {},
    );
    if (res.statusCode != 200) throw Exception('Failed to load home sections');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data
        .map((e) => HomeSection.fromJson(e))
        .where((s) => s.isActive)
        .toList();
  }
}
