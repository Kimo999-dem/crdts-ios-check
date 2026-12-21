import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/app_toast.dart';
import '../../../services/cashback_service.dart';
import '../../../services/network_service.dart';
import '../../../services/socket_service.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';
import '../../discover/store_detail/widgets/store_design.dart';
import '../game_gifts/widgets/game_gift_ticket.dart' show GameGift;
import '../gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import '../rewards/free_product.dart' show isFreeProductReward;
import 'store_logo.dart';

/// «استخدم رصيدك»: three full pages (design «استخدم رصيدك»), opened from the wallet's top card and from a store's
/// points / tier pages:
///   01 «اختار المتجر»   — the stores where the customer holds something;
///   02 «اختيار المزايا» — points and cashback with steppers, the store's vouchers, gift cards, rewards and free
///                          products; «إنشاء كود QR» stays off until something is picked;
///   03 «كود الاستخدام»  — the single QR the cashier scans.
/// Game gifts that are not claimed yet are offered with a «استلم» button (a play id is not something the till can use:
/// claiming mints the real voucher). Only gift cards that can really pay are listed — the server enforces the same.
///
/// [store] (`business_id` / `business_name` / `business_logo`) skips page 01.
void showStoreBalanceSheet(BuildContext context, {Map<String, dynamic>? store}) {
  final id = (store?['business_id'] ?? store?['businessId'])?.toString() ?? '';
  Navigator.of(context).push(
    MaterialPageRoute(
      builder: (_) => id.isEmpty
          ? const ChooseStoreScreen()
          : ChooseBenefitsScreen(
              store: {'business_id': id, 'business_name': store!['business_name']?.toString() ?? '', 'business_logo': store['business_logo']?.toString()},
            ),
    ),
  );
}

/// Lifetime of a pay code, in minutes: must match the server (`wallet_pay_codes.expires_at`).
const int kPayCodeTtlMinutes = 30;

const List<String> _events = ['points-updated', 'cashback-change', 'orders-change', 'order-status-updated', 'rewards-change', 'vouchers-change', 'gift-cards-change', 'games-change'];

String _bizId(Map<String, dynamic> r) => (r['business_id'] ?? r['businessId'])?.toString() ?? '';
String _rowId(Map<String, dynamic> r) => (r['id'] ?? r['reward_id'] ?? r['voucher_id'] ?? '').toString();
bool _isAr(BuildContext c) => Localizations.localeOf(c).languageCode == 'ar';

String _num(BuildContext c, num v) {
  final s = v == v.roundToDouble() ? v.round().toString() : v.toStringAsFixed(2);
  return _isAr(c) ? toArabicDigits(s) : s;
}

String _egp(BuildContext c) => _isAr(c) ? 'ج.م' : 'EGP';

