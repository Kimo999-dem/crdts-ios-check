import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../main_widgets/step_strip.dart';
import '../../../providers/cart_provider.dart';
import '../../../services/shipping_service.dart';
import '../../../services/abandoned_cart_service.dart';
import '../../../services/membership_subscription_service.dart';
import '../../../services/address_service.dart';
import 'widgets/order_summary.dart';
import 'widgets/delivery_address_section.dart';
import 'widgets/shipping_method_section.dart';
import 'widgets/checkout_bottom_bar.dart';
import 'widgets/address_form_sheet.dart';
import 'widgets/branch_picker_section.dart';
import '../../../services/branch_service.dart';
import '../../../services/location_service.dart';
import '../../../services/socket_service.dart';
import 'checkout_invoice_screen.dart';
import '../../main_widgets/app_toast.dart';

/// بيانات التوصيل — الخطوة 2/3 بالشكل الجديد:
/// رأس زي السلة (2/3 + رجوع) + شريط الخطوات (التوصيل مختار)
/// + ملخص الطلب + طريقة الاستلام + العناوين + طريقة التوصيل + ملاحظات.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  DeliveryAddress? _address;
  String? _selectedZoneId;
  List<ShippingZoneItem> _zones = [];
  bool _loadingZones = true;
  List<MySubscriptionItem> _subscriptions = [];
  bool _loadingSubs = true;
  List<SavedAddress> _savedAddresses = [];
  bool _loadingAddresses = true;
  final _notesController = TextEditingController();

  String _shippingType = 'delivery';
  List<Map<String, dynamic>> _branches = [];
  final Map<String, double> _branchDistances = {};
  bool _loadingBranches = true;
  String? _selectedBranchId;

  @override
  void initState() {
    super.initState();
    _loadZones();
    _loadSubscriptions();
    _loadSavedAddresses();
    _loadBranches();
    SocketService.connect();
    SocketService.socket.on('branches-change', _onBranchesChange);
  }

  void _onBranchesChange(dynamic _) {
    if (mounted) _loadBranches();
  }

  Future<void> _loadBranches() async {
    final businessId = context
        .getInheritedWidgetOfExactType<CartProvider>()
        ?.notifier
        ?.businessId;
    if (businessId == null) {
      if (mounted) setState(() => _loadingBranches = false);
      return;
    }
    try {
      final list = await BranchService.fetchForBusiness(businessId);
      double? lat;
      double? lng;
      try {
        final pos = await LocationService.currentPosition();
        lat = pos?.latitude;
        lng = pos?.longitude;
      } catch (_) {
        // location optional
      }
      _branchDistances.clear();
      for (final b in list) {
        final bl = double.tryParse(b['latitude']?.toString() ?? '');
        final bn = double.tryParse(b['longitude']?.toString() ?? '');
        if (lat != null && lng != null && bl != null && bn != null) {
          _branchDistances[b['id'].toString()] = LocationService.distanceKm(
            lat,
            lng,
            bl,
            bn,
          );
        }
      }
      list.sort((a, b) {
        final da = _branchDistances[a['id'].toString()];
        final db = _branchDistances[b['id'].toString()];
        if (da == null && db == null) return 0;
        if (da == null) return 1;
        if (db == null) return -1;
        return da.compareTo(db);
      });
      if (_selectedBranchId == null && list.isNotEmpty) {
        _selectedBranchId = list.first['id'].toString();
      }
      if (mounted) setState(() => _branches = list);
    } catch (_) {
      // best-effort
    } finally {
      if (mounted) setState(() => _loadingBranches = false);
    }
  }

  Future<void> _loadSavedAddresses() async {
    try {
      final list = await AddressService.getMyAddresses();
      if (mounted) setState(() => _savedAddresses = list);
    } catch (_) {
      // best-effort
    } finally {
      if (mounted) setState(() => _loadingAddresses = false);
    }
  }

  Future<void> _loadZones() async {
    final businessId = context
        .getInheritedWidgetOfExactType<CartProvider>()
        ?.notifier
        ?.businessId;
    if (businessId == null) {
      if (mounted) setState(() => _loadingZones = false);
      return;
    }
    try {
      final zones = await ShippingService.fetchZones(businessId);
      if (mounted) {
        setState(() {
          _zones = zones;
          _loadingZones = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingZones = false);
      }
    }
  }

  Future<void> _loadSubscriptions() async {
    final businessId = context
        .getInheritedWidgetOfExactType<CartProvider>()
        ?.notifier
        ?.businessId;
    if (businessId == null) {
      if (mounted) setState(() => _loadingSubs = false);
      return;
    }
    try {
      final subs = await MembershipSubscriptionService.fetchMine(
        businessId: businessId,
      );
      if (mounted) {
        setState(() {
          _subscriptions = subs;
          _loadingSubs = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingSubs = false);
      }
    }
  }

  ShippingZoneItem? get _selectedZone =>
      _zones.where((z) => z.id == _selectedZoneId).toList().firstOrNull;

  bool get _hasFreeShipping {
    final sub = _subscriptions.where((s) {
      final active = s.status.toLowerCase() == 'active';
      final meetsMin =
          s.freeShippingMinOrder == null ||
          _subtotal >= (s.freeShippingMinOrder ?? 0);
      return active && s.freeShipping && meetsMin;
    }).firstOrNull;
    return sub != null;
  }

  double get _subtotal => CartProvider.of(context).totalPrice;
  double get _total =>
      _subtotal +
      (_hasFreeShipping ? 0 : (_selectedZone?.feeFor(_subtotal) ?? 0));

  // =========================================================================
  // عنوان قسم — يمين، وأيقونة صغيرة على يساره زي الموك أب (دبّوس/قلم/...)
  // =========================================================================
  Widget _sectionTitle(String label, {IconData? icon}) {
    return Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        if (icon != null) ...[
          const SizedBox(width: 6),
          Icon(icon, size: 15, color: AppColors.accent),
        ],
      ],
    );
  }

  // =========================================================================
  // طريقة الاستلام — كارتين جوه كارت واحد: [يستلم بنفسه (فاضي)] [يوصله التوصيل]
  // مع دايرة اختيار فوق شمال كل كارت زي الموك أب.
  // =========================================================================
  Widget _buildFulfillmentSelector(AppLocalizations t) {
    final options = [
      (
        'delivery',
        'assets/pics/car.png',
        t.tr('checkout_fulfillment_delivery'),
      ),
      ('branch', 'assets/pics/place.png', t.tr('checkout_fulfillment_pickup')),
    ];
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        children: [
          for (var i = 0; i < options.length; i++) ...[
            Expanded(
              child: _FulfillTile(
                selected: _shippingType == options[i].$1,
                image: options[i].$2,
                label: options[i].$3,
                onTap: () => setState(() => _shippingType = options[i].$1),
              ),
            ),
            if (i < options.length - 1) const SizedBox(width: 10),
          ],
        ],
      ),
    );
  }

  Future<void> _openAddressForm(DeliveryAddress? initial) async {
    final result = await AddressFormSheet.show(context, initial: initial);
    if (result != null && mounted) {
      setState(() {
        _address = result;
        final saved = SavedAddress(
          governorate: result.governorate,
          district: result.district,
          houseNumber: result.houseNumber ?? '',
          address: result.fullAddress ?? '',
          city: result.city,
          phone: '',
        );
        if (!_savedAddresses.any((s) => s.isSameAs(saved))) {
          _savedAddresses = [..._savedAddresses, saved];
          if (initial == null) {
            AddressService.addAddress(
              governorate: result.governorate,
              district: result.district,
              houseNumber: result.houseNumber ?? '',
              address: result.fullAddress ?? '',
              city: result.city,
            );
          }
        }
      });
    }
  }

  Future<void> _deleteAddress(SavedAddress a) async {
    final t = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(t.tr('checkout_delete_address')),
        content: Text(a.label),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(t.tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(
              t.tr('delete'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await AddressService.deleteAddress(a.id);
    if (_address != null) {
      bool eq(String x, String y) =>
          x.trim().toLowerCase() == y.trim().toLowerCase();
      final d = _address!;
      final same =
          eq(d.governorate, a.governorate) &&
          eq(d.city, a.city) &&
          eq(d.district, a.district) &&
          eq(d.houseNumber ?? '', a.houseNumber) &&
          eq(d.fullAddress ?? '', a.address);
      if (same) setState(() => _address = null);
    }
    await _loadSavedAddresses();
  }

  void _onNext() {
    final t = AppLocalizations.of(context);
    if (_shippingType == 'branch') {
      if (_selectedBranchId == null) {
        AppToast.snack(
          context,
          SnackBar(content: Text(t.tr('checkout_select_branch'))),
        );
        return;
      }
      final branch = _branches.firstWhere(
        (b) => b['id'].toString() == _selectedBranchId,
        orElse: () => <String, dynamic>{},
      );
      // Past the delivery page: if the order never happens, the store follows this cart up.
      AbandonedCartService.capture(CartProvider.of(context));
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CheckoutInvoiceScreen(
            address: null,
            shippingType: 'branch',
            branchId: _selectedBranchId,
            branchName: branch['name']?.toString(),
            shippingFee: 0.0,
            notes: _notesController.text.trim(),
            freeShipping: true,
          ),
        ),
      );
      return;
    }
    if (_address == null) {
      AppToast.snack(
        context,
        SnackBar(content: Text(t.tr('checkout_select_address'))),
      );
      return;
    }
    if (_selectedZoneId == null && !_hasFreeShipping) {
      AppToast.snack(
        context,
        SnackBar(content: Text(t.tr('checkout_select_shipping'))),
      );
      return;
    }
    // Branch rules of the chosen zone (the server re-checks them).
    final zone = _selectedZone;
    if (!_hasFreeShipping && zone != null) {
      final isAr = Localizations.localeOf(context).languageCode == 'ar';
      String? block;
      if (!zone.deliveryOpen) {
        block = isAr
            ? 'التوصيل للمنطقة دي متاح في مواعيد الفرع بس'
            : 'Delivery to this area is only available during branch hours';
      } else if (zone.minOrderAmount > 0 && _subtotal < zone.minOrderAmount) {
        final min = zone.minOrderAmount.toStringAsFixed(0);
        block = isAr
            ? 'الحد الأدنى لطلبات التوصيل $min ج.م'
            : 'Minimum order for delivery is $min EGP';
      }
      if (block != null) {
        AppToast.snack(context, SnackBar(content: Text(block)));
        return;
      }
    }
    final shippingFee = _hasFreeShipping
        ? 0.0
        : (zone?.feeFor(_subtotal) ?? 0.0);
    AbandonedCartService.capture(CartProvider.of(context));
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CheckoutInvoiceScreen(
          address: _address!,
          shippingFee: shippingFee,
          shippingZoneId: _selectedZoneId,
          notes: _notesController.text.trim(),
          freeShipping: _hasFreeShipping,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cart = CartProvider.of(context);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: StepHeader(
        counter: '2 / 3',
        title: t.tr('checkout_delivery_title'),
        loading: _loadingZones || _loadingSubs,
      ),
      body: Column(
        children: [
          // شريط المراحل — التوصيل مختار (خطوة 2)
          StepStrip(step: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              children: [
                // ---------- ملخص الطلب ----------
                _sectionTitle(t.tr('checkout_order_summary')),
                const SizedBox(height: 8),
                OrderSummary(
                  productItems: cart.productItems,
                  offerEntries: cart.offerEntries,
                  subtotal: _subtotal,
                ),
                const SizedBox(height: 14),

                // ---------- طريقة الاستلام ----------
                _sectionTitle(t.tr('checkout_fulfillment_title')),
                const SizedBox(height: 8),
                _buildFulfillmentSelector(t),
                const SizedBox(height: 14),

                if (_shippingType == 'delivery') ...[
                  // ---------- عناوين التوصيل ----------
                  _sectionTitle(
                    t.tr('checkout_delivery_info'),
                    icon: Icons.location_on_outlined,
                  ),
                  const SizedBox(height: 8),
                  DeliveryAddressSection(
                    savedAddresses: _savedAddresses,
                    selected: _address,
                    loading: _loadingAddresses,
                    onSelectSaved: (addr) => setState(() => _address = addr),
                    onAddNew: () => _openAddressForm(null),
                    onEdit: () => _openAddressForm(_address),
                    onDelete: _deleteAddress,
                  ),
                  const SizedBox(height: 14),

                  // ---------- طريقة الشحن (الكارت بياخد العنوان جواه) ----------
                  _loadingZones
                      ? const SkeletonSection(lines: 2)
                      : ShippingMethodSection(
                          zones: _zones,
                          selectedId: _selectedZoneId,
                          onSelect: (id) =>
                              setState(() => _selectedZoneId = id),
                          freeShipping: _hasFreeShipping,
                          subtotal: _subtotal,
                        ),
                  const SizedBox(height: 14),
                ] else ...[
                  BranchPickerSection(
                    loading: _loadingBranches,
                    branches: _branches,
                    distances: _branchDistances,
                    selectedBranchId: _selectedBranchId,
                    onSelect: (id) => setState(() => _selectedBranchId = id),
                  ),
                  const SizedBox(height: 14),
                ],

                // ---------- ملاحظات ----------
                _sectionTitle(
                  t.tr('checkout_notes'),
                  icon: Icons.edit_outlined,
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    hintText: t.tr('checkout_notes_hint'),
                    hintStyle: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textHint,
                    ),
                    filled: true,
                    fillColor: AppColors.grey100,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.transparent),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: Colors.transparent),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: AppColors.inputBorderFocus,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          CheckoutBottomBar(total: _total, onNext: _onNext),
        ],
      ),
    );
  }

  @override
  void dispose() {
    SocketService.socket.off('branches-change', _onBranchesChange);
    SocketService.disconnect();
    _notesController.dispose();
    super.dispose();
  }
}

