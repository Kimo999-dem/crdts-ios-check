import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/socket_service.dart';
import '../../../services/wallet_service.dart';
import '../widgets/expiry_note.dart';
import '../widgets/store_balance_sheet.dart';
import '../widgets/wallet_detail_parts.dart';
import '../widgets/wallet_scaffold.dart';
import '../widgets/wallet_store_history_page.dart';

class PointsScreen extends StatefulWidget {
  final VoidCallback? onUseBalance;

  const PointsScreen({super.key, this.onUseBalance});

  @override
  State<PointsScreen> createState() => _PointsScreenState();
}

class _PointsScreenState extends State<PointsScreen> {
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _expiring = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    // spent at a till, or part of it just ended
    SocketService.connect();
    SocketService.socket.on('points-updated', _onPointsChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('points-updated', _onPointsChange);
    SocketService.disconnect();
    super.dispose();
  }

  void _onPointsChange(dynamic _) {
    if (mounted) _load();
  }

  Future<void> _load() async {
    final ending = WalletService.expiring();
    final data = await WalletService.points();
    final expiring = await ending;
    if (mounted) {
      setState(() {
        _expiring = expiring;
        _items = data;
        _loading = false;
      });
    }
  }

  int get _total =>
      _items.fold<int>(0, (sum, i) => sum + WalletService.toInt(i['points']));

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return WalletScaffold(
      title: t.tr('wallet_points_title'),
      loading: _loading,
      isEmpty: _items.isEmpty,
      emptyText: t.tr('wallet_empty_points'),
      emptyIcon: Icons.stars_rounded,
      onRefresh: _load,
      header: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: WalletPageBalanceCard(
          label: t.tr('wallet_points_balance'),
          value: walletNumber(context, _total),
          unit: t.tr('wallet_points_unit'),
          asset: 'assets/pics/coin.png',
        ),
      ),
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
        itemCount: _items.length,
        itemBuilder: (_, i) {
          final item = _items[i];
          final balance =
              '${walletNumber(context, WalletService.toInt(item['points']))} ${t.tr('wallet_points_unit')}';
          final card = WalletStoreCard(
            storeName: (item['business_name'] as String?) ?? '',
            logoUrl: item['business_logo'] as String?,
            balanceLabel: t.tr('wallet_current_balance'),
            balanceValue: balance,
            pointsValue: '',
            asset: 'assets/pics/coin.png',
            buttonLabel: t.tr('wallet_use_points'),
            // The button spends this store's points; the card opens its log.
            onButtonTap: () => showStoreBalanceSheet(context, store: item),
            onTap: () => showWalletStoreHistorySheet(
              context,
              kind: WalletHistoryKind.points,
              businessId: '${item['business_id'] ?? ''}',
              storeName: (item['business_name'] as String?) ?? '',
              storeLogo: item['business_logo'] as String?,
              balance: balance,
            ),
          );
          final ends = expiringOf(_expiring, 'points', '${item['business_id']}');
          if (ends.isEmpty) return card;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              card,
              ExpiryNote(rows: ends, kind: 'points'),
              const SizedBox(height: 14),
            ],
          );
        },
      ),
    );
  }
}