/// The head of every step: «0N / 03», «استخدام الرصيد في المتجر» and the three-part bar.
class _Progress extends StatelessWidget {
  final int step;
  const _Progress({required this.step});

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr ? 'استخدام الرصيد في المتجر' : 'Using your balance in the store',
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: StoreDesign.ink),
                ),
              ),
              Text('0$step / 03', key: const Key('use-step'), textDirection: TextDirection.ltr, style: const TextStyle(fontSize: 11.5, color: StoreDesign.muted)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              for (var i = 1; i <= 3; i++) ...[
                if (i > 1) const SizedBox(width: 3),
                Expanded(child: Container(height: 3, decoration: BoxDecoration(color: i <= step ? StoreDesign.yellow : StoreDesign.line, borderRadius: BorderRadius.circular(2)))),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────── 01 ─────────────────────────────────────────────

class ChooseStoreScreen extends StatefulWidget {
  const ChooseStoreScreen({super.key});

  @override
  State<ChooseStoreScreen> createState() => _ChooseStoreScreenState();
}

class _ChooseStoreScreenState extends State<ChooseStoreScreen> {
  List<Map<String, dynamic>> _stores = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    for (final e in _events) {
      SocketService.socket.on(e, _onChange);
    }
  }

  void _onChange(dynamic _) {
    if (mounted) _load();
  }

  @override
  void dispose() {
    for (final e in _events) {
      SocketService.socket.off(e, _onChange);
    }
    SocketService.disconnect();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final byId = <String, Map<String, dynamic>>{};
      Map<String, dynamic> entry(Map<String, dynamic> r) => byId.putIfAbsent(
        _bizId(r),
        () => {'business_id': _bizId(r), 'business_name': r['business_name']?.toString() ?? '', 'business_logo': r['business_logo']?.toString(), 'points': 0.0, 'cashback': 0.0},
      );
      for (final p in await WalletService.points()) {
        if (_bizId(p).isEmpty) continue;
        entry(p)['points'] = WalletService.toDouble(p['points']);
      }
      for (final c in await WalletService.cashback()) {
        if (_bizId(c).isEmpty) continue;
        entry(c)['cashback'] = WalletService.toDouble(c['balance'] ?? c['cashback'] ?? c['cashback_balance']);
      }
      // stores with only vouchers / rewards / cards / gifts are listed too
      for (final list in [await WalletService.vouchers(), await WalletService.rewards(), await WalletService.giftCards(), await WalletService.gameGifts()]) {
        for (final r in list) {
          if (_bizId(r).isNotEmpty) entry(r);
        }
      }
      if (!mounted) return;
      setState(() {
        _stores = byId.values.toList();
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final n = _stores.length;
    final count = isAr ? (n == 1 ? 'متجر' : (n == 2 ? 'متجران' : '${toArabicDigits('$n')} متاجر')) : '$n stores';
    return Scaffold(
      backgroundColor: StoreDesign.page,
      appBar: giftCardAppBar(context, isAr ? 'استخدم رصيدك' : 'Use your balance'),
      body: Column(
        children: [
          const _Progress(step: 1),
          Expanded(
            child: _loading
                ? const SkeletonSection(lines: 3)
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
                    children: [
                      Text(isAr ? 'اختار المتجر' : 'Pick the store', textAlign: TextAlign.center, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                      const SizedBox(height: 6),
                      Text(isAr ? 'كل متجر له رصيد ومزايا تقدر تستخدمها عند الكاشير.' : 'Every store has its own balance and perks to use at the till.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: StoreDesign.muted)),
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(color: StoreDesign.cream, borderRadius: BorderRadius.circular(22)),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(isAr ? 'رصيدك يخصّ متجرك' : 'Your balance belongs to its store', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                                  const SizedBox(height: 4),
                                  Text(isAr ? 'اختار المكان اللي هتستخدم فيه الكود.' : 'Choose where you will use the code.', style: const TextStyle(fontSize: 11.5, color: StoreDesign.muted)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            Image.asset('assets/pics/wallet2.png', width: 70, height: 70, fit: BoxFit.contain),
                          ],
                        ),
                      ),
                      const SizedBox(height: 22),
                      if (_stores.isEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 30),
                          child: Text(AppLocalizations.of(context).tr('store_balance_empty'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: StoreDesign.muted)),
                        )
                      else ...[
                        Row(
                          children: [
                            Expanded(child: Text(isAr ? 'متاجر عندك فيها رصيد' : 'Stores where you have a balance', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: StoreDesign.ink))),
                            Container(
                              key: const Key('use-stores-count'),
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                              child: Text(count, style: const TextStyle(fontSize: 11, color: StoreDesign.muted)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        for (final s in _stores) ...[
                          GestureDetector(
                            key: Key('use-store-${s['business_id']}'),
                            behavior: HitTestBehavior.opaque,
                            onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => ChooseBenefitsScreen(store: s))),
                            child: Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: StoreDesign.line)),
                              child: Row(
                                children: [
                                  StoreLogo(logoUrl: s['business_logo'] as String?, size: 46),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text((s['business_name']?.toString() ?? '').isEmpty ? '...' : s['business_name'].toString(), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                                        const SizedBox(height: 3),
                                        Text(
                                          isAr
                                              ? '${_num(context, (s['points'] as double?) ?? 0)} نقطة · ${_num(context, (s['cashback'] as double?) ?? 0)} ج.م كاش باك'
                                              : '${_num(context, (s['points'] as double?) ?? 0)} points · ${_num(context, (s['cashback'] as double?) ?? 0)} EGP cashback',
                                          style: const TextStyle(fontSize: 11, color: StoreDesign.muted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(Icons.chevron_left_rounded, color: StoreDesign.muted),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        const SizedBox(height: 12),
                        Text(isAr ? 'تختار الرصيد والمزايا في الخطوة الجاية.' : 'You pick the balance and perks in the next step.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 11, color: StoreDesign.muted)),
                      ],
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────── 02 ─────────────────────────────────────────────

class ChooseBenefitsScreen extends StatefulWidget {
  final Map<String, dynamic> store;
  const ChooseBenefitsScreen({super.key, required this.store});

  @override
  State<ChooseBenefitsScreen> createState() => _ChooseBenefitsScreenState();
}

class _ChooseBenefitsScreenState extends State<ChooseBenefitsScreen> {
  List<Map<String, dynamic>> _vouchers = [];
  List<Map<String, dynamic>> _rewards = [];
  List<Map<String, dynamic>> _freeRewards = []; // free-product rewards: listed with the free products
  List<GameGift> _products = [];
  List<Map<String, dynamic>> _cards = [];
  double _points = 0;
  double _cashback = 0;
  double _cashbackMax = 0;
  // Crdts Network: when the store takes it, the code asks the cashier to take the store's share of the bill from it
  NetworkInfo _network = const NetworkInfo();
  bool _selNetwork = false;
  bool _loading = true;
  bool _creating = false;
  final Set<String> _claiming = {};

  int _selPoints = 0;
  double _selCashback = 0;
  String? _selVoucher;
  final Set<String> _selProducts = {}; // the voucher ids of claimed free products
  final Set<String> _selRewards = {};
  final Set<String> _selCards = {};

  String get _id => widget.store['business_id']?.toString() ?? '';

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    for (final e in _events) {
      SocketService.socket.on(e, _onChange);
    }
  }

  void _onChange(dynamic _) {
    if (mounted) _load();
  }

  @override
  void dispose() {
    for (final e in _events) {
      SocketService.socket.off(e, _onChange);
    }
    SocketService.disconnect();
    super.dispose();
  }

  double _cashCap() => _cashbackMax > 0 ? _cashback.clamp(0, _cashbackMax).toDouble() : _cashback;

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        WalletService.vouchers(),
        WalletService.rewards(),
        WalletService.gameGifts(),
        WalletService.giftCards(),
        WalletService.points(),
        CashbackService.balance(_id),
        NetworkService.checkout(_id),
      ]);
      final vouchers = (results[0] as List).cast<Map<String, dynamic>>();
      final rewards = (results[1] as List).cast<Map<String, dynamic>>();
      final gifts = (results[2] as List).cast<Map<String, dynamic>>();
      final cards = (results[3] as List).cast<Map<String, dynamic>>();
      final pointRows = (results[4] as List).cast<Map<String, dynamic>>();
      final cb = results[5] as Map<String, double>;
      final network = results[6] as NetworkInfo;
      if (!mounted) return;
      bool mine(Map<String, dynamic> r) => _bizId(r) == _id;
      bool usableVoucher(Map<String, dynamic> v) =>
          v['is_used'] != 1 && v['is_used'] != true && (v['expires_at'] == null || (DateTime.tryParse(v['expires_at'].toString())?.isAfter(DateTime.now()) ?? true));
      setState(() {
        // free products: product wins (claimed or still to claim) and the store's manual gifts, not used yet
        _products = [
          for (final g in gifts.where(mine).map(GameGift.new))
            // reward products are added from the rewards list below and partnership gifts are shown by their own code
            if (!g.lost && !g.used && g.source == 'game' && g.isProduct) g,
        ];
        final productVoucherIds = _products.map((g) => g.voucherId).whereType<String>().toSet();
        _vouchers = vouchers
            .where(mine)
            .where(usableVoucher)
            .where((v) => v['free_product_gift'] != true && !productVoucherIds.contains(_rowId(v)))
            .toList();
        final held = rewards.where(mine).where((r) => r['status'] == 'granted' || r['status'] == 'active').toList();
        _freeRewards = held.where(isFreeProductReward).toList();
        _rewards = held.where((r) => !isFreeProductReward(r)).toList();
        _cards = cards.where(mine).where(WalletService.isUsableGiftCard).toList();
        _points = 0;
        for (final p in pointRows.where(mine)) {
          _points = WalletService.toDouble(p['points']);
        }
        _cashback = cb['balance'] ?? 0;
        _cashbackMax = cb['max_per_order'] ?? 0;
        _network = network;
        if (!network.eligible || network.balance <= 0) _selNetwork = false;
        // keep the selection inside the fresh data
        if (_selPoints > _points.toInt()) _selPoints = _points.toInt();
        if (_selCashback > _cashCap()) _selCashback = _cashCap();
        if (_selVoucher != null && !_vouchers.any((v) => _rowId(v) == _selVoucher)) _selVoucher = null;
        _selProducts.removeWhere((id) => !productVoucherIds.contains(id));
        _selRewards.removeWhere((id) => !held.any((r) => _rowId(r) == id));
        _selCards.removeWhere((id) => !_cards.any((c) => _rowId(c) == id));
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _hasSelection => _selNetwork || _selPoints > 0 || _selCashback > 0 || _selVoucher != null || _selProducts.isNotEmpty || _selRewards.isNotEmpty || _selCards.isNotEmpty;

  /// «٥٠ ج.م + فاوتشر»: what was picked, in a line.
  String _summary(BuildContext context) {
    final isAr = _isAr(context);
    final parts = <String>[
      if (_selPoints > 0) isAr ? '${_num(context, _selPoints)} نقطة' : '${_num(context, _selPoints)} points',
      if (_selCashback > 0) '${_num(context, _selCashback)} ${_egp(context)}',
      if (_selVoucher != null) isAr ? 'فاوتشر' : 'voucher',
      if (_selProducts.isNotEmpty || _freeRewards.any((r) => _selRewards.contains(_rowId(r)))) isAr ? 'منتج مجاني' : 'free product',
      if (_rewards.any((r) => _selRewards.contains(_rowId(r)))) isAr ? 'مكافأة' : 'reward',
      if (_selCards.isNotEmpty) isAr ? 'بطاقة هدية' : 'gift card',
      if (_selNetwork) isAr ? 'كريدتس نتورك' : 'Crdts Network',
    ];
    return parts.join(' + ');
  }

  Future<void> _claim(GameGift g) async {
    setState(() => _claiming.add(g.id));
    final outcome = await WalletService.claimGameGift(g.id);
    if (!mounted) return;
    if (outcome == ClaimOutcome.failed) {
      AppToast.show(context, _isAr(context) ? 'تعذّر استلام الهدية الآن' : 'Could not collect the gift right now');
    }
    await _load();
    if (mounted) setState(() => _claiming.remove(g.id));
  }

  Future<void> _create() async {
    if (_creating || !_hasSelection) return;
    setState(() => _creating = true);
    final result = await WalletService.createPayCode(
      businessId: _id,
      points: _selPoints,
      cashback: _selCashback,
      voucherIds: [if (_selVoucher != null) _selVoucher!, ..._selProducts],
      customerRewardIds: _selRewards.toList(),
      giftCardIds: _selCards.toList(),
      // a play id is not a credential the till can use: free products are packed as their claimed voucher
      gameGiftIds: const [],
      network: _selNetwork,
    );
    if (!mounted) return;
    setState(() => _creating = false);
    final code = result?['code']?.toString() ?? '';
    if (code.isEmpty) {
      AppToast.snack(context, SnackBar(content: Text(AppLocalizations.of(context).tr('store_balance_qr_failed'))));
      return;
    }
    double giftValue = 0;
    for (final c in _cards) {
      if (_selCards.contains(_rowId(c))) giftValue += WalletService.toDouble(c['remaining_value'] ?? c['amount']);
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ShowPayCodeScreen(store: widget.store, code: code, summary: _summary(context), giftValue: giftValue)));
    if (mounted) _load();
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(top: 18, bottom: 10),
    child: Text(t, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
  );

  Widget _amountCard({
    required String keyName,
    required String asset,
    required String title,
    required String available,
    required String value,
    VoidCallback? onMinus,
    VoidCallback? onPlus,
    VoidCallback? onAll,
  }) {
    Widget btn(IconData icon, VoidCallback? onTap, Key key) => InkWell(
      key: key,
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, size: 18, color: onTap == null ? StoreDesign.line : StoreDesign.ink)),
    );
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(18), border: Border.all(color: StoreDesign.line)),
      child: Row(
        children: [
          Image.asset(asset, width: 32, height: 32),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                const SizedBox(height: 2),
                Text(available, style: const TextStyle(fontSize: 11, color: StoreDesign.muted)),
              ],
            ),
          ),
          if (onAll != null)
            InkWell(
              key: Key('use-$keyName-all'),
              onTap: onAll,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: StoreDesign.cream, borderRadius: BorderRadius.circular(10)),
                child: Text(_isAr(context) ? 'الكل' : 'All', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: StoreDesign.ink)),
              ),
            ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(color: StoreDesign.page, borderRadius: BorderRadius.circular(14)),
            child: Row(
              children: [
                btn(Icons.remove, onMinus, Key('use-$keyName-minus')),
                ConstrainedBox(constraints: const BoxConstraints(minWidth: 26), child: Text(value, key: Key('use-$keyName-value'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: StoreDesign.ink))),
                btn(Icons.add, onPlus, Key('use-$keyName-plus')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _pickRow({required String keyName, required String asset, required String title, required String subtitle, required bool selected, required VoidCallback? onTap, Widget? trailing}) {
    return GestureDetector(
      key: Key(keyName),
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFFF8DD) : Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? const Color(0xFFEBCD5A) : StoreDesign.line),
        ),
        child: Row(
          children: [
            Image.asset(asset, width: 32, height: 32),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                  if (subtitle.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(subtitle, style: const TextStyle(fontSize: 11, color: StoreDesign.muted)),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing ?? Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, color: selected ? StoreDesign.ink : StoreDesign.line),
          ],
        ),
      ),
    );
  }

  String _voucherSubtitle(BuildContext c, Map<String, dynamic> v) {
    final pct = v['is_percentage'] == 1 || v['is_percentage'] == true;
    final value = WalletService.toDouble(v['discount_value']);
    return pct ? '${_isAr(c) ? 'خصم' : 'Off'} ${_num(c, value)}%' : '${_isAr(c) ? 'خصم' : 'Off'} ${_num(c, value)} ${_egp(c)}';
  }

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final t = AppLocalizations.of(context);
    final name = widget.store['business_name']?.toString() ?? '';
    final maxPoints = _points.toInt();
    final cap = _cashCap();
    return Scaffold(
      backgroundColor: StoreDesign.page,
      appBar: giftCardAppBar(context, isAr ? 'اختيار المزايا' : 'Choose perks'),
      body: Column(
        children: [
          const _Progress(step: 2),
          Expanded(
            child: _loading
                ? const SkeletonSection(lines: 3)
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                    children: [
                      Row(
                        children: [
                          StoreLogo(logoUrl: widget.store['business_logo'] as String?, size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                                Text(isAr ? 'اختار اللي تحب تستخدمه في الكود.' : 'Pick what you want in the code.', style: const TextStyle(fontSize: 11, color: StoreDesign.muted)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      _sectionTitle(isAr ? 'من رصيدك' : 'From your balance'),
                      _amountCard(
                        keyName: 'points',
                        asset: 'assets/pics/coin.png',
                        title: isAr ? 'النقاط' : 'Points',
                        available: isAr ? 'المتاح: ${_num(context, maxPoints)} نقطة' : 'Available: ${_num(context, maxPoints)} points',
                        value: _num(context, _selPoints),
                        onMinus: _selPoints > 0 ? () => setState(() => _selPoints -= 1) : null,
                        onPlus: _selPoints < maxPoints ? () => setState(() => _selPoints += 1) : null,
                        onAll: maxPoints > 0 ? () => setState(() => _selPoints = maxPoints) : null,
                      ),
                      _amountCard(
                        keyName: 'cashback',
                        asset: 'assets/pics/cashback.png',
                        title: isAr ? 'الكاش باك' : 'Cashback',
                        available: isAr
                            ? 'المتاح: ${_num(context, _cashback)} ج.م${_cashbackMax > 0 ? ' · حد الطلب ${_num(context, _cashbackMax)}' : ''}'
                            : 'Available: ${_num(context, _cashback)} EGP${_cashbackMax > 0 ? ' · per order ${_num(context, _cashbackMax)}' : ''}',
                        value: _num(context, _selCashback),
                        onMinus: _selCashback > 0 ? () => setState(() => _selCashback = (_selCashback - 1).clamp(0, cap).toDouble()) : null,
                        onPlus: _selCashback < cap ? () => setState(() => _selCashback = (_selCashback + 1).clamp(0, cap).toDouble()) : null,
                        onAll: cap > 0 ? () => setState(() => _selCashback = cap) : null,
                      ),
                      if (_network.accepts)
                        _pickRow(
                          keyName: 'use-network',
                          asset: 'assets/pics/wallet2.png',
                          title: isAr ? 'كريدتس نتورك' : 'Crdts Network',
                          subtitle: _network.balance <= 0
                              ? (isAr ? 'رصيدك صفر دلوقتي' : 'Your balance is zero now')
                              : !_network.eligible
                                  ? (isAr ? 'المتجر بيقبلها لأول طلب بس' : 'This store takes it on a first order only')
                                  : (isAr
                                      ? 'رصيدك ${_num(context, _network.balance)} كريديت · الكاشير بيخصم لحد ${_num(context, _network.maxPct)}٪ من الفاتورة'
                                      : 'Balance ${_network.balance} credits · the cashier takes up to ${_network.maxPct}% of the bill'),
                          selected: _selNetwork,
                          onTap: (_network.eligible && _network.balance > 0) ? () => setState(() => _selNetwork = !_selNetwork) : null,
                        ),
                      if (_products.isNotEmpty || _freeRewards.isNotEmpty) ...[
                        _sectionTitle(isAr ? 'منتجاتك المجانية' : 'Your free products'),
                        for (final g in _products)
                          _pickRow(
                            keyName: 'use-product-${g.id}',
                            asset: 'assets/pics/gifts.png',
                            title: g.name(isAr),
                            subtitle: g.voucherId == null ? (isAr ? 'استلم الهدية علشان تضيفها للكود' : 'Collect it to add it to the code') : (isAr ? 'منتج مجاني من ${g.storeName.isEmpty ? name : g.storeName}' : 'Free product'),
                            selected: g.voucherId != null && _selProducts.contains(g.voucherId),
                            onTap: g.voucherId == null ? null : () => setState(() => _selProducts.contains(g.voucherId) ? _selProducts.remove(g.voucherId) : _selProducts.add(g.voucherId!)),
                            trailing: g.voucherId == null
                                ? TextButton(
                                    key: Key('use-claim-${g.id}'),
                                    onPressed: _claiming.contains(g.id) ? null : () => _claim(g),
                                    child: Text(isAr ? 'استلم' : 'Collect', style: const TextStyle(fontWeight: FontWeight.w900, color: StoreDesign.brown)),
                                  )
                                : null,
                          ),
                        for (final r in _freeRewards)
                          _pickRow(
                            keyName: 'use-reward-${_rowId(r)}',
                            asset: 'assets/pics/gifts.png',
                            title: (r['name'] ?? '').toString(),
                            subtitle: isAr ? 'منتج مجاني' : 'Free product',
                            selected: _selRewards.contains(_rowId(r)),
                            onTap: () => setState(() => _selRewards.contains(_rowId(r)) ? _selRewards.remove(_rowId(r)) : _selRewards.add(_rowId(r))),
                          ),
                      ],
                      _sectionTitle(isAr ? 'مزايا المتجر' : 'Store perks'),
                      for (final v in _vouchers)
                        _pickRow(
                          keyName: 'use-voucher-${_rowId(v)}',
                          asset: 'assets/pics/vouchers.png',
                          title: (v['title'] ?? '').toString(),
                          subtitle: _voucherSubtitle(context, v),
                          selected: _selVoucher == _rowId(v),
                          onTap: () => setState(() => _selVoucher = _selVoucher == _rowId(v) ? null : _rowId(v)),
                        ),
                      for (final c in _cards)
                        _pickRow(
                          keyName: 'use-card-${_rowId(c)}',
                          asset: 'assets/pics/gifts.png',
                          title: ((c['template_name'] ?? c['title']) ?? '').toString(),
                          subtitle: isAr
                              ? 'بطاقة هدية · الرصيد ${_num(context, WalletService.toDouble(c['remaining_value'] ?? c['amount']))} ج.م'
                              : 'Gift card · balance ${_num(context, WalletService.toDouble(c['remaining_value'] ?? c['amount']))} EGP',
                          selected: _selCards.contains(_rowId(c)),
                          onTap: () => setState(() => _selCards.contains(_rowId(c)) ? _selCards.remove(_rowId(c)) : _selCards.add(_rowId(c))),
                        ),
                      for (final r in _rewards)
                        _pickRow(
                          keyName: 'use-reward-${_rowId(r)}',
                          asset: 'assets/pics/rewards.png',
                          title: (r['name'] ?? '').toString(),
                          subtitle: isAr ? 'مكافأة' : 'Reward',
                          selected: _selRewards.contains(_rowId(r)),
                          onTap: () => setState(() => _selRewards.contains(_rowId(r)) ? _selRewards.remove(_rowId(r)) : _selRewards.add(_rowId(r))),
                        ),
                      if (_rewards.isEmpty)
                        Container(
                          key: const Key('use-no-rewards'),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                          decoration: BoxDecoration(color: StoreDesign.hairline, borderRadius: BorderRadius.circular(14)),
                          child: Row(
                            children: [
                              Expanded(child: Text(isAr ? 'المكافآت' : 'Rewards', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: StoreDesign.ink))),
                              Text(isAr ? 'مفيش مكافآت متاحة' : 'No rewards available', style: const TextStyle(fontSize: 11, color: StoreDesign.muted)),
                            ],
                          ),
                        ),
                    ],
                  ),
          ),
          Container(
            color: Colors.white,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(isAr ? 'اختيارك' : 'Your pick', style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(_hasSelection ? _summary(context) : (isAr ? 'لسه ما اخترتش' : 'Nothing yet'), key: const Key('use-summary'), textAlign: TextAlign.end, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: StoreDesign.muted)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        key: const Key('use-create'),
                        onPressed: (_hasSelection && !_creating) ? _create : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: StoreDesign.ink,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor: StoreDesign.line,
                          disabledForegroundColor: StoreDesign.muted,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _creating
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                            : Text(t.tr('store_balance_create_qr'), style: const TextStyle(fontWeight: FontWeight.w900)),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ───────────────────────────────────────────── 03 ─────────────────────────────────────────────

class ShowPayCodeScreen extends StatelessWidget {
  final Map<String, dynamic> store;
  final String code;
  final String summary;
  final double giftValue;
  const ShowPayCodeScreen({super.key, required this.store, required this.code, required this.summary, this.giftValue = 0});

  @override
  Widget build(BuildContext context) {
    final isAr = _isAr(context);
    final t = AppLocalizations.of(context);
    final name = store['business_name']?.toString() ?? '';
    return Scaffold(
      backgroundColor: StoreDesign.page,
      appBar: giftCardAppBar(context, isAr ? 'كود الاستخدام' : 'Your code'),
      body: Column(
        children: [
          const _Progress(step: 3),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              children: [
                Text(isAr ? 'ورّي الكود للكاشير' : 'Show the code to the cashier', textAlign: TextAlign.center, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                const SizedBox(height: 6),
                Text(isAr ? 'هيقدر يمسحه ويشوف المزايا اللي اخترتها.' : 'They scan it and see what you picked.', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: StoreDesign.muted)),
                const SizedBox(height: 18),
                Container(
                  key: const Key('use-pass'),
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(color: StoreDesign.hero, borderRadius: BorderRadius.circular(26)),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          StoreLogo(logoUrl: store['business_logo'] as String?, size: 36),
                          const SizedBox(width: 10),
                          Expanded(child: Text(name, style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.w900))),
                          const Text('CRDTS / PASS', style: TextStyle(color: StoreDesign.yellow, fontSize: 10, fontWeight: FontWeight.w800)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                        child: QrImageView(data: code, version: QrVersions.auto, size: 190, backgroundColor: Colors.white),
                      ),
                      const SizedBox(height: 10),
                      Text(code, key: const Key('use-code'), textDirection: TextDirection.ltr, style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.w800, letterSpacing: 2)),
                      const SizedBox(height: 14),
                      Row(children: List.generate(34, (i) => Expanded(child: Container(height: 1, color: i.isEven ? Colors.white24 : Colors.transparent)))),
                      const SizedBox(height: 12),
                      Text(summary, textAlign: TextAlign.center, style: const TextStyle(color: StoreDesign.yellow, fontSize: 15, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 2),
                      Text(isAr ? 'المزايا المختارة' : 'What you picked', style: const TextStyle(color: Colors.white54, fontSize: 11)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (giftValue > 0)
                  Text('${t.tr('store_balance_qr_gift_value')}: ${giftValue.toStringAsFixed(0)} ${t.tr('wallet_egp')}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: StoreDesign.ink)),
                const SizedBox(height: 4),
                Text(t.tr('store_balance_qr_valid_minutes').replaceAll('{minutes}', '$kPayCodeTtlMinutes'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: StoreDesign.muted)),
                const SizedBox(height: 22),
                SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    key: const Key('use-edit'),
                    onPressed: () => Navigator.of(context).pop(),
                    style: ElevatedButton.styleFrom(backgroundColor: StoreDesign.ink, foregroundColor: Colors.white, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                    child: Text(isAr ? 'تعديل الاختيارات' : 'Change the picks', style: const TextStyle(fontWeight: FontWeight.w900)),
                  ),
                ),
                TextButton(
                  key: const Key('use-back-wallet'),
                  onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
                  child: Text(isAr ? 'الرجوع إلى ماي كريدتس' : 'Back to My Crdts', style: const TextStyle(color: StoreDesign.ink, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
