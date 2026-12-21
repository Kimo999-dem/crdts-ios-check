import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../providers/cart_provider.dart';
import '../../../services/membership_subscribe_service.dart';
import '../../../services/order_service.dart';
import 'widgets/address_form_sheet.dart';
import 'order_success_screen.dart';
import '../../main_widgets/app_toast.dart';

class PaymentProofScreen extends StatefulWidget {
  final StorePaymentMethodItem method;
  final DeliveryAddress? address;
  final double shippingFee;
  final String? shippingMethod;
  final String? branchId;
  final String notes;
  final bool freeShipping;
  final double subtotal;
  final double total;
  final int pointsEarned;
  final double cashbackUsed;
  final List<String> voucherIds;
  final List<String> giftCardIds;
  final bool useNetwork;
  final String? shippingZoneId;
  final String? eventId;
  final int pointsToRedeem;

  const PaymentProofScreen({
    super.key,
    required this.method,
    this.address,
    required this.shippingFee,
    this.shippingMethod,
    this.branchId,
    required this.notes,
    required this.freeShipping,
    required this.subtotal,
    required this.total,
    required this.pointsEarned,
    this.cashbackUsed = 0,
    this.voucherIds = const [],
    this.giftCardIds = const [],
    this.useNetwork = false,
    this.shippingZoneId,
    this.eventId,
    this.pointsToRedeem = 0,
  });

  @override
  State<PaymentProofScreen> createState() => _PaymentProofScreenState();
}

class _PaymentProofScreenState extends State<PaymentProofScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  File? _receiptImage;
  bool _busy = false;

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (picked != null) setState(() => _receiptImage = File(picked.path));
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context);
    if (_nameController.text.trim().isEmpty ||
        _phoneController.text.trim().isEmpty ||
        _receiptImage == null) {
      AppToast.snack(
        context,
        SnackBar(content: Text(t.tr('checkout_proof_required'))),
      );
      return;
    }

    final cart = CartProvider.of(context);
    final businessId = cart.businessId;
    if (businessId == null) return;

    setState(() => _busy = true);
    try {
      final url = await OrderService.uploadReceipt(_receiptImage!);
      await OrderService.createOrder(
        businessId: businessId,
        items: cart.items,
        subtotal: widget.subtotal,
        shippingFee: widget.shippingFee,
        total: widget.total,
        paymentMethod: widget.method.name,
        paymentMethodId: widget.method.id,
        notes: widget.notes,
        status: 'pending',
        pointsEarned: widget.pointsEarned,
        shippingAddress: widget.address?.fullAddress,
        shippingCity: widget.address?.city,
        shippingMethod:
            widget.shippingMethod ?? (widget.freeShipping ? 'free' : null),
        shippingZoneId: widget.shippingZoneId,
        branchId: widget.branchId,
        senderName: _nameController.text.trim(),
        senderPhone: _phoneController.text.trim(),
        receiptImageUrl: url,
        cashbackUsed: widget.cashbackUsed,
        voucherIds: widget.voucherIds,
        giftCardIds: widget.giftCardIds,
        useNetwork: widget.useNetwork,
        eventId: widget.eventId,
        pointsToRedeem: widget.pointsToRedeem,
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
        final t = AppLocalizations.of(context);
        AppToast.snack(
          context,
          SnackBar(content: Text(OrderService.errorText(e, t))),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new,
            color: AppColors.textPrimary,
          ),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          t.tr('checkout_proof_title'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              children: [
                Container(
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
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.method.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      if (widget.method.instructions != null &&
                          widget.method.instructions!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Text(
                          t.tr('checkout_proof_instructions'),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.method.instructions!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                      if (widget.method.linkUrl != null &&
                          widget.method.linkUrl!.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        InkWell(
                          onTap: () => launchUrl(
                            Uri.parse(widget.method.linkUrl!),
                            mode: LaunchMode.externalApplication,
                          ),
                          borderRadius: BorderRadius.circular(8),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.open_in_new,
                                  size: 14,
                                  color: AppColors.accent,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  t.tr('checkout_open_payment_link'),
                                  style: const TextStyle(
                                    fontSize: 13,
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
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.divider),
                  ),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: t.tr('checkout_proof_sender_name'),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.inputBorder,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.inputBorder,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.inputBorderFocus,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        decoration: InputDecoration(
                          labelText: t.tr('checkout_proof_sender_phone'),
                          filled: true,
                          fillColor: AppColors.inputBackground,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.inputBorder,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.inputBorder,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: const BorderSide(
                              color: AppColors.inputBorderFocus,
                              width: 1.5,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      InkWell(
                        onTap: _pickImage,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.inputBorder,
                              style: BorderStyle.solid,
                            ),
                            color: AppColors.inputBackground,
                          ),
                          child: _receiptImage != null
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.file(
                                    _receiptImage!,
                                    height: 160,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : Column(
                                  children: [
                                    const Icon(
                                      Icons.cloud_upload_outlined,
                                      size: 32,
                                      color: AppColors.textHint,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      t.tr('checkout_proof_upload'),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
              ],
            ),
          ),
          Container(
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
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _busy ? null : _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: _busy
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.white,
                        ),
                      )
                    : Text(
                        t.tr('checkout_proof_submit'),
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
