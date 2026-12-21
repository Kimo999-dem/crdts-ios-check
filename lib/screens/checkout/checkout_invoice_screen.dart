import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../providers/cart_provider.dart';
import '../../../config/api_config.dart';
import '../../../services/points_service.dart';
import '../../../services/cashback_service.dart';
import '../../../services/network_service.dart';
import '../../../services/membership_subscribe_service.dart';
import '../../../services/membership_benefits_service.dart';
import '../../../services/wallet_service.dart';
import '../../../services/partner_scope.dart';
import '../../../services/pending_gift.dart';
import '../../../services/recovery_voucher.dart';
import '../../../services/order_service.dart';
import '../../../services/redemption_rules_service.dart';
import '../../../services/event_service.dart';
import '../../../services/socket_service.dart';
import '../../../services/paymob_service.dart';
import '../../../main_widgets/step_strip.dart';
import 'widgets/order_summary.dart';
import 'widgets/address_form_sheet.dart';
import 'order_qr_screen.dart';
import 'order_success_screen.dart';
import 'payment_proof_screen.dart';
import 'paymob_webview_page.dart';
import '../../main_widgets/app_toast.dart';

class CheckoutInvoiceScreen extends StatefulWidget {
  final DeliveryAddress? address;
  final double shippingFee;
  final String notes;
  final bool freeShipping;
  final String? shippingType;
  final String? branchId;
  final String? branchName;

  /// The delivery area picked in the previous step; the server checks its
  /// branch rules and charges its fee.
  final String? shippingZoneId;

  const CheckoutInvoiceScreen({
    super.key,
    this.address,
    required this.shippingFee,
    required this.notes,
    required this.freeShipping,
    this.shippingType,
    this.branchId,
    this.branchName,
    this.shippingZoneId,
  });

  @override
  State<CheckoutInvoiceScreen> createState() => _CheckoutInvoiceScreenState();
}

class _CheckoutInvoiceScreenState extends State<CheckoutInvoiceScreen> {
  PointsSettingsItem? _pointsSettings;
  List<StorePaymentMethodItem> _methods = [];
  MembershipBenefits? _membership;
  double _cashbackBalance = 0;
  double _cashbackMax = 0; // 0 = unlimited
  // False when the store runs no live cashback campaign: the balance is
  // shown but cannot be spent (the server enforces the same rule).
  bool _cashbackAllowed = false;
  // Store redemption rules mirrored from /my-cashback-balance.
  double _cashbackMaxPercent = 0; // 0 = no limit
  double _cashbackMinOrder = 0;
  bool _cashbackWithVoucher = true;
  double _cashbackEarned = 0;
  bool _useCashback = false;
  double _cashbackAmount = 0;
  final TextEditingController _cashbackController = TextEditingController();
  int _pointsBalance = 0;
  bool _usePoints = false;
  // «كريدتس نتوركنج»: the platform balance and the toggle that spends the store's share of it automatically
  NetworkInfo _network = const NetworkInfo();
  bool _useNetwork = false;
  int _pointsToRedeem = 0;
  final TextEditingController _pointsController = TextEditingController();
  List<Map<String, dynamic>> _myVouchers = [];
  final Set<String> _selectedVoucherIds = {};
  bool _recoveryApplied = false; // the abandoned-cart discount is put in once; taking it out stays out
  // The customer's usable gift cards at this store, in the order picked.
  List<Map<String, dynamic>> _myGiftCards = [];
  final Set<String> _selectedGiftCardIds = {};
  bool _loading = true;
  bool _cartRefreshed = false;
  Map<String, dynamic> _redemptionRules = {};
  List<EventItem> _activeEvents = [];
  String? _selectedMethodId;
  bool _busy = false;
  bool _paymobConfigured = false;

  String _shippingType = 'delivery';
  String? _selectedBranchId;
  Map<String, dynamic>?
  _previewReward; // full API response { reward, rewards[], totalDiscount, freeShippingApplied }
  List<Map<String, dynamic>> _voucherGifts = [];
  List<Map<String, dynamic>> get _rewardList {
    final raw = _previewReward?['rewards'];
    if (raw is List) return raw.cast<Map<String, dynamic>>();
    // fallback for old server response with single 'reward'
    if (_previewReward?['reward'] is Map) {
      return [Map<String, dynamic>.from(_previewReward!['reward'])];
    }
    return [];
  }

  @override
  void initState() {
    super.initState();
    _shippingType = widget.shippingType ?? 'delivery';
    _selectedBranchId = widget.branchId;
    _load();
    SocketService.connect();
    for (final ev in _realtimeEvents) {
      SocketService.socket.on(ev, _onRealtimeChange);
    }
  }

  static const List<String> _realtimeEvents = [
    'vouchers-change',
    'points-updated',
    'orders-change',
    'order-status-updated',
    'redemption-rules-change',
    'events-change',
  ];

  void _onRealtimeChange(dynamic _) {
    if (mounted) _load();
  }

