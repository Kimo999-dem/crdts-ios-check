import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../config/api_config.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/branch_service.dart';
import '../../../../services/store_service.dart';
import 'store_reward_card.dart';
import '../../../../main_widgets/app_toast.dart';

/// Store contact as a full page (it used to be a bottom sheet): every row
/// opens the matching app, and the store's branches come from the database.
class StoreContactScreen extends StatefulWidget {
  final StoreItem store;

  const StoreContactScreen({super.key, required this.store});

  @override
  State<StoreContactScreen> createState() => _StoreContactScreenState();
}

class _StoreContactScreenState extends State<StoreContactScreen> {
  List<Map<String, dynamic>> _branches = [];
  bool _loadingBranches = true;

  @override
  void initState() {
    super.initState();
    _loadBranches();
  }

  Future<void> _loadBranches() async {
    try {
      final b = await BranchService.fetchForBusiness(widget.store.id);
      if (mounted) setState(() => _branches = b);
    } catch (_) {
      // Branches are optional here.
    } finally {
      if (mounted) setState(() => _loadingBranches = false);
    }
  }

  static bool _notEmpty(String? s) => s != null && s.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final store = widget.store;

    const waGreen = Color(0xFF25D366);
    final rows = <_ContactRow>[
      if (_notEmpty(store.phone))
        _ContactRow(
          const Icon(Icons.phone_rounded, size: 20, color: waGreen),
          t.tr('store_contact_phone'),
          store.phone!,
          () => _launch('tel:${store.phone}'),
        ),
      if (_notEmpty(store.whatsapp))
        _ContactRow(
          const FaIcon(FontAwesomeIcons.whatsapp, size: 20, color: waGreen),
          t.tr('store_contact_whatsapp'),
          store.whatsapp!,
          () => _launch('https://wa.me/${_digits(store.whatsapp!)}'),
        ),
      if (_notEmpty(store.email))
        _ContactRow(
          const FaIcon(
            FontAwesomeIcons.solidEnvelope,
            size: 20,
            color: Color(0xFFEA4335),
          ),
          t.tr('store_contact_email'),
          store.email!,
          () => _launch('mailto:${store.email}'),
        ),
      if (_notEmpty(store.website))
        _ContactRow(
          const FaIcon(
            FontAwesomeIcons.globe,
            size: 20,
            color: Color(0xFF1A73E8),
          ),
          t.tr('store_contact_website'),
          store.website!,
          () => _launch(_site(store.website!)),
        ),
      if (_notEmpty(store.instagram))
        _ContactRow(
          const FaIcon(
            FontAwesomeIcons.instagram,
            size: 20,
            color: Color(0xFFE1306C),
          ),
          t.tr('store_contact_instagram'),
          '@${store.instagram}',
          () => _launch('https://instagram.com/${store.instagram}'),
        ),
      if (_notEmpty(store.twitter))
        _ContactRow(
          const FaIcon(
            FontAwesomeIcons.xTwitter,
            size: 20,
            color: Color(0xFF111111),
          ),
          t.tr('store_contact_twitter'),
          '@${store.twitter}',
          () => _launch('https://x.com/${store.twitter}'),
        ),
    ];

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        child: Column(
          children: [
            _appBar(t, isAr),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                children: [
                  _storeCard(),
                  const SizedBox(height: 18),
                  if (rows.isEmpty && _branches.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Center(
                        child: Text(
                          t.tr('store_contact_none'),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textHint,
                          ),
                        ),
                      ),
                    )
                  else ...[
                    ...rows.map((r) => _contactCard(context, t, r)),
                    if (_notEmpty(store.address)) ...[
                      const SizedBox(height: 4),
                      _addressCard(t, store.address!, store.city),
                    ],
                    const SizedBox(height: 4),
                    _branchesSection(t),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _appBar(AppLocalizations t, bool isAr) {
    return Padding(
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
              t.tr('store_contact_title'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _storeCard() {
    final store = widget.store;
    final logo = store.logoUrl;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 52,
              height: 52,
              child: (logo != null && logo.isNotEmpty)
                  ? Image.network(
                      ApiConfig.assetUrl(logo),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _logoFallback(),
                    )
                  : _logoFallback(),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  store.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (_notEmpty(store.category)) ...[
                  const SizedBox(height: 4),
                  Text(
                    store.category!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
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

  Widget _logoFallback() {
    return Container(
      color: kBrandYellow.withValues(alpha: 0.18),
      alignment: Alignment.center,
      child: const Icon(Icons.storefront, size: 24, color: AppColors.accent),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: AppColors.black.withValues(alpha: 0.05),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _contactCard(BuildContext context, AppLocalizations t, _ContactRow r) {
    return GestureDetector(
      onTap: r.onTap,
      onLongPress: () {
        Clipboard.setData(ClipboardData(text: r.value));
        AppToast.snack(
          context,
          SnackBar(
            content: Text(t.tr('store_contact_copied')),
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.success,
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kBrandYellow.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: r.icon,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    r.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: AppColors.textHint,
            ),
          ],
        ),
      ),
    );
  }

  Widget _addressCard(AppLocalizations t, String address, String? city) {
    final full = _notEmpty(city) ? '$address • $city' : address;
    return GestureDetector(
      onTap: () => _openMap(full),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kBrandYellow.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.location_on,
                size: 20,
                color: Color(0xFFEA4335),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.tr('store_contact_address'),
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textHint,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    full,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.directions, size: 18, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  Widget _branchesSection(AppLocalizations t) {
    if (_loadingBranches) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: SkeletonSection(lines: 2),
      );
    }
    if (_branches.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 10),
        Text(
          t.tr('product_available_branches'),
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        ..._branches.map(_branchCard),
      ],
    );
  }

  Widget _branchCard(Map<String, dynamic> b) {
    final name = (b['name'] ?? b['branch_name'] ?? '').toString();
    final address = (b['address'] ?? '').toString();
    final phone = (b['phone'] ?? '').toString();
    final target = address.isNotEmpty ? '$name $address' : name;
    return GestureDetector(
      onTap: () => _openMap(target),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: _cardDecoration(),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: kBrandYellow.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.storefront,
                size: 20,
                color: AppColors.accent,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if (address.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      address,
                      maxLines: 2,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                  if (phone.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      phone,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const Icon(Icons.directions, size: 18, color: AppColors.textHint),
          ],
        ),
      ),
    );
  }

  String _digits(String s) => s.replaceAll(RegExp(r'[^0-9]'), '');

  String _site(String raw) {
    final s = raw.startsWith('http') ? raw : 'https://$raw';
    return s;
  }

  Future<void> _launch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openMap(String query) async {
    final uri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(query)}',
    );
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}

class _ContactRow {
  final Widget icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _ContactRow(this.icon, this.label, this.value, this.onTap);
}
