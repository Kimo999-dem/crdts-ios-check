import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';
import '../gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import '../gift_cards/owned_gift_card_page.dart'
    show GiftBlackButton, giftPanel;
import '../gift_cards/widgets/gift_card_visual.dart';
import '../widgets/store_logo.dart';
import '../../../main_widgets/app_toast.dart';

/// «12٫50 ج.م», with the decimals only when the amount has any.
String cashbackMoney(BuildContext context, double v) =>
    giftMoney(context, v, decimals: v != v.truncateToDouble());

/// Using one store's cashback, in the gift card pages' look: the balance, the
/// box for the amount, then the code for the cashier in place of that box.
class CashbackUsePage extends StatefulWidget {
  final Map<String, dynamic> item;
  const CashbackUsePage({super.key, required this.item});

  @override
  State<CashbackUsePage> createState() => _CashbackUsePageState();
}

class _CashbackUsePageState extends State<CashbackUsePage> {
  final _amount = TextEditingController();
  bool _busy = false;
  String? _code;
  double _codeAmount = 0;

  double get _balance => WalletService.toDouble(widget.item['cashback']);

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _say(String text) {
    AppToast.snack(context, SnackBar(content: Text(text)));
  }

  Future<void> _create(bool isAr) async {
    final amt = parseAmount(_amount.text) ?? 0;
    if (amt <= 0) {
      _say(isAr ? 'ادخل مبلغ صحيح' : 'Enter a valid amount');
      return;
    }
    if (amt > _balance) {
      _say(isAr ? 'المبلغ أكبر من الرصيد' : 'Amount exceeds balance');
      return;
    }
    setState(() => _busy = true);
    final res = await WalletService.createCashbackRedemption(
      '${widget.item['business_id'] ?? ''}',
      amt,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (res != null && res['code'] != null) {
        _code = res['code'] as String;
        _codeAmount = amt;
      }
    });
    if (_code == null) _say(_refusalText(res, isAr));
  }

  /// Why the store refused the code, in the customer's words.
  String _refusalText(Map<String, dynamic>? res, bool isAr) {
    final max = WalletService.toDouble(res?['max_per_order']);
    switch (res?['error']) {
      case 'cashback_no_active_campaign':
        return isAr
            ? 'مفيش حملة كاش باك دلوقتي، الرصيد هيتفعل مع الحملة الجاية'
            : 'No cashback campaign right now, your balance works with the next one';
      case 'cashback exceeds allowed maximum':
        final limit = max.toStringAsFixed(
          max.truncateToDouble() == max ? 0 : 2,
        );
        return isAr
            ? 'أقصى مبلغ للطلب الواحد $limit'
            : 'The most you can use per order is $limit';
      case 'amount exceeds cashback balance':
        return isAr ? 'المبلغ أكبر من الرصيد' : 'Amount exceeds balance';
    }
    return isAr ? 'تعذر إنشاء الكود' : 'Could not create code';
  }

  void _copy(String code, bool isAr) {
    Clipboard.setData(ClipboardData(text: code));
    _say(isAr ? 'اتنسخ الكود' : 'Code copied');
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final code = _code;
    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(
        context,
        AppLocalizations.of(context).tr('wallet_use_cashback'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(
            code == null
                ? (isAr ? 'حوّل رصيدك لكود' : 'Turn your balance into a code')
                : (isAr ? 'الكود جاهز للاستخدام' : 'Your code is ready to use'),
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: GiftCardColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            code == null
                ? (isAr
                      ? 'اكتب المبلغ وهنعملك كود للكاشير'
                      : 'Enter the amount and we will make a code for the cashier')
                : (isAr
                      ? 'وري الكود للكاشير وقت الدفع'
                      : 'Show the code to the cashier at checkout'),
            style: const TextStyle(fontSize: 12, color: GiftCardColors.muted),
          ),
          const SizedBox(height: 14),
          _StoreBalance(item: widget.item, balance: _balance),
          const SizedBox(height: 16),
          if (code == null) _amountBox(isAr) else _codeBox(code, isAr),
        ],
      ),
    );
  }

  Widget _amountBox(bool isAr) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: giftPanel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isAr ? 'المبلغ اللي هتستخدمه' : 'Amount to use',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w800,
              color: GiftCardColors.ink,
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            decoration: BoxDecoration(
              color: GiftCardColors.page,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: GiftCardColors.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: GiftCardColors.ink,
                    ),
                    decoration: InputDecoration(
                      // The theme fills every field; here the box is the frame.
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                      hintText: giftDigits(context, '0'),
                      hintStyle: const TextStyle(color: GiftCardColors.muted),
                    ),
                  ),
                ),
                Text(
                  isAr ? 'ج.م' : 'EGP',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: GiftCardColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GiftBlackButton(
            label: isAr ? 'اعمل الكود' : 'Create code',
            icon: Icons.qr_code_2_rounded,
            busy: _busy,
            onTap: () => _create(isAr),
          ),
        ],
      ),
    );
  }

  Widget _codeBox(String code, bool isAr) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: giftPanel(),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: GiftCardColors.cream,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              isAr
                  ? 'قيمة الكود ${cashbackMoney(context, _codeAmount)}'
                  : 'Code value ${cashbackMoney(context, _codeAmount)}',
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: GiftCardColors.ink,
              ),
            ),
          ),
          const SizedBox(height: 16),
          QrImageView(
            data: code,
            size: 190,
            backgroundColor: Colors.white,
            eyeStyle: const QrEyeStyle(
              eyeShape: QrEyeShape.square,
              color: GiftCardColors.ink,
            ),
            dataModuleStyle: const QrDataModuleStyle(
              dataModuleShape: QrDataModuleShape.square,
              color: GiftCardColors.ink,
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => _copy(code, isAr),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: GiftCardColors.page,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: GiftCardColors.line),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      code,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        color: GiftCardColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Icon(
                    Icons.copy_rounded,
                    size: 16,
                    color: GiftCardColors.muted,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            isAr
                ? 'اعرض الكود ده على الكاشير في نقطة البيع'
                : 'Show this code to the cashier at the POS',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: GiftCardColors.muted),
          ),
        ],
      ),
    );
  }
}

/// The black card, carrying the store this code is for.
class _StoreBalance extends StatelessWidget {
  final Map<String, dynamic> item;
  final double balance;
  const _StoreBalance({required this.item, required this.balance});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GiftCardColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          StoreLogo(logoUrl: item['business_logo'] as String?, size: 46),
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
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isAr ? 'الرصيد المتاح' : 'Available balance',
                  style: const TextStyle(
                    color: GiftCardColors.yellow,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Text(
            cashbackMoney(context, balance),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
