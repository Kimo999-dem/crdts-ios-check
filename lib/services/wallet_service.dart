import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

/// Outcome of a game-gift collect attempt. `already` means the server refused
/// a second mint (UNIQUE play_id on the claim) — the gift exists, so the UI
/// just refreshes to its real state instead of showing an error.
enum ClaimOutcome { ok, already, failed }

class WalletService {
  static String get _base => ApiConfig.baseUrl;

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {if (token != null) 'Authorization': 'Bearer $token'};
  }

  static Future<Map<String, dynamic>> summary() async {
    try {
      final res = await http.get(
        Uri.parse('$_base/my-wallet/summary'),
        headers: await _headers(),
      );
      if (res.statusCode != 200) return {};
      final decoded = jsonDecode(res.body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : {};
    } catch (_) {
      return {};
    }
  }

  static Future<List<Map<String, dynamic>>> _list(String path) async {
    try {
      final res = await http.get(
        Uri.parse('$_base$path'),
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

  /// One store's points movements, signed (+ earned / − spent), newest first.
  static Future<List<Map<String, dynamic>>> pointsHistory(String businessId) =>
      _list('/my-wallet/points/$businessId/history');

  /// One store's cashback movements, signed (+ earned / − spent).
  static Future<List<Map<String, dynamic>>> cashbackHistory(
    String businessId,
  ) => _list('/my-wallet/cashback/$businessId/history');

  /// The card's usage log: orders that spent part of it, newest first.
  static Future<List<Map<String, dynamic>>> giftCardHistory(String cardId) =>
      _list('/my-wallet/gift-cards/$cardId/history');

  /// The CRDTS account name behind [phone], or an error code
  /// (`recipient_not_found` / `recipient_is_self`) in `error`.
  static Future<Map<String, dynamic>> giftCardRecipient(String phone) async {
    try {
      final res = await http.get(
        Uri.parse(
          '$_base/my-wallet/gift-cards/recipient',
        ).replace(queryParameters: {'phone': phone}),
        headers: await _headers(),
      );
      final decoded = jsonDecode(res.body);
      final body = decoded is Map ? Map<String, dynamic>.from(decoded) : {};
      if (res.statusCode == 200) return {'name': body['name'] ?? ''};
      return {'error': body['error'] ?? 'failed'};
    } catch (_) {
      return {'error': 'failed'};
    }
  }

  /// Moves an unused card to the account behind [phone]. Returns null on
  /// success, otherwise the server's error code.
  static Future<String?> transferGiftCard(
    String cardId, {
    required String phone,
    String? message,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-wallet/gift-cards/$cardId/transfer'),
        headers: {...await _headers(), 'Content-Type': 'application/json'},
        body: jsonEncode({'phone': phone, 'message': message}),
      );
      if (res.statusCode == 200) return null;
      final decoded = jsonDecode(res.body);
      return decoded is Map ? '${decoded['error'] ?? 'failed'}' : 'failed';
    } catch (_) {
      return 'failed';
    }
  }

  static Future<Map<String, dynamic>?> rewardPrompts() async {
    try {
      final res = await http.get(
        Uri.parse('$_base/my-reward-prompts'),
        headers: await _headers(),
      );
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      return decoded is Map ? Map<String, dynamic>.from(decoded) : null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> voucherGiftPreview(
    String businessId,
    double subtotal, {
    List<Map<String, dynamic>> items = const [],
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/automation/voucher-preview'),
        headers: {...await _headers(), 'Content-Type': 'application/json'},
        body: jsonEncode({
          'business_id': businessId,
          'subtotal': subtotal,
          'items': items,
        }),
      );
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List<dynamic> data = decoded is Map ? (decoded['data'] ?? []) : [];
      return data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  /// What of the customer's is going to end (reward validity), soonest first.
  static Future<List<Map<String, dynamic>>> expiring() =>
      _list('/my-wallet/expiring');

  static Future<List<Map<String, dynamic>>> points() =>
      _list('/my-wallet/points');
  static Future<List<Map<String, dynamic>>> cashback() =>
      _list('/my-wallet/cashback');
  /// The vouchers the customer can still pick. With [all] the ones they have already used come too (the wallet
  /// screen's «مستخدم» tab): using a voucher takes it out of the plain list.
  static Future<List<Map<String, dynamic>>> vouchers({bool all = false}) =>
      _list(all ? '/my-wallet/vouchers?scope=all' : '/my-wallet/vouchers');
  static Future<List<Map<String, dynamic>>> giftCards() =>
      _list('/my-wallet/gift-cards');
  static Future<List<Map<String, dynamic>>> rewards() =>
      _list('/my-wallet/rewards');

  /// Preview ALL auto-applied rewards for a cart (returns list and aggregate totals).
  /// Returns { rewards: List, totalDiscount, totalCashback, freeShippingApplied } or null.
  static Future<Map<String, dynamic>?> rewardPreview({
    required String businessId,
    required double subtotal,
    required List<Map<String, dynamic>> items,
    double shippingFee = 0,
    String? customerId,
  }) async {
    try {
      final body = jsonEncode({
        'business_id': businessId,
        'subtotal': subtotal,
        'shipping_fee': shippingFee,
        'customer_id': customerId,
        'items': items,
      });
      final res = await http.post(
        Uri.parse('$_base/rewards/preview'),
        headers: {...await _headers(), 'Content-Type': 'application/json'},
        body: body,
      );
      if (res.statusCode != 200) return null;
      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> loyaltyTiers() =>
      _list('/my-wallet/loyalty-tiers');
  static Future<List<Map<String, dynamic>>> gameGifts() =>
      _list('/my-wallet/game-gifts');

  /// Create a cashback redemption code for later use at the POS.
  /// Returns the created record (with `code`), the server's refusal (with
  /// `error`), or null when it couldn't be reached.
  static Future<Map<String, dynamic>?> createCashbackRedemption(
    String businessId,
    double amount,
  ) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-wallet/cashback/redeem-code'),
        headers: {...await _headers(), 'Content-Type': 'application/json'},
        body: jsonEncode({'business_id': businessId, 'amount': amount}),
      );
      final decoded = jsonDecode(res.body);
      return decoded is Map ? decoded.cast<String, dynamic>() : null;
    } catch (_) {
      return null;
    }
  }

  /// Create ONE pay code packing a whole selection (points + cashback +
  /// vouchers + rewards) for a single POS scan. Returns the created record
  /// ({code, expires_at, ...}) or null on failure (e.g. over a cap).
  static Future<Map<String, dynamic>?> createPayCode({
    required String businessId,
    int points = 0,
    double cashback = 0,
    List<String> voucherIds = const [],
    List<String> customerRewardIds = const [],
    List<String> giftCardIds = const [],
    List<String> gameGiftIds = const [],
    bool network = false,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-wallet/pay-code'),
        headers: {...await _headers(), 'Content-Type': 'application/json'},
        body: jsonEncode({
          'business_id': businessId,
          'points': points,
          'cashback': cashback,
          'voucher_ids': voucherIds,
          'customer_reward_ids': customerRewardIds,
          'gift_card_ids': giftCardIds,
          'game_gift_ids': gameGiftIds,
          if (network) 'network': true,
        }),
      );
      if (res.statusCode != 201) return null;
      final decoded = jsonDecode(res.body);
      if (decoded is! Map) return null;
      return Map<String, dynamic>.from(decoded);
    } catch (_) {
      return null;
    }
  }

  /// Claim a game gift; returns the outcome so the caller can toast only on a
  /// fresh collect and still refresh when it was already claimed elsewhere.
  static Future<ClaimOutcome> claimGameGift(String playId) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-wallet/game-gifts/$playId/claim'),
        headers: await _headers(),
      );
      if (res.statusCode == 200) return ClaimOutcome.ok;
      if (res.statusCode == 409) {
        try {
          final body = jsonDecode(res.body);
          if (body is Map && body['already_claimed'] == true) {
            return ClaimOutcome.already;
          }
        } catch (_) {}
      }
      return ClaimOutcome.failed;
    } catch (_) {
      return ClaimOutcome.failed;
    }
  }

  /// Fetch available rewards for a business (shows enjoy/used status per reward).
  static Future<List<Map<String, dynamic>>> availableRewards(
    String businessId,
  ) async {
    try {
      final res = await http.get(
        Uri.parse('$_base/customer-rewards/available?business_id=$businessId'),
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

  /// Enjoy a reward (customer opts in to receive it on future orders).
  /// NOTE: the route is /customer-rewards/:id/enjoy — the old path
  /// /rewards/:id/enjoy never existed and answered 404, so every tap
  /// silently did nothing server-side (23× 404 in the backend log).
  static Future<Map<String, dynamic>?> enjoyReward(String rewardId) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/customer-rewards/$rewardId/enjoy'),
        headers: await _headers(),
      );
      if (res.statusCode == 200) return jsonDecode(res.body);
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Fetch rewards the customer has enjoyed/activated.
  static Future<List<Map<String, dynamic>>> myEnjoyedRewards({
    String? status,
  }) async {
    try {
      String url = '$_base/my-enjoyed-rewards';
      if (status != null) url += '?status=$status';
      final res = await http.get(Uri.parse(url), headers: await _headers());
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

  static double toDouble(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;
  static int toInt(dynamic v) =>
      v is num ? v.toInt() : int.tryParse(v?.toString() ?? '') ?? 0;

  /// A gift card can only be packed into a pay code — or offered to the
  /// customer as a scannable QR — while it can actually pay: the row is
  /// active, not redeemed, still has a remaining balance and is not expired.
  ///
  /// This mirrors the SQL guard in `customerPaycodesController.create`
  /// (`status IS NULL OR status = 'active'`, `is_redeemed = 0`,
  /// `remaining_value > 0`, `expires_at IS NULL OR expires_at > NOW()`) so the
  /// app never offers a card the backend would reject with a 400.
  static bool isUsableGiftCard(Map<String, dynamic> card) {
    final status = (card['status']?.toString() ?? '').trim().toLowerCase();
    if (status.isNotEmpty && status != 'active') return false;

    final redeemed = card['is_redeemed'];
    if (redeemed == 1 || redeemed == true || redeemed == '1') return false;

    final remaining = toDouble(card['remaining_value'] ?? card['amount']);
    if (remaining <= 0) return false;

    final expiresAt = card['expires_at']?.toString() ?? '';
    if (expiresAt.isNotEmpty) {
      final expiry = DateTime.tryParse(expiresAt);
      if (expiry != null && !expiry.isAfter(DateTime.now())) return false;
    }
    return true;
  }
}
