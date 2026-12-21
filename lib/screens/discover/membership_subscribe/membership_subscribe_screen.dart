import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/scheduler.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/membership_plan_service.dart';
import '../../../services/membership_subscribe_service.dart';
import 'widgets/subscription_success_dialog.dart';
import 'widgets/payment_method_step.dart';
import 'widgets/subscription_form_step.dart';
import 'widgets/subscription_bottom_bar.dart';
import '../../../main_widgets/app_toast.dart';
import '../store_detail/membership/membership_plans_page.dart' show membershipErrorText;

class MembershipSubscribeScreen extends StatefulWidget {
  final MembershipPlanItem plan;
  final String businessId;

  const MembershipSubscribeScreen({
    super.key,
    required this.plan,
    required this.businessId,
  });

  @override
  State<MembershipSubscribeScreen> createState() =>
      _MembershipSubscribeScreenState();
}

class _MembershipSubscribeScreenState extends State<MembershipSubscribeScreen> {
  int _step = 1;
  List<StorePaymentMethodItem> _methods = [];
  bool _loadingMethods = true;
  String? _selectedMethodId;

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _detailsController = TextEditingController();
  File? _receipt;
  bool _uploading = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    SchedulerBinding.instance.addPostFrameCallback((_) => _loadMethods());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _loadMethods() async {
    try {
      final methods = await MembershipSubscribeService.fetchPaymentMethods(
        widget.businessId,
      );
      if (mounted) {
        setState(() {
          _methods = methods;
          _loadingMethods = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingMethods = false);
    }
  }

  Future<void> _pickReceipt() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
      maxWidth: 1600,
    );
    if (picked != null && mounted) setState(() => _receipt = File(picked.path));
  }

  Future<void> _submit() async {
    if (_selectedMethodId == null) return;
    if (_nameController.text.trim().isEmpty) {
      _showError('membership_name_required');
      return;
    }
    if (_receipt == null) {
      _showError('membership_receipt_required');
      return;
    }

    setState(() => _submitting = true);
    try {
      String receiptUrl;
      setState(() => _uploading = true);
      receiptUrl = await MembershipSubscribeService.uploadReceipt(_receipt!);
      setState(() => _uploading = false);

      final resp = await MembershipSubscribeService.createSubscription(
        planId: widget.plan.id,
        paymentMethodId: _selectedMethodId!,
        senderName: _nameController.text.trim(),
        senderPhone: _phoneController.text.trim(),
        details: _detailsController.text.trim(),
        receiptImageUrl: receiptUrl,
      );

      if (mounted) showSubscriptionSuccessDialog(context, resp['end_date']);
    } catch (e) {
      if (mounted) {
        if (e.toString().contains('auth_required')) {
          _showError('membership_login_required');
        } else {
          final isAr = Localizations.localeOf(context).languageCode == 'ar';
          _showText(membershipErrorText(e.toString().replaceFirst('Exception: ', ''), isAr));
        }
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  void _showText(String text) {
    AppToast.snack(
      context,
      SnackBar(content: Text(text), backgroundColor: AppColors.error),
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
    final name = widget.plan.nameAr != null && widget.plan.nameAr!.isNotEmpty
        ? widget.plan.nameAr!
        : widget.plan.name;
    final selectedMethod = _methods
        .where((m) => m.id == _selectedMethodId)
        .firstOrNull;

    return Scaffold(
      backgroundColor: AppColors.background,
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
          '${t.tr('membership_subscribe_title')} • $name',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: _step == 1
          ? PaymentMethodStep(
              loading: _loadingMethods,
              methods: _methods,
              selectedId: _selectedMethodId,
              onSelect: (id) => setState(() => _selectedMethodId = id),
            )
          : SubscriptionFormStep(
              method: selectedMethod,
              nameController: _nameController,
              phoneController: _phoneController,
              detailsController: _detailsController,
              receipt: _receipt,
              uploading: _uploading,
              onPickReceipt: _pickReceipt,
              onRemoveReceipt: () => setState(() => _receipt = null),
            ),
      bottomNavigationBar: SubscriptionBottomBar(
        step: _step,
        selectedMethodId: _selectedMethodId,
        submitting: _submitting,
        onNext: () => setState(() => _step = 2),
        onSubmit: _submit,
      ),
    );
  }
}
