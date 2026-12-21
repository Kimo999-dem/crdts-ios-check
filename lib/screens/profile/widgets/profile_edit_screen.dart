import 'package:flutter/material.dart';
import 'dart:typed_data';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:image_picker/image_picker.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../config/api_config.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/profile_service.dart';
import '../../../services/auth_service.dart';
import '../../../main_widgets/image_upload_service.dart';
import '../../../main_widgets/lottie_loading_overlay.dart';
import '../../discover/store_detail/widgets/store_reward_card.dart';
import '../../profile_completion/widgets/map_picker_screen.dart';
import '../../../main_widgets/app_toast.dart';

/// Edit-account page (it used to be a bottom sheet). App bar with a
/// directional back arrow, the avatar with a "change photo" link, labelled
/// fields without borders, and a black save button pinned at the bottom.
class ProfileEditScreen extends StatefulWidget {
  final Map<String, dynamic>? profile;

  const ProfileEditScreen({super.key, this.profile});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;
  late TextEditingController _bioCtrl;
  late TextEditingController _yearCtrl;
  late TextEditingController _streetCtrl;
  late TextEditingController _houseCtrl;
  late TextEditingController _governorateCtrl;
  late TextEditingController _countryCtrl;
  String? _avatarUrl;

  /// Chosen but not uploaded yet — only sent to the server on save.
  String? _pendingAvatarPath;
  Uint8List? _pendingAvatarBytes;
  int? _day;
  int? _month;
  bool _saving = false;
  double? _latitude;
  double? _longitude;
  String? _existingLandmark;

  LatLng? get _selectedLocation {
    if (_latitude == null || _longitude == null) return null;
    return LatLng(_latitude!, _longitude!);
  }

  @override
  void initState() {
    super.initState();
    final p = widget.profile;
    _nameCtrl = TextEditingController(text: p?['name'] ?? '');
    _phoneCtrl = TextEditingController(text: p?['phone'] ?? '');
    _bioCtrl = TextEditingController(text: p?['bio'] ?? '');
    _yearCtrl = TextEditingController();
    _streetCtrl = TextEditingController(
      text: p?['street'] ?? p?['address'] ?? '',
    );
    _houseCtrl = TextEditingController(text: p?['house_number'] ?? '');
    _governorateCtrl = TextEditingController(text: p?['governorate'] ?? '');
    _countryCtrl = TextEditingController(text: p?['country'] ?? '');
    _avatarUrl = p?['avatar_url'];
    _existingLandmark = p?['landmark'] as String?;
    if (p != null && p['latitude'] != null && p['longitude'] != null) {
      _latitude = double.tryParse(p['latitude'].toString());
      _longitude = double.tryParse(p['longitude'].toString());
    }
    final bd = p?['birthday'];
    if (bd != null && bd is String) {
      final dateStr = bd.split('T')[0];
      final parts = dateStr.split('-');
      if (parts.length == 3) {
        _day = int.tryParse(parts[2]);
        _month = int.tryParse(parts[1]);
        _yearCtrl.text = parts[0];
      }
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _bioCtrl.dispose();
    _yearCtrl.dispose();
    _streetCtrl.dispose();
    _houseCtrl.dispose();
    _governorateCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  String? get _birthday {
    if (_day == null || _month == null) return null;
    final y = _yearCtrl.text.trim();
    if (y.isEmpty) return null;
    return '$y-${_month!.toString().padLeft(2, '0')}-${_day!.toString().padLeft(2, '0')}';
  }

  /// Picks the picture only — nothing is uploaded until "save" is pressed,
  /// so cancelling the page leaves the stored avatar untouched.
  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1024,
    );
    if (picked == null) return;
    final bytes = await picked.readAsBytes();
    if (!mounted) return;
    setState(() {
      _pendingAvatarPath = picked.path;
      _pendingAvatarBytes = bytes;
    });
  }

