import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/wallet_service.dart';
import '../../../services/socket_service.dart';
import '../gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import '../gift_cards/owned_gift_card_page.dart'
    show GiftBlackButton, giftPanel;
import '../gift_cards/widgets/gift_card_visual.dart';
import '../widgets/expiry_note.dart';
import '../widgets/store_logo.dart';
import '../widgets/wallet_store_history_page.dart';
import 'cashback_use_page.dart';

/// «الكاش باك» in the gift cards page's look: the black balance card, then the
/// customer's balance at each store.
class CashbackScreen extends StatefulWidget {
  const CashbackScreen({super.key});

  @override
  State<CashbackScreen> createState() => _CashbackScreenState();
}

class _CashbackScreenState extends State<CashbackScreen> {
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _expiring = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('cashback-change', _onCashbackChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('cashback-change', _onCashbackChange);
    SocketService.disconnect();
    super.dispose();
  }

  void _onCashbackChange(dynamic _) {
    if (mounted) _load();
  }

  Future<void> _load() async {
    final ending = WalletService.expiring();
    final data = await WalletService.cashback();
    final expiring = await ending;
    if (mounted) {
      setState(() {
        _expiring = expiring;
        _items = data;
        _loading = false;
      });
    }
  }

  Future<void> _use(Map<String, dynamic> item) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => CashbackUsePage(item: item)));
    if (mounted) _load();
  }

  double get _totalCashback => _items.fold<double>(
    0,
    (sum, i) => sum + WalletService.toDouble(i['cashback']),
  );

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(context, t.tr('wallet_cashback_title')),
      body: _loading
          ? const SkeletonList(count: 5, leading: 44, roundLeading: true, header: true)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  _BalanceCard(
                    label: t.tr('wallet_cashback_balance'),
                    balance: _totalCashback,
                    stores: _items.length,
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Text(
                        isAr ? 'رصيدك في المتاجر' : 'Your balance by store',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                      ),
                      const Spacer(),
                      _CountChip(count: _items.length),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (_items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Text(
                        t.tr('wallet_empty_cashback'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: GiftCardColors.muted),
                      ),
                    ),
                  for (final item in _items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _StoreBalanceRow(
                        item: item,
                        expiring: expiringOf(
                          _expiring,
                          'cashback',
                          '${item['business_id']}',
                        ),
                        onUse: () => _use(item),
                        onTap: () => showWalletStoreHistorySheet(
                          context,
                          kind: WalletHistoryKind.cashback,
                          businessId: '${item['business_id'] ?? ''}',
                          storeName: (item['business_name'] as String?) ?? '',
                          storeLogo: item['business_logo'] as String?,
                          balance: cashbackMoney(
                            context,
                            WalletService.toDouble(item['cashback']),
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

class _BalanceCard extends StatelessWidget {
  final String label;
  final double balance;
  final int stores;
  const _BalanceCard({
    required this.label,
    required this.balance,
    required this.stores,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final n = giftDigits(context, '$stores');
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
                  label,
                  style: const TextStyle(
                    color: GiftCardColors.yellow,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    cashbackMoney(context, balance),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr ? 'في $n متجر' : 'At $n store${stores == 1 ? '' : 's'}',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset('assets/pics/cashback.png', width: 76, height: 76),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  final int count;
  const _CountChip({required this.count});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: GiftCardColors.cream,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        isAr
            ? '${giftDigits(context, '$count')} متجر'
            : '$count store${count == 1 ? '' : 's'}',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: GiftCardColors.ink,
        ),
      ),
    );
  }
}

class _StoreBalanceRow extends StatelessWidget {
  final Map<String, dynamic> item;
  final VoidCallback onUse;
  final VoidCallback onTap;
  final List<Map<String, dynamic>> expiring;
  const _StoreBalanceRow({
    required this.item,
    required this.expiring,
    required this.onUse,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: giftPanel(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                StoreLogo(logoUrl: item['business_logo'] as String?, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        (item['business_name'] as String?) ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        t.tr('wallet_current_balance'),
                        style: const TextStyle(
                          fontSize: 12,
                          color: GiftCardColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  cashbackMoney(
                    context,
                    WalletService.toDouble(item['cashback']),
                  ),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: GiftCardColors.ink,
                  ),
                ),
              ],
            ),
            ExpiryNote(rows: expiring, kind: 'cashback'),
            const SizedBox(height: 12),
            GiftBlackButton(label: t.tr('wallet_use_cashback'), onTap: onUse),
          ],
        ),
      ),
    );
  }
}