  Future<void> _load() async {
    final cart = context
        .getInheritedWidgetOfExactType<CartProvider>()
        ?.notifier;
    if (cart != null && !_cartRefreshed) {
      _cartRefreshed = true;
      // A restored cart carries the product fields from when it was added, so
      // a limit the merchant changed afterwards would be missing here.
      await cart.refreshProducts();
      if (!mounted) return;
    }
    final businessId = cart?.businessId;
    final subtotal = cart?.totalPrice ?? 0;
    final items = (cart?.items ?? [])
        .map(
          (i) => <String, dynamic>{
            'product_id': i.product.id,
            'price': i.isFreebie ? 0 : i.product.discountedPrice,
            'original_price': i.product.price,
            'quantity': i.quantity,
            'is_freebie': i.isFreebie,
          },
        )
        .toList();
    // Each lookup stands alone: one that fails (a store with no points settings yet, a flaky call) must not take the
    // vouchers, cashback and points of the whole checkout down with it.
    Future<T> safe<T>(Future<T> Function() run, T fallback) async {
      try {
        return await run();
      } catch (_) {
        return fallback;
      }
    }

    try {
      PointsSettingsItem? ps;
      List<StorePaymentMethodItem> methods = [];
      MembershipBenefits? membership;
      double cbBalance = 0, cbMax = 0;
      var cbAllowed = false;
      double cbPct = 0, cbMin = 0;
      var cbWithVoucher = true;
      double cashbackEarned = 0;
      List<Map<String, dynamic>> vouchers = [];
      List<Map<String, dynamic>> giftCards = [];
      bool paymobCfg = false;
      int ptsBalance = 0;
      if (businessId != null) {
        ps = await safe<PointsSettingsItem?>(
          () => PointsService.getSettings(businessId),
          null,
        );
        // Best-effort: /my-wallet/points lists one balance per business, so we
        // pick this store's row. If the call fails the card simply reports 0
        // rather than blocking checkout.
        try {
          final walletPts = await WalletService.points();
          final mine = walletPts.firstWhere(
            (w) => w['business_id'] == businessId,
            orElse: () => <String, dynamic>{},
          );
          ptsBalance = WalletService.toDouble(mine['points']).round();
        } catch (_) {
          ptsBalance = 0;
        }
        methods = await safe<List<StorePaymentMethodItem>>(
          () => MembershipSubscribeService.fetchPaymentMethods(businessId),
          [],
        );
        try {
          paymobCfg = await PaymobService.isConfigured(businessId);
        } catch (_) {
          paymobCfg = false;
        }
        membership = await safe<MembershipBenefits?>(
          () => MembershipBenefitsService.get(businessId),
          null,
        );
        final bal = await safe<Map<String, double>>(
          () => CashbackService.balance(businessId),
          <String, double>{},
        );
        cbBalance = bal['balance'] ?? 0;
        cbMax = bal['max_per_order'] ?? 0;
        cbAllowed = (bal['allowed'] ?? 0) > 0;
        cbPct = bal['max_order_percent'] ?? 0;
        cbMin = bal['min_order_amount'] ?? 0;
        cbWithVoucher = (bal['allow_with_voucher'] ?? 1) > 0;
        final allV = await safe<List<Map<String, dynamic>>>(
          () => WalletService.vouchers(),
          <Map<String, dynamic>>[],
        );
        vouchers = allV.where((v) {
          if (v['business_id'] != businessId) return false;
          final exp = v['expires_at'];
          if (exp != null) {
            final d = DateTime.tryParse(exp.toString());
            if (d != null && d.isBefore(DateTime.now())) return false;
          }
          return true;
        }).toList();
        // Best-effort like the points balance: no cards just mutes the box.
        try {
          final allCards = await WalletService.giftCards();
          giftCards = allCards
              .where(
                (c) =>
                    c['business_id'] == businessId &&
                    WalletService.isUsableGiftCard(c),
              )
              .toList();
        } catch (_) {
          giftCards = [];
        }
        cashbackEarned = await safe<double>(
          () => CashbackService.preview(businessId, subtotal, items: items),
          0,
        );
        _voucherGifts = await safe<List<Map<String, dynamic>>>(
          () => WalletService.voucherGiftPreview(
            businessId,
            subtotal,
            items: items,
          ),
          <Map<String, dynamic>>[],
        );
        _previewReward = await safe<Map<String, dynamic>?>(
          () => WalletService.rewardPreview(
            businessId: businessId,
            subtotal: subtotal,
            items: items,
            shippingFee: _effectiveShippingFee,
          ),
          null,
        );
        _redemptionRules = await safe<Map<String, dynamic>>(
          () => RedemptionRulesService.get(businessId),
          <String, dynamic>{},
        );
        _activeEvents = await safe<List<EventItem>>(
          () => EventService.fetchLive(businessId),
          <EventItem>[],
        );
        _network = await safe<NetworkInfo>(
          () => NetworkService.checkout(businessId),
          const NetworkInfo(),
        );
        if (!_network.eligible) _useNetwork = false;
      }
      if (mounted) {
        setState(() {
          _pointsSettings = ps;
          _methods = methods;
          _membership = membership;
          _cashbackBalance = cbBalance;
          _cashbackMax = cbMax;
          _cashbackAllowed = cbAllowed;
          _cashbackMaxPercent = cbPct;
          _cashbackMinOrder = cbMin;
          _cashbackWithVoucher = cbWithVoucher;
          if (!cbAllowed) {
            _useCashback = false;
            _cashbackAmount = 0;
          }
          _cashbackEarned = cashbackEarned;
          _pointsBalance = ptsBalance;
          _previewReward = _previewReward;
          // A free-product gift put «في السلة» from the gifts page is selected here, once. A free product is not a
          // voucher to pick from the list: only the one brought from the gifts page shows.
          final giftId = PendingGift.take();
          _myVouchers = vouchers
              .where((v) => v['free_product_gift'] != true || v['id'] == giftId || _selectedVoucherIds.contains(v['id']))
              .toList();
          if (giftId != null && vouchers.any((v) => v['id'] == giftId)) _selectedVoucherIds.add(giftId);
          // the discount sent for a cart the customer left applies by itself
          if (!_recoveryApplied && giftId == null && _selectedVoucherIds.isEmpty) {
            final id = recoveryVoucherId(vouchers);
            if (id != null) {
              _selectedVoucherIds.add(id);
              _recoveryApplied = true;
            }
          }
          _myGiftCards = giftCards;
          // A card spent or transferred elsewhere can't stay selected.
          _selectedGiftCardIds.removeWhere(
            (id) => !giftCards.any((c) => c['id'] == id),
          );
          _paymobConfigured = paymobCfg;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  double get _subtotal => CartProvider.of(context).totalPrice;
  double get _effectiveShippingFee =>
      _shippingType == 'branch' ? 0.0 : widget.shippingFee;
  double get _total => _subtotal + _effectiveShippingFee;
  double get _membershipDiscount => _membership?.discountFor(_subtotal) ?? 0;
  bool get _membershipFreeShip =>
      _membership != null &&
      _membership!.freeShipping &&
      _subtotal >= _membership!.freeShippingMinOrder;
  double get _rewardFreeShip => _previewReward?['freeShippingApplied'] == true
      ? _effectiveShippingFee
      : 0;
  double get _rewardDiscount =>
      WalletService.toDouble(_previewReward?['totalDiscount']);

  String? get _freeShipRewardName {
    for (final r in _rewardList) {
      if (r['pending'] == true) continue;
      if (r['free_shipping'] == true) return r['name']?.toString();
    }
    return null;
  }

  String get _discountRewardNames {
    final names = _rewardList
        .where(
          (r) =>
              r['pending'] != true &&
              r['free_shipping'] != true &&
              (WalletService.toDouble(r['discount']) > 0 ||
                  WalletService.toDouble(r['cashback']) > 0),
        )
        .map((r) => r['name']?.toString() ?? '')
        .where((n) => n.isNotEmpty);
    return names.firstOrNull ?? '';
  }

  double get _netTotal {
    final net =
        (_total -
                _rewardDiscount -
                _membershipDiscount -
                (_membershipFreeShip ? _effectiveShippingFee : 0) -
                _rewardFreeShip)
            .clamp(0, double.infinity);
    return net.toDouble();
  }

  Map<String, dynamic>? _voucherById(String id) {
    for (final v in _myVouchers) {
      if (v['id'] == id) return v;
    }
    return null;
  }

  double get _voucherDiscount {
    double total = 0;
    double remaining = _netTotal;
    for (final id in _selectedVoucherIds) {
      final v = _voucherById(id);
      if (v == null) continue;
      final isPct = v['is_percentage'] == 1 || v['is_percentage'] == true;
      final val = WalletService.toDouble(v['discount_value']);
      // A partner reward about chosen products / offers discounts only the lines it covers.
      final scope = VoucherScope.parse(v['scope_json']);
      final base = scope == null ? _subtotal : scope.coveredAmount(CartProvider.of(context));
      double d = isPct ? base * val / 100 : (val > base ? base : val);
      if (d > remaining) d = remaining;
      if (d < 0) d = 0;
      d = (d * 100).roundToDouble() / 100;
      total += d;
      remaining -= d;
    }
    return (total * 100).roundToDouble() / 100;
  }

  // Global voucher stacking rule from the dashboard "Redemption Combinations" settings.
  bool get _vouchersMultipleAllowed {
    final m = _redemptionRules['max_vouchers_per_order'] ?? 0;
    return m == 0 || m >= 2; // 0 = unlimited, 1 = single voucher only
  }

  int get _voucherCap => _redemptionRules['max_vouchers_per_order'] ?? 0;

  // Active store events (realtime promotions) and their computed effect.
  double get _eventDiscount {
    double d = 0;
    for (final e in _activeEvents) {
      if (e.eventType == 'flash_sale') {
        final base = _netTotal - _voucherDiscount;
        d += base * (e.multiplier / 100);
      }
    }
    return (d * 100).roundToDouble() / 100;
  }

  double get _eventCashbackBonus {
    double b = 0;
    final base = _subtotal;
    for (final e in _activeEvents) {
      if (e.eventType == 'bonus_cashback') {
        b += e.cashbackUnit == 'percent'
            ? base * (e.multiplier / 100)
            : e.multiplier;
      }
    }
    return (b * 100).roundToDouble() / 100;
  }

  int get _eventPointsMultiplier {
    int m = 1;
    for (final e in _activeEvents) {
      if (e.eventType == 'double_points') m = m > 2 ? m : 2;
      if (e.eventType == 'triple_points') m = m > 3 ? m : 3;
    }
    return m;
  }

  String? get _appliedEventId =>
      _activeEvents.isNotEmpty ? _activeEvents.first.id : null;

  void _toggleVoucher(Map<String, dynamic>? v) {
    final t = AppLocalizations.of(context);
    setState(() {
      if (v == null) {
        _selectedVoucherIds.clear();
        return;
      }
      final id = v['id'] as String;
      if (_selectedVoucherIds.contains(id)) {
        _selectedVoucherIds.remove(id);
        return;
      }
      if (_offerBlocks('voucher')) return;
      _clearForBarrier('voucher', _isEnabled('voucher'));
      if (_selectedVoucherIds.isNotEmpty) {
        // Combination is governed globally: if the store limited vouchers to a
        // single use, selecting another voucher replaces the current one.
        if (!_vouchersMultipleAllowed) {
          _selectedVoucherIds
            ..clear()
            ..add(id);
          AppToast.snack(
            context,
            SnackBar(content: Text(t.tr('checkout_voucher_single_only'))),
          );
          return;
        }
        final cap = _voucherCap;
        if (cap > 0 && _selectedVoucherIds.length + 1 > cap) {
          AppToast.snack(
            context,
            SnackBar(
              content: Text(
                t.tr('checkout_voucher_max').replaceAll('{n}', cap.toString()),
              ),
            ),
          );
          return;
        }
      }
      _selectedVoucherIds.add(id);
    });
  }

  double get _remainingAfterVoucher =>
      (_netTotal - _voucherDiscount).clamp(0, double.infinity);

  /// Why cashback can't be used on this order right now (null = it can).
  String? _cashbackBlockReason(AppLocalizations t) {
    if (!_cashbackAllowed) return t.tr('redemption_cashback_no_campaign');
    if (_cashbackMinOrder > 0 && _subtotal < _cashbackMinOrder) {
      return t
          .tr('redemption_cashback_min_order')
          .replaceAll('{min}', _cashbackMinOrder.toStringAsFixed(0));
    }
    if (!_cashbackWithVoucher && _selectedVoucherIds.isNotEmpty) {
      return t.tr('redemption_cashback_no_voucher_mix');
    }
    return null;
  }

  /// The most cashback this order may take under the store's rules: the
  /// per-order amount, or the percent of the order when that comes to less.
  double get _cashbackOrderLimit {
    final byPct = _cashbackMaxPercent > 0
        ? _subtotal * _cashbackMaxPercent / 100
        : 0.0;
    if (_cashbackMax > 0 && byPct > 0) {
      return byPct < _cashbackMax ? byPct : _cashbackMax;
    }
    return _cashbackMax > 0 ? _cashbackMax : byPct;
  }

  double get _maxCashbackUsable {
    if (!_cashbackAllowed) return 0;
    if (_cashbackMinOrder > 0 && _subtotal < _cashbackMinOrder) return 0;
    if (!_cashbackWithVoucher && _selectedVoucherIds.isNotEmpty) return 0;
    double use = _cashbackBalance < _remainingAfterVoucher
        ? _cashbackBalance
        : _remainingAfterVoucher;
    if (_cashbackMax > 0 && use > _cashbackMax) use = _cashbackMax;
    // Store rule: at most X% of the order value can be paid with cashback.
    if (_cashbackMaxPercent > 0) {
      final byPct = _subtotal * _cashbackMaxPercent / 100;
      if (use > byPct) use = byPct;
    }
    return (use * 100).roundToDouble() / 100;
  }

  double get _cashbackApplied {
    if (!_useCashback) return 0;
    final maxU = _maxCashbackUsable;
    double amt = _cashbackAmount > 0 ? _cashbackAmount : maxU;
    if (amt > maxU) amt = maxU;
    return (amt * 100).roundToDouble() / 100;
  }

  // Points are a per-store balance (`customers.points_balance` is keyed by
  // business), so the wallet's total across stores would be wrong to redeem
  // here. Capped by the balance and by what is still left to pay, mirroring
  // the server: it clamps to min(requested, balance, total * pointsPerCurrency).
  double get _remainingBeforePoints =>
      (_remainingAfterVoucher - _eventDiscount - _cashbackApplied).clamp(
        0,
        double.infinity,
      );

  int get _pointsPerCurrency {
    final ppc = _pointsSettings?.pointsPerCurrency ?? 10;
    return ppc <= 0 ? 10 : ppc.round();
  }

  /// EGP value of one point, e.g. "0.1" for 10 points per pound.
  String get _pointValueLabel {
    final v = 1 / _pointsPerCurrency;
    return v.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  }

  /// Money points may pay, from the cart lines — mirrors the server's cap:
  /// a product with partial points enabled contributes at most its configured
  /// percent of the line, a product without it may be paid in full, and no
  /// line may spend more points than its own points price. Offer bundles are
  /// expanded in [CartService.items], so they are capped like any other line.
  double get _pointsCapMoney {
    final cart = CartProvider.of(context);
    final ppc = _pointsPerCurrency;
    double cap = 0;
    for (final it in cart.items) {
      final p = it.product;
      if (!p.allowPointsPurchase || it.isFreebie) continue;
      final linePaid = it.total;
      if (linePaid <= 0) continue;
      final pct = (p.maxPointsDiscountPercent ?? 0).clamp(0, 100);
      final partial = p.allowPartialPoints;
      final share = partial && pct > 0 ? pct / 100 : 1.0;
      var lineCap = linePaid * share;
      final unitPoints = p.pointsPrice ?? 0;
      if (unitPoints > 0) {
        final pointsLine =
            (partial && pct > 0
                ? (unitPoints * pct / 100).floor()
                : unitPoints) *
            it.quantity;
        final byPoints = pointsLine / ppc;
        if (byPoints < lineCap) lineCap = byPoints;
      }
      cap += lineCap;
    }
    return cap;
  }

  int get _maxPointsUsable {
    final byBalance = _pointsBalance;
    final money = _pointsCapMoney < _remainingBeforePoints
        ? _pointsCapMoney
        : _remainingBeforePoints;
    final byTotal = (money * _pointsPerCurrency).floor();
    final max = byBalance < byTotal ? byBalance : byTotal;
    return max < 0 ? 0 : max;
  }

  int get _pointsRedeemed {
    if (!_usePoints) return 0;
    final maxU = _maxPointsUsable;
    if (maxU <= 0) return 0;
    final requested = _pointsToRedeem > 0 ? _pointsToRedeem : maxU;
    return requested > maxU ? maxU : requested;
  }

  double get _pointsDiscount =>
      ((_pointsRedeemed / _pointsPerCurrency) * 100).roundToDouble() / 100;

  @override
  void dispose() {
    for (final ev in _realtimeEvents) {
      SocketService.socket.off(ev, _onRealtimeChange);
    }
    SocketService.disconnect();
    _cashbackController.dispose();
    _pointsController.dispose();
    super.dispose();
  }

  double get _dueBeforeNetwork =>
      (_remainingBeforePoints - _pointsDiscount).clamp(0, double.infinity);

  /// The network toggle's share (the server takes it at the same step: after points, before gift cards).
  ({int credits, double value}) get _networkSpend =>
      _useNetwork ? _network.quote(_dueBeforeNetwork) : (credits: 0, value: 0.0);

  double get _dueBeforeGiftCards =>
      (_dueBeforeNetwork - _networkSpend.value).clamp(0, double.infinity);

  /// What this order earns in network credits (on what is paid; paid out when the order completes).
  int get _networkEarned => _network.creditsFor(_finalPay);

  /// What each selected card pays, in the order picked — the server spends
  /// them the same way, each up to its balance and what is still due.
  Map<String, double> get _giftCardShares {
    final shares = <String, double>{};
    var due = _dueBeforeGiftCards;
    for (final id in _selectedGiftCardIds) {
      final card = _myGiftCards.firstWhere(
        (c) => c['id'] == id,
        orElse: () => <String, dynamic>{},
      );
      final balance = WalletService.toDouble(card['remaining_value']);
      final use = balance < due ? balance : due;
      if (use <= 0) continue;
      shares[id] = (use * 100).roundToDouble() / 100;
      due -= shares[id]!;
    }
    return shares;
  }

  double get _giftCardUsed {
    final used = _giftCardShares.values.fold<double>(0, (a, b) => a + b);
    return (used * 100).roundToDouble() / 100;
  }

  double get _finalPay =>
      (_dueBeforeGiftCards - _giftCardUsed).clamp(0, double.infinity);

  bool get _paidByGiftCards => _giftCardUsed > 0 && _finalPay <= 0;

  /// The server's figure from the store's earning rules; the local rate is
  /// only a fallback for a preview that didn't answer.
  int get _pointsEarned {
    final fromServer = _previewReward?['pointsEarned'];
    final base = fromServer is num
        ? fromServer.toInt()
        : (_pointsSettings?.pointsEarnedFor(_subtotal) ?? 0);
    return base * _eventPointsMultiplier;
  }

  double get _rewardCashback {
    double total = WalletService.toDouble(_previewReward?['totalCashback']);
    if (total <= 0) {
      for (final r in _rewardList) {
        if (r['pending'] == true) continue;
        total += WalletService.toDouble(r['cashback']);
      }
    }
    return (total * 100).roundToDouble() / 100;
  }

  double get _cashbackEarnedTotal =>
      _cashbackEarned + _eventCashbackBonus + _rewardCashback;

  Future<void> _confirm() async {
    final t = AppLocalizations.of(context);
    final cart = CartProvider.of(context);
    final businessId = cart.businessId;
    if (businessId == null) return;

    if (_shippingType == 'branch') {
      if (_selectedBranchId == null) {
        AppToast.snack(
          context,
          SnackBar(content: Text(t.tr('checkout_select_branch'))),
        );
        return;
      }
      setState(() => _busy = true);
      try {
        final result = await OrderService.createOrder(
          businessId: businessId,
          items: cart.items,
          subtotal: _subtotal,
          shippingFee: 0,
          total: _total,
          paymentMethod: t.tr('checkout_pay_branch'),
          paymentMethodId: null,
          notes: widget.notes,
          status: 'pending',
          pointsEarned: _pointsEarned,
          shippingMethod: 'branch',
          branchId: _selectedBranchId,
          cashbackUsed: _cashbackApplied,
          voucherIds: _selectedVoucherIds.toList(),
          giftCardIds: _selectedGiftCardIds.toList(),
          useNetwork: _networkSpend.credits > 0,
          eventId: _appliedEventId,
          pointsToRedeem: _pointsRedeemed,
        );
        cart.clear();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (_) =>
                  OrderQrScreen(order: CustomerOrderItem.fromJson(result)),
            ),
            (route) => route.isFirst,
          );
        }
      } catch (e) {
        if (mounted) {
          AppToast.snack(
            context,
            SnackBar(content: Text(OrderService.errorText(e, t))),
          );
        }
      } finally {
        if (mounted) setState(() => _busy = false);
      }
      return;
    }

    // Nothing left to pay, so no method or transfer receipt to ask for.
    if (_paidByGiftCards) {
      await _placeGiftCardOrder();
      return;
    }

    if (_selectedMethodId == null) {
      AppToast.snack(
        context,
        SnackBar(content: Text(t.tr('checkout_select_payment'))),
      );
      return;
    }

    if (_selectedMethodId == 'paymob') {
      await _payWithPaymob();
      return;
    }

    final method = _methods.firstWhere((m) => m.id == _selectedMethodId);

    if (mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => PaymentProofScreen(
            method: method,
            address: widget.address,
            shippingFee: widget.shippingFee,
            shippingMethod: widget.freeShipping ? 'free' : null,
            branchId: null,
            notes: widget.notes,
            freeShipping: widget.freeShipping,
            subtotal: _subtotal,
            total: _total,
            pointsEarned: _pointsEarned,
            cashbackUsed: _cashbackApplied,
            voucherIds: _selectedVoucherIds.toList(),
            giftCardIds: _selectedGiftCardIds.toList(),
            useNetwork: _networkSpend.credits > 0,
            shippingZoneId: widget.shippingZoneId,
            eventId: _appliedEventId,
            pointsToRedeem: _pointsRedeemed,
          ),
        ),
      );
    }
  }

