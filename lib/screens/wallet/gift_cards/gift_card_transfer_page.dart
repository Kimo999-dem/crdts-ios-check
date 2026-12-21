import 'dart:async';

import 'package:flutter/material.dart';

import '../../../services/wallet_service.dart';
import 'gift_cards_screen.dart' show giftCardAppBar;
import 'owned_gift_card_page.dart';
import 'widgets/gift_card_visual.dart';
import '../../../main_widgets/app_toast.dart';

/// «تحويل بطاقة هدية» — Figma 05: recipient phone (checked live against
/// CRDTS accounts), optional message, the amount that moves, a confirmation
/// tick and the send button. Success opens Figma 06.
class GiftCardTransferPage extends StatefulWidget {
  final OwnedGiftCard card;
  const GiftCardTransferPage({super.key, required this.card});

  @override
  State<GiftCardTransferPage> createState() => _GiftCardTransferPageState();
}

class _GiftCardTransferPageState extends State<GiftCardTransferPage> {
  final _phone = TextEditingController();
  final _message = TextEditingController();
  Timer? _debounce;
  String? _recipientName;
  String? _lookupError;
  bool _looking = false;
  bool _agreed = false;
  bool _sending = false;

  OwnedGiftCard get card => widget.card;

  @override
  void dispose() {
    _debounce?.cancel();
    _phone.dispose();
    _message.dispose();
    super.dispose();
  }

