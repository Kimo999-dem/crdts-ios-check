import 'package:flutter/material.dart';

import '../../../main_widgets/themes/themes.dart';
import '../../../services/network_service.dart';
import '../../../services/socket_service.dart';
import '../widgets/store_logo.dart';
import '../widgets/wallet_detail_parts.dart';
import '../widgets/wallet_scaffold.dart';

/// «كريدتس نتورك» — the platform-wide balance: what it is worth, how it is earned, every move (earned from which store
/// and order, spent where, given back) and the stores that take it. Live over the 'network-change' socket event.
class NetworkScreen extends StatefulWidget {
  const NetworkScreen({super.key});

  @override
  State<NetworkScreen> createState() => _NetworkScreenState();
}

class _NetworkScreenState extends State<NetworkScreen> {
  NetworkWallet? _wallet;
  bool _loading = true;
  int _tab = 0; // 0 = history, 1 = stores

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('network-change', _onChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('network-change', _onChange);
    SocketService.disconnect();
    super.dispose();
  }

  void _onChange(dynamic _) {
    if (mounted) _load();
  }

  Future<void> _load() async {
    final w = await NetworkWalletService.wallet();
    if (!mounted) return;
    setState(() {
      _wallet = w ?? _wallet ?? const NetworkWallet();
      _loading = false;
    });
  }

  bool get _ar => Localizations.localeOf(context).languageCode == 'ar';

  String _digits(String s) =>
      _ar ? s.replaceAllMapped(RegExp(r'\d'), (m) => '٠١٢٣٤٥٦٧٨٩'[int.parse(m[0]!)]) : s;

  String _num(num n) => _digits(n % 1 == 0 ? n.toInt().toString() : n.toStringAsFixed(2));

  String _date(DateTime? at) {
    if (at == null) return '';
    final l = at.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    final h = l.hour % 12 == 0 ? 12 : l.hour % 12;
    final pm = l.hour >= 12;
    final s = '${two(l.day)}/${two(l.month)}/${l.year} · $h:${two(l.minute)} ${_ar ? (pm ? 'م' : 'ص') : (pm ? 'PM' : 'AM')}';
    return _digits(s);
  }

  ({String title, String sub, Color color, String sign}) _describe(NetworkMove m) {
    final store = m.store ?? (_ar ? 'متجر' : 'a store');
    final order = (m.ref ?? '').isNotEmpty ? (_ar ? 'طلب #${m.ref}' : 'Order #${m.ref}') : '';
    switch (m.type) {
      case 'earn':
        return (
          title: _ar ? 'كسبت من $store' : 'Earned at $store',
          sub: [order, if (m.amount > 0) (_ar ? 'على ${_num(m.amount)} ج.م' : 'on ${_num(m.amount)} EGP')].where((e) => e.isNotEmpty).join(' · '),
          color: const Color(0xFF1E9E5A),
          sign: '+',
        );
      case 'spend':
        return (
          title: _ar ? 'استخدمت في $store' : 'Spent at $store',
          sub: [order, if (m.amount > 0) (_ar ? 'خصم ${_num(m.amount)} ج.م' : '${_num(m.amount)} EGP off')].where((e) => e.isNotEmpty).join(' · '),
          color: AppColors.accentDark,
          sign: '−',
        );
      case 'refund':
        return (
          title: _ar ? 'رجعتلك من $store' : 'Returned from $store',
          sub: _ar ? 'الخصم اتلغى ورجع رصيدك' : 'The discount was cancelled',
          color: const Color(0xFF1E9E5A),
          sign: '+',
        );
      default: // reverse
        return (
          title: _ar ? 'اتسحبت من $store' : 'Taken back at $store',
          sub: [order, _ar ? 'الطلب اترجع أو اتلغى' : 'The order was refunded or cancelled'].where((e) => e.isNotEmpty).join(' · '),
          color: const Color(0xFFC94742),
          sign: '−',
        );
    }
  }

