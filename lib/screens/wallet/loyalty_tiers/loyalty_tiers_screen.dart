import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../../config/api_config.dart';
import '../../../services/wallet_service.dart';
import '../../../services/socket_service.dart';
import '../../../shared/arabic_digits.dart';
import '../widgets/store_balance_sheet.dart';

/// Tokens of the Figma «مستويات الولاء» frames.
class _C {
  static const ink = Color(0xFF151512);
  static const yellow = Color(0xFFFFE133);
  static const orange = Color(0xFFF7681A);
  static const cream = Color(0xFFFFF3C9);
  static const muted = Color(0xFF77776B);
  static const line = Color(0xFFECEDE8);
  static const page = Color(0xFFFAFAF7);
}

bool _isAr(BuildContext c) => Localizations.localeOf(c).languageCode == 'ar';
String _d(BuildContext c, Object v) => _isAr(c) ? toArabicDigits('$v') : '$v';
num _n(dynamic v) => v is num ? v : num.tryParse('${v ?? ''}') ?? 0;
Map<String, dynamic> _map(dynamic v) =>
    v is Map ? Map<String, dynamic>.from(v) : const {};

/// One store's loyalty position, read from `GET /my-wallet/loyalty-tiers`.
class _Store {
  final Map<String, dynamic> raw;
  _Store(this.raw);

  String get id => '${raw['business_id'] ?? ''}';
  String get name => '${raw['business_name'] ?? ''}';
  String? get logo => raw['business_logo'] as String?;
  String? get category => raw['business_category'] as String?;
  int get points => _n(raw['points_balance']).toInt();
  Map<String, dynamic> get current => _map(raw['current_tier']);
  Map<String, dynamic> get next => _map(raw['next_tier']);
  bool get hasNext => next.isNotEmpty;
  double get progress => _n(raw['tier_progress']).toDouble().clamp(0, 1);
  int get toNext => _n(raw['points_to_next_tier']).toInt();
  List<Map<String, dynamic>> get ladder =>
      (raw['tiers'] is List ? raw['tiers'] as List : const [])
          .map(_map)
          .toList();
}

String _tierName(BuildContext c, Map<String, dynamic> t) {
  final ar = '${t['name_ar'] ?? ''}'.trim();
  final en = '${t['name'] ?? ''}'.trim();
  return _isAr(c) ? (ar.isNotEmpty ? ar : en) : (en.isNotEmpty ? en : ar);
}

Color _tierColor(Map<String, dynamic> t, int index) {
  final hex = '${t['color'] ?? ''}'.replaceAll('#', '');
  if (hex.length == 6) {
    final v = int.tryParse(hex, radix: 16);
    if (v != null) return Color(0xFF000000 | v);
  }
  const fallback = [
    Color(0xFFCD7F32),
    Color(0xFFC9C9C2),
    Color(0xFFFFD43B),
    Color(0xFFE8E6DD),
  ];
  return fallback[index.clamp(0, fallback.length - 1)];
}

int _tierIndex(_Store s, Map<String, dynamic> t) =>
    s.ladder.indexWhere((x) => x['id'] == t['id']);

String _category(BuildContext c, String? key) {
  final isAr = _isAr(c);
  return switch (key) {
    'food_beverage' ||
    'restaurants' ||
    'food' => isAr ? 'مطاعم' : 'Restaurants',
    'cafe' || 'cafes' || 'coffee' => isAr ? 'كافيهات' : 'Cafés',
    'fashion' || 'retail' || 'shopping' => isAr ? 'تسوّق' : 'Shopping',
    'beauty' || 'salon' => isAr ? 'تجميل' : 'Beauty',
    _ => isAr ? 'متجر' : 'Store',
  };
}

