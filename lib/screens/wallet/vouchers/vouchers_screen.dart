import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/services.dart';

import '../../../config/api_config.dart';
import '../../../services/socket_service.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';
import '../gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import '../gift_cards/widgets/gift_card_visual.dart' show GiftCardColors;
import 'widgets/voucher_code_sheet.dart';
import '../../../main_widgets/app_toast.dart';

/// «فاوتشراتي» — same look as the gift cards system: black hero with the
/// available count, two tabs (available / used — no «all»), and one black
/// ticket per voucher. Only usable vouchers are counted.
class VouchersScreen extends StatefulWidget {
  const VouchersScreen({super.key});

  @override
  State<VouchersScreen> createState() => _VouchersScreenState();
}

class _VouchersScreenState extends State<VouchersScreen> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;
  bool _showUsed = false;

  /// Used, or past its expiry — either way it can no longer be spent.
  static bool spent(Map<String, dynamic> v) {
    if (v['is_used'] == 1 || v['is_used'] == true) return true;
    final exp = DateTime.tryParse('${v['expires_at'] ?? ''}');
    return exp != null && exp.isBefore(DateTime.now());
  }

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('vouchers-change', _onChange);
  }

  void _onChange(dynamic _) {
    if (mounted) _load();
  }

  @override
  void dispose() {
    SocketService.socket.off('vouchers-change', _onChange);
    SocketService.disconnect();
    super.dispose();
  }

  Future<void> _load() async {
    final data = await WalletService.vouchers(all: true);
    if (!mounted) return;
    setState(() {
      _items = data;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final available = _items.where((v) => !spent(v)).toList();
    final used = _items.where(spent).toList();
    final shown = _showUsed ? used : available;

    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(context, isAr ? 'فاوتشراتي' : 'My vouchers'),
      body: _loading
          ? const SkeletonList(count: 6, leading: 56)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                children: [
                  _Hero(available: available.length, used: used.length),
                  const SizedBox(height: 16),
                  _Tabs(
                    showUsed: _showUsed,
                    available: available.length,
                    used: used.length,
                    onChanged: (v) => setState(() => _showUsed = v),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Text(
                        _showUsed
                            ? (isAr ? 'فاوتشرات مستخدمة' : 'Used vouchers')
                            : (isAr
                                  ? 'فاوتشراتك المتاحة'
                                  : 'Your available vouchers'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                      ),
                      const Spacer(),
                      _Chip(
                        text: isAr
                            ? '${_d(context, shown.length)} فاوتشر'
                            : '${shown.length} vouchers',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Text(
                        _showUsed
                            ? (isAr
                                  ? 'مفيش فاوتشرات مستخدمة'
                                  : 'No used vouchers')
                            : (isAr
                                  ? 'مفيش فاوتشرات متاحة دلوقتي'
                                  : 'No available vouchers yet'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: GiftCardColors.muted),
                      ),
                    ),
                  for (final v in shown)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: VoucherTicket(
                        item: v,
                        used: spent(v),
                        onTap: () => showVoucherCodeSheet(context, item: v),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

String _d(BuildContext c, Object v) =>
    Localizations.localeOf(c).languageCode == 'ar'
    ? toArabicDigits('$v')
    : '$v';

class _Hero extends StatelessWidget {
  final int available;
  final int used;
  const _Hero({required this.available, required this.used});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: GiftCardColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'فاوتشراتك المتاحة' : 'Available vouchers',
                  style: const TextStyle(
                    color: GiftCardColors.yellow,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? '${_d(context, available)} فاوتشر'
                      : '$available vouchers',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 32,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? 'وفّر بيها في طلبك الجاي · ${_d(context, used)} مستخدم'
                      : 'Save on your next order · $used used',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset('assets/pics/vouchers.png', width: 78, height: 78),
        ],
      ),
    );
  }
}

class _Tabs extends StatelessWidget {
  final bool showUsed;
  final int available;
  final int used;
  final ValueChanged<bool> onChanged;
  const _Tabs({
    required this.showUsed,
    required this.available,
    required this.used,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    Widget tab(String label, int count, bool active, bool value) => Expanded(
      child: GestureDetector(
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: active ? GiftCardColors.ink : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: active ? Colors.white : GiftCardColors.muted,
                ),
              ),
              const SizedBox(width: 6),
              Container(
                width: 18,
                height: 18,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? GiftCardColors.yellow : GiftCardColors.line,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  _d(context, count),
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: GiftCardColors.ink,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GiftCardColors.line),
      ),
      child: Row(
        children: [
          tab(isAr ? 'متاح' : 'Available', available, !showUsed, false),
          tab(isAr ? 'مستخدم' : 'Used', used, showUsed, true),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  final String text;
  const _Chip({required this.text});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: GiftCardColors.cream,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: GiftCardColors.ink,
      ),
    ),
  );
}

/// One voucher as a black ticket: store + title on top, the discount large,
/// a perforated divider, then code (copy) and validity. Used / expired
/// tickets go grey with the yellow «تم الاستخدام» stamp.
class VoucherTicket extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool used;
  final VoidCallback onTap;
  const VoucherTicket({
    super.key,
    required this.item,
    required this.used,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final title = '${item['title'] ?? ''}'.trim();
    final store = '${item['business_name'] ?? ''}'.trim();
    final logo = '${item['business_logo'] ?? ''}'.trim();
    final code = '${item['code'] ?? ''}'.trim();
    final pct = item['is_percentage'] == 1 || item['is_percentage'] == true;
    final value = WalletService.toDouble(item['discount_value']);
    final v = value == value.roundToDouble()
        ? value.toStringAsFixed(0)
        : value.toStringAsFixed(2);
    final amount = pct
        ? (isAr ? 'خصم ${_d(context, v)}٪' : '$v% off')
        : (isAr ? 'خصم ${_d(context, v)} ج.م' : '$v EGP off');
    final exp = DateTime.tryParse('${item['expires_at'] ?? ''}');
    final isUsed = item['is_used'] == 1 || item['is_used'] == true;
    // Expired without ever being used — labelled «منتهي», not «مستخدم».
    final expired = !isUsed && exp != null && exp.isBefore(DateTime.now());
    final subtle = Colors.white.withValues(alpha: 0.6);

    Widget ticket = Container(
      decoration: BoxDecoration(
        color: used ? const Color(0xFF55554F) : GiftCardColors.ink,
        borderRadius: BorderRadius.circular(20),
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Yellow corner disc, like the gift card artwork.
          PositionedDirectional(
            end: -40,
            top: -40,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: GiftCardColors.yellow.withValues(alpha: used ? 0.25 : 1),
                shape: BoxShape.circle,
              ),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      padding: const EdgeInsets.all(3),
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                      ),
                      child: ClipOval(
                        child: logo.isEmpty
                            ? const Icon(
                                Icons.storefront,
                                size: 20,
                                color: GiftCardColors.ink,
                              )
                            : Image.network(
                                ApiConfig.assetUrl(logo),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.storefront,
                                  size: 20,
                                  color: GiftCardColors.ink,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            amount,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            [
                              if (title.isNotEmpty) title,
                              if (store.isNotEmpty) store,
                            ].join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: used ? subtle : GiftCardColors.yellow,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const _Perforation(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'كود الخصم' : 'Code',
                            style: TextStyle(color: subtle, fontSize: 10.5),
                          ),
                          Text(
                            code,
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: used ? subtle : Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              decoration: used
                                  ? TextDecoration.lineThrough
                                  : null,
                              decorationColor: subtle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!used && code.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: code));
                          AppToast.snack(
                            context,
                            SnackBar(
                              content: Text(
                                isAr ? 'اتنسخ الكود' : 'Code copied',
                              ),
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isAr ? 'نسخ' : 'Copy',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 4),
                              const Icon(
                                Icons.copy_rounded,
                                size: 13,
                                color: GiftCardColors.yellow,
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        _StatusPill(used: used, expired: expired),
                        if (exp != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            isAr
                                ? 'صالح حتى ${_d(context, '${exp.day}/${exp.month}/${exp.year}')}'
                                : 'Valid until ${exp.day}/${exp.month}/${exp.year}',
                            style: TextStyle(color: subtle, fontSize: 10.5),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (used)
            Positioned.fill(
              child: Center(
                child: Transform.rotate(
                  angle: -0.2,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      border: Border.all(
                        color: GiftCardColors.yellow,
                        width: 2.5,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      expired
                          ? (isAr ? 'منتهي' : 'EXPIRED')
                          : (isAr ? 'تم الاستخدام' : 'USED'),
                      style: const TextStyle(
                        color: GiftCardColors.yellow,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.12),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ticket,
      ),
    );
  }
}

/// Dashed tear line with half-circle notches on both edges.
class _Perforation extends StatelessWidget {
  const _Perforation();

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 18,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: LayoutBuilder(
              builder: (context, box) {
                final n = (box.maxWidth / 10).floor();
                return Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(
                    n,
                    (_) => Container(
                      width: 5,
                      height: 1.5,
                      color: Colors.white.withValues(alpha: 0.25),
                    ),
                  ),
                );
              },
            ),
          ),
          for (final side in [Alignment.centerLeft, Alignment.centerRight])
            Align(
              alignment: side,
              child: FractionalTranslation(
                translation: Offset(
                  side == Alignment.centerLeft ? -0.5 : 0.5,
                  0,
                ),
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: const BoxDecoration(
                    color: GiftCardColors.page,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final bool used;
  final bool expired;
  const _StatusPill({required this.used, required this.expired});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: used ? const Color(0xFF9A9A92) : GiftCardColors.orange,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            !used
                ? (isAr ? 'متاح' : 'Active')
                : expired
                ? (isAr ? 'منتهي' : 'Expired')
                : (isAr ? 'مُستخدم' : 'Used'),
            style: const TextStyle(
              color: GiftCardColors.ink,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