  Widget _card({required Widget child, EdgeInsets padding = const EdgeInsets.all(14)}) => Container(
        width: double.infinity,
        padding: padding,
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.divider),
        ),
        child: child,
      );

  Widget _stat(String label, String value, Color color) => Expanded(
        child: _card(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
              const SizedBox(height: 4),
              Text(value, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: color)),
            ],
          ),
        ),
      );

  Widget _tabButton(int i, String label) {
    final on = _tab == i;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => _tab = i),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: on ? AppColors.black : AppColors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: on ? AppColors.black : AppColors.divider),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: on ? AppColors.white : AppColors.textPrimary),
          ),
        ),
      ),
    );
  }

  Widget _moveRow(NetworkMove m) {
    final d = _describe(m);
    return _card(
      child: Row(
        children: [
          StoreLogo(logoUrl: m.storeLogo, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                if (d.sub.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(d.sub, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary)),
                ],
                const SizedBox(height: 2),
                Text(_date(m.at), style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${d.sign}${_num(m.credits.abs())}',
            textDirection: TextDirection.ltr,
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: d.color),
          ),
        ],
      ),
    );
  }

  Widget _storeRow(NetworkStore s) => _card(
        child: Row(
          children: [
            StoreLogo(logoUrl: s.logoUrl, size: 42),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
                  const SizedBox(height: 2),
                  Text(
                    s.firstOrderOnly ? (_ar ? 'لأول طلب بس' : 'First order only') : (_ar ? 'كل الطلبات' : 'Every order'),
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: s.eligible ? const Color(0xFFE8F6EE) : const Color(0xFFF3F4F6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                s.eligible ? (_ar ? 'حتى ${_num(s.maxPct)}٪' : 'Up to ${s.maxPct}%') : (_ar ? 'استخدمتها قبل كده' : 'Used already'),
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: s.eligible ? const Color(0xFF1E9E5A) : AppColors.textSecondary),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final w = _wallet ?? const NetworkWallet();
    final list = _tab == 0 ? w.history : w.stores;
    return WalletScaffold(
      title: _ar ? 'كريدتس نتورك' : 'Crdts Network',
      loading: _loading,
      isEmpty: false,
      emptyText: '',
      emptyIcon: Icons.history,
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        children: [
          WalletPageBalanceCard(
            label: _ar ? 'رصيدك في كريدتس نتورك' : 'Your Crdts Network balance',
            value: _num(w.balance),
            unit: _ar ? 'كريديت' : 'credits',
            asset: 'assets/pics/crdts_netword.svg',
          ),
          const SizedBox(height: 10),
          Text(
            _ar
                ? 'قيمته ${_num(w.value)} ج.م · كل ${_num(w.earnStep)} ج.م بتدفعها في أي متجر بتكسبك ${_num(w.earnUnits)} كريديت، وتقدر تخصم بيها في المتاجر اللي بتقبلها.'
                : 'Worth ${_num(w.value)} EGP · every ${_num(w.earnStep)} EGP you pay at any store earns ${w.earnUnits} credits, spendable at the stores that take them.',
            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary, height: 1.5),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _stat(_ar ? 'كسبت لحد دلوقتي' : 'Earned so far', '+${_num(w.earnedTotal)}', const Color(0xFF1E9E5A)),
              const SizedBox(width: 10),
              _stat(_ar ? 'استخدمت' : 'Spent', _num(w.spentTotal), AppColors.accentDark),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _tabButton(0, _ar ? 'السجل' : 'History'),
              const SizedBox(width: 10),
              _tabButton(1, _ar ? 'المتاجر اللي بتقبلها' : 'Stores'),
            ],
          ),
          const SizedBox(height: 12),
          if (list.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(_tab == 0 ? Icons.history : Icons.storefront_outlined, size: 56, color: AppColors.textHint.withValues(alpha: 0.5)),
                  const SizedBox(height: 10),
                  Text(
                    _tab == 0
                        ? (_ar ? 'لسه مفيش حركة. أي طلب يكتمل في أي متجر بيكسبك كريدتس.' : 'No moves yet. Every completed order earns credits.')
                        : (_ar ? 'مفيش متاجر بتقبل كريدتس نتورك دلوقتي.' : 'No store takes network credits right now.'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
                  ),
                ],
              ),
            )
          else
            ...list.map((e) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: e is NetworkMove ? _moveRow(e) : _storeRow(e as NetworkStore),
                )),
        ],
      ),
    );
  }
}
