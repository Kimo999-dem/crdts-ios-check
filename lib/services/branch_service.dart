import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class BranchService {
  static String get _base => ApiConfig.baseUrl;

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {if (token != null) 'Authorization': 'Bearer $token'};
  }

  /// Fetch the branches of a specific business (the one being shopped at).
  /// We pass `business_id` as a query param because the generic CRUD requires a
  /// business context and a customer's auth token has no `business_id` of its own.
  static Future<List<Map<String, dynamic>>> fetchForBusiness(
    String businessId,
  ) async {
    try {
      final uri = Uri.parse(
        '$_base/branches',
      ).replace(queryParameters: {'business_id': businessId});
      final res = await http.get(uri, headers: await _headers());
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List<dynamic> data = decoded is Map
          ? (decoded['data'] ?? [])
          : (decoded is List ? decoded : []);
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }
}
