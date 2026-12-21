import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/services.dart';

import '../../../services/wallet_service.dart';
import 'gift_card_qr_page.dart';
import 'gift_card_transfer_page.dart';
import 'gift_cards_screen.dart' show giftCardAppBar;
import 'widgets/gift_card_visual.dart';
import '../../../main_widgets/app_toast.dart';

/// «تفاصيل بطاقة الهدية» — Figma 03: the card, its balance, its data, the
/// pay-at-store note, the usage log and the use / transfer actions.
class OwnedGiftCardPage extends StatefulWidget {
  final OwnedGiftCard card;
  const OwnedGiftCardPage({super.key, required this.card});

  @override
  State<OwnedGiftCardPage> createState() => _OwnedGiftCardPageState();
}

class _OwnedGiftCardPageState extends State<OwnedGiftCardPage> {
  List<Map<String, dynamic>> _history = [];
  bool _historyLoading = true;

  OwnedGiftCard get card => widget.card;

  @override
  void initState() {
    super.initState();
    WalletService.giftCardHistory(card.id).then((rows) {
      if (mounted) {
        setState(() {
          _history = rows;
          _historyLoading = false;
        });
      }
    });
  }

  void _copy() {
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
    final used = card.isUsed;
    final spent = (card.value - card.remaining).clamp(0, card.value).toDouble();

    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(
        context,
        isAr ? 'تفاصيل بطاقة الهدية' : 'Gift card details',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          GiftCardVisual(card: card, onCopy: _copy),
          const SizedBox(height: 16),
          _BalanceBox(
            remaining: card.remaining,
            value: card.value,
            spent: spent,
          ),
          const SizedBox(height: 20),
          giftSectionTitle(isAr ? 'بيانات البطاقة' : 'Card details'),
          const SizedBox(height: 10),
          _InfoTable(
            rows: [
              _InfoRow(isAr ? 'اسم البطاقة' : 'Card name', card.title),
              _InfoRow(isAr ? 'المتجر' : 'Store', card.storeName),
              _InfoRow(
                isAr ? 'كود البطاقة' : 'Card code',
                card.groupedCode,
                onTap: used ? null : _copy,
                ltr: true,
              ),
              if (card.expiresAt != null)
                _InfoRow(
                  isAr ? 'صالحة حتى' : 'Valid until',
                  giftExpiry(context, card.expiresAt!),
                ),
              _InfoRow(
                isAr ? 'حالة البطاقة' : 'Status',
                used ? (isAr ? 'مستخدمة' : 'Used') : (isAr ? 'نشطة' : 'Active'),
                pill: true,
              ),
            ],
          ),
          if (!used) ...[
            const SizedBox(height: 16),
            GiftCreamNote(
              icon: Icons.qr_code_2_rounded,
              title: isAr ? 'جاهزة للدفع عند المتجر' : 'Ready to pay in store',
              body: isAr
                  ? 'اضغط استخدام البطاقة وورّي الكود للكاشير، قيمة مشترياتك هتتخصم من رصيد البطاقة.'
                  : 'Tap «Use card» and show the code to the cashier — your purchase comes off the card balance.',
            ),
          ],
          const SizedBox(height: 20),
          giftSectionTitle(isAr ? 'سجل الاستخدام' : 'Usage history'),
          const SizedBox(height: 8),
          if (_historyLoading)
            const SkeletonSection(lines: 2)
          else if (_history.isEmpty)
            Text(
              isAr
                  ? 'لسه مفيش عمليات استخدام على البطاقة'
                  : 'No purchases on this card yet',
              style: const TextStyle(fontSize: 12, color: GiftCardColors.muted),
            )
          else
            _HistoryList(rows: _history),
          if (!used) ...[
            const SizedBox(height: 24),
            GiftBlackButton(
              label: isAr ? 'استخدام البطاقة' : 'Use card',
              icon: Icons.qr_code_scanner_rounded,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => GiftCardQrPage(card: card)),
              ),
            ),
            const SizedBox(height: 10),
            GiftOutlineButton(
              label: isAr ? 'تحويل البطاقة' : 'Transfer card',
              icon: Icons.send_rounded,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => GiftCardTransferPage(card: card),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

Widget giftSectionTitle(String text) => Text(
  text,
  style: const TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w800,
    color: GiftCardColors.ink,
  ),
);

/// White rounded panel used by the details / transfer screens.
BoxDecoration giftPanel() => BoxDecoration(
  color: Colors.white,
  borderRadius: BorderRadius.circular(18),
  border: Border.all(color: GiftCardColors.line),
);

class _BalanceBox extends StatelessWidget {
  final double remaining;
  final double value;
  final double spent;
  const _BalanceBox({
    required this.remaining,
    required this.value,
    required this.spent,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final ratio = value > 0 ? (remaining / value).clamp(0.0, 1.0) : 0.0;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: giftPanel(),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'الرصيد المتاح' : 'Available balance',
                      style: const TextStyle(
                        fontSize: 12,
                        color: GiftCardColors.muted,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      giftMoney(context, remaining, decimals: false),
                      style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w900,
                        color: GiftCardColors.ink,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: GiftCardColors.cream,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.card_giftcard_rounded,
                  color: GiftCardColors.orange,
                  size: 26,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: GiftCardColors.line,
              valueColor: const AlwaysStoppedAnimation(GiftCardColors.yellow),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                isAr
                    ? 'المستخدم من الرصيد ${giftMoney(context, spent, decimals: false)}'
                    : 'Used ${giftMoney(context, spent, decimals: false)}',
                style: const TextStyle(
                  fontSize: 11,
                  color: GiftCardColors.muted,
                ),
              ),
              const Spacer(),
              Text(
                isAr
                    ? 'من ${giftMoney(context, value, decimals: false)}'
                    : 'of ${giftMoney(context, value, decimals: false)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: GiftCardColors.orange,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow {
  final String label;
  final String value;
  final VoidCallback? onTap;
  final bool pill;
  final bool ltr;
  const _InfoRow(
    this.label,
    this.value, {
    this.onTap,
    this.pill = false,
    this.ltr = false,
  });
}

class _InfoTable extends StatelessWidget {
  final List<_InfoRow> rows;
  const _InfoTable({required this.rows});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: giftPanel(),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: GiftCardColors.line),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 13),
              child: Row(
                children: [
                  Text(
                    rows[i].label,
                    style: const TextStyle(
                      fontSize: 12,
                      color: GiftCardColors.muted,
                    ),
                  ),
                  const Spacer(),
                  if (rows[i].onTap != null) ...[
                    GestureDetector(
                      onTap: rows[i].onTap,
                      child: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: GiftCardColors.ink,
                      ),
                    ),
                    const SizedBox(width: 8),
                  ],
                  if (rows[i].pill)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: GiftCardColors.cream,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        rows[i].value,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: Text(
                        rows[i].value,
                        textDirection: rows[i].ltr ? TextDirection.ltr : null,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HistoryList extends StatelessWidget {
  final List<Map<String, dynamic>> rows;
  const _HistoryList({required this.rows});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: giftPanel(),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(height: 1, color: GiftCardColors.line),
            Builder(
              builder: (context) {
                final r = rows[i];
                final at = DateTime.tryParse('${r['created_at'] ?? ''}');
                final amount = r['amount'] is num
                    ? (r['amount'] as num).toDouble()
                    : double.tryParse('${r['amount']}') ?? 0;
                final order = '${r['order_number'] ?? ''}';
                final branch = '${r['branch_name'] ?? ''}';
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.isEmpty
                                  ? (isAr ? 'عملية شراء' : 'Purchase')
                                  : (isAr ? 'طلب #$order' : 'Order #$order'),
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: GiftCardColors.ink,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              [
                                if (branch.isNotEmpty && branch != 'null')
                                  branch,
                                if (at != null)
                                  giftDigits(
                                    context,
                                    '${at.day}/${at.month}/${at.year}',
                                  ),
                              ].join(' · '),
                              style: const TextStyle(
                                fontSize: 11,
                                color: GiftCardColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '- ${giftMoney(context, amount, decimals: false)}',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.orange,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

/// Cream info note with a dark icon tile («جاهزة للدفع عند المتجر» …).
class GiftCreamNote extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  const GiftCreamNote({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: GiftCardColors.cream,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: GiftCardColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.5,
                    color: GiftCardColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Icon(icon, size: 26, color: GiftCardColors.ink),
        ],
      ),
    );
  }
}

class GiftBlackButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onTap;
  final bool busy;
  const GiftBlackButton({
    super.key,
    required this.label,
    this.icon,
    this.onTap,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: ElevatedButton(
        onPressed: busy ? null : onTap,
        style: ElevatedButton.styleFrom(
          // The app theme pads buttons 16px top/bottom, which clips the label
          // inside these fixed-height buttons.
          padding: EdgeInsets.zero,
          backgroundColor: GiftCardColors.ink,
          disabledBackgroundColor: GiftCardColors.ink.withValues(alpha: 0.4),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: busy
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (icon != null) ...[
                    const SizedBox(width: 10),
                    Icon(icon, size: 18, color: GiftCardColors.yellow),
                  ],
                ],
              ),
      ),
    );
  }
}

class GiftOutlineButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback onTap;
  const GiftOutlineButton({
    super.key,
    required this.label,
    this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 52,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          // The app theme pads buttons 16px top/bottom, which clips the label
          // inside these fixed-height buttons.
          padding: EdgeInsets.zero,
          backgroundColor: Colors.white,
          foregroundColor: GiftCardColors.ink,
          side: const BorderSide(color: GiftCardColors.line),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            if (icon != null) ...[
              const SizedBox(width: 10),
              Icon(icon, size: 18),
            ],
          ],
        ),
      ),
    );
  }
}
