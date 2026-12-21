import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../profile_completion/widgets/map_picker_screen.dart';

class DeliveryAddress {
  final String governorate;
  final String city;
  final String district;
  final String? houseNumber;
  final String? fullAddress;

  DeliveryAddress({
    required this.governorate,
    required this.city,
    required this.district,
    this.houseNumber,
    this.fullAddress,
  });

  String get shortLabel =>
      [governorate, city, district].where((e) => e.isNotEmpty).join(' - ');
}

class AddressFormSheet extends StatefulWidget {
  final DeliveryAddress? initial;

  const AddressFormSheet({super.key, this.initial});

  static Future<DeliveryAddress?> show(
    BuildContext context, {
    DeliveryAddress? initial,
  }) {
    return showModalBottomSheet<DeliveryAddress>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: AppColors.black54,
      builder: (_) => AddressFormSheet(initial: initial),
    );
  }

  @override
  State<AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<AddressFormSheet> {
  final _govController = TextEditingController();
  final _cityController = TextEditingController();
  final _districtController = TextEditingController();
  final _houseController = TextEditingController();
  String? _locError;

  @override
  void initState() {
    super.initState();
    final a = widget.initial;
    if (a != null) {
      _govController.text = a.governorate;
      _cityController.text = a.city;
      _districtController.text = a.district;
      _houseController.text = a.houseNumber ?? '';
    }
  }

  Future<void> _useLocation() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLocation: const LatLng(30.0444, 31.2357),
          onLocationPicked: (latLng, geoResult) {
            if (!mounted) return;
            setState(() {
              _locError = null;
              final gov = geoResult['governorate'] ?? '';
              final city = geoResult['city'] ?? '';
              final district = geoResult['district'] ?? '';
              if (gov.isNotEmpty) _govController.text = gov;
              if (city.isNotEmpty) _cityController.text = city;
              if (district.isNotEmpty) _districtController.text = district;
            });
          },
        ),
      ),
    );
  }

  void _save() {
    final gov = _govController.text.trim();
    if (gov.isEmpty) {
      setState(() => _locError = 'checkout_select_address');
      return;
    }
    final city = _cityController.text.trim();
    final district = _districtController.text.trim();
    final house = _houseController.text.trim().isEmpty
        ? null
        : _houseController.text.trim();
    final full = [district, city, gov].where((e) => e.isNotEmpty).join(', ');
    final fullAddress = house != null ? '$full - $house' : full;
    Navigator.of(context).pop(
      DeliveryAddress(
        governorate: gov,
        city: city,
        district: district,
        houseNumber: house,
        fullAddress: fullAddress,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final maxHeight = MediaQuery.of(context).size.height * 0.9;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.grey300,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              t.tr('checkout_delivery_info'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 16),
            _field(t.tr('checkout_governorate'), _govController),
            const SizedBox(height: 12),
            _field(t.tr('checkout_city'), _cityController),
            const SizedBox(height: 12),
            _field(t.tr('checkout_district'), _districtController),
            const SizedBox(height: 12),
            _field(t.tr('checkout_house_number'), _houseController),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: _useLocation,
                icon: const Icon(Icons.my_location, size: 18),
                label: Text(t.tr('checkout_use_current_location')),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.accent,
                  side: BorderSide(color: AppColors.accent),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            if (_locError != null)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Text(
                  t.tr(_locError!),
                  style: const TextStyle(color: AppColors.error, fontSize: 12),
                ),
              ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  t.tr('checkout_next'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    height: 1.4,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller) {
    return TextField(
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.inputBackground,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.inputBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
            color: AppColors.inputBorderFocus,
            width: 1.5,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _govController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _houseController.dispose();
    super.dispose();
  }
}
