import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/services.dart';

import '../../../services/socket_service.dart';
import '../../../services/wallet_service.dart';
import 'owned_gift_card_page.dart';
import 'widgets/gift_card_visual.dart';
import '../../../main_widgets/app_toast.dart';

/// «بطاقات الهدايا» — Figma 01 (available) / 02 (used): the black balance
/// card, the two tabs and the customer's own cards.
class GiftCardsScreen extends StatefulWidget {
  const GiftCardsScreen({super.key});

  @override
  State<GiftCardsScreen> createState() => _GiftCardsScreenState();
}

class _GiftCardsScreenState extends State<GiftCardsScreen> {
  List<OwnedGiftCard> _cards = [];
  bool _loading = true;
  bool _showUsed = false;

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('gift-cards-change', _onChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('gift-cards-change', _onChange);
    SocketService.disconnect();
    super.dispose();
  }

  void _onChange(dynamic _) {
    if (mounted) _load();
  }

  Future<void> _load() async {
    final rows = await WalletService.giftCards();
    if (!mounted) return;
    setState(() {
      _cards = rows.map(OwnedGiftCard.new).toList();
      _loading = false;
    });
  }

  Future<void> _open(OwnedGiftCard card) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => OwnedGiftCardPage(card: card)));
    if (mounted) _load();
  }

  void _copy(OwnedGiftCard card) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    Clipboard.setData(ClipboardData(text: card.code));
    AppToast.snack(
      context,
      SnackBar(content: Text(isAr ? 'اتنسخ الكود' : 'Code copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final available = _cards.where((c) => !c.isUsed).toList();
    final used = _cards.where((c) => c.isUsed).toList();
    final balance = available.fold<double>(0, (s, c) => s + c.remaining);
    final shown = _showUsed ? used : available;

    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(context, isAr ? 'بطاقات الهدايا' : 'Gift cards'),
      body: _loading
          ? const SkeletonCards(count: 3, height: 180)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  _BalanceCard(
                    balance: balance,
                    available: available.length,
                    used: used.length,
                  ),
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
                            ? (isAr ? 'كروتك المستخدمة' : 'Your used cards')
                            : (isAr ? 'كروتك المتاحة' : 'Your available cards'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                      ),
                      const Spacer(),
                      _CountChip(count: shown.length),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (shown.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 40),
                      child: Text(
                        _showUsed
                            ? (isAr ? 'مفيش كروت مستخدمة' : 'No used cards')
                            : (isAr
                                  ? 'مفيش كروت هدايا متاحة دلوقتي'
                                  : 'No available gift cards yet'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: GiftCardColors.muted),
                      ),
                    ),
                  for (final c in shown)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: GestureDetector(
                        onTap: () => _open(c),
                        child: GiftCardVisual(
                          card: c,
                          lockOverlay: true,
                          onCopy: () => _copy(c),
                        ),
                      ),
                    ),
                ],
              ),
            ),
    );
  }
}

/// White app bar with the title and a back chevron, as in every Figma frame.
PreferredSizeWidget giftCardAppBar(BuildContext context, String title) {
  return AppBar(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.white,
    elevation: 0,
    centerTitle: false,
    titleSpacing: 0,
    leading: IconButton(
      icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
      color: GiftCardColors.ink,
      onPressed: () => Navigator.of(context).maybePop(),
    ),
    title: Text(
      title,
      style: const TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w800,
        color: GiftCardColors.ink,
      ),
    ),
  );
}

class _BalanceCard extends StatelessWidget {
  final double balance;
  final int available;
  final int used;
  const _BalanceCard({
    required this.balance,
    required this.available,
    required this.used,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final a = giftDigits(context, '$available');
    final u = giftDigits(context, '$used');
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
                  isAr ? 'رصيد كروت الهدايا' : 'Gift card balance',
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
                    giftMoney(context, balance, decimals: false),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr ? '$a كارت متاح · $u مستخدم' : '$a available · $u used',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.65),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const GiftCardsIllustration(width: 84),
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
                  giftDigits(context, '$count'),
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
          tab(isAr ? 'المتاحة' : 'Available', available, !showUsed, false),
          tab(isAr ? 'المستخدمة' : 'Used', used, showUsed, true),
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
            ? '${giftDigits(context, '$count')} كارت'
            : '$count card${count == 1 ? '' : 's'}',
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: GiftCardColors.ink,
        ),
      ),
    );
  }
}
