import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class ProfileService {
  static Future<void> updateProfile({
    required String name,
    String? phone,
    String? avatarUrl,
    String? address,
    String? street,
    String? houseNumber,
    String? landmark,
    double? latitude,
    double? longitude,
    String? governorate,
    String? country,
    String? birthday,
    String? bio,
    String? interests,
  }) async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/update-profile'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'name': name,
        'phone': phone,
        'avatar_url': avatarUrl,
        'address': address,
        'street': street,
        'house_number': houseNumber,
        'landmark': landmark,
        'latitude': latitude,
        'longitude': longitude,
        'governorate': governorate,
        'country': country,
        'birthday': birthday,
        'bio': bio,
        'interests': interests,
      }),
    );

    if (res.statusCode != 200) {
      throw Exception('فشل تحديث الملف الشخصي');
    }
  }

  static Future<Map<String, dynamic>?> getProfile() async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    // Never hang the startup path on a stalled connection: package:http has
    // no default timeout, so a blackholed SYN would freeze the splash screen
    // forever with no error and no navigation.
    final res = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/auth/me'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    }
    if (res.statusCode == 404) return null;
    throw Exception('فشل تحميل الملف الشخصي');
  }

  /// The four profile-completion steps (25% each) with the percentage, the
  /// steps that are still missing and the reward that was already granted.
  ///
  /// The reward always comes from ONE store — the customer's first store.
  static Future<Map<String, dynamic>?> getProfileCompletion() async {
    final token = await getToken();
    if (token == null) throw Exception('Not authenticated');

    final res = await http
        .get(
          Uri.parse('${ApiConfig.baseUrl}/auth/profile-completion'),
          headers: {'Authorization': 'Bearer $token'},
        )
        .timeout(const Duration(seconds: 15));

    if (res.statusCode == 200) {
      final decoded = jsonDecode(res.body);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
      return null;
    }
    throw Exception('فشل تحميل نسبة إكمال البروفايل');
  }
}
