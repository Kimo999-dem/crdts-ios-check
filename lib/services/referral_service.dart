import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

/// سجل الإحالات — يسجّل مشاركة رابط إحالة منتج، ويقرأ سجل إحالات المستخدم.
class ReferralService {
  static String get _base => ApiConfig.baseUrl;

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {if (token != null) 'Authorization': 'Bearer $token'};
  }

  /// يُسجِّل إحالة على منتج (الباك إند يزيل التكرار: إحالة واحدة لكل
  /// مستخدم/منتج) ويرجّع كود الإحالة الخاص بالمنتج، وإلا null.
  static Future<String?> recordProductShare(String productId) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-referrals/share'),
        headers: {...await _headers(), 'Content-Type': 'application/json'},
        body: jsonEncode({'product_id': productId}),
      );
      if (res.statusCode != 200 && res.statusCode != 201) return null;
      final decoded = jsonDecode(res.body);
      if (decoded is Map) {
        final code = decoded['code']?.toString() ?? '';
        return code.isNotEmpty ? code : null;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// كود العميل نفسه للمنتج ده (يظهر في مربع الإحالة في صفحة المنتج). مش بيتحسب
  /// مشاركة لحد ما العميل يشارك فعلاً. null لو مش مسجّل دخول أو الإحالة مقفولة.
  static Future<String?> myProductCode(String productId) async {
    try {
      final headers = await _headers();
      if (!headers.containsKey('Authorization')) return null;
      final res = await http.get(
        Uri.parse('$_base/my-referrals/code?product_id=${Uri.encodeQueryComponent(productId)}'),
        headers: headers,
      );
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      final code = decoded is Map ? (decoded['code']?.toString() ?? '') : '';
      return code.isEmpty ? null : code;
    } catch (_) {
      return null;
    }
  }

  /// سجل إحالات المستخدم — لكل عنصر: المنتج (صورة + اسم) والمتجر (شعار + اسم).
  static Future<List<Map<String, dynamic>>> myReferrals() async {
    try {
      final res = await http.get(
        Uri.parse('$_base/my-wallet/referrals'),
        headers: await _headers(),
      );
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