  void _onPhoneChanged(String v) {
    _debounce?.cancel();
    setState(() {
      _recipientName = null;
      _lookupError = null;
    });
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) return;
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      setState(() => _looking = true);
      final res = await WalletService.giftCardRecipient(digits);
      if (!mounted || _phone.text.replaceAll(RegExp(r'\D'), '') != digits) {
        return;
      }
      setState(() {
        _looking = false;
        _recipientName = res['name'] as String?;
        _lookupError = res['error'] as String?;
      });
    });
  }

  String _errorText(String code, bool isAr) {
    switch (code) {
      case 'recipient_not_found':
        return isAr
            ? 'الرقم ده مش مسجل على كريدتس'
            : 'This number has no CRDTS account';
      case 'recipient_is_self':
        return isAr ? 'ده رقمك انت' : 'That is your own number';
      case 'gift_card_not_transferable':
        return isAr
            ? 'البطاقة اتستخدمت أو اتحولت قبل كده'
            : 'This card was already used or transferred';
      default:
        return isAr ? 'حصل خطأ، جرّب تاني' : 'Something went wrong, try again';
    }
  }

  Future<void> _send() async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    setState(() => _sending = true);
    final err = await WalletService.transferGiftCard(
      card.id,
      phone: _phone.text.trim(),
      message: _message.text.trim().isEmpty ? null : _message.text.trim(),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (err != null) {
      AppToast.snack(context, SnackBar(content: Text(_errorText(err, isAr))));
      return;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => GiftCardTransferSuccessPage(
          card: card,
          recipientName: _recipientName ?? '',
          recipientPhone: _phone.text.trim(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final canSend = _recipientName != null && _agreed && !_sending;

    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(
        context,
        isAr ? 'تحويل بطاقة هدية' : 'Transfer a gift card',
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'هدية منك.. تفرّح غيرك' : 'A gift from you',
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: GiftCardColors.ink,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isAr
                          ? 'حوّل البطاقة بكل رصيدها في خطوة'
                          : 'Send the card with its full balance in one step',
                      style: const TextStyle(
                        fontSize: 12,
                        color: GiftCardColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
              const GiftCardsIllustration(width: 72, badge: Icons.send_rounded),
            ],
          ),
          const SizedBox(height: 16),
          GiftCardVisual(card: card),
          const SizedBox(height: 22),
          giftSectionTitle(isAr ? 'بيانات المستلم' : 'Recipient'),
          const SizedBox(height: 2),
          Text(
            isAr
                ? 'اكتب رقم الموبايل المسجل على كريدتس'
                : 'Enter the mobile number registered on CRDTS',
            style: const TextStyle(fontSize: 11, color: GiftCardColors.muted),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            decoration: giftPanel(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'رقم موبايل المستلم' : 'Recipient mobile',
                  style: const TextStyle(
                    fontSize: 11,
                    color: GiftCardColors.muted,
                  ),
                ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _phone,
                        keyboardType: TextInputType.phone,
                        textDirection: TextDirection.ltr,
                        onChanged: _onPhoneChanged,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                        decoration: const InputDecoration(
                          isDense: true,
                          border: InputBorder.none,
                          // The app theme gives every field a filled, outlined look; here the surrounding box is the field.
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          filled: false,
                          hintText: '01X XXXX XXXX',
                        ),
                      ),
                    ),
                    if (_looking)
                      const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: GiftCardColors.ink,
                        ),
                      )
                    else
                      const Icon(
                        Icons.phone_iphone_rounded,
                        color: GiftCardColors.ink,
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (_recipientName != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: GiftCardColors.cream,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: GiftCardColors.yellow,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_outline_rounded,
                      color: GiftCardColors.ink,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _recipientName!.isEmpty
                              ? (isAr ? 'حساب كريدتس' : 'CRDTS account')
                              : _recipientName!,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: GiftCardColors.ink,
                          ),
                        ),
                        Text(
                          isAr
                              ? 'حساب المستلم على كريدتس'
                              : 'Recipient account on CRDTS',
                          style: const TextStyle(
                            fontSize: 11,
                            color: GiftCardColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.check_rounded, color: GiftCardColors.ink),
                ],
              ),
            ),
          ],
          if (_lookupError != null) ...[
            const SizedBox(height: 8),
            Text(
              _errorText(_lookupError!, isAr),
              style: const TextStyle(fontSize: 12, color: Colors.red),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              giftSectionTitle(isAr ? 'رسالة مع الهدية' : 'Message'),
              const Spacer(),
              Text(
                isAr ? 'اختياري' : 'Optional',
                style: const TextStyle(
                  fontSize: 11,
                  color: GiftCardColors.muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            decoration: giftPanel(),
            child: TextField(
              controller: _message,
              maxLines: 2,
              maxLength: 200,
              decoration: InputDecoration(
                border: InputBorder.none,
                // The app theme gives every field a filled, outlined look; here the surrounding box is the field.
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                counterText: '',
                hintText: isAr
                    ? 'هدية بسيطة تستاهلها'
                    : 'A little gift for you',
                helperText: isAr
                    ? 'رسالتك هتوصل مع البطاقة'
                    : 'Your note travels with the card',
                helperStyle: const TextStyle(
                  fontSize: 10,
                  color: GiftCardColors.muted,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: giftPanel(),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr ? 'الرصيد اللي هيتحوّل' : 'Amount transferred',
                        style: const TextStyle(
                          fontSize: 11,
                          color: GiftCardColors.muted,
                        ),
                      ),
                      Text(
                        '${card.title} · ${card.storeName}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: GiftCardColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  giftMoney(context, card.remaining, decimals: false),
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: GiftCardColors.ink,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          GestureDetector(
            onTap: () => setState(() => _agreed = !_agreed),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 20,
                  height: 20,
                  margin: const EdgeInsets.only(top: 2),
                  decoration: BoxDecoration(
                    color: _agreed ? GiftCardColors.ink : Colors.white,
                    borderRadius: BorderRadius.circular(5),
                    border: Border.all(color: GiftCardColors.ink, width: 1.5),
                  ),
                  child: _agreed
                      ? const Icon(Icons.check, size: 14, color: Colors.white)
                      : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr
                            ? 'راجعت بيانات المستلم وموافق على التحويل'
                            : 'I checked the recipient and agree to transfer',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                      ),
                      Text(
                        isAr
                            ? 'بعد التأكيد البطاقة هتتنقل لحسابه ومش هتظهر عندك'
                            : 'Once confirmed the card moves to their account',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: GiftCardColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GiftBlackButton(
            label: isAr ? 'تأكيد تحويل البطاقة' : 'Confirm transfer',
            icon: Icons.send_rounded,
            busy: _sending,
            onTap: canSend ? _send : null,
          ),
          const SizedBox(height: 10),
          Text(
            isAr
                ? 'راجع رقم المستلم قبل ما تأكد'
                : 'Double-check the number before confirming',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: GiftCardColors.muted),
          ),
        ],
      ),
    );
  }
}

/// «تم التحويل» — Figma 06.
class GiftCardTransferSuccessPage extends StatelessWidget {
  final OwnedGiftCard card;
  final String recipientName;
  final String recipientPhone;
  const GiftCardTransferSuccessPage({
    super.key,
    required this.card,
    required this.recipientName,
    required this.recipientPhone,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final name = recipientName.isEmpty
        ? (isAr ? 'المستلم' : 'the recipient')
        : recipientName;
    return Scaffold(
      backgroundColor: GiftCardColors.page,
      appBar: giftCardAppBar(context, isAr ? 'تم التحويل' : 'Transferred'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const Center(
            child: GiftCardsIllustration(
              width: 120,
              badge: Icons.check_rounded,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            isAr ? 'هديتك وصلت!' : 'Your gift arrived!',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w900,
              color: GiftCardColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isAr
                ? 'تم تحويل البطاقة لـ$name بنجاح\nشكرًا إنك شاركت الفرحة'
                : 'The card was sent to $name\nThanks for sharing the joy',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              height: 1.6,
              color: GiftCardColors.muted,
            ),
          ),
          const SizedBox(height: 18),
          Container(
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
                            isAr ? 'إلى' : 'To',
                            style: const TextStyle(
                              fontSize: 11,
                              color: GiftCardColors.muted,
                            ),
                          ),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: GiftCardColors.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      recipientPhone,
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        fontSize: 12,
                        color: GiftCardColors.muted,
                      ),
                    ),
                  ],
                ),
                const Divider(height: 22, color: GiftCardColors.line),
                Row(
                  children: [
                    Text(
                      isAr ? 'الرصيد المحوّل' : 'Amount sent',
                      style: const TextStyle(
                        fontSize: 11,
                        color: GiftCardColors.muted,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      giftMoney(context, card.remaining, decimals: false),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: GiftCardColors.ink,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GiftCardVisual(card: card),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: GiftCardColors.cream,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isAr
                            ? 'البطاقة دلوقتي في حساب المستلم'
                            : 'The card is now in their account',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: GiftCardColors.ink,
                        ),
                      ),
                      Text(
                        isAr
                            ? 'هيلاقيها في بطاقات الهدايا المتاحة'
                            : 'They will find it under available gift cards',
                        style: const TextStyle(
                          fontSize: 11,
                          color: GiftCardColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.check_rounded, color: GiftCardColors.ink),
              ],
            ),
          ),
          const SizedBox(height: 22),
          GiftBlackButton(
            label: isAr ? 'العودة لبطاقات الهدايا' : 'Back to gift cards',
            // Back past the (now stale) details page to the refreshed list.
            onTap: () {
              final nav = Navigator.of(context);
              nav.pop();
              if (nav.canPop()) nav.pop();
            },
          ),
          const SizedBox(height: 10),
          GiftOutlineButton(
            label: isAr ? 'العودة للرئيسية' : 'Back to home',
            onTap: () =>
                Navigator.of(context).popUntil((route) => route.isFirst),
          ),
        ],
      ),
    );
  }
}
