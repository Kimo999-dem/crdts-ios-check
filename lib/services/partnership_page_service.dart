import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../config/token_storage.dart';
import '../shared/arabic_digits.dart';
import 'partner_deal_service.dart';

/// A store as the partnership pages show it.
class PartnerStoreRef {
  final String id;
  final String name;
  final String? logoUrl;
  final String? slug;
  const PartnerStoreRef({
    required this.id,
    required this.name,
    this.logoUrl,
    this.slug,
  });

  factory PartnerStoreRef.fromJson(dynamic j) {
    final m = j is Map ? j : const {};
    return PartnerStoreRef(
      id: m['id']?.toString() ?? '',
      name: m['name']?.toString() ?? '',
      logoUrl: m['logo_url']?.toString(),
      slug: m['slug']?.toString(),
    );
  }
}

/// One campaign of a partnership: its card on the partnership page and everything on its own page.
class PartnerCampaignCard {
  final String id;
  final int number;
  final PartnerDealTerms terms;
  final DealScope scope;
  final String? imageUrl;
  final String? bannerUrl;
  final PartnerStoreRef from;
  final PartnerStoreRef to;
  final DateTime? endsAt;
  final List<String> branches;
  final String? shareUrl;

  /// How many rewards the signed-in customer already earned from this campaign.
  final int earnedByMe;

  const PartnerCampaignCard({
    required this.id,
    required this.number,
    required this.terms,
    required this.scope,
    required this.from,
    required this.to,
    this.imageUrl,
    this.bannerUrl,
    this.endsAt,
    this.branches = const [],
    this.shareUrl,
    this.earnedByMe = 0,
  });

  bool get isGift => terms.type == 'gift';

  /// The customer already earned as many rewards as the campaign allows each customer.
  bool get limitReached => terms.per > 0 && earnedByMe >= terms.per;

  factory PartnerCampaignCard.fromJson(Map<String, dynamic> j) =>
      PartnerCampaignCard(
        id: j['id']?.toString() ?? '',
        number: int.tryParse('${j['number'] ?? 1}') ?? 1,
        terms: PartnerDealTerms.fromJson(
          Map<String, dynamic>.from(j['terms'] as Map? ?? const {}),
        ),
        scope: DealScope.fromJson(j['scope']),
        imageUrl: j['image_url']?.toString(),
        bannerUrl: j['banner_url']?.toString(),
        from: PartnerStoreRef.fromJson(j['from']),
        to: PartnerStoreRef.fromJson(j['to']),
        endsAt: DateTime.tryParse('${j['ends_at'] ?? ''}'),
        branches: [
          for (final b
              in (j['branches'] is List ? j['branches'] as List : const []))
            b.toString(),
        ],
        shareUrl: j['share_url']?.toString(),
        earnedByMe: int.tryParse('${j['earned_by_me'] ?? 0}') ?? 0,
      );
}

class PartnershipPage {
  final String pairId;
  final String shareUrl;
  final List<PartnerStoreRef> stores;
  final String? bannerUrl;
  final List<PartnerCampaignCard> campaigns;
  const PartnershipPage({
    required this.pairId,
    required this.shareUrl,
    required this.stores,
    required this.campaigns,
    this.bannerUrl,
  });

  factory PartnershipPage.fromJson(Map<String, dynamic> j) => PartnershipPage(
    pairId: j['pair_id']?.toString() ?? '',
    shareUrl: j['share_url']?.toString() ?? '',
    stores: [
      for (final s in (j['stores'] is List ? j['stores'] as List : const []))
        PartnerStoreRef.fromJson(s),
    ],
    bannerUrl: j['banner_url']?.toString(),
    campaigns: [
      for (final c
          in (j['campaigns'] is List ? j['campaigns'] as List : const []))
        if (c is Map)
          PartnerCampaignCard.fromJson(Map<String, dynamic>.from(c)),
    ],
  );
}

/// The public pages of a partnership. No sign-in: they are shared by link.
class PartnershipPageService {
  PartnershipPageService._();

  static Future<Map<String, dynamic>?> _get(String path) async {
    try {
      // Signed in, a campaign also says how many rewards this customer already earned from it.
      final token = await getToken();
      final res = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: token == null ? null : {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) return null;
      final body = jsonDecode(res.body);
      return body is Map ? Map<String, dynamic>.from(body) : null;
    } catch (_) {
      return null;
    }
  }

  /// [key] is the partnership's id or its handle («bazookaXsmoothie»).
  static Future<PartnershipPage?> fetchPage(String key) async {
    final j = await _get(
      '/partner-deals/public/page/${Uri.encodeComponent(key)}',
    );
    return j == null ? null : PartnershipPage.fromJson(j);
  }

