import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/token_storage.dart';

/// The terms of a partner deal as a customer needs them (no codes, orders or commissions).
class PartnerDealTerms {
  final double min;
  final String type; // percent | fixed | gift
  final double value;
  final double cap;
  final int valid; // days the reward stays usable
  final String channel;
  final String? gift;

  /// How many rewards one customer can earn from the deal («الحد لكل عميل»); 0 = no limit set.
  final int per;

  const PartnerDealTerms({
    required this.min,
    required this.type,
    required this.value,
    required this.cap,
    required this.valid,
    required this.channel,
    this.gift,
    this.per = 0,
  });

  factory PartnerDealTerms.fromJson(Map<String, dynamic> j) => PartnerDealTerms(
    min: _num(j['min']),
    type: j['type']?.toString() ?? 'percent',
    value: _num(j['value']),
    cap: _num(j['cap']),
    valid: _num(j['valid']).round(),
    channel: j['channel']?.toString() ?? '',
    gift: j['gift']?.toString(),
    per: _num(j['per']).round(),
  );

  /// «مرة واحدة لكل عميل» / «٣ مرات لكل عميل», or null when the deal sets no per-customer limit.
  String? perCustomer(bool isAr) {
    if (per <= 0) return null;
    if (!isAr)
      return per == 1 ? 'Once per customer' : '$per times per customer';
    final n = _arDigits('$per');
    return per == 1
        ? 'مرة واحدة لكل عميل'
        : per == 2
        ? 'مرتين لكل عميل'
        : '$n مرات لكل عميل';
  }

  /// «خصم ١٥٪» / «خصم ٥٠ ج.م» / the gift's name.
  String reward(bool isAr) {
    final v = _clean(value);
    switch (type) {
      case 'fixed':
        return isAr ? 'خصم $v ج.م' : '$v EGP off';
      case 'gift':
        return (gift ?? '').isNotEmpty ? gift! : (isAr ? 'هدية' : 'A gift');
      default:
        return isAr ? 'خصم $v٪' : '$v% off';
    }
  }
}

/// Names of the products / offers a deal is about (empty = the whole order).
class DealScope {
  final List<String> buy;
  final List<String> reward;

  /// The ids behind the names of the buying side, to count how much of a cart the deal covers.
  final List<String> buyProductIds;
  final List<String> buyOfferIds;
  const DealScope({
    this.buy = const [],
    this.reward = const [],
    this.buyProductIds = const [],
    this.buyOfferIds = const [],
  });

  bool get buyAll => buyProductIds.isEmpty && buyOfferIds.isEmpty;

  static List<String> _ids(dynamic v, String key) {
    if (v is! Map) return const [];
    return [
      for (final e in (v[key] is List ? v[key] as List : const []))
        if (e is Map && (e['id']?.toString() ?? '').isNotEmpty)
          e['id'].toString(),
    ];
  }

  static List<String> _names(dynamic v) {
    if (v is! Map) return const [];
    return [
      for (final k in const ['products', 'offers'])
        for (final e in (v[k] is List ? v[k] as List : const []))
          if (e is Map && (e['name']?.toString() ?? '').isNotEmpty)
            e['name'].toString(),
    ];
  }

  factory DealScope.fromJson(dynamic j) => j is Map
      ? DealScope(
          buy: _names(j['buy']),
          reward: _names(j['reward']),
          buyProductIds: _ids(j['buy'], 'products'),
          buyOfferIds: _ids(j['buy'], 'offers'),
        )
      : const DealScope();
}

class PartnerDeal {
  final String campaignId;

  /// The partnership both stores belong to: its page is opened with it.
  final String pairId;

  /// 'earn': a customer buys at THIS store and uses the reward at the partner. 'use': the reward earned at the
  /// partner is used at this store.
  final String role;
  final String partnerId;
  final String partnerName;
  final String? partnerLogo;
  final String? partnerSlug;
  final String? partnerCategory;
  final PartnerDealTerms terms;
  final DealScope scope;
  final DateTime? endsAt;

  /// How many rewards the signed-in customer already earned from this deal (the server counts them).
  final int earnedByMe;

  const PartnerDeal({
    required this.campaignId,
    this.pairId = '',
    this.role = 'earn',
    required this.partnerId,
    required this.partnerName,
    this.partnerLogo,
    this.partnerSlug,
    this.partnerCategory,
    required this.terms,
    this.scope = const DealScope(),
    this.endsAt,
    this.earnedByMe = 0,
  });

  bool get usedHere => role == 'use';

  /// The customer already earned as many rewards as the deal allows each customer: no more come from it.
  bool get limitReached => terms.per > 0 && earnedByMe >= terms.per;

  factory PartnerDeal.fromJson(Map<String, dynamic> j) {
    final p = Map<String, dynamic>.from(j['partner'] as Map? ?? const {});
    return PartnerDeal(
      campaignId: j['campaign_id']?.toString() ?? '',
      pairId: j['pair_id']?.toString() ?? '',
      role: j['role']?.toString() == 'use' ? 'use' : 'earn',
      partnerId: p['id']?.toString() ?? '',
      partnerName: p['name']?.toString() ?? '',
      partnerLogo: p['logo_url']?.toString(),
      partnerSlug: p['slug']?.toString(),
      partnerCategory: p['category']?.toString(),
      terms: PartnerDealTerms.fromJson(
        Map<String, dynamic>.from(j['terms'] as Map? ?? const {}),
      ),
      scope: DealScope.fromJson(j['scope']),
      endsAt: DateTime.tryParse(j['ends_at']?.toString() ?? ''),
      earnedByMe: _num(j['earned_by_me']).round(),
    );
  }
}

/// The «شراكات كريدتس» card on a store's page: live deals where a customer buys at this store and uses the
/// reward at a partner. Public, so it works before sign-in; any failure just means no card.
class PartnerDealService {
  PartnerDealService._();

  static Future<List<PartnerDeal>> fetchForStore(String businessId) async {
    try {
      // Signed in, the answer also says how many rewards this customer already earned from each deal.
      final token = await getToken();
      final res = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/partner-deals/public/$businessId'),
            headers: token == null ? null : {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200) return const [];
      final body = jsonDecode(res.body);
      final list = body is Map ? (body['data'] as List? ?? const []) : const [];
      return [
            for (final e in list)
              if (e is Map) PartnerDeal.fromJson(Map<String, dynamic>.from(e)),
          ]
          .where((d) => d.partnerId.isNotEmpty && d.partnerName.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}

double _num(dynamic v) =>
    v is num ? v.toDouble() : double.tryParse('${v ?? ''}') ?? 0;

String _arDigits(String s) =>
    s.replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]);

String _clean(double v) =>
    v == v.roundToDouble() ? v.round().toString() : v.toString();
