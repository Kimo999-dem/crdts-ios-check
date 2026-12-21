import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../main_widgets/themes/themes.dart';
import '../../l10n/app_localizations.dart';
import '../../services/address_service.dart';
import '../checkout/widgets/address_form_sheet.dart';
import '../discover/store_detail/widgets/store_reward_card.dart';
import '../../main_widgets/app_toast.dart';

class AddressesScreen extends StatefulWidget {
  const AddressesScreen({super.key});

  @override
  State<AddressesScreen> createState() => _AddressesScreenState();
}

class _AddressesScreenState extends State<AddressesScreen> {
  List<SavedAddress> _addresses = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final list = await AddressService.getMyAddresses();
      if (!mounted) return;
      setState(() {
        _addresses = list;
        _loading = false;
      });
    } catch (_) {
      // Never leave the page spinning forever — fall back to the empty state.
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<void> _addAddress() async {
    final tr = AppLocalizations.of(context).tr;
    final result = await AddressFormSheet.show(context);
    if (result == null) return;
    await AddressService.addAddress(
      governorate: result.governorate,
      district: result.district,
      houseNumber: result.houseNumber ?? '',
      address: result.fullAddress ?? '',
      city: result.city,
    );
    await _load();
    if (!mounted) return;
    AppToast.snack(
      context,
      SnackBar(content: Text(tr('profile_address_added'))),
    );
  }

  Future<void> _deleteAddress(SavedAddress a) async {
    final tr = AppLocalizations.of(context).tr;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('checkout_delete_address')),
        content: Text(a.label),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              tr('delete'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || a.id.isEmpty) return;
    await AddressService.deleteAddress(a.id);
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context).tr;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Icon(
                      isAr ? Icons.arrow_forward : Icons.arrow_back,
                      color: AppColors.textPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('profile_addresses_title'),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const SkeletonList(count: 3, leading: 40, roundLeading: true)
                  : _addresses.isEmpty
                  ? _emptyState(tr)
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      itemCount: _addresses.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, i) =>
                          _addressCard(context, tr, _addresses[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  /// The artwork + copy + black "add address" button, exactly like the design.
  Widget _emptyState(String Function(String) tr) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 32),
      child: Column(
        children: [
          SvgPicture.asset(
            'assets/pics/address_main.svg',
            width: 200,
            height: 200,
          ),
          const SizedBox(height: 22),
          Text(
            tr('profile_no_addresses'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            tr('profile_no_addresses_hint'),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.textHint,
              height: 1.6,
            ),
          ),
          const SizedBox(height: 28),
          GestureDetector(
            onTap: _addAddress,
            child: Container(
              width: double.infinity,
              height: 50,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                tr('checkout_add_new_address'),
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _addressCard(
    BuildContext context,
    String Function(String) tr,
    SavedAddress a,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.05),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: kBrandYellow.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: const Icon(
              Icons.location_on,
              size: 22,
              color: AppColors.accent,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  a.label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (a.phone.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    a.phone,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          GestureDetector(
            onTap: () => _deleteAddress(a),
            child: const Icon(
              Icons.delete_outline,
              size: 20,
              color: AppColors.error,
            ),
          ),
        ],
      ),
    );
  }
}
