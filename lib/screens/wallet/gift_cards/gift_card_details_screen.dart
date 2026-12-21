import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/gift_card_store_service.dart';
import '../../../../services/wallet_service.dart';
import '../../../../shared/arabic_digits.dart';

/// Someone the card is bought for: a CRDTS account found by its phone number.
class GiftRecipient {
  final String phone;
  final String name;
  final String? message;

  const GiftRecipient({required this.phone, required this.name, this.message});
}

// Colours of the «كارت هدية» design.
const _ink = Color(0xFF17171C);
const _orange = Color(0xFFF75C0A);
const _priceOrange = Color(0xFFCA4905);
const _chipText = Color(0xFFBD4600);
const _chipFill = Color(0xFFFFF5D3);
const _border = Color(0xFFEAEAE5);
const _divider = Color(0xFFE5E5DF);
const _grey = Color(0xFF56565A);
const _buy = Color(0xFF121210);

/// Gift-card details as a full page: the artwork with the store on it, the card
/// value, who it is for («لنفسي» / «هدية لحد»), how to use it, and the total.
class GiftCardDetailsScreen extends StatefulWidget {
  final GiftCardTemplate template;
  final bool isOwned;
  final String? storeName;
  final String? storeLogo;
  final void Function(double amount, double? price, GiftRecipient? gift)? onBuy;

  /// Looks a phone number up; overridable so tests need no server.
  final Future<Map<String, dynamic>> Function(String phone)? lookupRecipient;

  const GiftCardDetailsScreen({
    super.key,
    required this.template,
    this.isOwned = false,
    this.storeName,
    this.storeLogo,
    this.onBuy,
    this.lookupRecipient,
  });

  @override
  State<GiftCardDetailsScreen> createState() => _GiftCardDetailsScreenState();
}

class _GiftCardDetailsScreenState extends State<GiftCardDetailsScreen> {
  late double _selectedAmount;
  final TextEditingController _customCtrl = TextEditingController();

  bool _asGift = false;
  final _phone = TextEditingController();
  final _message = TextEditingController();
  Timer? _debounce;
  String? _recipientName;
  String? _lookupError;
  bool _looking = false;

  @override
  void initState() {
    super.initState();
    _selectedAmount = widget.template.presetAmounts.isNotEmpty
        ? widget.template.presetAmounts.first
        : (widget.template.minCustomAmount ?? 0);
  }

  @override
  void dispose() {
    _customCtrl.dispose();
    _debounce?.cancel();
    _phone.dispose();
    _message.dispose();
    super.dispose();
  }

  /// The typed number as plain digits, whichever keyboard it came from.
  String get _phoneDigits {
    var text = _phone.text;
    for (var i = 0; i < arabicDigits.length; i++) {
      text = text.replaceAll(arabicDigits[i], '$i');
    }
    return text.replaceAll(RegExp(r'[^0-9]'), '');
  }

  void _onPhoneChanged(String _) {
    _debounce?.cancel();
    setState(() {
      _recipientName = null;
      _lookupError = null;
      _looking = false;
    });
    final digits = _phoneDigits;
    if (digits.length < 10) return;
    _debounce = Timer(const Duration(milliseconds: 450), () async {
      if (!mounted) return;
      setState(() => _looking = true);
      final lookup = widget.lookupRecipient ?? WalletService.giftCardRecipient;
      final res = await lookup(digits);
      if (!mounted || _phoneDigits != digits) return;
      setState(() {
        _looking = false;
        _recipientName = res['name']?.toString();
        _lookupError = res['error']?.toString();
      });
    });
  }

