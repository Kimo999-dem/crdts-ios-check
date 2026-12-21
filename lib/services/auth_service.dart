import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';
import 'notification_service.dart';

/// Auth calls used to hang forever when the network stalled, which left the
/// user staring at a dead button. Every request now gives up after this.
const Duration kAuthRequestTimeout = Duration(seconds: 20);

class AuthResult {
  final String userId;
  final String phone;
  final String token;
  final bool phoneVerified;

  AuthResult({
    required this.userId,
    required this.phone,
    required this.token,
    this.phoneVerified = false,
  });
}

class AuthService {
  static Future<AuthResult> register({
    required String name,
    required String phone,
  }) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/auth/register'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'name': name,
            'phone': phone,
            'signup_type': 'customer',
          }),
        )
        .timeout(kAuthRequestTimeout);

    if (res.statusCode == 201) {
      final data = jsonDecode(res.body);
      await saveToken(data['token']);
      await saveUserId(data['user']['id']);
      NotificationService.syncLocale();
      return AuthResult(
        userId: data['user']['id'],
        phone: data['user']['phone']?.toString() ?? phone,
        token: data['token'],
        phoneVerified: (data['user']['phone_verified'] ?? 0) == 1,
      );
    } else if (res.statusCode == 409) {
      throw Exception('رقم الهاتف مسجل بالفعل');
    } else {
      throw Exception('فشل إنشاء الحساب');
    }
  }

  static Future<AuthResult> login({required String phone}) async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/auth/login'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({'phone': phone}),
        )
        .timeout(kAuthRequestTimeout);

    if (res.statusCode == 200) {
      final data = jsonDecode(res.body);
      await saveToken(data['token']);
      await saveUserId(data['user']['id']);
      NotificationService.syncLocale();
      return AuthResult(
        userId: data['user']['id'],
        phone: data['user']['phone']?.toString() ?? phone,
        token: data['token'],
        phoneVerified: (data['user']['phone_verified'] ?? 0) == 1,
      );
    } else {
      throw Exception('رقم الهاتف أو كلمة المرور غير صحيحة');
    }
  }

  /// Only a plain customer account may sign in through the reviewers' door.
  static bool isCustomerOnly(List<String> roles) =>
      roles.contains('customer') &&
      !roles.any(
        (r) => const {'admin', 'super_admin', 'platform_admin', 'staff'}.contains(r),
      );

  static Future<Map<String, String>> _authHeaders() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<bool> sendOtp() async {
    final res = await http
        .post(
          Uri.parse('${ApiConfig.baseUrl}/auth/send-otp'),
          headers: await _authHeaders(),
        )
        .timeout(kAuthRequestTimeout);
    return res.statusCode == 200;
  }

  static Future<bool> verifyOtp(String code) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/verify-otp'),
      headers: await _authHeaders(),
      body: jsonEncode({'code': code}),
    );
    if (res.statusCode == 200) return true;
    final data = jsonDecode(res.body);
    throw Exception(data['error']?.toString() ?? 'كود غير صحيح');
  }

  static Future<bool> requestPhoneChange(
    String newPhone, {
    String? country,
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/change-phone/request'),
      headers: await _authHeaders(),
      body: jsonEncode({
        'new_phone': newPhone,
        if (country != null && country.isNotEmpty) 'country': country,
      }),
    );
    if (res.statusCode == 200) return true;
    final data = jsonDecode(res.body);
    throw Exception(data['error']?.toString() ?? 'فشل إرسال الكود');
  }

  static Future<bool> confirmPhoneChange(
    String newPhone,
    String code, {
    String? country,
  }) async {
    final res = await http.post(
      Uri.parse('${ApiConfig.baseUrl}/auth/change-phone/confirm'),
      headers: await _authHeaders(),
      body: jsonEncode({
        'new_phone': newPhone,
        'code': code,
        if (country != null && country.isNotEmpty) 'country': country,
      }),
    );
    if (res.statusCode == 200) return true;
    final data = jsonDecode(res.body);
    throw Exception(data['error']?.toString() ?? 'كود غير صحيح');
  }
}
