import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../main_widgets/themes/themes.dart';
import '../../config/api_config.dart';
import '../../config/token_storage.dart';
import '../../services/profile_service.dart';
import '../../l10n/locale_provider.dart';
import '../../l10n/app_localizations.dart';
import '../../screens/orders/orders_screen.dart';
import '../../screens/profile/my_points_screen.dart';

class ProfileTabScreen extends StatefulWidget {
  const ProfileTabScreen({super.key});

  @override
  State<ProfileTabScreen> createState() => _ProfileTabScreenState();
}

class _ProfileTabScreenState extends State<ProfileTabScreen> {
  Map<String, dynamic>? _profile;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    try {
      final data = await ProfileService.getProfile();
      if (!mounted) return;
      if (data == null) {
        Navigator.of(context).pushReplacementNamed('/auth');
        return;
      }
      setState(() {
        _profile = data;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _logout() async {
    await clearToken();
    if (!mounted) return;
    Navigator.of(context).pushReplacementNamed('/auth');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: _loading
          ? const SkeletonProfile()
          : _profile == null
          ? const Center(child: Text('Failed to load profile'))
          : Padding(
              padding: const EdgeInsets.fromLTRB(24, 60, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: AppColors.inputBorder,
                        backgroundImage: _profile!['avatar_url'] != null
                            ? NetworkImage(
                                ApiConfig.assetUrl(
                                  _profile!['avatar_url'] as String,
                                ),
                              )
                            : null,
                        child: _profile!['avatar_url'] == null
                            ? const Icon(
                                Icons.person,
                                size: 36,
                                color: AppColors.textHint,
                              )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _profile!['name'] ?? '',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _profile!['email'] ?? '',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.logout, color: AppColors.error),
                        onPressed: _logout,
                      ),
                    ],
                  ),
                  const SizedBox(height: 32),
                  Row(
                    children: [
                      Icon(
                        Icons.stars,
                        color: AppColors.buttonPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_profile!['points_balance'] ?? 0} Points',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.monetization_on,
                        color: AppColors.buttonPrimary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${_profile!['cashback_balance'] ?? 0} Cashback',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  _ProfileRow(
                    icon: Icons.receipt_long_outlined,
                    label: AppLocalizations.of(context).tr('my_orders_title'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const OrdersScreen()),
                    ),
                  ),
                  const SizedBox(height: 10),
                  _ProfileRow(
                    icon: Icons.stars_rounded,
                    label: AppLocalizations.of(context).tr('my_points_title'),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const MyPointsScreen()),
                    ),
                  ),
                  const Spacer(),
                  Center(
                    child: ValueListenableBuilder<Locale>(
                      valueListenable: localeNotifier,
                      builder: (context, locale, _) {
                        return GestureDetector(
                          onTap: toggleLocale,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              border: Border.all(color: AppColors.inputBorder),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              locale.languageCode == 'ar' ? 'English' : 'عربي',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ProfileRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.divider),
          ),
          child: Row(
            children: [
              Icon(icon, size: 20, color: AppColors.buttonPrimary),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
