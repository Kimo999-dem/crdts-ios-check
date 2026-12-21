import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../../services/loyalty_card_service.dart';
import '../../../services/socket_service.dart';
import 'loyalty_card_screen.dart';
import 'loyalty_pass_screen.dart';
import 'loyalty_widgets.dart';

/// Entry from the wallet: one row per store that has a loyalty card for this
/// customer, with the store's picture. A store with one card opens it; a store
/// with several opens a page listing them to pick from.
class LoyaltyCardsScreen extends StatefulWidget {
  const LoyaltyCardsScreen({super.key});

  @override
  State<LoyaltyCardsScreen> createState() => _LoyaltyCardsScreenState();
}

class _LoyaltyCardsScreenState extends State<LoyaltyCardsScreen> {
  List<LoyaltyCard>? _cards;
  bool _loading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('loyalty-cards-change', _onChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('loyalty-cards-change', _onChange);
    SocketService.disconnect();
    super.dispose();
  }

  void _onChange(dynamic _) {
    if (mounted) _load(silent: true);
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    final cards = await LoyaltyCardService.myCards();
    if (!mounted) return;
    setState(() {
      _cards = cards ?? _cards;
      _failed = cards == null && _cards == null;
      _loading = false;
    });
  }

  /// Cards grouped by store, in the order the server listed them.
  List<List<LoyaltyCard>> get _stores {
    final groups = <String, List<LoyaltyCard>>{};
    for (final c in _cards ?? const <LoyaltyCard>[]) {
      final key = c.storeId.isNotEmpty ? c.storeId : c.storeName;
      groups.putIfAbsent(key, () => []).add(c);
    }
    return groups.values.toList();
  }

  Future<void> _open(List<LoyaltyCard> store) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => store.length == 1
            ? LoyaltyCardScreen(card: store.first)
            : LoyaltyStoreCardsScreen(cards: store),
      ),
    );
    if (mounted) _load(silent: true);
  }

  Future<void> _scan() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const LoyaltyPassScreen()));
    if (mounted) _load(silent: true);
  }

  @override
  Widget build(BuildContext context) {
    final stores = _stores;
    return LcScaffold(
      title: lcTr(context, 'lc_list_title'),
      bottom: Padding(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
        child: LcButton(
          key: const Key('lc-list-scan'),
          label: lcTr(context, 'lc_empty_cta'),
          icon: Icons.qr_code_scanner_rounded,
          onTap: _scan,
        ),
      ),
      child: _loading
          ? const SkeletonCards(count: 2, height: 200)
          : _failed
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    lcTr(context, 'lc_load_error'),
                    style: const TextStyle(color: LC.muted),
                  ),
                  TextButton(
                    onPressed: _load,
                    child: Text(lcTr(context, 'lc_retry')),
                  ),
                ],
              ),
            )
          : stores.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const LcBadge(icon: Icons.card_giftcard_rounded),
                  const SizedBox(height: 26),
                  Text(
                    lcTr(context, 'lc_empty_title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      color: LC.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    lcTr(context, 'lc_empty_sub'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.5,
                      color: LC.muted,
                    ),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                itemCount: stores.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (context, i) =>
                    _StoreRow(cards: stores[i], onTap: () => _open(stores[i])),
              ),
            ),
    );
  }
}

/// The store's picture, or a storefront when it has none.
class LcStoreLogo extends StatelessWidget {
  final String? url;
  final double size;
  const LcStoreLogo({super.key, this.url, this.size = 48});

  @override
  Widget build(BuildContext context) {
    final fallback = Icon(
      Icons.storefront_rounded,
      color: LC.ink,
      size: size * 0.5,
    );
    return Container(
      width: size,
      height: size,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: (url ?? '').isEmpty ? LC.yellow : Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: LC.ink, width: 2),
      ),
      child: url != null && url!.isNotEmpty
          ? Image.network(
              url!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => fallback,
            )
          : fallback,
    );
  }
}

String _cardSub(BuildContext context, LoyaltyCard card) => card.isComplete
    ? lcTr(context, 'lc_list_complete')
    : card.stamps == 0
    ? lcTr(context, 'lc_list_new')
    : lcTr(context, 'lc_list_stamps', {
        'a': card.stamps,
        'b': card.stampsRequired,
      });

class _StoreRow extends StatelessWidget {
  final List<LoyaltyCard> cards;
  final VoidCallback onTap;
  const _StoreRow({required this.cards, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final first = cards.first;
    final name = first.storeName.isEmpty ? first.name : first.storeName;
    final sub = cards.length == 1
        ? _cardSub(context, first)
        : lcTr(context, 'lc_store_cards_count', {'n': cards.length});
    return GestureDetector(
      key: Key(
        'lc-row-${first.storeId.isNotEmpty ? first.storeId : first.programId}',
      ),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: LC.line),
        ),
        child: Row(
          children: [
            LcStoreLogo(url: first.storeLogo),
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
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                      color: LC.ink,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    sub,
                    style: const TextStyle(fontSize: 11.5, color: LC.muted),
                  ),
                ],
              ),
            ),
            Icon(
              lcIsAr(context)
                  ? Icons.chevron_left_rounded
                  : Icons.chevron_right_rounded,
              color: LC.muted,
            ),
          ],
        ),
      ),
    );
  }
}

/// A store with several loyalty cards: pick the one to open.
class LoyaltyStoreCardsScreen extends StatefulWidget {
  final List<LoyaltyCard> cards;
  const LoyaltyStoreCardsScreen({super.key, required this.cards});

  @override
  State<LoyaltyStoreCardsScreen> createState() =>
      _LoyaltyStoreCardsScreenState();
}

class _LoyaltyStoreCardsScreenState extends State<LoyaltyStoreCardsScreen> {
  late List<LoyaltyCard> _cards = widget.cards;

  Future<void> _refresh() async {
    final all = await LoyaltyCardService.myCards();
    if (!mounted || all == null) return;
    final storeId = _cards.first.storeId;
    final mine = all.where((c) => c.storeId == storeId).toList();
    if (mine.isNotEmpty) setState(() => _cards = mine);
  }

  Future<void> _open(LoyaltyCard card) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => LoyaltyCardScreen(card: card)));
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final first = _cards.first;
    return LcScaffold(
      title: first.storeName.isEmpty
          ? lcTr(context, 'lc_list_title')
          : first.storeName,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        children: [
          Row(
            children: [
              LcStoreLogo(url: first.storeLogo, size: 52),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  lcTr(context, 'lc_store_pick'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: LC.ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          for (final c in _cards) ...[
            GestureDetector(
              key: Key('lc-card-${c.programId}'),
              onTap: () => _open(c),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.color,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: LC.ink, width: 2),
                  boxShadow: const [
                    BoxShadow(color: LC.ink, offset: Offset(0, 4)),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.title.isEmpty ? c.name : c.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: LC.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            c.rewardLabel,
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: LC.ink,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            _cardSub(context, c),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: LC.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      lcIsAr(context)
                          ? Icons.chevron_left_rounded
                          : Icons.chevron_right_rounded,
                      color: LC.ink,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ],
      ),
    );
  }
}