PreferredSizeWidget _appBar(BuildContext context, String title) => AppBar(
  backgroundColor: Colors.white,
  surfaceTintColor: Colors.white,
  elevation: 0,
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

/// «مستويات الولاء» — the customer's tier in every store they belong to.
class LoyaltyTiersScreen extends StatefulWidget {
  const LoyaltyTiersScreen({super.key});

  @override
  State<LoyaltyTiersScreen> createState() => _LoyaltyTiersScreenState();
}

class _LoyaltyTiersScreenState extends State<LoyaltyTiersScreen> {
  List<_Store> _stores = [];
  bool _loading = true;

  void _onTiersChange(_) => _load();

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('loyalty-tiers-change', _onTiersChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('loyalty-tiers-change', _onTiersChange);
    SocketService.disconnect();
    super.dispose();
  }

  Future<void> _load() async {
    final data = await WalletService.loyaltyTiers();
    if (!mounted) return;
    setState(() {
      _stores = data.map(_Store.new).toList();
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    return Scaffold(
      backgroundColor: _C.page,
      appBar: _appBar(context, isAr ? 'مستويات الولاء' : 'Loyalty tiers'),
      body: _loading
          ? const SkeletonCards(count: 3, height: 150, header: true)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  _ListHero(count: _stores.length),
                  const SizedBox(height: 22),
                  Row(
                    children: [
                      Text(
                        isAr ? 'مستوياتك في المتاجر' : 'Your tiers by store',
                        style: const TextStyle(
                          fontSize: 17,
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
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: _C.line),
                        ),
                        child: Text(
                          isAr
                              ? 'الكل ${_d(context, _stores.length)}'
                              : 'All ${_stores.length}',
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
                  if (_stores.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Text(
                        isAr
                            ? 'لسه مش مشترك في برنامج ولاء أي متجر'
                            : 'You are not in any store loyalty program yet',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _C.muted),
                      ),
                    ),
                  for (final s in _stores)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _StoreTierCard(
                        store: s,
                        onOpen: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => _TierDetailPage(store: s),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

class _ListHero extends StatelessWidget {
  final int count;
  const _ListHero({required this.count});

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: _C.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'كل متجر.. مستوى يميزك' : 'Every store, your own tier',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr
                      ? 'كل ما ترجع، مزاياك تزيد.'
                      : 'Come back, earn more perks.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: _C.yellow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isAr
                        ? '${_d(context, count)} متاجر مشترك فيها'
                        : 'In $count stores',
                    style: const TextStyle(
                      color: _C.ink,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          const _Medal(size: 86, disc: _C.yellow),
        ],
      ),
    );
  }
}

/// The rosette: a coloured disc with a dark star and two orange ribbons.
class _Medal extends StatelessWidget {
  final double size;
  final Color disc;
  const _Medal({required this.size, required this.disc});

  @override
  Widget build(BuildContext context) {
    final d = size * 0.72;
    const ribbon = _C.orange;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.topCenter,
        children: [
          for (final dir in [-1.0, 1.0])
            Positioned(
              top: d * 0.6,
              left: size / 2 + (dir < 0 ? -d * 0.42 : d * 0.06),
              child: Transform.rotate(
                angle: dir * 0.35,
                child: ClipPath(
                  clipper: _RibbonClipper(),
                  child: Container(
                    width: d * 0.36,
                    height: size - d * 0.6,
                    color: ribbon,
                  ),
                ),
              ),
            ),
          Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              color: disc,
              shape: BoxShape.circle,
              border: Border.all(
                color: Color.lerp(disc, Colors.black, 0.18)!,
                width: d * 0.07,
              ),
            ),
            child: Center(
              child: Container(
                width: d * 0.68,
                height: d * 0.68,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.55),
                    width: 1.5,
                  ),
                ),
                child: Icon(Icons.star_rounded, size: d * 0.5, color: _C.ink),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RibbonClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size s) => Path()
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height)
    ..lineTo(s.width / 2, s.height * 0.8)
    ..lineTo(0, s.height)
    ..close();

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _StoreLogo extends StatelessWidget {
  final String? url;
  final double size;
  const _StoreLogo({required this.url, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final u = url ?? '';
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: _C.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: u.isEmpty
          ? const Icon(Icons.storefront_outlined, color: _C.ink, size: 20)
          : Image.network(
              ApiConfig.assetUrl(u),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) =>
                  const Icon(Icons.storefront_outlined, color: _C.ink),
            ),
    );
  }
}

/// Orange (or yellow on dark) progress bar with a round knob at the value.
class _Progress extends StatelessWidget {
  final double value;
  final Color fill;
  final Color track;
  const _Progress({
    required this.value,
    this.fill = _C.orange,
    this.track = _C.line,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth;
        final x = (w * value).clamp(0.0, w);
        return SizedBox(
          height: 14,
          child: Stack(
            alignment: AlignmentDirectional.centerStart,
            children: [
              Container(
                height: 6,
                decoration: BoxDecoration(
                  color: track,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Container(
                width: x,
                height: 6,
                decoration: BoxDecoration(
                  color: fill,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              PositionedDirectional(
                start: (x - 7).clamp(0.0, w - 14),
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: fill,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2.5),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "750 of 1000 qualifying points" + percentage row under a bar.
class _ProgressLabels extends StatelessWidget {
  final _Store s;
  final Color pctColor;
  final Color textColor;
  const _ProgressLabels({
    required this.s,
    this.pctColor = _C.ink,
    this.textColor = _C.muted,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final pct = (s.progress * 100).round();
    final target = _n(s.next['min_points']).toInt();
    return Row(
      children: [
        Expanded(
          child: Text(
            s.hasNext
                ? (isAr
                      ? '${_d(context, s.points)} من ${_d(context, target)} نقطة تأهل'
                      : '${s.points} of $target qualifying points')
                : (isAr ? 'وصلت لأعلى مستوى' : 'Top tier reached'),
            style: TextStyle(fontSize: 11, color: textColor),
          ),
        ),
        Text(
          '${_d(context, pct)}%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: pctColor,
          ),
        ),
      ],
    );
  }
}

class _StoreTierCard extends StatelessWidget {
  final _Store store;
  final VoidCallback onOpen;
  const _StoreTierCard({required this.store, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final s = store;
    final cur = s.current;
    return GestureDetector(
      onTap: onOpen,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _C.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                _StoreLogo(url: s.logo),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          color: _C.ink,
                        ),
                      ),
                      Text(
                        isAr
                            ? '${_category(context, s.category)} · برنامج ولاء ${s.name}'
                            : '${_category(context, s.category)} · ${s.name} loyalty',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 11, color: _C.muted),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isAr ? Icons.arrow_back_rounded : Icons.arrow_forward_rounded,
                  color: _C.ink,
                  size: 20,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'مستواك الحالي' : 'Current tier',
                        style: const TextStyle(fontSize: 11, color: _C.muted),
                      ),
                      Text(
                        cur.isEmpty
                            ? (isAr ? 'لسه مبدأتش' : 'Not started')
                            : _tierName(context, cur),
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w900,
                          color: _C.ink,
                        ),
                      ),
                      Text(
                        s.hasNext
                            ? (isAr
                                  ? '${_d(context, s.toNext)} نقطة وتوصل ${_tierName(context, s.next)}'
                                  : '${s.toNext} points to ${_tierName(context, s.next)}')
                            : (isAr
                                  ? 'أعلى مستوى في المتجر'
                                  : 'Top tier at this store'),
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _C.orange,
                        ),
                      ),
                    ],
                  ),
                ),
                _Medal(size: 78, disc: _tierColor(cur, _tierIndex(s, cur))),
              ],
            ),
            const SizedBox(height: 12),
            _Progress(value: s.progress),
            const SizedBox(height: 6),
            _ProgressLabels(s: s),
            const SizedBox(height: 12),
            Container(
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: _C.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isAr ? 'اعرف مزايا مستواك' : 'See your tier perks',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: _C.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A perk card on the detail page.
class _Perk {
  final String asset;
  final String title;
  final String body;
  const _Perk(this.asset, this.title, this.body);
}

List<_Perk> _perks(BuildContext context, Map<String, dynamic> t) {
  final isAr = _isAr(context);
  final out = <_Perk>[];
  final disc = _n(t['discount_percentage']);
  if (disc > 0) {
    out.add(
      _Perk(
        'assets/pics/percent.png',
        isAr
            ? 'خصم ${_d(context, disc.toStringAsFixed(0))}٪'
            : '${disc.toStringAsFixed(0)}% off',
        isAr ? 'على مشترياتك المؤهلة' : 'On eligible purchases',
      ),
    );
  }
  final mult = _n(t['points_multiplier']);
  if (mult > 1) {
    final m = mult == mult.roundToDouble()
        ? mult.toStringAsFixed(0)
        : mult.toStringAsFixed(2);
    out.add(
      _Perk(
        'assets/pics/coin.png',
        isAr ? 'نقاط ×${_d(context, m)}' : 'Points ×$m',
        isAr ? 'على كل طلب مؤهل' : 'On every eligible order',
      ),
    );
  }
  if (t['free_shipping'] == true) {
    out.add(
      _Perk(
        'assets/pics/car.png',
        isAr ? 'توصيل مجاني' : 'Free delivery',
        isAr ? 'على طلباتك من المتجر' : 'On your store orders',
      ),
    );
  }
  for (final p in (t['perks'] is List ? t['perks'] as List : const [])) {
    final text = '$p'.trim();
    if (text.isEmpty) continue;
    final birthday =
        text.toLowerCase().contains('birthday') || text.contains('ميلاد');
    out.add(
      _Perk(
        birthday ? 'assets/pics/gifts.png' : 'assets/pics/rewards.png',
        birthday && isAr ? 'هدية في عيد ميلادك' : text,
        birthday && isAr
            ? 'توصلك من المتجر في يومك المميز'
            : (isAr ? 'ميزة المستوى' : 'Tier perk'),
      ),
    );
  }
  return out;
}

String _perkSummary(BuildContext context, Map<String, dynamic> t) {
  final list = _perks(context, t).map((p) => p.title).take(2).toList();
  return list.join(' + ');
}

/// «تفاصيل المستوى».
class _TierDetailPage extends StatelessWidget {
  final _Store store;
  const _TierDetailPage({required this.store});

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final s = store;
    final cur = s.current;
    final curName = cur.isEmpty ? '' : _tierName(context, cur);
    final perks = cur.isEmpty ? <_Perk>[] : _perks(context, cur);
    final nextName = s.hasNext ? _tierName(context, s.next) : '';
    final nextMin = _n(s.next['min_points']).toInt();

    return Scaffold(
      backgroundColor: _C.page,
      appBar: _appBar(context, isAr ? 'تفاصيل المستوى' : 'Tier details'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          // Store row.
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _C.line),
            ),
            child: Row(
              children: [
                _StoreLogo(url: s.logo, size: 36),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.name,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          color: _C.ink,
                        ),
                      ),
                      Text(
                        isAr
                            ? 'مستواك في برنامج ولاء المتجر'
                            : 'Your tier in this store program',
                        style: const TextStyle(fontSize: 11, color: _C.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Black current-tier card.
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: _C.ink,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'مستواك الحالي' : 'Current tier',
                            style: const TextStyle(
                              color: _C.yellow,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            curName.isEmpty
                                ? (isAr ? 'لسه مبدأتش' : 'Not started')
                                : curName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          if (isAr && '${cur['name'] ?? ''}'.isNotEmpty)
                            Text(
                              '${cur['name']}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.55),
                                fontSize: 12,
                              ),
                            ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Text(
                              isAr
                                  ? 'مزايا المستوى مفعلة'
                                  : 'Tier perks active',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    _Medal(size: 96, disc: _tierColor(cur, _tierIndex(s, cur))),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        s.hasNext
                            ? (isAr
                                  ? 'التقدم للمستوى $nextName'
                                  : 'Progress to $nextName')
                            : (isAr ? 'أعلى مستوى' : 'Top tier'),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Text(
                      '${_d(context, (s.progress * 100).round())}%',
                      style: const TextStyle(
                        color: _C.yellow,
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _Progress(
                  value: s.progress,
                  fill: _C.yellow,
                  track: Colors.white.withValues(alpha: 0.15),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _ProgressLabels(
                        s: s,
                        pctColor: Colors.transparent,
                        textColor: Colors.white.withValues(alpha: 0.6),
                      ),
                    ),
                    if (s.hasNext)
                      Text(
                        isAr
                            ? 'فاضل ${_d(context, s.toNext)} نقطة'
                            : '${s.toNext} points left',
                        style: const TextStyle(
                          color: _C.yellow,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (s.ladder.isNotEmpty) ...[
            const SizedBox(height: 22),
            _title(isAr ? 'رحلتك مع ${s.name}' : 'Your journey at ${s.name}'),
            const SizedBox(height: 10),
            _Journey(store: s),
          ],
          if (perks.isNotEmpty) ...[
            const SizedBox(height: 22),
            _title(isAr ? 'مزاياك في المستوى $curName' : 'Your $curName perks'),
            const SizedBox(height: 10),
            _PerkGrid(perks: perks),
          ],
          if (s.hasNext) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _C.cream,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? '$nextName مستنيك' : '$nextName awaits',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: _C.ink,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'المستوى التالي عند ${_d(context, nextMin)} نقطة'
                              : 'Next tier at $nextMin points',
                          style: const TextStyle(fontSize: 11, color: _C.muted),
                        ),
                        if (_perkSummary(context, s.next).isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            _perkSummary(context, s.next),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: _C.ink,
                            ),
                          ),
                        ],
                        const SizedBox(height: 6),
                        Text(
                          isAr
                              ? 'باقي ${_d(context, s.toNext)} نقطة تأهل'
                              : '${s.toNext} qualifying points left',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _C.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.diamond_rounded,
                    size: 56,
                    color: Color(0xFFFFC21A),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),
            _title(
              isAr
                  ? 'إزاي توصل للمستوى التالي؟'
                  : 'How to reach the next tier?',
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _C.line),
              ),
              child: Column(
                children: [
                  _Step(
                    n: 1,
                    title: isAr ? 'اطلب من ${s.name}' : 'Order from ${s.name}',
                    body: isAr
                        ? 'مشترياتك المؤهلة بتزوّد نقاط مستواك'
                        : 'Eligible purchases add tier points',
                  ),
                  const SizedBox(height: 12),
                  _Step(
                    n: 2,
                    title: isAr
                        ? 'كمّل ${_d(context, nextMin)} نقطة تأهل'
                        : 'Reach $nextMin qualifying points',
                    body: isAr
                        ? 'تترقّى لـ$nextName وتتفعل مزاياه تلقائي'
                        : 'You move up to $nextName automatically',
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          Text(
            isAr
                ? 'نقاط التأهل بتحدد مستواك في المتجر ده فقط.'
                : 'Qualifying points set your tier at this store only.',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: _C.muted),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: () => showStoreBalanceSheet(
                    context,
                    store: {
                      'business_id': s.id,
                      'business_name': s.name,
                      'business_logo': s.logo,
                    },
                  ),
                  style: ElevatedButton.styleFrom(
                    // The app theme pads buttons 16px top/bottom, which clips the label
                    // inside these fixed-height buttons.
                    padding: EdgeInsets.zero,
                    backgroundColor: _C.ink,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: Text(
                    isAr
                        ? 'استخدم نقاطك في ${s.name}'
                        : 'Use your points at ${s.name}',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'المستوى والمزايا مرتبطين بالمتجر'
                    : 'Tier and perks belong to this store',
                style: const TextStyle(fontSize: 10.5, color: _C.muted),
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
      fontSize: 17,
      fontWeight: FontWeight.w900,
      color: _C.ink,
    ),
  );
}

/// «رحلتك»: every tier on one line — passed (cream ✓), current (black, gift),
/// locked (grey lock) — with each tier's threshold under it.
class _Journey extends StatelessWidget {
  final _Store store;
  const _Journey({required this.store});

  @override
  Widget build(BuildContext context) {
    final ladder = store.ladder;
    final curIdx = _tierIndex(store, store.current);
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 16, 10, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < ladder.length; i++)
            Expanded(
              child: Column(
                children: [
                  SizedBox(
                    height: 36,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Connector to the neighbours.
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 3,
                                color: i == 0
                                    ? Colors.transparent
                                    : (i <= curIdx ? _C.orange : _C.line),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 3,
                                color: i == ladder.length - 1
                                    ? Colors.transparent
                                    : (i < curIdx ? _C.orange : _C.line),
                              ),
                            ),
                          ],
                        ),
                        _node(i, curIdx),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _tierName(context, ladder[i]),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: i == curIdx
                          ? FontWeight.w900
                          : FontWeight.w500,
                      color: i > curIdx ? _C.muted : _C.ink,
                    ),
                  ),
                  Text(
                    _d(context, _n(ladder[i]['min_points']).toInt()),
                    style: const TextStyle(fontSize: 10, color: _C.muted),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _node(int i, int curIdx) {
    if (i == curIdx) {
      return Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: _C.ink,
          shape: BoxShape.circle,
          border: Border.all(color: _C.orange, width: 2),
        ),
        child: const Icon(Icons.redeem_rounded, color: _C.yellow, size: 18),
      );
    }
    final passed = i < curIdx;
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: passed ? _C.cream : const Color(0xFFF3F3EF),
        shape: BoxShape.circle,
        border: Border.all(color: passed ? const Color(0xFFF2C200) : _C.line),
      ),
      child: Icon(
        passed ? Icons.check_rounded : Icons.lock_outline_rounded,
        size: 15,
        color: passed ? _C.orange : _C.muted,
      ),
    );
  }
}

class _PerkGrid extends StatelessWidget {
  final List<_Perk> perks;
  const _PerkGrid({required this.perks});

  @override
  Widget build(BuildContext context) {
    final rows = <Widget>[];
    var i = 0;
    while (i < perks.length) {
      // Pairs side by side; an odd one out spans the row (Figma birthday card).
      if (i + 1 < perks.length) {
        rows.add(
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: _PerkCard(perk: perks[i])),
                const SizedBox(width: 10),
                Expanded(child: _PerkCard(perk: perks[i + 1])),
              ],
            ),
          ),
        );
        i += 2;
      } else {
        rows.add(_PerkCard(perk: perks[i], wide: true));
        i += 1;
      }
      rows.add(const SizedBox(height: 10));
    }
    return Column(children: rows);
  }
}

class _PerkCard extends StatelessWidget {
  final _Perk perk;
  final bool wide;
  const _PerkCard({required this.perk, this.wide = false});

  @override
  Widget build(BuildContext context) {
    final art = Image.asset(perk.asset, width: 44, height: 44);
    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          perk.title,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: _C.ink,
          ),
        ),
        const SizedBox(height: 2),
        Text(perk.body, style: const TextStyle(fontSize: 11, color: _C.muted)),
      ],
    );
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _C.line),
      ),
      child: wide
          ? Row(
              children: [
                Expanded(child: text),
                const SizedBox(width: 10),
                art,
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Align(alignment: AlignmentDirectional.centerEnd, child: art),
                const SizedBox(height: 10),
                text,
              ],
            ),
    );
  }
}

class _Step extends StatelessWidget {
  final int n;
  final String title;
  final String body;
  const _Step({required this.n, required this.title, required this.body});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 26,
          height: 26,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: _C.yellow,
            shape: BoxShape.circle,
          ),
          child: Text(
            _d(context, n),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w900,
              color: _C.ink,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                  color: _C.ink,
                ),
              ),
              Text(body, style: const TextStyle(fontSize: 11, color: _C.muted)),
            ],
          ),
        ),
      ],
    );
  }
}
