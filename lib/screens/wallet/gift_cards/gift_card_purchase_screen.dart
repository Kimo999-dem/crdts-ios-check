import 'dart:io';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/gift_card_store_service.dart';
import '../../../services/membership_subscribe_service.dart';
import '../../../services/branch_service.dart';
import '../../../services/location_service.dart';
import 'gift_card_details_screen.dart' show GiftRecipient;
import 'widgets/gift_card_template_summary.dart';
import 'widgets/gift_card_quantity_selector.dart';
import 'widgets/gift_card_payment_method_tile.dart';
import 'widgets/gift_card_method_details.dart';
import 'widgets/gift_card_cash_form.dart';
import 'widgets/gift_card_total_box.dart';
import 'widgets/gift_card_success_dialog.dart';
import '../../../main_widgets/app_toast.dart';

class GiftCardPurchaseScreen extends StatefulWidget {
  final GiftCardTemplate template;
  final double amount;
  final double? price;

  /// Set when the card is bought for someone else: it goes to their wallet.
  final GiftRecipient? gift;

  const GiftCardPurchaseScreen({
    super.key,
    required this.template,
    required this.amount,
    this.price,
    this.gift,
  });

  @override
  State<GiftCardPurchaseScreen> createState() => _GiftCardPurchaseScreenState();
}

class _GiftCardPurchaseScreenState extends State<GiftCardPurchaseScreen> {
  String? _method; // 'branch' | 'cash'
  StorePaymentMethodItem? _selectedMethod;
  List<StorePaymentMethodItem> _methods = [];
  bool _loadingMethods = true;
  int _quantity = 1;
  bool _submitting = false;

  // branch selection (pay at branch)
  List<Map<String, dynamic>> _branches = [];
  final Map<String, double> _branchDistances = {};
  String? _selectedBranchId;
  bool _loadingBranches = false;

  // cash form
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _msgController = TextEditingController();
  File? _receipt;

  @override
  void initState() {
    super.initState();
    _loadMethods();
  }

