import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../../../../config/api_config.dart';
import '../../../../config/token_storage.dart';
import '../../../../services/membership_plan_service.dart';
import '../../../../services/membership_subscription_service.dart';
import '../../../../services/membership_subscribe_service.dart';
import '../../../../shared/arabic_digits.dart';
import '../../membership_subscribe/membership_subscribe_screen.dart';
import '../../../../main_widgets/app_toast.dart';

/// Tokens of the Figma «العضويات» frames.
class _C {
  static const ink = Color(0xFF151512);
  static const yellow = Color(0xFFFFE133);
  static const orange = Color(0xFFF7681A);
  static const cream = Color(0xFFFFF3C9);
  static const muted = Color(0xFF77776B);
  static const line = Color(0xFFECEDE8);
  static const page = Color(0xFFFAFAF7);
}

String _digits(BuildContext context, String s) =>
    Localizations.localeOf(context).languageCode == 'ar'
    ? toArabicDigits(s)
    : s;

String _money(BuildContext context, num v, String currency) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final n = v == v.roundToDouble()
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(2);
  final symbol = switch (currency) {
    'USD' => isAr ? 'دولار' : r'$',
    'SAR' => isAr ? 'ر.س' : 'SAR',
    'EUR' => '€',
    _ => isAr ? 'ج.م' : 'EGP',
  };
  return isAr ? '${toArabicDigits(n)} $symbol' : '$n $symbol';
}

String _period(BuildContext context, String cycle) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  return switch (cycle) {
    'yearly' => isAr ? 'سنة' : 'year',
    'quarterly' => isAr ? '٣ شهور' : '3 months',
    'weekly' => isAr ? 'أسبوع' : 'week',
    'one_time' => isAr ? 'مرة واحدة' : 'one time',
    _ => isAr ? 'شهر' : 'month',
  };
}

num _n(dynamic v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;

/// One benefit of a plan, read from its `features` JSON.
class _Benefit {
  final IconData icon;
  final String title;
  final String body;
  final List<(IconData, String)> chips;

  /// Short line for the plan card's check list.
  final List<String> bullets;
  const _Benefit(this.icon, this.title, this.body, this.chips, this.bullets);
}

List<_Benefit> _benefits(
  BuildContext context,
  MembershipPlanItem plan,
  String store,
) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final f = plan.features;
  final out = <_Benefit>[];
  String d(num v) => _digits(context, v.toString());

  if (f['free_shipping'] == true) {
    final min = _n(f['free_shipping_min_order']);
    final max = _n(f['free_shipping_max_orders']);
    out.add(
      _Benefit(
        Icons.local_shipping_outlined,
        isAr ? 'توصيل مجاني' : 'Free delivery',
        isAr
            ? 'على طلباتك من $store طول مدة الاشتراك'
            : 'On your $store orders for the whole plan',
        [
          if (min > 0)
            (
              Icons.receipt_long_outlined,
              isAr
                  ? 'حد أدنى للطلب ${_money(context, min, plan.currency)}'
                  : 'Min. order ${_money(context, min, plan.currency)}',
            ),
          if (max > 0)
            (
              Icons.inventory_2_outlined,
              isAr ? 'لحد ${d(max)} طلب في الشهر' : 'Up to $max orders a month',
            ),
        ],
        [
          max > 0
              ? (isAr
                    ? 'توصيل مجاني لحد ${d(max)} طلب'
                    : 'Free delivery, up to $max orders')
              : (isAr
                    ? 'توصيل مجاني على كل طلب'
                    : 'Free delivery on every order'),
          if (min > 0)
            isAr
                ? 'للطلبات من ${_money(context, min, plan.currency)}'
                : 'Orders from ${_money(context, min, plan.currency)}',
        ],
      ),
    );
  }

  final pct = _n(f['discount_percent']);
  if (pct > 0) {
    final cap = _n(f['discount_max_per_order']);
    out.add(
      _Benefit(
        Icons.percent_rounded,
        isAr ? 'خصم كل يوم' : 'Everyday discount',
        isAr
            ? 'خصم ${d(pct)}٪ على كل طلب من $store'
            : '$pct% off every $store order',
        [
          if (cap > 0)
            (
              Icons.receipt_long_outlined,
              isAr
                  ? 'أقصى خصم ${_money(context, cap, plan.currency)} للطلب'
                  : 'Max ${_money(context, cap, plan.currency)} per order',
            ),
        ],
        [isAr ? 'خصم ${d(pct)}٪ على كل طلب' : '$pct% off every order'],
      ),
    );
  }

  if (f['monthly_gifts'] == true) {
    final type = '${f['monthly_gift_type'] ?? 'points'}';
    final value = _n(f['monthly_gift_value']);
    final what = type == 'points'
        ? (isAr ? '${d(value)} نقطة' : '$value points')
        : type == 'voucher'
        ? (isAr
              ? 'قسيمة بـ ${_money(context, value, plan.currency)}'
              : 'A ${_money(context, value, plan.currency)} voucher')
        : (isAr ? 'منتج مجاني' : 'A free product');
    out.add(
      _Benefit(
        Icons.card_giftcard_rounded,
        isAr ? 'هدية كل شهر' : 'Monthly gift',
        isAr ? '$what توصلك كل شهر' : '$what every month',
        const [],
        [isAr ? 'هدية كل شهر: $what' : 'Monthly gift: $what'],
      ),
    );
  }

  if (f['exclusive_offers'] == true) {
    final count = f['exclusive_offer_ids'] is List
        ? (f['exclusive_offer_ids'] as List).length
        : 0;
    out.add(
      _Benefit(
        Icons.local_offer_outlined,
        isAr ? 'عروض حصرية' : 'Exclusive offers',
        isAr ? 'عروض للمشتركين بس' : 'Offers for members only',
        [
          if (count > 0)
            (
              Icons.local_offer_outlined,
              isAr ? '${d(count)} عرض' : '$count offers',
            ),
        ],
        [isAr ? 'عروض حصرية للمشتركين' : 'Members-only offers'],
      ),
    );
  }
  return out;
}

