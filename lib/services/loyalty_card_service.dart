import 'dart:convert';
import 'dart:ui' show Color;

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/token_storage.dart';

num _num(dynamic v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
Color _parseColor(String? hex) {
  final h = (hex ?? '').replaceAll('#', '').trim();
  final v = h.length == 6 ? int.tryParse('FF$h', radix: 16) : null;
  return Color(v ?? 0xFFFFE133);
}

DateTime? _date(dynamic v) =>
    v == null ? null : DateTime.tryParse('$v')?.toLocal();

/// A link a store attached to a loyalty card («مشاركة»): doing what it asks and
/// getting the store's «تم» earns [bonusStamps] extra stamps. [state] is
/// `available`, or `pending` once the customer tapped it (a refused request
/// looks the same: the customer is never told «no»).
class LoyaltyShare {
  final String id;
  final String textAr;
  final String? textEn;
  final String url;
  final int bonusStamps;
  final String state;

  const LoyaltyShare({
    required this.id,
    required this.textAr,
    this.textEn,
    required this.url,
    required this.bonusStamps,
    this.state = 'available',
  });

  bool get pending => state == 'pending';

  /// The line shown under the card, in the app's language.
  String text(bool arabic) =>
      arabic || (textEn ?? '').trim().isEmpty ? textAr : textEn!;

  factory LoyaltyShare.fromJson(Map<String, dynamic> j) => LoyaltyShare(
    id: '${j['id'] ?? ''}',
    textAr: '${j['text_ar'] ?? ''}',
    textEn: j['text_en']?.toString(),
    url: '${j['url'] ?? ''}',
    bonusStamps: _num(j['bonus_stamps']).toInt().clamp(1, 99),
    state: '${j['state'] ?? 'available'}',
  );
}

/// One loyalty program and the customer's card in it, as the server sends it
/// (`cardView` in the backend). `status` is `new` / `active` / `complete`.
class LoyaltyCard {
  final String? id;
  final String programId;
  final String storeName;
  final String? storeLogo;
  final String storeId;
  final String name;
  final String title;
  final int stampsRequired;
  final int stamps;
  final String status;
  final Color color;
  final String? stampImage;
  final String rewardLabel;
  final int rewardQuantity;
  final String? rewardImage;
  final int rewardValidDays;
  final int minHoursBetween;
  final int maxStampsPerDay;
  final int cardValidDays;
  final bool restartAfterReward;
  final DateTime? expiresAt;
  final DateTime? completedAt;
  final String? redeemCode;
  final String? redeemCodeDisplay;
  final DateTime? redeemExpiresAt;

  /// The finished card's gift already sits in the wallet's rewards.
  final bool rewardGranted;

  /// Links the store attached to this card, and the extra stamps the store has
  /// confirmed that the customer has not collected yet (the bonus circle).
  final List<LoyaltyShare> shares;
  final int bonusReady;

  const LoyaltyCard({
    this.id,
    required this.programId,
    required this.storeName,
    this.storeLogo,
    this.storeId = '',
    required this.name,
    required this.title,
    required this.stampsRequired,
    required this.stamps,
    required this.status,
    required this.color,
    this.stampImage,
    required this.rewardLabel,
    this.rewardQuantity = 1,
    this.rewardImage,
    this.rewardValidDays = 30,
    this.minHoursBetween = 0,
    this.maxStampsPerDay = 1,
    this.cardValidDays = 90,
    this.restartAfterReward = true,
    this.expiresAt,
    this.completedAt,
    this.redeemCode,
    this.redeemCodeDisplay,
    this.redeemExpiresAt,
    this.rewardGranted = false,
    this.shares = const [],
    this.bonusReady = 0,
  });

  bool get isComplete => status == 'complete';
  int get remaining => (stampsRequired - stamps).clamp(0, stampsRequired);

  /// The server keeps uploaded pictures as paths («/uploads/…»); a phone needs the whole address.
  static String? _picture(Object? value) {
    final path = value?.toString() ?? '';
    return path.isEmpty ? null : ApiConfig.assetUrl(path);
  }

  factory LoyaltyCard.fromJson(Map<String, dynamic> j) {
    final business = j['business'] is Map
        ? Map<String, dynamic>.from(j['business'] as Map)
        : <String, dynamic>{};
    final reward = j['reward'] is Map
        ? Map<String, dynamic>.from(j['reward'] as Map)
        : <String, dynamic>{};
    final rules = j['rules'] is Map
        ? Map<String, dynamic>.from(j['rules'] as Map)
        : <String, dynamic>{};
    return LoyaltyCard(
      id: j['id']?.toString(),
      programId: '${j['program_id'] ?? ''}',
      storeName: '${business['name'] ?? ''}',
      storeLogo: _picture(business['logo_url']),
      storeId: '${business['id'] ?? ''}',
      name: '${j['name'] ?? ''}',
      title: '${j['title'] ?? ''}',
      stampsRequired: _num(j['stamps_required']).toInt().clamp(1, 99),
      stamps: _num(j['stamps']).toInt(),
      status: '${j['status'] ?? 'new'}',
      color: _parseColor(j['color']?.toString()),
      stampImage: _picture(j['stamp_image_url']),
      rewardLabel: '${reward['label'] ?? ''}',
      rewardQuantity: _num(reward['quantity']).toInt().clamp(1, 999),
      rewardImage: _picture(reward['image_url']),
      rewardValidDays: _num(reward['valid_days']).toInt(),
      minHoursBetween: _num(rules['min_hours_between']).toInt(),
      maxStampsPerDay: _num(rules['max_stamps_per_day']).toInt(),
      cardValidDays: _num(rules['card_valid_days']).toInt(),
      restartAfterReward: rules['restart_after_reward'] != false,
      expiresAt: _date(j['expires_at']),
      completedAt: _date(j['completed_at']),
      redeemCode: j['redeem_code']?.toString(),
      redeemCodeDisplay: j['redeem_code_display']?.toString(),
      redeemExpiresAt: _date(j['redeem_expires_at']),
      rewardGranted: j['reward_granted'] == true,
      shares: j['shares'] is List
          ? (j['shares'] as List)
                .whereType<Map>()
                .map((e) => LoyaltyShare.fromJson(Map<String, dynamic>.from(e)))
                .where((s) => s.id.isNotEmpty && s.url.isNotEmpty)
                .toList()
          : const [],
      bonusReady: _num(j['bonus_ready']).toInt(),
    );
  }
}

/// What the server decided about a scanned visit code.
enum ScanOutcome { stamped, alreadyCounted, error }

class ScanResult {
  final ScanOutcome outcome;
  final LoyaltyCard? card;
  final bool completed;
  final int stampNumber;

  /// Extra stamps collected by this scan (the bonus circle), 0 for a visit.
  final int bonus;

  /// Server error code (`invalid_code`, `program_ended`, …) when [outcome] is
  /// [ScanOutcome.error].
  final String? error;
  final DateTime? nextStampAt;

  const ScanResult({
    required this.outcome,
    this.card,
    this.completed = false,
    this.stampNumber = 0,
    this.bonus = 0,
    this.error,
    this.nextStampAt,
  });
}

/// Result of asking for the reward code of a complete card.
class RedeemResult {
  final LoyaltyCard? card;
  final String? error;
  const RedeemResult({this.card, this.error});
  bool get ok => card != null;
}

/// The QR the customer shows the cashier, and when it stops working.
class LoyaltyPass {
  final String code;
  final DateTime expiresAt;
  const LoyaltyPass({required this.code, required this.expiresAt});
}

class LoyaltyCardService {
  static String get _base => ApiConfig.baseUrl;

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Map<String, dynamic> _body(http.Response res) {
    try {
      final decoded = jsonDecode(utf8.decode(res.bodyBytes));
      return decoded is Map ? Map<String, dynamic>.from(decoded) : {};
    } catch (_) {
      return {};
    }
  }

  /// The customer's cards, plus stores' running programs not started yet.
  /// Returns null when the request itself failed so the screen can offer a retry.
  static Future<List<LoyaltyCard>?> myCards() async {
    try {
      final res = await http.get(
        Uri.parse('$_base/my-wallet/loyalty-cards'),
        headers: await _headers(),
      );
      if (res.statusCode != 200) return null;
      final data = _body(res)['data'];
      if (data is! List) return const [];
      return data
          .whereType<Map>()
          .map((e) => LoyaltyCard.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (_) {
      return null;
    }
  }

  /// The cards a store offers this customer (the list already limits itself to
  /// stores they ordered from). Empty when the request fails.
  static Future<List<LoyaltyCard>> cardsForStore(String? businessId) async {
    if (businessId == null || businessId.isEmpty) return const [];
    final all = await myCards() ?? const <LoyaltyCard>[];
    return all.where((c) => c.storeId == businessId).toList();
  }

  /// The customer's own QR for the cashier: it names them, is good for a couple of minutes, and the cashier
  /// scans it at the till (the dashboard's cashier tab) to take the stamp. Null when the request fails.
  static Future<LoyaltyPass?> pass() async {
    try {
      final res = await http.get(
        Uri.parse('$_base/my-wallet/loyalty-cards/pass'),
        headers: await _headers(),
      );
      if (res.statusCode != 200) return null;
      final body = _body(res);
      final code = '${body['code'] ?? ''}';
      if (code.isEmpty) return null;
      return LoyaltyPass(
        code: code,
        expiresAt: _date(body['expires_at']) ??
            DateTime.now().add(const Duration(minutes: 2)),
      );
    } catch (_) {
      return null;
    }
  }

  /// Sends a scanned store code. A repeat inside the program's gap comes back
  /// as 409 `already_counted`, which is a normal outcome, not a failure.
  ///
  /// With [bonus] the code only collects the extra stamps a store confirmed
  /// (the bonus circle); no visit stamp is taken.
  static Future<ScanResult> scan(String code, {bool bonus = false}) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-wallet/loyalty-cards/scan'),
        headers: await _headers(),
        body: jsonEncode({'code': code.trim(), if (bonus) 'bonus': true}),
      );
      final body = _body(res);
      final cardJson = body['card'];
      final card = cardJson is Map
          ? LoyaltyCard.fromJson(Map<String, dynamic>.from(cardJson))
          : null;
      if (res.statusCode == 200 && body['status'] == 'stamped') {
        return ScanResult(
          outcome: ScanOutcome.stamped,
          card: card,
          completed: body['completed'] == true,
          stampNumber: _num(body['stamp_number']).toInt(),
          bonus: _num(body['bonus']).toInt(),
        );
      }
      final err = '${body['error'] ?? 'failed'}';
      if (err == 'already_counted') {
        return ScanResult(
          outcome: ScanOutcome.alreadyCounted,
          card: card,
          error: err,
          nextStampAt: _date(body['next_stamp_at']),
        );
      }
      return ScanResult(outcome: ScanOutcome.error, card: card, error: err);
    } catch (_) {
      return const ScanResult(outcome: ScanOutcome.error, error: 'failed');
    }
  }

  /// Tells the store the customer tapped a share's link (the store sees the
  /// request and decides). The link itself is opened by the caller; this never
  /// throws, because a failed request must not stop the customer from going.
  static Future<bool> openShare(String shareId) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-wallet/loyalty-shares/$shareId/click'),
        headers: await _headers(),
        body: jsonEncode(const {}),
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// Asks for the cashier code of a complete card.
  static Future<RedeemResult> redeem(String cardId) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-wallet/loyalty-cards/$cardId/redeem'),
        headers: await _headers(),
        body: jsonEncode(const {}),
      );
      final body = _body(res);
      if (res.statusCode == 200 && body['card'] is Map) {
        return RedeemResult(
          card: LoyaltyCard.fromJson(
            Map<String, dynamic>.from(body['card'] as Map),
          ),
        );
      }
      return RedeemResult(error: '${body['error'] ?? 'failed'}');
    } catch (_) {
      return const RedeemResult(error: 'failed');
    }
  }
}
