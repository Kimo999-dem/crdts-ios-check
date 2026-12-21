import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class StorePaymentMethodItem {
  final String id;
  final String name;
  final String? description;
  final String? imageUrl;
  final String? instructions;
  final String? linkUrl;
  final String? accountDetails;
  final String? usageScope;

  StorePaymentMethodItem({
    required this.id,
    required this.name,
    this.description,
    this.imageUrl,
    this.instructions,
    this.linkUrl,
    this.accountDetails,
    this.usageScope,
  });

  factory StorePaymentMethodItem.fromJson(Map<String, dynamic> json) {
    return StorePaymentMethodItem(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      imageUrl: json['image_url']?.toString(),
      instructions: json['instructions']?.toString(),
      linkUrl: json['link_url']?.toString(),
      accountDetails: json['account_details']?.toString(),
      usageScope: json['usage_scope']?.toString(),
    );
  }

  Map<String, dynamic>? get parsedAccountDetails {
    if (accountDetails == null) return null;
    try {
      final decoded = jsonDecode(accountDetails!);
      if (decoded is Map) return decoded.cast<String, dynamic>();
    } catch (_) {}
    return null;
  }
}

class MembershipSubscribeService {
  static String get _base => ApiConfig.baseUrl;

  static Future<List<StorePaymentMethodItem>> fetchPaymentMethods(
    String businessId,
  ) async {
    final res = await http.get(
      Uri.parse('$_base/public/store-payment-methods/$businessId'),
    );
    if (res.statusCode != 200)
      throw Exception('Failed to load payment methods');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => StorePaymentMethodItem.fromJson(e)).toList();
  }

  static Future<String> uploadReceipt(File file) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final uri = Uri.parse('$_base/upload');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['prefix'] = 'receipts';
    request.files.add(await http.MultipartFile.fromPath('file', file.path));
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode != 200) throw Exception('Upload failed');
    final decoded = jsonDecode(res.body);
    final url = decoded['url'];
    if (url == null) throw Exception('No url returned');
    return url.toString();
  }

  /// Starts the plan's free trial: active at once, no payment, ends after the plan's trial days. The server refuses a
  /// second trial at the same store (`trial_used`).
  static Future<Map<String, dynamic>> startTrial(String planId) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final res = await http.post(
      Uri.parse('$_base/customer-subscriptions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({'plan_id': planId, 'start_trial': true}),
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      String msg = 'membership_submit_error';
      try {
        final d = jsonDecode(res.body);
        if (d['error'] != null) msg = d['error'].toString();
      } catch (_) {}
      throw Exception(msg);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }

  static Future<Map<String, dynamic>> createSubscription({
    required String planId,
    required String paymentMethodId,
    required String senderName,
    required String senderPhone,
    required String details,
    required String receiptImageUrl,
  }) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final res = await http.post(
      Uri.parse('$_base/customer-subscriptions'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer $token',
      },
      body: jsonEncode({
        'plan_id': planId,
        'payment_method_id': paymentMethodId,
        'sender_name': senderName,
        'sender_phone': senderPhone,
        'payment_details': details,
        'receipt_image_url': receiptImageUrl,
      }),
    );
    if (res.statusCode != 200 && res.statusCode != 201) {
      String msg = 'Failed to submit';
      try {
        final d = jsonDecode(res.body);
        if (d['error'] != null) msg = d['error'].toString();
      } catch (_) {}
      throw Exception(msg);
    }
    return jsonDecode(res.body) as Map<String, dynamic>;
  }
}