IconData _planIcon(MembershipPlanItem plan) {
  if (plan.billingCycle == 'yearly') return Icons.star_border_rounded;
  final f = plan.features;
  if (f['free_shipping'] == true) return Icons.local_shipping_outlined;
  if (_n(f['discount_percent']) > 0) return Icons.percent_rounded;
  if (f['monthly_gifts'] == true) return Icons.card_giftcard_rounded;
  return Icons.workspace_premium_outlined;
}

String _planName(BuildContext context, MembershipPlanItem p) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  return isAr && (p.nameAr ?? '').isNotEmpty ? p.nameAr! : p.name;
}

PreferredSizeWidget _appBar(BuildContext context, String title) => AppBar(
  backgroundColor: Colors.white,
  surfaceTintColor: Colors.white,
  elevation: 0,
  centerTitle: false,
  titleSpacing: 0,
  leading: IconButton(
    icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
    color: _C.ink,
    onPressed: () => Navigator.of(context).maybePop(),
  ),
  title: Text(
    title,
    style: const TextStyle(
      fontSize: 17,
      fontWeight: FontWeight.w800,
      color: _C.ink,
    ),
  ),
);

/// Whether the customer already had this store's free trial (any plan, any status): one trial per store, ever.
Future<bool> _trialUsed(String businessId) async {
  if (await getToken() == null) return false;
  try {
    final mine = await MembershipSubscriptionService.fetchMine(businessId: businessId);
    return mine.any((s) => s.isTrial);
  } catch (_) {
    return true; // unknown: do not offer a trial the server may refuse
  }
}

/// A server refusal as a sentence the customer understands.
String membershipErrorText(String code, bool isAr) {
  switch (code) {
    case 'trial_used':
      return isAr ? 'استخدمت فترة التجربة المجانية قبل كده في المتجر ده' : "You already used this store's free trial";
    case 'request_pending':
      return isAr ? 'عندك طلب اشتراك قيد المراجعة في المتجر ده' : 'You have a subscription request under review at this store';
    case 'already_subscribed':
      return isAr ? 'أنت مشترك بالفعل في المتجر ده' : 'You are already subscribed at this store';
    case 'auth_required':
      return isAr ? 'سجّل دخولك الأول' : 'Please sign in first';
    case 'plan_not_found':
      return isAr ? 'الخطة دي مش متاحة دلوقتي' : 'This plan is not available now';
    default:
      return isAr ? 'تعذر الإرسال، حاول مرة أخرى' : 'Failed to submit, please try again';
  }
}