// =========================================================================
// كارت طريقة الاستلام — دايرة الاختيار فوق شمال زي الموك أب
// =========================================================================
class _FulfillTile extends StatelessWidget {
  final bool selected;
  final String image;
  final String label;
  final VoidCallback onTap;

  const _FulfillTile({
    required this.selected,
    required this.image,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(10, 30, 10, 12),
            decoration: BoxDecoration(
              color: AppColors.grey100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                // صورة التوضيح استبدال الايقونة — عربية للتوصيل / محل ومكان للفرع
                Image.asset(image, width: 36, height: 36, fit: BoxFit.contain),
                const SizedBox(height: 10),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          // دايرة الاختيار — فوق شمال زي الموك أب
          Align(
            alignment: AlignmentDirectional.topEnd,
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: _RadioDot(selected: selected),
            ),
          ),
        ],
      ),
    );
  }
}

// =========================================================================
// دايرة الراديو — برتقالي بلون نقطة داخلة أو خالصة زي الموك أب
// =========================================================================
class _RadioDot extends StatelessWidget {
  final bool selected;

  const _RadioDot({required this.selected});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: AppColors.white,
        border: Border.all(
          color: selected ? AppColors.accent : AppColors.divider,
          width: selected ? 2 : 1.5,
        ),
      ),
      child: selected
          ? Center(
              child: Container(
                width: 10,
                height: 10,
                decoration: const BoxDecoration(
                  color: AppColors.accent,
                  shape: BoxShape.circle,
                ),
              ),
            )
          : null,
    );
  }
}