  Future<void> _placeGiftCardOrder() async {
    final t = AppLocalizations.of(context);
    final cart = CartProvider.of(context);
    final businessId = cart.businessId;
    if (businessId == null) return;

    setState(() => _busy = true);
    try {
      await OrderService.createOrder(
        businessId: businessId,
        items: cart.items,
        subtotal: _subtotal,
        shippingFee: widget.shippingFee,
        total: _total,
        paymentMethod: t.tr('checkout_pay_gift_card'),
        notes: widget.notes,
        status: 'pending',
        pointsEarned: _pointsEarned,
        shippingAddress: widget.address?.fullAddress,
        shippingCity: widget.address?.city,
        shippingMethod: widget.freeShipping ? 'free' : null,
        shippingZoneId: widget.shippingZoneId,
        cashbackUsed: _cashbackApplied,
        voucherIds: _selectedVoucherIds.toList(),
        giftCardIds: _selectedGiftCardIds.toList(),
        useNetwork: _networkSpend.credits > 0,
        eventId: _appliedEventId,
        pointsToRedeem: _pointsRedeemed,
      );
      cart.clear();
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(
            builder: (_) => const OrderSuccessScreen(pending: true),
          ),
          (route) => route.isFirst,
        );
      }
    } catch (e) {
      if (mounted) {
        AppToast.snack(
          context,
          SnackBar(content: Text(OrderService.errorText(e, t))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _payWithPaymob() async {
    final t = AppLocalizations.of(context);
    final cart = CartProvider.of(context);
    final businessId = cart.businessId;
    if (businessId == null) return;

    setState(() => _busy = true);
    try {
      final order = await OrderService.createOrder(
        businessId: businessId,
        items: cart.items,
        subtotal: _subtotal,
        shippingFee: _effectiveShippingFee,
        total: _total,
        paymentMethod: 'paymob',
        paymentMethodId: null,
        notes: widget.notes,
        status: 'pending_payment',
        pointsEarned: _pointsEarned,
        shippingAddress: widget.address?.fullAddress,
        shippingCity: widget.address?.city,
        shippingMethod: widget.freeShipping ? 'free' : null,
        shippingZoneId: widget.shippingZoneId,
        branchId: widget.branchId,
        cashbackUsed: _cashbackApplied,
        voucherIds: _selectedVoucherIds.toList(),
        giftCardIds: _selectedGiftCardIds.toList(),
        useNetwork: _networkSpend.credits > 0,
        eventId: _appliedEventId,
        pointsToRedeem: _pointsRedeemed,
      );
      final orderId = order['id']?.toString() ?? '';
      if (orderId.isEmpty) throw Exception(t.tr('checkout_paymob_failed'));

      final resp = await PaymobService.createCheckout(
        businessId: businessId,
        orderId: orderId,
        amount: _finalPay,
      );
      final url = resp['redirect_url']?.toString() ?? '';
      final clientSecret = resp['client_secret']?.toString() ?? '';
      if (url.isEmpty || clientSecret.isEmpty) {
        throw Exception(t.tr('checkout_paymob_failed'));
      }

      setState(() => _busy = false);
      if (!mounted) return;
      final paid = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PaymobWebViewPage(
            businessId: businessId,
            clientSecret: clientSecret,
            orderId: orderId,
            redirectUrl: url,
          ),
        ),
      );
      if (paid == true) {
        cart.clear();
        if (mounted) {
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(builder: (_) => const OrderSuccessScreen()),
            (route) => route.isFirst,
          );
        }
      } else {
        if (mounted) {
          AppToast.snack(
            context,
            SnackBar(content: Text(t.tr('checkout_paymob_pending_note'))),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString();
        final userMsg = msg.contains('PAYMOB_NOT_CONFIGURED')
            ? t.tr('checkout_paymob_not_ready')
            : OrderService.errorText(e, t);
        AppToast.snack(context, SnackBar(content: Text(userMsg)));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cart = CartProvider.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StepHeader(
        title: t.tr('checkout_invoice_title'),
        counter: '3 / 3',
        loading: _loading,
      ),
      body: Column(
        children: [
          StepStrip(step: 2),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              children: [
                // كارت واحد: العنوان جوه + الملخص + صفوف الإجمالي (زي الموك)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.tr('checkout_order_summary'),
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      OrderSummary(
                        productItems: cart.productItems,
                        offerEntries: cart.offerEntries,
                        subtotal: _subtotal,
                        bare: true,
                      ),
                      const SizedBox(height: 14),
                      _InvoiceTotals(
                        subtotal: _subtotal,
                        shippingFee: _effectiveShippingFee,
                        freeShipping:
                            widget.freeShipping || _membershipFreeShip,
                        total: _finalPay,
                        membershipDiscount: _membershipDiscount,
                        membershipPlan: _membership?.planName ?? '',
                        voucherDiscount: _voucherDiscount,
                        cashbackUsed: _cashbackApplied,
                        pointsRedeemed: _pointsRedeemed,
                        pointsDiscount: _pointsDiscount,
                        giftCardUsed: _giftCardUsed,
                        networkUsed: _networkSpend.value,
                        networkCredits: _networkSpend.credits,
                        rewardFreeShipName: _freeShipRewardName,
                        rewardDiscountAmount: _rewardDiscount,
                        rewardDiscountName: _rewardDiscount > 0
                            ? _discountRewardNames
                            : null,
                        isBranch: _shippingType == 'branch',
                        bare: true,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_showRedemptionHint(t) && _payBoxes(t).isNotEmpty) ...[
                  _buildRedemptionHint(t),
                  const SizedBox(height: 16),
                ],
                // A way of paying the customer has nothing to pay with (no vouchers, no cashback, no points, no gift
                // cards at this store) gets no box at all: only what they can use is shown.
                for (final card in _payBoxes(t)) ...[
                  card,
                  const SizedBox(height: 16),
                ],
                _eventsCard(t),
                const SizedBox(height: 16),
                _voucherGiftCard(t),
                const SizedBox(height: 16),
                _earningsCard(t),
                const SizedBox(height: 16),
                if (_rewardList.isNotEmpty) ...[
                  ..._rewardList.map(
                    (r) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _rewardPreviewCard(t, r),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                if (_shippingType == 'delivery' && !_paidByGiftCards) ...[
                  _PaymentMethods(
                    methods: _methods,
                    selectedId: _selectedMethodId,
                    onSelect: (id) => setState(() => _selectedMethodId = id),
                    paymobEnabled: _paymobConfigured,
                  ),
                  const SizedBox(height: 16),
                ],
              ],
            ),
          ),
          _BottomBar(total: _finalPay, busy: _busy, onConfirm: _confirm),
        ],
      ),
    );
  }

  /// The ways to pay the customer can really use here, in order (voucher, cashback, points, gift cards).
  List<Widget> _payBoxes(AppLocalizations t) => [
    _voucherRewardCard(t),
    _cashbackRewardCard(t),
    _pointsRewardCard(t),
    _networkPayCard(t),
    _giftCardRewardCard(t),
  ].whereType<Widget>().toList();

  /// «استخدم رصيد كريدتس الشبكة»: shown when the customer has a balance and the store takes it.
  Widget? _networkPayCard(AppLocalizations t) {
    // shown whenever the network answered (even a zero balance / a store that is off), so the customer knows it is there
    if (_network.earnStep <= 0) return null;
    final spend = _network.quote(_dueBeforeNetwork);
    final can = _network.eligible && spend.credits > 0;
    final hint = !_network.accepts
        ? t.tr('network_store_off')
        : _network.balance <= 0
            ? t.tr('network_no_balance')
            : !_network.eligible && _network.reason == 'not_first_order'
                ? t.tr('network_first_order_only')
                : t.tr('network_pay_hint').replaceAll('{pct}', '${_network.maxPct}');
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _useNetwork ? AppColors.successGreen : AppColors.divider),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Image.asset('assets/pics/coin.png', width: 28, height: 28),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.tr('network_pay_title'),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.tr('network_balance').replaceAll('{n}', '${_network.balance}'),
                      style: const TextStyle(fontSize: 11.5, color: AppColors.textHint),
                    ),
                  ],
                ),
              ),
              Switch(
                value: _useNetwork && can,
                activeThumbColor: AppColors.successGreen,
                onChanged: can ? (v) => setState(() => _useNetwork = v) : null,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(hint, style: const TextStyle(fontSize: 11.5, color: AppColors.textHint)),
          if (_useNetwork && _networkSpend.credits > 0) ...[
            const SizedBox(height: 6),
            Text(
              t.tr('network_will_take')
                  .replaceAll('{n}', '${_networkSpend.credits}')
                  .replaceAll('{amount}', _networkSpend.value.toStringAsFixed(2)),
              style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: AppColors.successGreen),
            ),
          ],
        ],
      ),
    );
  }

  bool _showRedemptionHint(AppLocalizations t) => _redemptionRules.isNotEmpty;

  bool _isEnabled(String type) => _redemptionRules[type] == true;

  // Redemption Combinations barrier: enabled types may be mixed freely, but a
  // disabled type can only be used on its own (never mixed with enabled types,
  // and at most one disabled type at a time). Called before a selection is added.
  void _clearForBarrier(String type, bool enabled) {
    // Choosing [type] removes every OTHER choice it may not be mixed with: all of
    // them when [type] is disabled, only the disabled ones when it is enabled.
    void clearIfBlocked(String other, void Function() clear) {
      if (other == type) return;
      if (!enabled || !_isEnabled(other)) clear();
    }

    clearIfBlocked('cashback', () {
      _useCashback = false;
      _cashbackAmount = 0;
    });
    clearIfBlocked('voucher', () => _selectedVoucherIds.clear());
    clearIfBlocked('points', () {
      _usePoints = false;
      _pointsToRedeem = 0;
      _pointsController.clear();
    });
  }

  /// An offer is part of the cart (its products are priced by it), so it cannot be
  /// switched off here: when it may not be mixed with [type], [type] is refused instead.
  bool _offerBlocks(String type) {
    final hasOffer = CartProvider.of(context).items.any((e) => e.fromOffer);
    if (!hasOffer) return false;
    if (_isEnabled('offer') && _isEnabled(type)) return false;
    AppToast.snack(
      context,
      SnackBar(
        content: Text(
          AppLocalizations.of(context).tr('redemption_barrier_hint'),
        ),
      ),
    );
    return true;
  }

  Widget _buildRedemptionHint(AppLocalizations t) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.orangeLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.info_outline, size: 16, color: AppColors.accentDark),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t.tr('redemption_barrier_hint'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.accentDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVoucherPayBox(AppLocalizations t, {bool disabled = false}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.tr('checkout_pay_voucher'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.tr('checkout_voucher_pick_hint'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Opacity(
                opacity: disabled ? 0.45 : 1,
                child: Image.asset(
                  'assets/pics/vouchers.png',
                  width: 28,
                  height: 28,
                ),
              ),
              if (disabled) const SizedBox(width: 8),
              if (disabled) _disabledBadge(t),
            ],
          ),
          const SizedBox(height: 12),
          // the vouchers scroll sideways in one row, «بدون فاوتشر» first
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(width: 170, child: _voucherCard(t, null, t.tr('checkout_no_voucher'), null)),
                  ..._myVouchers.map((v) {
                    final isPct = v['is_percentage'] == 1 || v['is_percentage'] == true;
                    final val = WalletService.toDouble(v['discount_value']);
                    final label =
                        '${v['title']} (${isPct ? '${val.toStringAsFixed(0)}%' : '${val.toStringAsFixed(0)} ${t.tr('wallet_egp')}'})'
                        '${(v['description'] ?? '').toString().isNotEmpty && v['source'] == 'partner_deal' ? '\n${v['description']}' : ''}';
                    final code = v['code']?.toString();
                    return Padding(
                      padding: const EdgeInsetsDirectional.only(start: 10),
                      child: SizedBox(width: 250, child: _voucherCard(t, v, label, code)),
                    );
                  }),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _mutedRewardCard(
    AppLocalizations t,
    IconData icon,
    String title,
    String subtitle, {
    bool disabled = false,
    String? imageAsset,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          if (disabled) ...[_disabledBadge(t), const SizedBox(width: 8)],
          Opacity(
            opacity: disabled ? 0.45 : 1,
            child: imageAsset != null
                ? Image.asset(imageAsset, width: 30, height: 30)
                : Icon(icon, color: AppColors.textHint, size: 24),
          ),
        ],
      ),
    );
  }

  Widget? _voucherRewardCard(AppLocalizations t) {
    if (_myVouchers.isEmpty) return null;
    return _buildVoucherPayBox(t, disabled: !_isEnabled('voucher'));
  }

  Widget? _cashbackRewardCard(AppLocalizations t) {
    // No cashback at all: no box. With a balance that cannot be used right now (a minimum order, a store rule) the box
    // stays, and says why.
    if (_cashbackBalance <= 0) return null;
    final blocked = _cashbackBlockReason(t);
    if (blocked != null) {
      return _mutedRewardCard(
        t,
        Icons.account_balance_wallet_outlined,
        t.tr('checkout_pay_cashback'),
        blocked,
        imageAsset: 'assets/pics/cashback.png',
      );
    }
    return _buildCashbackPayBox(t);
  }

  Widget? _pointsRewardCard(AppLocalizations t) {
    if (_pointsBalance <= 0) return null;
    return _buildPointsPayBox(t);
  }

  Widget? _giftCardRewardCard(AppLocalizations t) {
    if (_myGiftCards.isEmpty) return null;
    return _buildGiftCardPayBox(t);
  }

  /// "Pay with a gift card". Same shape as the voucher box: a header, then one
  /// tappable row per card. Unlike a voucher a card is a tender, so it joins
  /// any other way of paying and only covers what is still due.
  Widget _buildGiftCardPayBox(AppLocalizations t) {
    final shares = _giftCardShares;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.tr('checkout_pay_gift_card'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      t.tr('checkout_gift_card_pick_hint'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Image.asset('assets/pics/gifts.png', width: 28, height: 28),
            ],
          ),
          ..._myGiftCards.map(
            (card) => Padding(
              padding: const EdgeInsets.only(top: 10),
              child: _giftCardRow(t, card, shares),
            ),
          ),
        ],
      ),
    );
  }

  Widget _giftCardRow(
    AppLocalizations t,
    Map<String, dynamic> card,
    Map<String, double> shares,
  ) {
    final id = card['id']?.toString() ?? '';
    final selected = _selectedGiftCardIds.contains(id);
    final balance = WalletService.toDouble(card['remaining_value']);
    final used = shares[id] ?? 0;
    final title = [card['title'], card['template_name']]
        .map((v) => v?.toString() ?? '')
        .firstWhere(
          (v) => v.isNotEmpty,
          orElse: () => t.tr('checkout_gift_card'),
        );
    // Nothing left to cover: another card would pay nothing.
    final idle = !selected && _dueBeforeGiftCards - _giftCardUsed <= 0;
    return Opacity(
      opacity: idle ? 0.5 : 1,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: idle
            ? null
            : () => setState(() {
                if (!_selectedGiftCardIds.remove(id)) {
                  _selectedGiftCardIds.add(id);
                }
              }),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: selected ? AppColors.orangeLight : AppColors.grey100,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? AppColors.accent : AppColors.divider,
                size: 20,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? AppColors.accentDark
                            : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${t.tr('wallet_remaining')}: ${_money(balance)} ${t.tr('wallet_egp')}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              if (used > 0) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '-${_money(used)} ${t.tr('wallet_egp')}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.accentDark,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// 36 for a whole amount, 36.50 otherwise.
  String _money(double v) =>
      v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2);

  Widget _eventsCard(AppLocalizations t) {
    if (_activeEvents.isEmpty) return const SizedBox.shrink();
    final cart = CartProvider.of(context);
    if (cart.productItems.any((it) => it.product.price == 0)) {
      return const SizedBox.shrink();
    }
    const green = AppColors.successGreen;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: green.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: green.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.celebration_outlined, color: green, size: 20),
              const SizedBox(width: 8),
              Text(
                t.tr('event_active_badge'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: green,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._activeEvents.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    color: green,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '${e.title} — ${e.effectText(t)}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.black87,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _earningsCard(AppLocalizations t) {
    if (_cashbackEarnedTotal <= 0 && _pointsEarned <= 0 && _networkEarned <= 0) {
      return const SizedBox.shrink();
    }
    // كارت أسود «المكافآت مع الطلب» — شيبين: كاش باك + نقطة (زي الموك)
    Widget chip(String asset, String value, String label) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Image.asset(asset, width: 30, height: 30),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: AppColors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.white.withValues(alpha: 0.55),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.black,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.tr('checkout_invoice_rewards_title'),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: AppColors.white,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              if (_cashbackEarnedTotal > 0)
                Expanded(
                  child: chip(
                    'assets/pics/cashback.png',
                    '${_cashbackEarnedTotal.toStringAsFixed(2)} ${t.tr('wallet_egp')}',
                    t.tr('reward_preview_cashback'),
                  ),
                ),
              if (_pointsEarned > 0) ...[
                if (_cashbackEarnedTotal > 0) const SizedBox(width: 10),
                Expanded(
                  child: chip(
                    'assets/pics/coin.png',
                    '$_pointsEarned ${t.tr('wallet_points_unit')}',
                    t.tr('wallet_points_unit'),
                  ),
                ),
              ],
            ],
          ),
          // Crdts Network: earned on every order, whatever the store (paid when the order completes)
          if (_networkEarned > 0) ...[
            if (_cashbackEarnedTotal > 0 || _pointsEarned > 0) const SizedBox(height: 10),
            chip(
              'assets/pics/coin.png',
              '$_networkEarned ${t.tr('network_credit_unit')}',
              t.tr('network_earn_label'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _voucherGiftCard(AppLocalizations t) {
    if (_voucherGifts.isEmpty) return const SizedBox.shrink();
    final rows = <Widget>[];
    for (final gift in _voucherGifts) {
      final type = gift['type']?.toString() ?? 'voucher';
      IconData icon;
      String text;
      if (type == 'cashback') {
        icon = Icons.account_balance_wallet_outlined;
        final amount = WalletService.toDouble(gift['amount']);
        text = t
            .tr('checkout_cashback_gift_hint')
            .replaceAll('{amount}', amount.toStringAsFixed(0));
      } else if (type == 'points') {
        icon = Icons.star_outline;
        final pts = WalletService.toInt(gift['points']);
        text = t
            .tr('checkout_points_gift_hint')
            .replaceAll('{points}', pts.toString());
      } else {
        icon = Icons.redeem;
        final name = gift['voucher_name']?.toString() ?? '';
        final value = WalletService.toDouble(gift['voucher_value']);
        final isPct = gift['is_percentage'] == true;
        final valueText = value > 0
            ? (isPct
                  ? '$value%'
                  : '${value.toStringAsFixed(0)} ${t.tr('wallet_egp')}')
            : '';
        final detail = [name, valueText].where((s) => s.isNotEmpty).join(' — ');
        text = detail.isEmpty
            ? t.tr('checkout_voucher_gift_hint')
            : '${t.tr('checkout_voucher_gift_hint')} ($detail)';
      }
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: rows.isEmpty ? 0 : 8),
          child: Row(
            children: [
              Icon(icon, color: AppColors.accent, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  text,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.accentDark,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.orangeLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: rows,
      ),
    );
  }

  Widget _rewardPreviewCard(AppLocalizations t, Map<String, dynamic> r) {
    final name = (r['name'] as String?) ?? '';
    final cashback = WalletService.toDouble(r['cashback']);
    final discount = WalletService.toDouble(r['discount']);
    final discountValue = WalletService.toDouble(r['discount_value']);
    final freeShip = r['free_shipping'] == true;
    final discountType = (r['discount_type'] as String?) ?? '';
    final isFreebie =
        discountType == 'free_product' ||
        discountType == 'buy_x_get_y' ||
        r['reward_type'] == 'freebie';
    final freeProducts = (r['free_products'] as List?) ?? [];
    final triggerType = (r['trigger_type'] as String?) ?? '';
    final enjoyed = r['enjoyed'] == true;
    // Bulk purchase rewards are earned on delivery — shown but not deducted yet
    final pending = r['pending'] == true;

    // If the user already enjoyed the reward, don't show the trigger text
    String message;
    if (enjoyed) {
      message = name;
    } else {
      String triggerText = '';
      if (triggerType == 'first_order' ||
          triggerType == 'first_order_discount' ||
          triggerType == 'instant_discount' ||
          triggerType == 'registration') {
        triggerText = t.tr('rewards_trigger_first');
      } else if (triggerType == 'second_order') {
        triggerText = t.tr('rewards_trigger_second');
      } else if (triggerType == 'third_order') {
        triggerText = t.tr('rewards_trigger_third');
      } else if (triggerType == 'value_order') {
        triggerText = t.tr('rewards_trigger_value_order');
      } else if (triggerType == 'bulk_purchase') {
        triggerText = t.tr('rewards_trigger_bulk');
      } else {
        triggerText = t.tr('rewards_trigger_any');
      }
      message = triggerText;
      if (name.isNotEmpty) message = '$triggerText — $name';
    }

    String valueText;
    // Format helper: drop trailing .00 for whole numbers
    String fmt(double v) =>
        v.toStringAsFixed(v.truncateToDouble() == v ? 0 : 2);
    if (discountType == 'buy_x_get_y') {
      if (freeProducts.isNotEmpty) {
        final names = freeProducts
            .map((fp) => (fp['name'] as String?) ?? '')
            .where((n) => n.isNotEmpty)
            .join(', ');
        valueText = t
            .tr('reward_preview_get_products')
            .replaceAll('{0}', names);
      } else {
        valueText = t.tr('reward_preview_free_product');
      }
    } else if (isFreebie) {
      valueText = t.tr('reward_preview_free_product');
    } else if (freeShip) {
      valueText = t.tr('reward_preview_free_shipping');
    } else if (discountType == 'percentage') {
      // Percentage reward: show the rate itself (e.g. "Discount 20%"), because it
      // applies to a future order once enjoyed — not a fixed amount off this cart.
      valueText = '${t.tr('reward_preview_discount')} ${fmt(discountValue)}%';
    } else if (discountType == 'cashback_percentage') {
      valueText = '+${fmt(discountValue)}% ${t.tr('reward_preview_cashback')}';
    } else if (discountType == 'fixed' || discountType == 'fee_waiver') {
      // Fixed reward: show the configured amount in EGP.
      final amount = discountValue > 0 ? discountValue : discount;
      valueText =
          '${fmt(amount)} ${t.tr('wallet_egp')} ${t.tr('reward_preview_discount')}';
    } else if (discountType == 'cashback_fixed') {
      final amount = discountValue > 0 ? discountValue : cashback;
      valueText =
          '+${fmt(amount)} ${t.tr('wallet_egp')} ${t.tr('reward_preview_cashback')}';
    } else if (discount > 0) {
      valueText =
          '${fmt(discount)} ${t.tr('wallet_egp')} ${t.tr('reward_preview_discount')}';
    } else if (cashback > 0) {
      valueText =
          '+${fmt(cashback)} ${t.tr('wallet_egp')} ${t.tr('reward_preview_cashback')}';
    } else {
      valueText = t.tr('reward_preview_unlocked');
    }

    final color = enjoyed
        ? AppColors.successGreen
        : pending
        ? AppColors.accent
        : AppColors.infoDark;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(
            isFreebie
                ? Icons.redeem
                : pending
                ? Icons.hourglass_top_rounded
                : Icons.card_giftcard_rounded,
            color: color,
            size: 22,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  message,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 2),
                Text(valueText, style: TextStyle(fontSize: 12, color: color)),
                if (pending) ...[
                  const SizedBox(height: 2),
                  Text(
                    t.tr('reward_pending_on_delivery'),
                    style: TextStyle(
                      fontSize: 11,
                      color: color.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ] else if (!enjoyed) ...[
                  const SizedBox(height: 2),
                  Text(
                    t.tr('cart_reward_enjoy_hint'),
                    style: TextStyle(
                      fontSize: 11,
                      color: color.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _voucherCard(
    AppLocalizations t,
    Map<String, dynamic>? v,
    String label,
    String? code,
  ) {
    final selected =
        (v == null && _selectedVoucherIds.isEmpty) ||
        (v != null && _selectedVoucherIds.contains(v['id']));
    final discount = v != null
        ? (v['is_percentage'] == 1 || v['is_percentage'] == true
              ? '${WalletService.toDouble(v['discount_value']).toStringAsFixed(0)}%'
              : '${WalletService.toDouble(v['discount_value']).toStringAsFixed(0)} ${t.tr('wallet_egp')}')
        : null;
    return GestureDetector(
      onTap: () => _toggleVoucher(v),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? AppColors.orangeLight : AppColors.grey100,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            // نقطة الاختبار: شيك برتقالي مليان لما مختار
            if (v != null)
              Icon(
                selected ? Icons.check_circle : Icons.circle_outlined,
                color: selected ? AppColors.accent : AppColors.divider,
                size: 20,
              )
            else
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? AppColors.accent : AppColors.divider,
                    width: 2,
                  ),
                ),
                child: selected
                    ? Center(
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppColors.accent,
                          ),
                        ),
                      )
                    : null,
              ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? AppColors.accentDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (code != null && code.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      code,
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (discount != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  '-$discount',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.accentDark,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCashbackPayBox(AppLocalizations t) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.tr('checkout_pay_cashback'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${t.tr('wallet_remaining')}: ${_cashbackBalance.toStringAsFixed(2)} ${t.tr('wallet_egp')}'
                      '${_cashbackOrderLimit > 0 ? ' • ${t.tr('checkout_cashback_max')}: ${_money(_cashbackOrderLimit)}' : ''}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Image.asset('assets/pics/cashback.png', width: 30, height: 30),
              const SizedBox(width: 10),
              Switch(
                value: _useCashback,
                activeThumbColor: AppColors.successGreen,
                onChanged: (v) => setState(() {
                  if (v &&
                      !_isEnabled('cashback') &&
                      _selectedVoucherIds.isNotEmpty) {
                    AppToast.snack(
                      context,
                      SnackBar(
                        content: Text(t.tr('redemption_cashback_with_voucher')),
                      ),
                    );
                    return;
                  }
                  if (v && _offerBlocks('cashback')) return;
                  if (v) _clearForBarrier('cashback', _isEnabled('cashback'));
                  _useCashback = v;
                  if (v) {
                    _cashbackAmount = _maxCashbackUsable;
                    _cashbackController.text = _maxCashbackUsable
                        .toStringAsFixed(2);
                  } else {
                    _cashbackAmount = 0;
                    _cashbackController.clear();
                  }
                }),
              ),
            ],
          ),
          if (_useCashback) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _cashbackController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                isDense: true,
                labelText:
                    '${t.tr('checkout_cashback_amount')} (${t.tr('checkout_cashback_max')}: ${_maxCashbackUsable.toStringAsFixed(2)})',
                labelStyle: const TextStyle(fontSize: 12),
                border: const OutlineInputBorder(),
                suffixText: t.tr('wallet_egp'),
              ),
              onChanged: (val) {
                double amt = double.tryParse(val) ?? 0;
                if (amt > _maxCashbackUsable) {
                  amt = _maxCashbackUsable;
                  _cashbackController.text = amt.toStringAsFixed(2);
                  _cashbackController.selection = TextSelection.fromPosition(
                    TextPosition(offset: _cashbackController.text.length),
                  );
                }
                setState(() => _cashbackAmount = amt);
              },
            ),
          ],
        ],
      ),
    );
  }

  /// "Pay with points". Same shape as the cashback box on purpose: a switch to
  /// turn it on, then an optional amount field. Empty means "use the max",
  /// which is what the server does when points_to_redeem arrives as 0.
  Widget _buildPointsPayBox(AppLocalizations t) {
    final maxU = _maxPointsUsable;
    const accent = AppColors.accent;
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      t.tr('checkout_pay_points'),
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '${t.tr('wallet_remaining')}: $_pointsBalance ${t.tr('wallet_points_unit')}  •  1 ${t.tr('wallet_points_unit')} = $_pointValueLabel ${t.tr('wallet_egp')}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Image.asset('assets/pics/coin.png', width: 30, height: 30),
              const SizedBox(width: 10),
              Switch(
                value: _usePoints,
                activeThumbColor: accent,
                onChanged: maxU <= 0
                    ? null
                    : (v) => setState(() {
                        if (v && _offerBlocks('points')) return;
                        if (v) _clearForBarrier('points', _isEnabled('points'));
                        _usePoints = v;
                        if (v) {
                          _pointsToRedeem = maxU;
                          _pointsController.text = '$maxU';
                        } else {
                          _pointsToRedeem = 0;
                          _pointsController.clear();
                        }
                      }),
              ),
            ],
          ),
          if (_usePoints) ...[
            const SizedBox(height: 10),
            TextField(
              controller: _pointsController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                isDense: true,
                labelText:
                    '${t.tr('checkout_points_amount')} (${t.tr('checkout_cashback_max')}: $maxU)',
                labelStyle: const TextStyle(fontSize: 12),
                border: const OutlineInputBorder(),
                suffixText: t.tr('wallet_points_unit'),
              ),
              onChanged: (val) {
                var parsed = int.tryParse(
                  val.replaceAll(RegExp(r'[^0-9]'), ''),
                );
                if (parsed != null && parsed > maxU) {
                  parsed = maxU;
                  _pointsController.text = '$maxU';
                  _pointsController.selection = TextSelection.fromPosition(
                    TextPosition(offset: _pointsController.text.length),
                  );
                }
                setState(() => _pointsToRedeem = parsed ?? 0);
              },
            ),
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                '${t.tr('checkout_points_discount')}: ${_pointsDiscount.toStringAsFixed(2)} ${t.tr('wallet_egp')}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: accent,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InvoiceTotals extends StatelessWidget {
  final double subtotal;
  final double shippingFee;
  final bool freeShipping;
  final double total;
  final double membershipDiscount;
  final String membershipPlan;
  final double voucherDiscount;
  final double cashbackUsed;
  final int pointsRedeemed;
  final double pointsDiscount;
  final double giftCardUsed;
  final double networkUsed;
  final int networkCredits;
  final String? rewardFreeShipName;
  final double rewardDiscountAmount;
  final String? rewardDiscountName;
  final bool isBranch;
  final bool bare;

  const _InvoiceTotals({
    required this.subtotal,
    required this.shippingFee,
    required this.freeShipping,
    required this.total,
    this.membershipDiscount = 0,
    this.membershipPlan = '',
    this.voucherDiscount = 0,
    this.cashbackUsed = 0,
    this.pointsRedeemed = 0,
    this.pointsDiscount = 0,
    this.giftCardUsed = 0,
    this.networkUsed = 0,
    this.networkCredits = 0,
    this.rewardFreeShipName,
    this.rewardDiscountAmount = 0,
    this.rewardDiscountName,
    this.isBranch = false,
    this.bare = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final cur = isAr ? 'ج.م' : 'EGP';
    final hasRewardFreeShip =
        rewardFreeShipName != null && rewardFreeShipName!.isNotEmpty;

    final content = Column(
      children: [
        // في الوضع المدمج (الفاتورة) صف المجموع الفرعي بيطلع من OrderSummary
        // قبل كده — مفيش دوبليكيت.
        if (!bare)
          _row(t.tr('cart_subtotal'), '${subtotal.toStringAsFixed(2)} $cur'),
        if (!isBranch) ...[
          const SizedBox(height: 8),
          if (hasRewardFreeShip) ...[
            _row(
              t.tr('checkout_shipping_fee'),
              '${shippingFee.toStringAsFixed(2)} $cur',
              lineThrough: true,
              valueColor: AppColors.accent,
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const SizedBox(width: 16),
                Icon(Icons.check_circle, size: 14, color: AppColors.success),
                const SizedBox(width: 4),
                Text(
                  t
                      .tr('reward_free_shipping_applied')
                      .replaceAll('{0}', rewardFreeShipName!),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            _row(
              '',
              t.tr('checkout_free_delivery'),
              valueColor: AppColors.success,
            ),
          ] else
            _row(
              t.tr('checkout_shipping_fee'),
              freeShipping
                  ? t.tr('checkout_free_delivery')
                  : '${shippingFee.toStringAsFixed(2)} $cur',
              valueColor: freeShipping ? AppColors.success : AppColors.accent,
            ),
        ],
        if (rewardDiscountAmount > 0) ...[
          const SizedBox(height: 8),
          _row(
            rewardDiscountName ?? t.tr('reward_discount_label'),
            '-${rewardDiscountAmount.toStringAsFixed(2)} $cur',
            valueColor: AppColors.accent,
          ),
        ],
        if (membershipDiscount > 0) ...[
          const SizedBox(height: 8),
          _row(
            t.tr('checkout_membership_discount'),
            '-${membershipDiscount.toStringAsFixed(2)} $cur',
            valueColor: AppColors.success,
          ),
        ],
        if (voucherDiscount > 0) ...[
          const SizedBox(height: 8),
          _row(
            t.tr('checkout_pay_voucher'),
            '-${voucherDiscount.toStringAsFixed(2)} $cur',
            valueColor: AppColors.accent,
          ),
        ],
        if (cashbackUsed > 0) ...[
          const SizedBox(height: 8),
          _row(
            t.tr('checkout_pay_cashback'),
            '-${cashbackUsed.toStringAsFixed(2)} $cur',
            valueColor: AppColors.accent,
          ),
        ],
        if (pointsRedeemed > 0) ...[
          const SizedBox(height: 8),
          _row(
            '${t.tr('checkout_pay_points')} ($pointsRedeemed)',
            '-${pointsDiscount.toStringAsFixed(2)} $cur',
            valueColor: AppColors.accent,
          ),
        ],
        if (networkUsed > 0) ...[
          const SizedBox(height: 8),
          _row(
            t.tr('network_order_used').replaceAll('{n}', '$networkCredits'),
            '-${networkUsed.toStringAsFixed(2)} $cur',
            valueColor: AppColors.accent,
          ),
        ],
        if (giftCardUsed > 0) ...[
          const SizedBox(height: 8),
          _row(
            t.tr('checkout_pay_gift_card'),
            '-${giftCardUsed.toStringAsFixed(2)} $cur',
            valueColor: AppColors.accent,
          ),
        ],
        const Divider(height: 16, color: AppColors.divider),
        _row(
          t.tr('cart_total'),
          '${total.toStringAsFixed(2)} $cur',
          isTotal: true,
        ),
      ],
    );

    if (bare) return content;

    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      padding: EdgeInsetsDirectional.only(
        start: 16,
        top: 16,
        bottom: 16,
        end: 5,
      ),
      child: content,
    );
  }

  Widget _row(
    String label,
    String value, {
    Color? valueColor,
    bool isTotal = false,
    bool lineThrough = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: isTotal ? 15 : 14,
              fontWeight: isTotal ? FontWeight.bold : FontWeight.w500,
              color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
            ),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: TextStyle(
            fontSize: isTotal ? 16 : 14,
            fontWeight: FontWeight.bold,
            color:
                valueColor ??
                (isTotal ? AppColors.textPrimary : AppColors.textPrimary),
            decoration: lineThrough ? TextDecoration.lineThrough : null,
          ),
        ),
      ],
    );
  }
}

