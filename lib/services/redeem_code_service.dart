import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

/// The code a store's website asked for on this customer's number («use my points / cashback / gift cards» at a
/// WooCommerce or Shopify checkout). It lives five minutes; the customer types it on the store's page.
class RedeemCodeInfo {
  final String code;
  final String businessId;
  final String businessName;
  final String? logoUrl;
  final DateTime expiresAt;

  const RedeemCodeInfo({
    required this.code,
    required this.businessId,
    required this.businessName,
    this.logoUrl,
    required this.expiresAt,
  });

  int get secondsLeft {
    final s = expiresAt.difference(DateTime.now()).inSeconds;
    return s < 0 ? 0 : s;
  }

  bool get expired => secondsLeft <= 0;

  factory RedeemCodeInfo.fromJson(Map<String, dynamic> j) => RedeemCodeInfo(
    code: j['code']?.toString() ?? '',
    businessId: j['business_id']?.toString() ?? '',
    businessName: j['business_name']?.toString() ?? '',
    logoUrl: j['logo_url']?.toString(),
    expiresAt: DateTime.now().add(Duration(seconds: (j['seconds_left'] is num) ? (j['seconds_left'] as num).toInt() : 0)),
  );
}

class RedeemCodeService {
  /// Bumped when a push about a code arrives or is tapped, so the card on the home reloads at once.
  static final ValueNotifier<int> refreshSignal = ValueNotifier<int>(0);
  static void refresh() => refreshSignal.value++;

  static Future<RedeemCodeInfo?> fetchActive() async {
    try {
      final token = await getToken();
      if (token == null) return null;
      final res = await http.get(
        Uri.parse('${ApiConfig.baseUrl}/my-wallet/redeem-code/active'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      final data = decoded is Map ? decoded['data'] : null;
      if (data is! Map) return null;
      final info = RedeemCodeInfo.fromJson(Map<String, dynamic>.from(data));
      return info.code.isEmpty || info.expired ? null : info;
    } catch (_) {
      return null;
    }
  }
}
