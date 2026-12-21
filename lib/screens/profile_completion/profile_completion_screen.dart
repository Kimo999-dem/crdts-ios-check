import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import '../../l10n/app_localizations.dart';
import '../../main_widgets/themes/themes.dart';
import '../../main_widgets/lottie_loading_overlay.dart';
import '../../main_widgets/image_upload_service.dart';
import '../../services/profile_service.dart';
import '../../services/geocoding_service.dart';
import 'widgets/profile_avatar.dart';
import 'widgets/profile_form.dart';
import 'widgets/map_picker_screen.dart';
import '../../main_widgets/app_toast.dart';
import '../legal/legal.dart';

class ProfileCompletionScreen extends StatefulWidget {
  const ProfileCompletionScreen({super.key});

  @override
  State<ProfileCompletionScreen> createState() =>
      _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends State<ProfileCompletionScreen> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _governorateController = TextEditingController();
  final _countryController = TextEditingController();
  final _houseController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _scrollController = ScrollController();
  File? _imageFile;
  LatLng? _selectedLocation;

  bool get _isFormValid =>
      _nameController.text.trim().isNotEmpty &&
      _phoneController.text.trim().isNotEmpty &&
      _addressController.text.trim().isNotEmpty &&
      _governorateController.text.trim().isNotEmpty &&
      _countryController.text.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onFieldChanged);
    _phoneController.addListener(_onFieldChanged);
    _addressController.addListener(_onFieldChanged);
    _governorateController.addListener(_onFieldChanged);
    _countryController.addListener(_onFieldChanged);
    _loadExisting();
  }

  Future<void> _loadExisting() async {
    try {
      final profile = await ProfileService.getProfile();
      if (!mounted || profile == null) return;
      _nameController.text = profile['name'] ?? '';
      _phoneController.text = profile['phone'] ?? '';
      _addressController.text = profile['address'] ?? '';
      _governorateController.text = profile['governorate'] ?? '';
      _countryController.text = profile['country'] ?? '';
      if (profile['latitude'] != null && profile['longitude'] != null) {
        _selectedLocation = LatLng(
          double.tryParse(profile['latitude'].toString()) ?? 0,
          double.tryParse(profile['longitude'].toString()) ?? 0,
        );
      } else {
        _autoLocate();
      }
    } catch (_) {}
  }

  void _onFieldChanged() => setState(() {});

  @override
  void dispose() {
    _nameController.removeListener(_onFieldChanged);
    _phoneController.removeListener(_onFieldChanged);
    _addressController.removeListener(_onFieldChanged);
    _governorateController.removeListener(_onFieldChanged);
    _countryController.removeListener(_onFieldChanged);
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _governorateController.dispose();
    _countryController.dispose();
    _houseController.dispose();
    _landmarkController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _autoLocate() async {
    try {
      if (!mounted || !await ensureLocationPermission(context)) return;
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high),
      );
      await _setLocation(pos.latitude, pos.longitude);
    } catch (_) {}
  }

  Future<void> _setLocation(double lat, double lng) async {
    setState(() => _selectedLocation = LatLng(lat, lng));
    final result = await GeocodingService.reverseGeocode(lat, lng);
    if (!mounted) return;
    setState(() {
      _addressController.text = result.isNotEmpty
          ? _buildStreetAddress(result)
          : '${lat.toStringAsFixed(4)}, ${lng.toStringAsFixed(4)}';
      _governorateController.text = result['governorate'] ?? '';
      _countryController.text = result['country'] ?? '';
    });
  }

  String _buildStreetAddress(Map<String, String> r) {
    final parts = <String>[
      if (r['street'] != null) r['street']!,
      if (r['street_number'] != null) r['street_number']!,
      if (r['district'] != null) r['district']!,
      if (r['city'] != null) r['city']!,
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    if (r['full_address'] != null && r['full_address']!.isNotEmpty)
      return r['full_address']!;
    return '${_selectedLocation?.latitude}, ${_selectedLocation?.longitude}';
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
    );
    if (picked != null) setState(() => _imageFile = File(picked.path));
  }

  Future<void> _save() async {
    if (!_isFormValid) return;
    LottieLoadingOverlay.show(context);
    try {
      String? avatarUrl;
      if (_imageFile != null) {
        avatarUrl = await ImageUploadService.uploadFile(
          _imageFile!.path,
          prefix: 'avatar',
        );
      }
      final address = _buildFullAddress();
      await ProfileService.updateProfile(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
        address: address,
        avatarUrl: avatarUrl,
        latitude: _selectedLocation?.latitude,
        longitude: _selectedLocation?.longitude,
        governorate: _governorateController.text.trim().isNotEmpty
            ? _governorateController.text.trim()
            : null,
        country: _countryController.text.trim().isNotEmpty
            ? _countryController.text.trim()
            : null,
      );
      if (!mounted) return;
      LottieLoadingOverlay.hide(context);
      Navigator.of(context).pushReplacementNamed('/home');
    } catch (e) {
      if (!mounted) return;
      LottieLoadingOverlay.hide(context);
      AppToast.snack(context, SnackBar(content: Text(e.toString())));
    }
  }

  String _buildFullAddress() {
    final parts = <String>[
      if (_houseController.text.trim().isNotEmpty) _houseController.text.trim(),
      if (_landmarkController.text.trim().isNotEmpty)
        _landmarkController.text.trim(),
      if (_addressController.text.trim().isNotEmpty)
        _addressController.text.trim(),
      if (_governorateController.text.trim().isNotEmpty)
        _governorateController.text.trim(),
      if (_countryController.text.trim().isNotEmpty)
        _countryController.text.trim(),
    ];
    return parts.join(', ');
  }

  void _showMapPicker() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLocation: _selectedLocation ?? const LatLng(30.0444, 31.2357),
          onLocationPicked: (latLng, geoResult) {
            setState(() {
              _selectedLocation = latLng;
              _addressController.text = _buildStreetAddress(geoResult);
              _governorateController.text = geoResult['governorate'] ?? '';
              _countryController.text = geoResult['country'] ?? '';
            });
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final loc = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(24, 48, 24, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    loc.tr('profile_title'),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 32),
                  Center(
                    child: ProfileAvatar(
                      imageFile: _imageFile,
                      onPickImage: _pickImage,
                    ),
                  ),
                  const SizedBox(height: 32),
                  ProfileForm(
                    nameController: _nameController,
                    phoneController: _phoneController,
                    addressController: _addressController,
                    governorateController: _governorateController,
                    countryController: _countryController,
                    houseController: _houseController,
                    landmarkController: _landmarkController,
                    onMapTap: _showMapPicker,
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            bottom: 24,
            child: SafeArea(
              top: false,
              child: ElevatedButton(
                onPressed: _isFormValid ? _save : null,
                style: ButtonStyle(
                  backgroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.disabled)) {
                      return AppColors.tabInactiveBg;
                    }
                    return AppColors.accent;
                  }),
                  foregroundColor: WidgetStateProperty.resolveWith((states) {
                    if (states.contains(WidgetState.disabled)) {
                      return AppColors.textHint;
                    }
                    return AppColors.white;
                  }),
                  padding: const WidgetStatePropertyAll(EdgeInsets.zero),
                  shape: WidgetStatePropertyAll(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  elevation: const WidgetStatePropertyAll(0),
                  minimumSize: const WidgetStatePropertyAll(
                    Size(double.infinity, 52),
                  ),
                ),
                child: Text(
                  loc.tr('save_profile'),
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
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