/// Loads the customer's subscriptions to this store, keyed by plan id, with
/// active beating pending beating anything else.
Future<Map<String, MySubscriptionItem>> _loadMine(String businessId) async {
  if (await getToken() == null) return {};
  try {
    final mine = await MembershipSubscriptionService.fetchMine(
      businessId: businessId,
    );
    int rank(MySubscriptionItem s) =>
        s.status == 'active' ? 2 : (s.status == 'pending' ? 1 : 0);
    final map = <String, MySubscriptionItem>{};
    for (final s in mine) {
      if (s.planId.isEmpty) continue;
      final cur = map[s.planId];
      if (cur == null || rank(s) > rank(cur)) map[s.planId] = s;
    }
    return map;
  } catch (_) {
    return {};
  }
}

/// «اشتراكات المتجر» — Figma `subscription-plans`.
class MembershipPlansPage extends StatefulWidget {
  final String businessId;
  final String storeName;
  final String? storeLogo;

  const MembershipPlansPage({
    super.key,
    required this.businessId,
    required this.storeName,
    this.storeLogo,
  });

  @override
  State<MembershipPlansPage> createState() => _MembershipPlansPageState();
}

class _MembershipPlansPageState extends State<MembershipPlansPage> {
  List<MembershipPlanItem> _plans = [];
  Map<String, MySubscriptionItem> _mine = {};
  bool _loading = true;
  bool _failed = false;
  io.Socket? _socket;

  @override
  void initState() {
    super.initState();
    _load();
    _listen();
  }

  @override
  void dispose() {
    _socket?.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final plans = await MembershipPlanService.fetchByBusiness(
        widget.businessId,
      );
      final mine = await _loadMine(widget.businessId);
      if (!mounted) return;
      setState(() {
        _plans = plans;
        _mine = mine;
        _loading = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _failed = true;
          _loading = false;
        });
      }
    }
  }

  Future<void> _listen() async {
    final token = await getToken();
    if (token == null) return;
    final socket = io.io(
      ApiConfig.serverUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuth({'token': token})
          .enableAutoConnect()
          .build(),
    );
    Future<void> refresh(dynamic _) async {
      final mine = await _loadMine(widget.businessId);
      if (mounted) setState(() => _mine = mine);
    }

    socket.on('customer-subscription-updated', refresh);
    socket.on('customer-subscription-new', refresh);
    _socket = socket;
  }

  Future<void> _open(MembershipPlanItem plan) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MembershipPlanDetailPage(
          plan: plan,
          businessId: widget.businessId,
          storeName: widget.storeName,
          storeLogo: widget.storeLogo,
          mySub: _mine[plan.id],
        ),
      ),
    );
    final mine = await _loadMine(widget.businessId);
    if (mounted) setState(() => _mine = mine);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    // «الأوفر» goes to the yearly plan when there is one.
    final best = _plans.where((p) => p.billingCycle == 'yearly').firstOrNull;

    return Scaffold(
      backgroundColor: _C.page,
      appBar: _appBar(
        context,
        isAr ? 'اشتراكات المتجر' : 'Store subscriptions',
      ),
      body: _loading
          ? const SkeletonCards(count: 3, height: 150, header: true)
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                _Hero(
                  storeName: widget.storeName,
                  storeLogo: widget.storeLogo,
                  title: isAr ? 'خطط العضوية' : 'Membership plans',
                  subtitle: isAr
                      ? 'اشترك ووفّر على كل طلب'
                      : 'Subscribe and save on every order',
                ),
                const SizedBox(height: 22),
                Row(
                  children: [
                    Text(
                      isAr ? 'اختار باقتك' : 'Pick your plan',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: _C.ink,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _C.cream,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        isAr
                            ? '${_digits(context, '${_plans.length}')} باقات'
                            : '${_plans.length} plans',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _C.ink,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (_failed || _plans.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 40),
                    child: Text(
                      _failed
                          ? (isAr
                                ? 'حصل خطأ، اسحب وجرّب تاني'
                                : 'Could not load plans')
                          : (isAr
                                ? 'المتجر مفيهوش باقات دلوقتي'
                                : 'This store has no plans yet'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: _C.muted),
                    ),
                  ),
                for (final p in _plans)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: _PlanCard(
                      plan: p,
                      storeName: widget.storeName,
                      featured: identical(p, best),
                      mySub: _mine[p.id],
                      onTap: () => _open(p),
                    ),
                  ),
              ],
            ),
    );
  }
}