  /// «٢٥٠» / «١,٠٠٠»: thousands separated, in the language's digits.
  String _num(double v) {
    final grouped = v.toInt().toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+$)'),
      (m) => '${m[1]},',
    );
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return isAr ? toArabicDigits(grouped) : grouped;
  }

  double? get _selectedPrice => widget.template.priceForAmount(_selectedAmount);

  String? get _customError {
    if (_customCtrl.text.isEmpty) return null;
    final val = double.tryParse(_customCtrl.text);
    if (val == null) return null;
    final tr = AppLocalizations.of(context).tr;
    final min = widget.template.minCustomAmount ?? 0;
    final max = widget.template.maxCustomAmount;
    if (val < min) {
      return '${tr('gift_card_custom_amount')} ${tr('gift_card_must_be')} $min ${tr('wallet_egp')}';
    }
    if (max != null && val > max) {
      return '${tr('gift_card_custom_amount')} ${tr('gift_card_must_be')} $max ${tr('wallet_egp')}';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final egp = t.tr('wallet_egp');
    final description = widget.template.description?.trim() ?? '';

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            _header(t, egp),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _art(),
                    const SizedBox(height: 18),
                    _titleRow(egp),
                    const SizedBox(height: 14),
                    const Divider(height: 1, thickness: 1, color: _divider),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Text(
                        description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _grey,
                          height: 1.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 16),
                    _values(t, egp),
                    if (widget.template.allowCustomAmount) ...[
                      const SizedBox(height: 16),
                      _customAmount(t, egp),
                    ],
                    if (!widget.isOwned) ...[
                      const SizedBox(height: 20),
                      _forWhom(t),
                      if (_asGift) ...[
                        const SizedBox(height: 12),
                        _recipientForm(t),
                      ],
                    ],
                    const SizedBox(height: 16),
                    _howTo(t),
                    if (widget.template.linkedProductNames.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _linked(
                        t.tr('gift_card_included_products'),
                        widget.template.linkedProductNames,
                        Icons.inventory_2_outlined,
                      ),
                    ],
                    if (widget.template.linkedOfferTitles.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      _linked(
                        t.tr('gift_card_included_offers'),
                        widget.template.linkedOfferTitles,
                        Icons.local_offer_outlined,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            _footer(t, egp),
          ],
        ),
      ),
    );
  }

  Widget _header(AppLocalizations t, String egp) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(context).maybePop(),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Icon(
                isAr ? Icons.arrow_forward : Icons.arrow_back,
                textDirection: TextDirection.ltr,
                color: _ink,
                size: 22,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              t.tr('gift_card_page_title'),
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w700,
                color: _ink,
              ),
            ),
          ),
          Material(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => _share(egp),
              child: const SizedBox(
                width: 40,
                height: 40,
                child: Icon(Icons.share_outlined, size: 20, color: _ink),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _share(String egp) async {
    final store = widget.storeName?.trim() ?? '';
    final lines = [
      widget.template.name,
      if (store.isNotEmpty) store,
      '${_num(_selectedAmount)} $egp',
      'https://crdts.app',
    ];
    await SharePlus.instance.share(
      ShareParams(text: lines.join('\n'), subject: widget.template.name),
    );
  }

  Widget _art() {
    final image = widget.template.imageUrl;
    final store = widget.storeName?.trim() ?? '';
    final logo = widget.storeLogo ?? '';
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: AspectRatio(
        aspectRatio: 388 / 233,
        child: Stack(
          fit: StackFit.expand,
          children: [
            (image != null && image.isNotEmpty)
                ? Image.network(
                    ApiConfig.assetUrl(image),
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _artFallback(),
                  )
                : _artFallback(),
            if (store.isNotEmpty)
              PositionedDirectional(
                top: 20,
                start: 20,
                end: 20,
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.white,
                      ),
                      padding: const EdgeInsets.all(2),
                      child: ClipOval(
                        child: logo.isEmpty
                            ? _logoFallback()
                            : Image.network(
                                ApiConfig.assetUrl(logo),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => _logoFallback(),
                              ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Flexible(
                      child: Text(
                        store,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.white,
                          shadows: [
                            Shadow(color: Color(0x99000000), blurRadius: 8),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            PositionedDirectional(
              bottom: 18,
              end: 19,
              child: SvgPicture.asset(
                'assets/pics/gift_crdts_symbol.svg',
                width: 29,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _logoFallback() =>
      const Icon(Icons.storefront, size: 20, color: _ink);

  Widget _artFallback() {
    return Container(
      color: const Color(0xFFF3C969),
      alignment: Alignment.center,
      child: const Icon(Icons.card_giftcard, size: 64, color: AppColors.white),
    );
  }

  Widget _titleRow(String egp) {
    return Row(
      children: [
        Expanded(
          child: Text(
            widget.template.name,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: _ink,
              height: 1.3,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: _num(_selectedAmount),
                style: const TextStyle(fontSize: 20),
              ),
              TextSpan(text: ' $egp', style: const TextStyle(fontSize: 15)),
            ],
          ),
          style: const TextStyle(
            fontWeight: FontWeight.w700,
            color: _priceOrange,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String text) => Text(
    text,
    style: const TextStyle(
      fontSize: 15,
      fontWeight: FontWeight.w700,
      color: _ink,
    ),
  );

  Widget _values(AppLocalizations t, String egp) {
    final amounts = widget.template.presetAmounts;
    if (amounts.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(t.tr('gift_card_choose_value')),
        const SizedBox(height: 13),
        // Three to a row, as in the design.
        for (int row = 0; row < amounts.length; row += 3) ...[
          if (row > 0) const SizedBox(height: 10),
          Row(
            children: [
              for (int i = row; i < row + 3; i++) ...[
                if (i > row) const SizedBox(width: 9),
                Expanded(
                  child: i < amounts.length
                      ? _valueChip(amounts[i], egp)
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ],
        if (_bonusValue() > 0) ...[
          const SizedBox(height: 10),
          Text(
            t
                .tr('gift_card_bonus_value')
                .replaceAll('{amount}', '${_num(_bonusValue())} $egp'),
            style: const TextStyle(fontSize: 12, color: _grey),
          ),
        ],
      ],
    );
  }

  /// The EXTRA value the customer gets: the card value minus the price they
  /// pay. A store can sell a card BELOW its face value (a 300 card for 250),
  /// which used to be hidden because this only looked at "price > value".
  double _bonusValue() {
    final price = _selectedPrice;
    if (price == null) return 0;
    final bonus = _selectedAmount - price;
    return bonus > 0 ? bonus : 0;
  }

  Widget _valueChip(double amount, String egp) {
    final selected = _selectedAmount == amount;
    final price = widget.template.priceForAmount(amount);
    final payLine = price != null && price != amount
        ? AppLocalizations.of(context)
              .tr('gift_card_pay_amount')
              .replaceAll('{amount}', '${_num(price)} $egp')
        : null;
    return GestureDetector(
      key: ValueKey('gift-amount-${amount.toInt()}'),
      onTap: widget.isOwned
          ? null
          : () => setState(() {
              _selectedAmount = amount;
              _customCtrl.clear();
            }),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            height: 57,
            width: double.infinity,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 4),
            decoration: BoxDecoration(
              color: selected ? _chipFill : AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? _orange : _border,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${_num(amount)} $egp',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: selected ? _chipText : _ink,
                      height: 1.3,
                    ),
                  ),
                  if (payLine != null)
                    Text(
                      payLine,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? _chipText : _grey,
                        height: 1.3,
                      ),
                    ),
                ],
              ),
            ),
          ),
          if (selected)
            PositionedDirectional(
              top: -7,
              end: 3,
              child: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: _orange,
                  shape: BoxShape.circle,
                  border: Border.all(color: kPageBackground, width: 2),
                ),
                child: const Icon(
                  Icons.check_rounded,
                  size: 12,
                  color: AppColors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _forWhom(AppLocalizations t) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionTitle(t.tr('gift_card_for_whom')),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _whomCard(
                key: const ValueKey('gift-for-me'),
                label: t.tr('gift_card_for_me'),
                art: 'assets/pics/gift_for_me.svg',
                selected: !_asGift,
                onTap: () => setState(() => _asGift = false),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: _whomCard(
                key: const ValueKey('gift-for-someone'),
                label: t.tr('gift_card_for_someone'),
                art: 'assets/pics/gift_as_gift.svg',
                selected: _asGift,
                onTap: () => setState(() => _asGift = true),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _whomCard({
    required Key key,
    required String label,
    required String art,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: Container(
        height: 62,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _orange : _border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            SvgPicture.asset(art, width: 38, height: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ),
            Container(
              width: 18,
              height: 18,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? _orange : const Color(0xFFD2D1CA),
                  width: 1.6,
                ),
              ),
              child: selected
                  ? Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: _orange,
                        shape: BoxShape.circle,
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }

  InputDecoration _field(String hint) {
    OutlineInputBorder line(Color c) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: c),
    );
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF8A8B87)),
      isDense: true,
      counterText: '',
      filled: true,
      fillColor: kPageBackground,
      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
      enabledBorder: line(_border),
      focusedBorder: line(_orange),
    );
  }

  Widget _recipientForm(AppLocalizations t) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: const ValueKey('gift-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9٠-٩+ ]')),
            ],
            onChanged: _onPhoneChanged,
            decoration: _field(t.tr('gift_card_recipient_phone')),
          ),
          if (_looking)
            const Padding(
              padding: EdgeInsets.only(top: 10),
              child: SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: _orange,
                ),
              ),
            ),
          if (_recipientName != null)
            _lookupLine(
              Icons.check_circle_rounded,
              const Color(0xFF15803D),
              t
                  .tr('gift_card_recipient_found')
                  .replaceAll('{name}', _recipientName!),
            ),
          if (_lookupError != null)
            _lookupLine(
              Icons.error_outline_rounded,
              AppColors.error,
              t.tr(switch (_lookupError) {
                'recipient_not_found' => 'gift_card_recipient_not_found',
                'recipient_is_self' => 'gift_card_recipient_self',
                _ => 'gift_card_recipient_failed',
              }),
            ),
          const SizedBox(height: 10),
          TextField(
            controller: _message,
            maxLines: 2,
            maxLength: 500,
            decoration: _field(t.tr('gift_card_gift_message')),
          ),
        ],
      ),
    );
  }

  Widget _lookupLine(IconData icon, Color color, String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _howTo(AppLocalizations t) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFECECE6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SvgPicture.asset(
                'assets/pics/gift_how_to.svg',
                width: 37,
                height: 36,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  t.tr('gift_card_how_title'),
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: _ink,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            t.tr(_asGift ? 'gift_card_how_gift' : 'gift_card_how_self'),
            style: const TextStyle(fontSize: 13, color: _grey, height: 1.7),
          ),
        ],
      ),
    );
  }

  Widget _customAmount(AppLocalizations t, String egp) {
    final min = widget.template.minCustomAmount ?? 0;
    final max = widget.template.maxCustomAmount;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${t.tr('gift_card_custom_amount')}: ${localizeNumber(context, min.toInt())} - ${max == null ? '∞' : localizeNumber(context, max.toInt())} $egp',
          style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _customCtrl,
          enabled: !widget.isOwned,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
          ],
          onChanged: (v) {
            final val = double.tryParse(v);
            if (val != null) {
              final hi = widget.template.maxCustomAmount ?? double.infinity;
              final clamped = val < min ? min : (val > hi ? hi : val);
              setState(() => _selectedAmount = clamped);
            }
          },
          decoration: InputDecoration(
            hintText: t.tr('gift_card_custom_amount'),
            filled: true,
            fillColor: AppColors.white,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 14,
            ),
            errorText: _customError,
          ),
        ),
      ],
    );
  }

  Widget _linked(String title, List<LinkedRef> refs, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: refs.map((ref) {
            final img = ref.imageUrl;
            return Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: (img != null && img.isNotEmpty)
                        ? Image.network(
                            ApiConfig.assetUrl(img),
                            width: 36,
                            height: 36,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _linkedPlaceholder(icon),
                          )
                        : _linkedPlaceholder(icon),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      ref.name.isNotEmpty ? ref.name : ref.id,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _linkedPlaceholder(IconData icon) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: _chipFill,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, size: 18, color: _orange),
    );
  }

  Widget _footer(AppLocalizations t, String egp) {
    final price = _selectedPrice;
    final waitingForRecipient = _asGift && _recipientName == null;
    final disabled =
        widget.isOwned ||
        _customError != null ||
        _selectedAmount <= 0 ||
        waitingForRecipient;
    final showsValue = price != null && price != _selectedAmount;
    final total = price ?? _selectedAmount;
    return Container(
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        14 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: const BoxDecoration(
        color: AppColors.white,
        border: Border(top: BorderSide(color: Color(0xFFEAEAE4))),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Text(
                t.tr('gift_card_total'),
                style: const TextStyle(fontSize: 14, color: Color(0xFF52525A)),
              ),
              const Spacer(),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: _num(total),
                      style: const TextStyle(fontSize: 21),
                    ),
                    TextSpan(
                      text: ' $egp',
                      style: const TextStyle(fontSize: 15),
                    ),
                  ],
                ),
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: _ink,
                ),
              ),
            ],
          ),
          if (showsValue)
            Row(
              children: [
                Text(
                  t.tr('gift_card_details_value'),
                  style: const TextStyle(fontSize: 12, color: _grey),
                ),
                const Spacer(),
                Text(
                  '${_num(_selectedAmount)} $egp',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _grey,
                  ),
                ),
              ],
            ),
          const SizedBox(height: 12),
          GestureDetector(
            key: const ValueKey('gift-buy'),
            onTap: disabled
                ? null
                : () => widget.onBuy?.call(
                    _selectedAmount,
                    _selectedPrice,
                    _asGift
                        ? GiftRecipient(
                            phone: _phoneDigits,
                            name: _recipientName!,
                            message: _message.text.trim().isEmpty
                                ? null
                                : _message.text.trim(),
                          )
                        : null,
                  ),
            child: Container(
              width: double.infinity,
              height: 53,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: disabled ? const Color(0xFFE5E7EB) : _buy,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                widget.isOwned
                    ? t.tr('gift_card_owned')
                    : t.tr('gift_card_buy_now'),
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: disabled ? AppColors.textHint : Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