  Future<void> _loadMethods() async {
    try {
      final all = await MembershipSubscribeService.fetchPaymentMethods(
        widget.template.businessId,
      );
      if (mounted) {
        setState(() {
          _methods = all
              .where(
                (m) => m.usageScope == 'checkout' || m.usageScope == 'both',
              )
              .toList();
          _loadingMethods = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMethods = false);
    }
  }

  Future<void> _loadBranches() async {
    if (mounted) setState(() => _loadingBranches = true);
    try {
      final list = await BranchService.fetchForBusiness(
        widget.template.businessId,
      );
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
      // Auto-select the closest branch (if any distance available) or the first one.
      if (list.isNotEmpty) {
        final nearest = list.firstWhere(
          (b) => _branchDistances[b['id'].toString()] != null,
          orElse: () => list.first,
        );
        _selectedBranchId = nearest['id'].toString();
      }
      if (mounted) setState(() => _branches = list);
    } catch (_) {
      // best-effort
    } finally {
      if (mounted) setState(() => _loadingBranches = false);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _msgController.dispose();
    super.dispose();
  }

  // The card VALUE of one card (what the customer ends up with).
  double get _unitValue => widget.amount;
  // The PRICE of one card (what the customer actually pays).
  double get _unitPrice => widget.price ?? widget.amount;
  // What the customer pays for the whole order.
  double get _total => _unitPrice * _quantity;
  // The card value of the whole order.
  double get _valueTotal => _unitValue * _quantity;
  // What the customer gets on top of what they pay (never negative).
  double get _bonus => _valueTotal - _total;

  Future<void> _pickReceipt() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (picked != null && mounted) setState(() => _receipt = File(picked.path));
  }

  Future<void> _submit() async {
    if (_method == null) return;
    if (_method == 'cash') {
      if (_nameController.text.trim().isEmpty) {
        return _showError('gift_card_name_required');
      }
      if (_receipt == null) return _showError('gift_card_receipt_required');
    }

    setState(() => _submitting = true);
    try {
      String? receiptUrl;
      if (_method == 'cash') {
        receiptUrl = await GiftCardStoreService.uploadReceipt(_receipt!);
      }

      final methodLabel = _method == 'branch'
          ? 'branch'
          : (_selectedMethod?.name ?? 'cash');

      final msg = _method == 'cash'
          ? [
              if (_msgController.text.trim().isNotEmpty)
                _msgController.text.trim(),
              if (receiptUrl != null) 'receipt:$receiptUrl',
            ].join(' | ')
          : (_msgController.text.trim().isNotEmpty
                ? _msgController.text.trim()
                : null);

      final resp = await GiftCardStoreService.placeOrder(
        templateId: widget.template.id,
        businessId: widget.template.businessId,
        amount: widget.amount,
        price: widget.price,
        // The cash form holds the buyer's own details. On a gift the recipient
        // is the person chosen on the card page, so these go as the buyer's.
        recipientName: _method == 'cash' && widget.gift == null
            ? _nameController.text.trim()
            : null,
        recipientPhone: _method == 'cash' && widget.gift == null
            ? _phoneController.text.trim()
            : null,
        giftPhone: widget.gift?.phone,
        giftMessage: widget.gift?.message,
        buyerName: _method == 'cash' && widget.gift != null
            ? _nameController.text.trim()
            : null,
        buyerPhone:
            _method == 'cash' &&
                widget.gift != null &&
                _phoneController.text.trim().isNotEmpty
            ? _phoneController.text.trim()
            : null,
        message: msg,
        paymentMethod: methodLabel,
        quantity: _quantity,
        branchId: _method == 'branch' ? _selectedBranchId : null,
      );

      if (!mounted) return;
      if (resp != null) {
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const GiftCardSuccessDialog(),
        );
      } else {
        _showError('gift_card_order_failed');
      }
    } catch (e) {
      if (mounted) {
        final msg = e.toString().contains('auth_required')
            ? 'gift_card_login_required'
            : (e is Exception
                  ? e.toString().replaceFirst('Exception: ', '')
                  : 'gift_card_order_failed');
        _showError(msg);
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  Widget _buildBranchPicker(AppLocalizations t) {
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
            t.tr('checkout_select_branch'),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          if (_loadingBranches)
            const SkeletonSection(lines: 2)
          else if (_branches.isEmpty)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                t.tr('checkout_no_branches'),
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            )
          else
            ...() {
              String? nearestId;
              double? minDist;
              _branchDistances.forEach((id, d) {
                if (minDist == null || d < minDist!) {
                  minDist = d;
                  nearestId = id;
                }
              });
              return _branches.map((b) {
                final id = b['id'].toString();
                final selected = _selectedBranchId == id;
                final isNearest = id == nearestId;
                final name = b['name']?.toString() ?? '';
                final address = b['address']?.toString() ?? '';
                final dist = _branchDistances[id];
                final distanceText = dist != null
                    ? (isNearest
                          ? t
                                .tr('checkout_branch_nearest_distance')
                                .replaceAll('{dist}', dist.toStringAsFixed(1))
                          : t
                                .tr('checkout_branch_distance')
                                .replaceAll('{dist}', dist.toStringAsFixed(1)))
                    : null;
                return GestureDetector(
                  onTap: () => setState(() => _selectedBranchId = id),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withValues(alpha: 0.08)
                          : AppColors.inputBackground,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.divider,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.storefront_outlined,
                          color: selected
                              ? AppColors.primary
                              : AppColors.textHint,
                          size: 22,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      name,
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (isNearest)
                                    Container(
                                      margin: const EdgeInsets.only(left: 6),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.success.withValues(
                                          alpha: 0.12,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(
                                        t.tr('checkout_branch_nearest'),
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.success,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                              if (address.isNotEmpty)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    address,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ),
                              if (distanceText != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 2),
                                  child: Text(
                                    distanceText,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textHint,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (selected)
                          Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.primary,
                            size: 20,
                          ),
                      ],
                    ),
                  ),
                );
              }).toList();
            }(),
        ],
      ),
    );
  }

  void _showError(String key) {
    final t = AppLocalizations.of(context);
    AppToast.snack(
      context,
      SnackBar(content: Text(t.tr(key)), backgroundColor: AppColors.error),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: kPageBackground,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          t.tr('gift_card_purchase_title'),
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          GiftCardTemplateSummary(
            name: widget.template.name,
            imageUrl: widget.template.imageUrl,
            amount: widget.amount,
            price: widget.price,
          ),
          if (widget.gift != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF5D3),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.card_giftcard, color: Color(0xFFBD4600)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      t
                          .tr('gift_card_gift_to')
                          .replaceAll('{name}', widget.gift!.name),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 20),

          GiftCardQuantitySelector(
            quantity: _quantity,
            onChanged: (q) => setState(() => _quantity = q),
          ),
          const SizedBox(height: 20),

          Text(
            t.tr('gift_card_payment_method'),
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          GiftCardPaymentMethodTile(
            selected: _method == 'branch',
            icon: Icons.storefront_outlined,
            title: t.tr('gift_card_pay_branch'),
            subtitle: t.tr('gift_card_pay_branch_sub'),
            onTap: () {
              setState(() => _method = 'branch');
              if (_branches.isEmpty && !_loadingBranches) _loadBranches();
            },
          ),
          const SizedBox(height: 10),
          GiftCardPaymentMethodTile(
            selected: _method == 'cash',
            icon: Icons.account_balance_wallet_outlined,
            title: t.tr('gift_card_pay_cash'),
            subtitle: t.tr('gift_card_pay_cash_sub'),
            onTap: () => setState(() => _method = 'cash'),
          ),

          // Pay-at-branch: choose the nearest branch automatically
          if (_method == 'branch') ...[
            const SizedBox(height: 18),
            _buildBranchPicker(t),
          ],

          // Cash / Transfer form
          if (_method == 'cash') ...[
            const SizedBox(height: 18),
            if (_loadingMethods)
              const SkeletonSection(lines: 2)
            else if (_methods.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.tabInactiveBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  t.tr('gift_card_no_methods'),
                  style: const TextStyle(color: AppColors.textSecondary),
                  textAlign: TextAlign.center,
                ),
              )
            else ...[
              Text(
                t.tr('gift_card_choose_method'),
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 8),
              ..._methods.map(
                (m) => GiftCardPaymentMethodTile(
                  selected: _selectedMethod?.id == m.id,
                  icon: Icons.account_balance_wallet_outlined,
                  title: m.name,
                  subtitle: m.description ?? '',
                  imageUrl: m.imageUrl,
                  onTap: () => setState(() => _selectedMethod = m),
                ),
              ),
            ],
            if (_selectedMethod != null) ...[
              const SizedBox(height: 14),
              GiftCardMethodDetails(method: _selectedMethod!),
            ],
            const SizedBox(height: 12),
            GiftCardCashForm(
              nameController: _nameController,
              phoneController: _phoneController,
              messageController: _msgController,
              receipt: _receipt,
              onPickReceipt: _pickReceipt,
            ),
          ],

          const SizedBox(height: 24),
          _GiftCardValueSummary(valueTotal: _valueTotal, bonus: _bonus),
          const SizedBox(height: 14),
          Text(
            t.tr('gift_card_price_total'),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          GiftCardTotalBox(total: _total),
        ],
      ),
      bottomNavigationBar: Container(
        padding: EdgeInsets.fromLTRB(
          20,
          12,
          20,
          16 + MediaQuery.of(context).padding.bottom,
        ),
        decoration: BoxDecoration(
          color: AppColors.background,
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.06),
              blurRadius: 12,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SizedBox(
          width: double.infinity,
          height: 54,
          child: ElevatedButton(
            onPressed: _method == null || _submitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: (_method == null || _submitting)
                  ? AppColors.divider
                  : AppColors.primary,
              foregroundColor: (_method == null || _submitting)
                  ? AppColors.textHint
                  : AppColors.textOnPrimary,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              elevation: 0,
            ),
            child: _submitting
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.white,
                    ),
                  )
                : Text(
                    t.tr('gift_card_confirm_order'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

/// The card VALUE the customer ends up with (the PRICE they pay is shown by
/// the total box right below it). Both are shown separately so the customer
/// always knows what they get and what they pay.
class _GiftCardValueSummary extends StatelessWidget {
  final double valueTotal;
  final double bonus;

  const _GiftCardValueSummary({required this.valueTotal, required this.bonus});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final egp = t.tr('wallet_egp');
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        children: [
          _row(
            t.tr('gift_card_details_value'),
            '${valueTotal.toStringAsFixed(0)} $egp',
          ),
          if (bonus > 0)
            _row(
              t.tr('gift_card_bonus_label'),
              '${bonus.toStringAsFixed(0)} $egp',
              color: AppColors.success,
            ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: color ?? AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
