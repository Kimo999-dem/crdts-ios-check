import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';

class ProfileForm extends StatelessWidget {
  final TextEditingController nameController;
  final TextEditingController phoneController;
  final TextEditingController addressController;
  final TextEditingController governorateController;
  final TextEditingController countryController;
  final TextEditingController houseController;
  final TextEditingController landmarkController;
  final VoidCallback? onMapTap;

  const ProfileForm({
    super.key,
    required this.nameController,
    required this.phoneController,
    required this.addressController,
    required this.governorateController,
    required this.countryController,
    required this.houseController,
    required this.landmarkController,
    this.onMapTap,
  });

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Column(
      children: [
        TextField(
          controller: nameController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: loc.tr('full_name'),
            hintText: loc.tr('full_name_hint'),
            prefixIcon: const Icon(
              Icons.person_outline,
              color: AppColors.inputIcon,
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: phoneController,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: loc.tr('phone'),
            hintText: loc.tr('phone_hint'),
            prefixIcon: const Icon(
              Icons.phone_outlined,
              color: AppColors.inputIcon,
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: addressController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: loc.tr('address'),
            hintText: loc.tr('address_hint'),
            prefixIcon: const Icon(
              Icons.location_on_outlined,
              color: AppColors.inputIcon,
            ),
            suffixIcon: IconButton(
              icon: const Icon(Icons.map, color: AppColors.link),
              tooltip: loc.tr('pick_on_map'),
              onPressed: onMapTap,
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: governorateController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: loc.tr('governorate'),
            prefixIcon: const Icon(
              Icons.location_city_outlined,
              color: AppColors.inputIcon,
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: countryController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: loc.tr('country'),
            prefixIcon: const Icon(
              Icons.flag_outlined,
              color: AppColors.inputIcon,
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: houseController,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: loc.tr('house_number_hint'),
            hintText: loc.tr('house_number_hint'),
            prefixIcon: const Icon(
              Icons.home_outlined,
              color: AppColors.inputIcon,
            ),
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: landmarkController,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: loc.tr('landmark_hint'),
            hintText: loc.tr('landmark_hint'),
            prefixIcon: const Icon(
              Icons.place_outlined,
              color: AppColors.inputIcon,
            ),
          ),
        ),
      ],
    );
  }
}
