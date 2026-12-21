import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';
import 'store_service.dart';

class RecentVisit {
  final String businessId;
  final String name;
  final String? logoUrl;
  final String? coverUrl;
  final int visitCount;
  final String? category;

  RecentVisit({
    required this.businessId,
    required this.name,
    this.logoUrl,
    this.coverUrl,
    this.visitCount = 0,
    this.category,
  });

  factory RecentVisit.fromJson(Map<String, dynamic> json) {
    return RecentVisit(
      businessId: json['business_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      logoUrl: json['logo_url']?.toString(),
      coverUrl: json['cover_url']?.toString(),
      visitCount: json['visit_count'] is int
          ? json['visit_count'] as int
          : int.tryParse(json['visit_count']?.toString() ?? '0') ?? 0,
      category: json['category']?.toString(),
    );
  }

  StoreItem toStoreItem() => StoreItem(
    id: businessId,
    name: name,
    logoUrl: logoUrl,
    coverUrl: coverUrl,
    category: category,
  );
}

class RecentVisitService {
  static Future<List<RecentVisit>> fetch({int limit = 50}) async {
    try {
      final token = await getToken();
      if (token == null) return [];
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/my-recent-visits?limit=$limit'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List<dynamic> data = decoded is Map ? (decoded['data'] ?? []) : [];
      return data
          .map((e) => RecentVisit.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList();
    } catch (_) {
      return [];
    }
  }
}