/// The black hero: store chip, title, subtitle and the card + crown artwork.
class _Hero extends StatelessWidget {
  final String storeName;
  final String? storeLogo;
  final String title;
  final String subtitle;
  const _Hero({
    required this.storeName,
    required this.storeLogo,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 150,
      decoration: BoxDecoration(
        color: _C.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // The faint ring behind the artwork.
          PositionedDirectional(
            end: -40,
            bottom: -70,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withValues(alpha: 0.04),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          4,
                          4,
                          12,
                          4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            CircleAvatar(
                              radius: 10,
                              backgroundColor: Colors.white,
                              backgroundImage: (storeLogo ?? '').isNotEmpty
                                  ? NetworkImage(ApiConfig.assetUrl(storeLogo!))
                                  : null,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                storeName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: _C.yellow,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const _CrownCard(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Yellow membership card with an orange crown badge.
class _CrownCard extends StatelessWidget {
  const _CrownCard();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 100,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 4,
            top: 24,
            child: Transform.rotate(
              angle: -0.12,
              child: Container(
                width: 104,
                height: 70,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _C.yellow,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: _C.orange.withValues(alpha: 0.5),
                      offset: const Offset(6, 6),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(width: 22, height: 14, color: _C.ink),
                    const SizedBox(height: 6),
                    Container(width: 52, height: 5, color: _C.ink),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            right: 6,
            top: 4,
            child: Container(
              width: 34,
              height: 34,
              decoration: const BoxDecoration(
                color: _C.orange,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: _C.yellow,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  final MembershipPlanItem plan;
  final String storeName;
  final bool featured;
  final MySubscriptionItem? mySub;
  final VoidCallback onTap;

  const _PlanCard({
    required this.plan,
    required this.storeName,
    required this.featured,
    required this.mySub,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final bullets = _benefits(
      context,
      plan,
      storeName,
    ).expand((b) => b.bullets).toList();
    final status = mySub?.status;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: featured ? _C.ink : _C.line,
            width: featured ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: _C.cream,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(_planIcon(plan), color: _C.orange, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _planName(context, plan),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: _C.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: _money(context, plan.price, plan.currency),
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                color: _C.orange,
                              ),
                            ),
                            TextSpan(
                              text: ' / ${_period(context, plan.billingCycle)}',
                              style: const TextStyle(
                                fontSize: 11,
                                color: _C.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                if (status == 'active' || status == 'pending')
                  _Pill(
                    text: status == 'active'
                        ? (isAr ? 'مشترك' : 'Subscribed')
                        : (isAr ? 'قيد المراجعة' : 'Pending'),
                    bg: status == 'active' ? _C.ink : _C.cream,
                    fg: status == 'active' ? _C.yellow : _C.ink,
                  )
                else if (featured)
                  _Pill(
                    text: isAr ? 'الأوفر' : 'Best value',
                    bg: _C.yellow,
                    fg: _C.ink,
                  ),
              ],
            ),
            if (bullets.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Divider(height: 1, color: _C.line),
              const SizedBox(height: 10),
              for (final b in bullets)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        size: 16,
                        color: Color(0xFFF2C200),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          b,
                          style: const TextStyle(fontSize: 12, color: _C.ink),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
            const SizedBox(height: 10),
            Container(
              height: 42,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: featured ? _C.ink : _C.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isAr ? 'عرض التفاصيل' : 'View details',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: featured ? Colors.white : _C.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  final String text;
  final Color bg;
  final Color fg;
  const _Pill({required this.text, required this.bg, required this.fg});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: fg),
    ),
  );
}

/// «تفاصيل الاشتراك» — Figma `subscription-plan`.
class MembershipPlanDetailPage extends StatefulWidget {
  final MembershipPlanItem plan;
  final String businessId;
  final String storeName;
  final String? storeLogo;
  final MySubscriptionItem? mySub;

  const MembershipPlanDetailPage({
    super.key,
    required this.plan,
    required this.businessId,
    required this.storeName,
    this.storeLogo,
    this.mySub,
  });

  @override
  State<MembershipPlanDetailPage> createState() =>
      _MembershipPlanDetailPageState();
}

class _MembershipPlanDetailPageState extends State<MembershipPlanDetailPage> {
  MySubscriptionItem? _sub;
  bool _busy = false;
  // Until we know, no trial is offered (the paid button shows).
  bool _trialUsedHere = true;

  MembershipPlanItem get plan => widget.plan;

  @override
  void initState() {
    super.initState();
    _sub = widget.mySub;
    _loadTrial();
  }

  Future<void> _loadTrial() async {
    final used = await _trialUsed(widget.businessId);
    if (mounted) setState(() => _trialUsedHere = used);
  }

  Future<void> _refresh() async {
    final mine = await _loadMine(widget.businessId);
    final used = await _trialUsed(widget.businessId);
    if (mounted) {
      setState(() {
        _sub = mine[plan.id];
        _trialUsedHere = used;
      });
    }
  }

  /// Free trial: starts at once, no payment; when it ends the subscription ends and the customer subscribes paid.
  Future<void> _startTrial() async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    setState(() => _busy = true);
    try {
      final r = await MembershipSubscribeService.startTrial(plan.id);
      await _refresh();
      if (!mounted) return;
      final end = DateTime.tryParse('${r['end_date'] ?? ''}')?.toLocal();
      final endText = end == null ? '' : '${end.day}/${end.month}/${end.year}';
      AppToast.snack(
        context,
        SnackBar(
          content: Text(isAr
              ? 'بدأت فترة التجربة المجانية${endText.isEmpty ? '' : ' لحد $endText'}'
              : 'Your free trial started${endText.isEmpty ? '' : ' until $endText'}'),
        ),
      );
    } catch (e) {
      if (mounted) {
        AppToast.snack(
          context,
          SnackBar(content: Text(membershipErrorText('$e'.replaceFirst('Exception: ', ''), isAr))),
        );
      }
      await _refresh();
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _subscribe() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MembershipSubscribeScreen(
          plan: plan,
          businessId: widget.businessId,
        ),
      ),
    );
    await _refresh();
  }

  Future<void> _cancel() async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(isAr ? 'إلغاء الاشتراك' : 'Cancel subscription'),
        content: Text(
          isAr
              ? 'متأكد إنك عايز تلغي الاشتراك؟'
              : 'Are you sure you want to cancel?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(isAr ? 'رجوع' : 'Back'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              isAr ? 'إلغاء الاشتراك' : 'Cancel it',
              style: const TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (ok != true || _sub == null) return;
    setState(() => _busy = true);
    try {
      await MembershipSubscriptionService.cancel(_sub!.id);
      await _refresh();
    } catch (e) {
      if (mounted) {
        AppToast.snack(
          context,
          SnackBar(content: Text('$e'.replaceFirst('Exception: ', ''))),
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final benefits = _benefits(context, plan, widget.storeName);
    final status = _sub?.status;
    final active = status == 'active';
    final pending = status == 'pending';
    final onTrial = active && (_sub?.isTrial ?? false);
    final canTrial = !active && !pending && (plan.trialDays ?? 0) > 0 && !_trialUsedHere;
    final oneTime = plan.billingCycle == 'one_time';
    final desc = (plan.description ?? '').trim();
    final subtitle = plan.features['free_shipping'] == true
        ? (isAr
              ? 'اطلب من ${widget.storeName} ووصلك ببلاش'
              : 'Order from ${widget.storeName}, delivered free')
        : benefits.isNotEmpty
        ? benefits.first.body
        : (desc.isNotEmpty
              ? desc
              : (isAr ? 'اشترك ووفّر' : 'Subscribe and save'));

    final terms = <(IconData, String, String)>[
      (
        Icons.autorenew_rounded,
        isAr ? 'التجديد' : 'Renewal',
        oneTime
            ? (isAr ? 'مرة واحدة' : 'One time')
            : (isAr ? 'تلقائي' : 'Automatic'),
      ),
      if ((plan.trialDays ?? 0) > 0)
        (
          Icons.hourglass_bottom_rounded,
          isAr ? 'فترة تجربة' : 'Trial',
          isAr
              ? '${_digits(context, '${plan.trialDays}')} يوم'
              : '${plan.trialDays} days',
        ),
      if ((plan.setupFee ?? 0) > 0)
        (
          Icons.payments_outlined,
          isAr ? 'رسوم اشتراك' : 'Setup fee',
          _money(context, plan.setupFee!, plan.currency),
        ),
      (
        Icons.highlight_off_rounded,
        isAr ? 'الإلغاء' : 'Cancellation',
        isAr ? 'في أي وقت قبل التجديد' : 'Any time before renewal',
      ),
    ];

    return Scaffold(
      backgroundColor: _C.page,
      appBar: _appBar(context, isAr ? 'تفاصيل الاشتراك' : 'Plan details'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          _Hero(
            storeName: widget.storeName,
            storeLogo: widget.storeLogo,
            title: _planName(context, plan),
            subtitle: subtitle,
          ),
          if (benefits.isNotEmpty) ...[
            const SizedBox(height: 22),
            _title(isAr ? 'ايه المميزات؟' : 'What you get'),
            const SizedBox(height: 10),
            for (final b in benefits)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _BenefitCard(benefit: b),
              ),
          ],
          const SizedBox(height: 12),
          _title(isAr ? 'شروط الخطة' : 'Plan terms'),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _C.line),
            ),
            child: Column(
              children: [
                for (var i = 0; i < terms.length; i++) ...[
                  if (i > 0) const Divider(height: 1, color: _C.line),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      children: [
                        Icon(terms[i].$1, size: 18, color: _C.muted),
                        const SizedBox(width: 8),
                        Text(
                          terms[i].$2,
                          style: const TextStyle(fontSize: 12, color: _C.muted),
                        ),
                        const Spacer(),
                        Text(
                          terms[i].$3,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: _C.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: _C.line)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Text(
                    isAr ? 'سعر الاشتراك' : 'Price',
                    style: const TextStyle(fontSize: 12, color: _C.muted),
                  ),
                  const Spacer(),
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: _money(context, plan.price, plan.currency),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: _C.ink,
                          ),
                        ),
                        TextSpan(
                          text: ' / ${_period(context, plan.billingCycle)}',
                          style: const TextStyle(fontSize: 12, color: _C.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _busy
                      ? null
                      : (active || pending)
                      ? _cancel
                      : canTrial
                      ? _startTrial
                      : _subscribe,
                  style: ElevatedButton.styleFrom(
                    // The app theme pads buttons 16px top/bottom, which clips the label
                    // inside these fixed-height buttons.
                    padding: EdgeInsets.zero,
                    backgroundColor: (active || pending)
                        ? Colors.white
                        : _C.ink,
                    foregroundColor: (active || pending)
                        ? Colors.red
                        : Colors.white,
                    elevation: 0,
                    side: (active || pending)
                        ? const BorderSide(color: _C.line)
                        : BorderSide.none,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(
                          onTrial
                              ? (isAr
                                    ? 'تجربة مجانية · إلغاء'
                                    : 'Free trial · Cancel')
                              : active
                              ? (isAr
                                    ? 'مشترك · إلغاء الاشتراك'
                                    : 'Subscribed · Cancel')
                              : pending
                              ? (isAr
                                    ? 'قيد المراجعة · إلغاء الطلب'
                                    : 'Pending · Cancel request')
                              : canTrial
                              ? (isAr
                                    ? 'ابدأ التجربة المجانية · ${_digits(context, '${plan.trialDays}')} يوم'
                                    : 'Start free trial · ${plan.trialDays} days')
                              : (isAr ? 'اشترك الآن' : 'Subscribe now'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
              if (canTrial)
                TextButton(
                  onPressed: _busy ? null : _subscribe,
                  child: Text(
                    isAr ? 'أو اشترك مدفوع على طول' : 'Or subscribe paid now',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: _C.muted),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _title(String t) => Text(
    t,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w900,
      color: _C.ink,
    ),
  );
}

class _BenefitCard extends StatelessWidget {
  final _Benefit benefit;
  const _BenefitCard({required this.benefit});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: _C.cream,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(benefit.icon, color: _C.orange, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      benefit.title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: _C.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      benefit.body,
                      style: const TextStyle(fontSize: 11, color: _C.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (benefit.chips.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final c in benefit.chips)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: _C.page,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _C.line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(c.$1, size: 13, color: _C.orange),
                        const SizedBox(width: 5),
                        Text(
                          c.$2,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: _C.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
