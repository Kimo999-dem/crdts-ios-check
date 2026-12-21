import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../../config/api_config.dart';
import '../../../services/referral_service.dart';
import '../../../services/socket_service.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';
import '../../cart/cart_screen.dart';
import '../../notifications/notifications_screen.dart';
import 'referral_share_sheet.dart';

/// Tokens of the Figma «الإحالات» frame.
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

/// «الإحالات»: hero, «إحالاتك بالأرقام» (clicks / conversions / rate /
/// purchases) and one card per product the customer shared. Every product has
/// its own referral code; tapping a card opens its share sheet.
class ReferralsScreen extends StatefulWidget {
  const ReferralsScreen({super.key});

  @override
  State<ReferralsScreen> createState() => _ReferralsScreenState();
}

class _ReferralsScreenState extends State<ReferralsScreen> {
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('referrals-change', _onReferralsChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('referrals-change', _onReferralsChange);
    SocketService.disconnect();
    super.dispose();
  }

  void _onReferralsChange(dynamic _) {
    if (mounted) _load();
  }

  Future<void> _load() async {
    try {
      final summary = await WalletService.summary();
      final items = await ReferralService.myReferrals();
      if (!mounted) return;
      setState(() {
        _summary = summary;
        _items = items;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    return Scaffold(
      backgroundColor: _C.page,
      body: SafeArea(
        child: _loading
            ? const SkeletonList(count: 4, leading: 44, roundLeading: true, header: true)
            : RefreshIndicator(
                onRefresh: _load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 32),
                  children: [
                    const _Header(),
                    const SizedBox(height: 14),
                    const _Hero(),
                    const SizedBox(height: 22),
                    _title(
                      isAr ? 'إحالاتك بالأرقام' : 'Your referrals in numbers',
                    ),
                    const SizedBox(height: 10),
                    _Stats(summary: _summary),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: _title(
                            isAr ? 'إحالات المنتجات' : 'Product referrals',
                          ),
                        ),
                        Text(
                          _countLabel(context, _items.length),
                          style: const TextStyle(fontSize: 11, color: _C.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (_items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 30),
                        child: Text(
                          isAr
                              ? 'شارك رابط أي منتج من صفحته وهتلاقي إحالتك هنا'
                              : 'Share any product link and your referral shows here',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: _C.muted),
                        ),
                      ),
                    for (final it in _items)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _ProductCard(
                          item: it,
                          onTap: () =>
                              showReferralShareSheet(context, item: it),
                        ),
                      ),
                  ],
                ),
              ),
      ),
    );
  }

  static String _countLabel(BuildContext c, int n) {
    if (!_isAr(c)) return '$n product${n == 1 ? '' : 's'}';
    if (n == 1) return 'منتج واحد';
    if (n == 2) return 'منتجين';
    return '${_d(c, n)} منتجات';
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

/// Back chevron + «الإحالات» with the «› المحفظة» crumb; bell and cart on
/// the end side.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    Widget circle(IconData icon, VoidCallback onTap) => GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          border: Border.all(color: _C.line),
        ),
        child: Icon(icon, size: 19, color: _C.ink),
      ),
    );
    return Row(
      children: [
        IconButton(
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          color: _C.ink,
          padding: EdgeInsets.zero,
          visualDensity: VisualDensity.compact,
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isAr ? 'الإحالات' : 'Referrals',
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: _C.ink,
                ),
              ),
              Text(
                isAr ? '‹ المحفظة' : '‹ Wallet',
                style: const TextStyle(fontSize: 11, color: _C.muted),
              ),
            ],
          ),
        ),
        circle(
          Icons.notifications_none_rounded,
          () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const NotificationsScreen()),
          ),
        ),
        const SizedBox(width: 8),
        circle(
          Icons.shopping_cart_outlined,
          () => Navigator.of(
            context,
          ).push(MaterialPageRoute(builder: (_) => const CartScreen())),
        ),
      ],
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero();

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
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
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _C.yellow,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    isAr ? 'مكافآت المشاركة' : 'Sharing rewards',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _C.ink,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  isAr
                      ? 'ترشيح منك،\nهدية ليك.'
                      : 'You refer,\nyou get a gift.',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    height: 1.25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? 'تابع إحالاتك واقرب لمكافآتك.'
                      : 'Track your referrals, get closer to rewards.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          const _NetworkArt(size: 118),
        ],
      ),
    );
  }
}

/// Two people joined to a gift by orange links (the Figma hero artwork).
class _NetworkArt extends StatelessWidget {
  final double size;
  const _NetworkArt({required this.size});

  @override
  Widget build(BuildContext context) {
    Widget node(double d, Color bg, IconData icon, Color fg) => Container(
      width: d,
      height: d,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Icon(icon, color: fg, size: d * 0.55),
    );
    final big = size * 0.42;
    final small = size * 0.3;
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Positioned.fill(child: CustomPaint(painter: _LinksPainter())),
          Positioned(
            left: 0,
            top: size * 0.3,
            child: node(big, _C.yellow, Icons.person_rounded, _C.ink),
          ),
          Positioned(
            right: size * 0.08,
            top: 0,
            child: node(small, _C.orange, Icons.person_rounded, Colors.white),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: node(big * 0.95, _C.orange, Icons.redeem_rounded, _C.yellow),
          ),
        ],
      ),
    );
  }
}