  /// Every partnership of a store that has a live campaign (the «شراكات المتجر» page).
  static Future<List<PartnershipPage>> fetchStorePartnerships(
    String businessId,
  ) async {
    final j = await _get(
      '/partner-deals/public/store/${Uri.encodeComponent(businessId)}/partnerships',
    );
    final list = j == null
        ? const []
        : (j['data'] is List ? j['data'] as List : const []);
    return [
      for (final e in list)
        if (e is Map) PartnershipPage.fromJson(Map<String, dynamic>.from(e)),
    ].where((p) => p.pairId.isNotEmpty && p.campaigns.isNotEmpty).toList();
  }

  static Future<PartnerCampaignCard?> fetchCampaign(String id) async {
    final j = await _get(
      '/partner-deals/public/campaign/${Uri.encodeComponent(id)}',
    );
    return j == null ? null : PartnerCampaignCard.fromJson(j);
  }
}

// ---------------------------------------------------------------------------
// The words of the two pages, built from the deal's terms (pure, so they are tested on their own).
// ---------------------------------------------------------------------------

String _n(num v, bool isAr) {
  final s = v == v.roundToDouble()
      ? v.round().toString()
      : v.toStringAsFixed(2);
  return isAr ? toArabicDigits(s) : s;
}

String _names(List<String> names, bool isAr) => names.join(isAr ? '، ' : ', ');

/// «خصم ٢٠٪» / «خصم ٥٠ ج.م» / the gift's name.
String partnerRewardPhrase(PartnerCampaignCard c, bool isAr) {
  final t = c.terms;
  switch (t.type) {
    case 'gift':
      return (t.gift ?? '').isNotEmpty ? t.gift! : (isAr ? 'هدية' : 'A gift');
    case 'fixed':
      return isAr
          ? 'خصم ${_n(t.value, true)} ج.م'
          : '${_n(t.value, false)} EGP off';
    default:
      return isAr ? 'خصم ${_n(t.value, true)}٪' : '${_n(t.value, false)}% off';
  }
}

String partnerCardLabel(PartnerCampaignCard c, bool isAr) => c.isGift
    ? (isAr ? 'هدية من الشريك' : 'A gift from the partner')
    : (isAr ? 'خصم من الشريك' : 'A discount from the partner');

String partnerCardTitle(PartnerCampaignCard c, bool isAr) {
  final reward = partnerRewardPhrase(c, isAr);
  if (c.isGift) return isAr ? '$reward على حسابنا' : '$reward on us';
  return c.scope.reward.isNotEmpty
      ? (isAr
            ? '$reward على ${_names(c.scope.reward, true)}'
            : '$reward on ${_names(c.scope.reward, false)}')
      : reward;
}

String partnerCardSubtitle(PartnerCampaignCard c, bool isAr) {
  final min = _n(c.terms.min, isAr);
  final of = c.scope.buy.isNotEmpty
      ? (isAr
            ? ' (${_names(c.scope.buy, true)})'
            : ' (${_names(c.scope.buy, false)})')
      : '';
  return isAr
      ? 'اطلب بـ$min ج.م من ${c.from.name}$of'
      : 'Order $min EGP from ${c.from.name}$of';
}

String partnerCardDetailsLink(PartnerCampaignCard c, bool isAr) {
  final what = c.isGift
      ? ((c.terms.gift ?? '').isNotEmpty
            ? c.terms.gift!
            : (isAr ? 'الهدية' : 'gift'))
      : (isAr ? 'الخصم' : 'discount');
  return isAr ? 'تفاصيل حملة $what' : 'Campaign details: $what';
}

String partnerCampaignsCount(int n, bool isAr) {
  if (isAr)
    return n == 1
        ? 'حملة متاحة'
        : (n == 2 ? 'حملتان متاحتان' : '${toArabicDigits('$n')} حملات متاحة');
  return n == 1 ? '1 campaign available' : '$n campaigns available';
}

String partnerHeroTitle(PartnershipPage p) =>
    p.stores.map((s) => s.name).join(' × ');

/// The line under the campaign title: who it is for, and its per-customer limit («مرة واحدة لكل عميل»). A customer
/// who already earned it as many times as allowed is told so instead of being promised another reward.
String partnerCampaignSubline(PartnerCampaignCard c, bool isAr) {
  if (c.limitReached) {
    return isAr
        ? 'خدت مكافأة الحملة دي قبل كده، والحد ${c.terms.perCustomer(true)}.'
        : 'You already got this reward (${c.terms.perCustomer(false)!.toLowerCase()}).';
  }
  final per = c.terms.perCustomer(isAr);
  if (per == null)
    return isAr
        ? 'مع كل طلب مؤهل من ${c.from.name}'
        : 'With every qualifying order from ${c.from.name}';
  return isAr
      ? 'بطلب مؤهل من ${c.from.name} · $per'
      : 'With a qualifying order from ${c.from.name} · $per';
}

String partnerCampaignHeroTitle(PartnerCampaignCard c, bool isAr) {
  final reward = partnerRewardPhrase(c, isAr);
  final what = c.isGift ? (isAr ? '$reward هدية' : '$reward gift') : reward;
  return isAr ? '$what\nمن ${c.to.name}.' : '$what\nfrom ${c.to.name}.';
}