  void _showMapPicker() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MapPickerScreen(
          initialLocation: _selectedLocation ?? const LatLng(30.0444, 31.2357),
          onLocationPicked: (latLng, geoResult) {
            setState(() {
              _latitude = latLng.latitude;
              _longitude = latLng.longitude;
              final street = _buildStreetAddress(geoResult);
              if (street.isNotEmpty) _streetCtrl.text = street;
              final gov = geoResult['governorate'] ?? '';
              if (gov.isNotEmpty) _governorateCtrl.text = gov;
              final country = geoResult['country'] ?? '';
              if (country.isNotEmpty) _countryCtrl.text = country;
            });
          },
        ),
      ),
    );
  }

  String _buildStreetAddress(Map<String, String> r) {
    final parts = <String>[
      if (r['street'] != null && r['street']!.isNotEmpty) r['street']!,
      if (r['street_number'] != null && r['street_number']!.isNotEmpty)
        r['street_number']!,
      if (r['district'] != null && r['district']!.isNotEmpty) r['district']!,
      if (r['city'] != null && r['city']!.isNotEmpty) r['city']!,
    ];
    if (parts.isNotEmpty) return parts.join(', ');
    if (r['full_address'] != null && r['full_address']!.isNotEmpty) {
      return r['full_address']!;
    }
    return '';
  }

  String _buildFullAddress() {
    final parts = <String>[
      if (_houseCtrl.text.trim().isNotEmpty) _houseCtrl.text.trim(),
      if (_streetCtrl.text.trim().isNotEmpty) _streetCtrl.text.trim(),
      if (_governorateCtrl.text.trim().isNotEmpty) _governorateCtrl.text.trim(),
      if (_countryCtrl.text.trim().isNotEmpty) _countryCtrl.text.trim(),
    ];
    if (parts.isEmpty) return '';
    return parts.join(', ');
  }

  Future<void> _save() async {
    if (_nameCtrl.text.trim().isEmpty) return;
    LottieLoadingOverlay.show(context);
    try {
      // The picked picture only goes up now, together with the rest.
      var avatarUrl = _avatarUrl;
      if (_pendingAvatarPath != null) {
        final uploaded = await ImageUploadService.uploadFile(
          _pendingAvatarPath!,
          prefix: 'avatar',
        );
        if (uploaded != null) avatarUrl = uploaded;
      }
      await ProfileService.updateProfile(
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim().isEmpty ? null : _phoneCtrl.text.trim(),
        avatarUrl: avatarUrl,
        birthday: _birthday,
        bio: _bioCtrl.text.trim().isEmpty ? null : _bioCtrl.text.trim(),
        address: _buildFullAddress(),
        street: _streetCtrl.text.trim().isEmpty
            ? null
            : _streetCtrl.text.trim(),
        houseNumber: _houseCtrl.text.trim().isEmpty
            ? null
            : _houseCtrl.text.trim(),
        landmark: _existingLandmark,
        latitude: _latitude,
        longitude: _longitude,
        governorate: _governorateCtrl.text.trim().isEmpty
            ? null
            : _governorateCtrl.text.trim(),
        country: _countryCtrl.text.trim().isEmpty
            ? null
            : _countryCtrl.text.trim(),
      );
      if (!mounted) return;
      LottieLoadingOverlay.hide(context);
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      LottieLoadingOverlay.hide(context);
      setState(() => _saving = false);
      AppToast.snack(context, SnackBar(content: Text(e.toString())));
    }
  }

  bool get _isCustomer {
    final roles =
        (widget.profile?['roles'] as List?)
            ?.map((e) => e.toString())
            .toList() ??
        [];
    return roles.contains('customer') &&
        !roles.contains('admin') &&
        !roles.contains('staff') &&
        !roles.contains('super_admin');
  }

  Widget _buildChangePhoneTile(String Function(String) tr) {
    final phone = _phoneCtrl.text.trim();
    return GestureDetector(
      onTap: _showChangePhone,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.grey100,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.phone_outlined, size: 20, color: AppColors.accent),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    tr('profile_phone'),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    phone.isEmpty ? '—' : phone,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              tr('profile_change_phone'),
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangePhone() {
    final newPhoneCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    bool codeSent = false;
    bool busy = false;
    final tr = AppLocalizations.of(context).tr;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
            left: 20,
            right: 20,
            top: 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tr('profile_change_phone'),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: newPhoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: InputDecoration(
                  hintText: tr('profile_phone_hint'),
                  prefixIcon: const Icon(Icons.phone_outlined),
                ),
              ),
              if (codeSent) ...[
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    hintText: tr('otp_title'),
                    prefixIcon: const Icon(Icons.sms_outlined),
                  ),
                ),
              ],
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: busy
                      ? null
                      : () async {
                          setSheet(() => busy = true);
                          try {
                            if (!codeSent) {
                              await AuthService.requestPhoneChange(
                                newPhoneCtrl.text.trim(),
                                country: _countryCtrl.text.trim(),
                              );
                              setSheet(() {
                                codeSent = true;
                                busy = false;
                              });
                            } else {
                              await AuthService.confirmPhoneChange(
                                newPhoneCtrl.text.trim(),
                                codeCtrl.text.trim(),
                                country: _countryCtrl.text.trim(),
                              );
                              if (ctx.mounted) {
                                Navigator.pop(ctx, newPhoneCtrl.text.trim());
                              }
                            }
                          } catch (e) {
                            setSheet(() => busy = false);
                            if (ctx.mounted) {
                              AppToast.snack(
                                ctx,
                                SnackBar(
                                  content: Text(
                                    e.toString().replaceFirst(
                                      'Exception: ',
                                      '',
                                    ),
                                  ),
                                ),
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.accent,
                    foregroundColor: AppColors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: Text(
                    tr(codeSent ? 'otp_verify' : 'profile_send_code'),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ).then((v) {
      if (v is String && v.isNotEmpty && mounted) {
        setState(() => _phoneCtrl.text = v);
        AppToast.snack(
          context,
          SnackBar(
            content: Text(
              AppLocalizations.of(context).tr('profile_phone_updated'),
            ),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context).tr;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: kPageBackground,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              child: Row(
                children: [
                  GestureDetector(
                    onTap: () => Navigator.of(context).maybePop(),
                    child: Icon(
                      isAr ? Icons.arrow_forward : Icons.arrow_back,
                      color: AppColors.textPrimary,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      tr('profile_edit_title'),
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
                children: [
                  _avatar(tr),
                  const SizedBox(height: 22),
                  _buildField(tr('profile_name'), _nameCtrl),
                  const SizedBox(height: 14),
                  if (_isCustomer)
                    _buildChangePhoneTile(tr)
                  else
                    _buildField(
                      tr('profile_phone'),
                      _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      hint: tr('profile_phone_hint'),
                    ),
                  const SizedBox(height: 14),
                  _streetRow(tr),
                  const SizedBox(height: 14),
                  _buildField(tr('profile_house'), _houseCtrl),
                  const SizedBox(height: 14),
                  _buildField(tr('profile_governorate'), _governorateCtrl),
                  const SizedBox(height: 14),
                  _buildField(tr('profile_country'), _countryCtrl),
                  const SizedBox(height: 14),
                  _birthdayRow(tr),
                  const SizedBox(height: 14),
                  _buildField(tr('profile_bio'), _bioCtrl, maxLines: 4),
                  const SizedBox(height: 20),
                ],
              ),
            ),
            _saveBar(tr),
          ],
        ),
      ),
    );
  }

  Widget _avatar(String Function(String) tr) {
    return GestureDetector(
      onTap: _pickImage,
      child: Column(
        children: [
          ClipOval(
            child: SizedBox(width: 88, height: 88, child: _avatarPreview()),
          ),
          const SizedBox(height: 10),
          Text(
            tr('profile_change_photo'),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.accent,
            ),
          ),
        ],
      ),
    );
  }

  /// Shows the freshly picked picture first, then the stored one.
  Widget _avatarPreview() {
    final pending = _pendingAvatarBytes;
    if (pending != null) {
      return Image.memory(pending, fit: BoxFit.cover);
    }
    final stored = _avatarUrl;
    if (stored != null && stored.isNotEmpty) {
      return Image.network(
        ApiConfig.assetUrl(stored),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => const _AvatarPlaceholder(),
      );
    }
    return const _AvatarPlaceholder();
  }

  Widget _streetRow(String Function(String) tr) {
    return Row(
      children: [
        Expanded(child: _buildField(tr('profile_street'), _streetCtrl)),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: _showMapPicker,
          child: Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: kBrandYellow,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.location_on, color: Colors.white, size: 22),
          ),
        ),
      ],
    );
  }

  /// Birthday as three white dropdowns: day / month / year.
  Widget _birthdayRow(String Function(String) tr) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(tr('profile_birthday'), style: _labelStyle),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              flex: 3,
              child: _dropdown<int>(
                value: _day,
                hint: tr('profile_day'),
                items: List.generate(
                  31,
                  (i) =>
                      DropdownMenuItem(value: i + 1, child: Text('${i + 1}')),
                ),
                onChanged: (v) => setState(() => _day = v),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 5,
              child: _dropdown<int>(
                value: _month,
                hint: tr('profile_month'),
                items: List.generate(
                  12,
                  (i) => DropdownMenuItem(
                    value: i + 1,
                    child: Text(tr('month_${i + 1}')),
                  ),
                ),
                onChanged: (v) => setState(() => _month = v),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(flex: 4, child: _yearField()),
          ],
        ),
      ],
    );
  }

  Widget _yearField() {
    return TextField(
      controller: _yearCtrl,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(
        hintText: '1990',
        hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
        filled: true,
        fillColor: AppColors.white,
        border: _fieldBorder,
        enabledBorder: _fieldBorder,
        focusedBorder: _focusedBorder,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
      ),
    );
  }

  Widget _dropdown<T>({
    required T? value,
    required String hint,
    required List<DropdownMenuItem<T>> items,
    required ValueChanged<T?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          hint: Text(
            hint,
            style: const TextStyle(color: AppColors.textHint, fontSize: 14),
          ),
          items: items,
          onChanged: onChanged,
        ),
      ),
    );
  }

  Widget _saveBar(String Function(String) tr) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      decoration: BoxDecoration(
        color: kPageBackground,
        boxShadow: [
          BoxShadow(
            color: AppColors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: GestureDetector(
        onTap: _saving ? null : _save,
        child: Container(
          width: double.infinity,
          height: 50,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: _saving ? const Color(0xFFE5E7EB) : Colors.black,
            borderRadius: BorderRadius.circular(12),
          ),
          child: _saving
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(
                  tr('profile_save_changes'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
        ),
      ),
    );
  }

  static final _labelStyle = const TextStyle(
    fontSize: 12,
    color: AppColors.textHint,
  );

  static final _fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide.none,
  );

  static final _focusedBorder = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: AppColors.accent, width: 1.5),
  );

  Widget _buildField(
    String label,
    TextEditingController ctrl, {
    TextInputType? keyboardType,
    int maxLines = 1,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: _labelStyle),
        const SizedBox(height: 6),
        TextField(
          controller: ctrl,
          keyboardType: keyboardType,
          maxLines: maxLines,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: AppColors.textHint, fontSize: 14),
            filled: true,
            fillColor: AppColors.white,
            border: _fieldBorder,
            enabledBorder: _fieldBorder,
            focusedBorder: _focusedBorder,
            errorStyle: const TextStyle(color: AppColors.error, fontSize: 12),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
        ),
      ],
    );
  }
}

/// Empty avatar: a person glyph on a soft background.
class _AvatarPlaceholder extends StatelessWidget {
  const _AvatarPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.white,
      alignment: Alignment.center,
      child: const Icon(Icons.person, size: 44, color: AppColors.accent),
    );
  }
}