class _LinksPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = _C.orange
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    final a = Offset(s.width * 0.21, s.height * 0.51);
    canvas.drawLine(a, Offset(s.width * 0.77, s.height * 0.15), p);
    canvas.drawLine(a, Offset(s.width * 0.8, s.height * 0.8), p);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Stats extends StatelessWidget {
  final Map<String, dynamic> summary;
  const _Stats({required this.summary});

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final clicks = _n(summary['referral_clicks']).toInt();
    final conv = _n(summary['referral_conversions']).toInt();
    final rate = _n(summary['referral_rate']).toInt();
    final purchases = _n(summary['referral_purchases']);
    final money = purchases == purchases.roundToDouble()
        ? purchases.toStringAsFixed(0)
        : purchases.toStringAsFixed(2);
    Widget pair(Widget a, Widget b) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(child: a),
          const SizedBox(width: 10),
          Expanded(child: b),
        ],
      ),
    );
    return Column(
      children: [
        pair(
          _StatCard(
            value: _d(context, clicks),
            label: isAr ? 'النقرات' : 'Clicks',
            asset: 'assets/pics/mouse.png',
          ),
          _StatCard(
            value: _d(context, conv),
            label: isAr ? 'التحويلات' : 'Conversions',
            asset: 'assets/pics/form.png',
          ),
        ),
        const SizedBox(height: 10),
        pair(
          _StatCard(
            value: isAr ? '${_d(context, rate)}٪' : '$rate%',
            label: isAr ? 'معدل التحويل' : 'Conversion rate',
            asset: 'assets/pics/percent.png',
          ),
          _StatCard(
            value: isAr ? '${_d(context, money)} ج.م' : '$money EGP',
            label: isAr ? 'إجمالي المشتريات' : 'Total purchases',
            asset: 'assets/pics/wallet2.png',
          ),
        ),
      ],
    );
  }
}

class _StatCard extends StatelessWidget {
  final String value;
  final String label;
  final String asset;
  const _StatCard({
    required this.value,
    required this.label,
    required this.asset,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 14, 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: _C.ink,
                    ),
                  ),
                ),
              ),
              Image.asset(asset, width: 42, height: 42),
            ],
          ),
          const SizedBox(height: 14),
          Text(label, style: const TextStyle(fontSize: 12, color: _C.muted)),
        ],
      ),
    );
  }
}

/// One shared product: art + name + store, reward pill, clicks / conversion
/// counts, progress to the reward and the «what's left» line.
class _ProductCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onTap;
  const _ProductCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final name = '${item['product_name'] ?? ''}';
    final store = '${item['business_name'] ?? ''}';
    final img = '${item['product_image'] ?? ''}'.trim();
    final pill = '${item['reward_pill'] ?? ''}'.trim();
    final clicks = _n(item['clicks']).toInt();
    final done = _n(item['conversions_done']).toInt();
    final required = item['max_referrals'] is num
        ? (item['max_referrals'] as num).toInt()
        : 0;
    final completed = '${item['status']}' == 'completed';
    final left = required > 0 ? (required - done).clamp(0, required) : 0;
    final fraction = required > 0 ? (done / required).clamp(0.0, 1.0) : 0.0;

    String leftLine() {
      if (completed && left == 0) {
        return isAr ? 'هديتك جاهزة، مبروك!' : 'Your gift is ready!';
      }
      if (required <= 0) {
        return isAr
            ? 'شارك الرابط عشان أصحابك يطلبوا ويوصلك مكافأتك.'
            : 'Share the link so friends order and you get rewarded.';
      }
      if (!isAr) return '$left successful referrals left to your gift.';
      if (left == 1) return 'لسه فاضل إحالة واحدة ناجحة على هديتك.';
      if (left == 2) return 'لسه فاضل إحالتين ناجحتين على هديتك.';
      return 'لسه فاضل ${_d(context, left)} إحالات ناجحة على هديتك.';
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: _C.cream,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: img.isEmpty
                      ? Image.asset(
                          'assets/pics/rewards.png',
                          fit: BoxFit.contain,
                        )
                      : Image.network(
                          ApiConfig.assetUrl(img),
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Image.asset(
                            'assets/pics/rewards.png',
                            fit: BoxFit.contain,
                          ),
                        ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          color: _C.ink,
                        ),
                      ),
                      Text(
                        store,
                        style: const TextStyle(fontSize: 12, color: _C.muted),
                      ),
                    ],
                  ),
                ),
                if (pill.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: _C.cream,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      pill,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: _C.ink,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(height: 1, color: _C.line),
            const SizedBox(height: 12),
            Row(
              children: [
                // LTR so the arrow keeps pointing up-right in Arabic too.
                const Directionality(
                  textDirection: TextDirection.ltr,
                  child: Icon(
                    Icons.trending_up_rounded,
                    size: 18,
                    color: _C.orange,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  isAr ? '${_d(context, clicks)} نقرة' : '$clicks clicks',
                  style: const TextStyle(fontSize: 12, color: _C.muted),
                ),
                const SizedBox(width: 24),
                const Icon(Icons.check_rounded, size: 18, color: _C.orange),
                const SizedBox(width: 4),
                Text(
                  isAr ? '${_d(context, done)} تحويل' : '$done conversions',
                  style: const TextStyle(fontSize: 12, color: _C.muted),
                ),
              ],
            ),
            if (required > 0) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      pill.isNotEmpty
                          ? (isAr ? 'التقدم نحو $pill' : 'Progress to $pill')
                          : (isAr
                                ? 'التقدم نحو هديتك'
                                : 'Progress to your gift'),
                      style: const TextStyle(fontSize: 12, color: _C.muted),
                    ),
                  ),
                  Text(
                    '$done / $required',
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: _C.ink,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 6,
                  backgroundColor: _C.line,
                  valueColor: const AlwaysStoppedAnimation(_C.orange),
                ),
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    leftLine(),
                    style: const TextStyle(fontSize: 12, color: _C.muted),
                  ),
                ),
                Icon(
                  isAr
                      ? Icons.chevron_left_rounded
                      : Icons.chevron_right_rounded,
                  color: _C.ink,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