String partnerCampaignKicker(PartnerCampaignCard c, bool isAr) {
  final n = c.number.toString().padLeft(2, '0');
  return isAr ? 'حملة مشتركة / ${toArabicDigits(n)}' : 'Joint campaign / $n';
}

/// The three steps of «إزاي تكسب الهدية؟»: (title, subtitle).
List<(String, String)> partnerCampaignSteps(PartnerCampaignCard c, bool isAr) {
  final min = _n(c.terms.min, isAr);
  final reward = partnerRewardPhrase(c, isAr);
  final onWhat = c.scope.buy.isNotEmpty
      ? (isAr
            ? ' على ${_names(c.scope.buy, true)}'
            : ' on ${_names(c.scope.buy, false)}')
      : '';
  return isAr
      ? [
          ('اطلب من ${c.from.name}', 'الحد الأدنى للطلب $min ج.م$onWhat.'),
          (
            'استلم ${c.isGift ? 'هديتك' : 'مكافأتك'} في ماي كريدتس',
            'القسيمة بتنزل في محفظتك بعد اكتمال الطلب.',
          ),
          (
            'استبدلها في ${c.to.name}',
            c.isGift
                ? 'اعرض كود القسيمة للكاشير وخد $reward.'
                : 'اعرض كود القسيمة للكاشير واستفد بـ$reward.',
          ),
        ]
      : [
          ('Order from ${c.from.name}', 'Minimum order $min EGP$onWhat.'),
          (
            'Get your ${c.isGift ? 'gift' : 'reward'} in My Crdts',
            'The voucher lands in your wallet once the order is complete.',
          ),
          (
            'Use it at ${c.to.name}',
            c.isGift
                ? 'Show the voucher code to the cashier and get $reward.'
                : 'Show the voucher code to the cashier and enjoy $reward.',
          ),
        ];
}

const _months = [
  'يناير',
  'فبراير',
  'مارس',
  'أبريل',
  'مايو',
  'يونيو',
  'يوليو',
  'أغسطس',
  'سبتمبر',
  'أكتوبر',
  'نوفمبر',
  'ديسمبر',
];
const _monthsEn = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

String partnerDate(DateTime d, bool isAr) => isAr
    ? '${toArabicDigits('${d.day}')} ${_months[d.month - 1]} ${toArabicDigits('${d.year}')}'
    : '${d.day} ${_monthsEn[d.month - 1]} ${d.year}';

/// «قبل ما تطلب»: (label, value) rows.
List<(String, String)> partnerBeforeYouOrder(
  PartnerCampaignCard c,
  bool isAr,
) => [
  if (c.endsAt != null)
    (
      isAr ? 'آخر يوم للحملة' : 'Last day of the campaign',
      partnerDate(c.endsAt!, isAr),
    ),
  (
    isAr ? 'صلاحية القسيمة' : 'Voucher validity',
    isAr
        ? '${_n(c.terms.valid, true)} أيام من وقت اكتسابها'
        : '${c.terms.valid} days from when you earn it',
  ),
  if (c.terms.perCustomer(isAr) != null)
    (isAr ? 'الحد لكل عميل' : 'Per customer', c.terms.perCustomer(isAr)!),
  if (c.branches.isNotEmpty)
    (
      isAr ? 'الفروع المشاركة' : 'Participating branches',
      c.branches.join(' • '),
    ),
];

/// «كل الشروط والأحكام».
List<String> partnerTermsList(PartnerCampaignCard c, bool isAr) {
  final t = c.terms;
  return isAr
      ? [
          'الحد الأدنى للطلب ${_n(t.min, true)} ج.م قبل الشحن.',
          if (t.type == 'percent') 'أقصى قيمة للخصم ${_n(t.cap, true)} ج.م.',
          if (t.channel.isNotEmpty) 'تُستخدم في: ${t.channel}.',
          'القسيمة صالحة ${_n(t.valid, true)} أيام من وقت اكتسابها ولمرة واحدة.',
          if (t.perCustomer(true) != null)
            'المكافأة ${t.perCustomer(true)} فقط، مهما تكررت الطلبات.',
          'لا يدخل الشحن في حساب الحد الأدنى ولا في قيمة الخصم.',
        ]
      : [
          'Minimum order ${_n(t.min, false)} EGP before delivery.',
          if (t.type == 'percent') 'Maximum discount ${_n(t.cap, false)} EGP.',
          if (t.channel.isNotEmpty) 'Valid at: ${t.channel}.',
          'The voucher is valid ${t.valid} days from when you earn it, once.',
          if (t.perCustomer(false) != null)
            'The reward is given ${t.perCustomer(false)!.toLowerCase()} only, however many orders you place.',
          'Delivery is not counted in the minimum or in the discount.',
        ];
}