class _PaymentMethods extends StatelessWidget {
  final List<StorePaymentMethodItem> methods;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final bool paymobEnabled;

  const _PaymentMethods({
    required this.methods,
    required this.selectedId,
    required this.onSelect,
    this.paymobEnabled = false,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            t.tr('checkout_payment_method'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (paymobEnabled) ...[
            _MethodTile(
              icon: Icons.credit_card,
              title: t.tr('checkout_paymob'),
              subtitle: t.tr('checkout_paymob_desc'),
              selected: selectedId == 'paymob',
              onTap: () => onSelect('paymob'),
            ),
            const SizedBox(height: 10),
          ],
          ...methods.map(
            (m) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: _MethodTile(
                icon: Icons.payment_outlined,
                title: m.name,
                subtitle: m.description,
                imageUrl: m.imageUrl,
                linkUrl: m.linkUrl,
                selected: selectedId == m.id,
                onTap: () => onSelect(m.id),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MethodTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? imageUrl;
  final String? linkUrl;
  final bool selected;
  final VoidCallback onTap;

  const _MethodTile({
    required this.icon,
    required this.title,
    this.subtitle,
    this.imageUrl,
    this.linkUrl,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppColors.success : AppColors.divider,
              width: selected ? 1.5 : 1,
            ),
            color: selected
                ? AppColors.success.withValues(alpha: 0.06)
                : Colors.transparent,
          ),
          child: Row(
            children: [
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: selected ? AppColors.success : AppColors.textHint,
                size: 20,
              ),
              const SizedBox(width: 10),
              if (imageUrl != null)
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.network(
                    ApiConfig.assetUrl(imageUrl!),
                    width: 36,
                    height: 36,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        Icon(icon, size: 20, color: AppColors.textSecondary),
                  ),
                )
              else
                Icon(icon, size: 20, color: AppColors.textSecondary),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    if (subtitle != null && subtitle!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    if (linkUrl != null && linkUrl!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: GestureDetector(
                          onTap: () => launchUrl(
                            Uri.parse(linkUrl!),
                            mode: LaunchMode.externalApplication,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.open_in_new,
                                size: 13,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                isAr ? 'فتح رابط الدفع' : 'Open payment link',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.accent,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  final double total;
  final bool busy;
  final VoidCallback onConfirm;

  const _BottomBar({
    required this.total,
    required this.busy,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final cur = isAr ? 'ج.م' : 'EGP';
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.white,
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, -3),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t.tr('cart_total'),
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  '${total.toStringAsFixed(2)} $cur',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: SizedBox(
              height: 52,
              child: ElevatedButton(
                onPressed: busy ? null : onConfirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.black,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                  disabledBackgroundColor: AppColors.black.withValues(
                    alpha: 0.4,
                  ),
                ),
                child: busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : Text(
                        t.tr('checkout_confirm_order'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          height: 1.4,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

Widget _disabledBadge(AppLocalizations t) {
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: AppColors.error.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      t.tr('redemption_disabled_badge'),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: AppColors.error,
      ),
    ),
  );
}
