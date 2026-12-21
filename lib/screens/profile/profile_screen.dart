import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/services.dart';
import 'dart:convert';
import 'package:intl/intl.dart' as intl;
import 'package:shared_preferences/shared_preferences.dart';
import '../../main_widgets/themes/themes.dart';
import '../../config/api_config.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/locale_provider.dart';
import '../../config/token_storage.dart';
import '../../services/socket_service.dart';
import '../../services/profile_service.dart';
import '../../services/wallet_service.dart';
import '../../services/order_service.dart';
import '../../services/notification_store.dart';
import '../wallet/rewards/rewards_screen.dart';
import '../wallet/vouchers/vouchers_screen.dart';
import '../wallet/points/points_screen.dart';
import '../wallet/gift_cards/gift_cards_screen.dart';
import '../orders/orders_screen.dart';
import '../wallet/loyalty_tiers/loyalty_tiers_screen.dart';
import 'widgets/profile_account_card.dart';
import 'addresses_screen.dart';
import 'loyalty_section.dart';
import 'widgets/profile_completion.dart';
import 'widgets/profile_edit_screen.dart';
import '../../main_widgets/app_toast.dart';
import '../legal/legal.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool get _isAr => Localizations.localeOf(context).languageCode == 'ar';

  Map<String, dynamic>? _profile;
  Map<String, dynamic> _summary = {};
  List<Map<String, dynamic>> _tiers = [];
  Map<String, dynamic>? _completion;
  double _giftCardBalance = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _fetchAll();
  }

  Future<void> _fetchAll() async {
    try {
      final results = await Future.wait([
        ProfileService.getProfile(),
        WalletService.summary(),
        WalletService.loyaltyTiers(),
        WalletService.giftCards(),
        // The completion card is a bonus — a failure must not break the page.
        ProfileService.getProfileCompletion().catchError((_) => null),
      ]);
      if (!mounted) return;
      final giftCards = results[3] as List<Map<String, dynamic>>;
      var completion = results[4] as Map<String, dynamic>?;
      if (completion != null && !await _shouldShowCompletion(completion)) {
        completion = null;
      }
      if (!mounted) return;
      setState(() {
        _profile = results[0] as Map<String, dynamic>?;
        _summary = results[1] as Map<String, dynamic>;
        _tiers = results[2] as List<Map<String, dynamic>>;
        _completion = completion;
        _giftCardBalance = giftCards.fold(0.0, (sum, gc) {
          final redeemed = WalletService.toInt(gc['is_redeemed']);
          return redeemed == 1
              ? sum
              : sum + WalletService.toDouble(gc['remaining_value']);
        });
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  /// An unfinished profile always shows the card. A finished one shows the
  /// «تم إكمال بروفايلك» state exactly once per account, then never again.
  Future<bool> _shouldShowCompletion(Map<String, dynamic> completion) async {
    final percent = (completion['percent'] as num?)?.toInt() ?? 0;
    if (percent < 100) return true;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'profile_complete_seen_${await getUserId() ?? ''}';
      if (prefs.getBool(key) == true) return false;
      await prefs.setBool(key, true);
    } catch (_) {}
    return true;
  }

  Map<String, dynamic>? get _tierEntry =>
      _tiers.isNotEmpty ? _tiers.first : null;

  Future<void> _handleEdit() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => ProfileEditScreen(profile: _profile)),
    );
    if (result == true) _fetchAll();
  }

  Future<void> _handleShare() async {
    final code = _profile?['referral_code']?.toString() ?? '';
    if (code.isEmpty) return;
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    final tr = AppLocalizations.of(context).tr;
    AppToast.snack(context, SnackBar(content: Text(tr('profile_code_copied'))));
  }

  void _openAddresses() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const AddressesScreen()));
  }

  Future<void> _handleLogout() async {
    final tr = AppLocalizations.of(context).tr;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(tr('profile_logout')),
        content: Text(tr('profile_logout_confirm')),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(tr('profile_logout_cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              tr('profile_logout'),
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    await clearToken();
    await NotificationStore.instance.clear();
    SocketService.disconnect();
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
  }

  void _openRewards() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const RewardsWalletScreen()));
  }

  Future<void> _openVouchers() async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const VouchersScreen()));
    if (mounted) await _fetchAll();
  }

  void _openPoints() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const PointsScreen()));
  }

  void _openGiftCards() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const GiftCardsScreen()));
  }

  void _openLoyaltyTiers() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const LoyaltyTiersScreen()));
  }

  void _openOrders() {
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => const OrdersScreen()));
  }

  void _openActivitySheet() {
    final tr = AppLocalizations.of(context).tr;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final dateFmt = intl.DateFormat(
      isAr ? 'd MMMM yyyy' : 'd MMM yyyy',
      isAr ? 'ar' : 'en',
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.55,
        minChildSize: 0.3,
        maxChildSize: 0.92,
        expand: false,
        builder: (context, scrollController) => Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.inputBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.history,
                        size: 18,
                        color: AppColors.accent,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr('profile_activity_log'),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1, color: AppColors.divider),
              Expanded(
                child: FutureBuilder<List<PointTransactionItem>>(
                  future: OrderService.getMyTransactions(),
                  builder: (context, snap) {
                    if (snap.connectionState != ConnectionState.done) {
                      return const SkeletonList(count: 5, leading: 40, roundLeading: true);
                    }
                    final items = (snap.data ?? [])
                        .where((t) => t.pointsEarned > 0)
                        .toList();
                    if (items.isEmpty) {
                      return Center(
                        child: Text(
                          tr('profile_no_activity'),
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textHint,
                          ),
                        ),
                      );
                    }
                    return ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                      itemCount: items.length,
                      separatorBuilder: (context, i) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, i) {
                        final t = items[i];
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: AppColors.backgroundLight,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.inputBorder),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: AppColors.accent.withValues(
                                    alpha: 0.12,
                                  ),
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.toll,
                                  size: 18,
                                  color: AppColors.accent,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      t.businessName?.isNotEmpty == true
                                          ? t.businessName!
                                          : (t.description ?? ''),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      dateFmt.format(t.createdAt),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppColors.textHint,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '+${t.pointsEarned} ${tr('profile_points_unit')}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.success,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<String> _parsePerks(dynamic raw) {
    if (raw == null) return [];
    if (raw is List) return raw.map((e) => e.toString()).toList();
    try {
      final decoded = jsonDecode(raw.toString());
      if (decoded is List) return decoded.map((e) => e.toString()).toList();
    } catch (_) {}
    final s = raw.toString().trim();
    return s.isEmpty ? [] : [s];
  }

  void _showNextTierPerks() {
    final entry = _tierEntry;
    final next = entry?['next_tier'];
    if (next == null) return;
    final tr = AppLocalizations.of(context).tr;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final name =
        (isAr
                ? (next['name_ar'] ?? next['name'])
                : (next['name'] ?? next['name_ar']))
            ?.toString() ??
        '';
    final minPoints = WalletService.toInt(next['min_points']);
    final discount = WalletService.toDouble(next['discount_percentage']);
    final perks = _parsePerks(next['perks']);
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.inputBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.workspace_premium,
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
                          tr('profile_next_tier_perks'),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.toll,
                          size: 14,
                          color: AppColors.accent,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '$minPoints ${tr('profile_points_unit')}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.accent,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (discount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.percent,
                            size: 14,
                            color: AppColors.accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '${tr('profile_tier_discount')} ${discount.toStringAsFixed(0)}%',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.accent,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (perks.isEmpty)
                Text(
                  tr('profile_no_perks'),
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textHint,
                  ),
                )
              else
                ...perks.map(
                  (p) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.check_circle,
                          size: 18,
                          color: AppColors.success,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            p,
                            style: const TextStyle(
                              fontSize: 13,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _showInfoSheet() {
    final tr = AppLocalizations.of(context).tr;
    final p = _profile ?? <String, dynamic>{};
    final name = p['name']?.toString() ?? '';
    final phone = p['phone']?.toString() ?? '';
    final email = p['email']?.toString() ?? '';
    final bio = p['bio']?.toString() ?? '';
    final birthday = p['birthday']?.toString() ?? '';
    final street = p['street']?.toString() ?? '';
    final house = p['house_number']?.toString() ?? '';
    final gov = p['governorate']?.toString() ?? '';
    final country = p['country']?.toString() ?? '';
    final addressParts = [
      street,
      house,
      gov,
      country,
    ].where((e) => e.trim().isNotEmpty).join(', ');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            20,
            12,
            20,
            MediaQuery.of(context).padding.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.inputBorder,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  tr('profile_my_info'),
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              _infoRow(tr('profile_name'), name),
              _infoRow(tr('profile_phone'), phone),
              if (email.trim().isNotEmpty) _infoRow(tr('profile_email'), email),
              if (birthday.trim().isNotEmpty)
                _infoRow(tr('profile_birthday'), birthday.split('T').first),
              if (addressParts.isNotEmpty)
                _infoRow(tr('profile_address'), addressParts),
              if (bio.trim().isNotEmpty) _infoRow(tr('profile_bio'), bio),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: AppColors.textHint),
          ),
          const SizedBox(height: 4),
          Text(
            value.trim().isEmpty ? '—' : value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeleton() {
    return const SkeletonProfile();
  }

  @override
  Widget build(BuildContext context) {
    final tr = AppLocalizations.of(context).tr;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        // the bar floats over the page: content runs beneath it
        bottom: false,
        child: _loading
            ? _buildSkeleton()
            : SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(20, 8, 20, 24 + MediaQuery.paddingOf(context).bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _UserCard(
                      profile: _profile,
                      onEdit: _handleEdit,
                      onShare: _handleShare,
                    ),
                    const SizedBox(height: 20),
                    ProfileAccountCard(
                      rewards: WalletService.toInt(_summary['rewards']),
                      vouchers: WalletService.toInt(_summary['vouchers']),
                      giftCards: WalletService.toInt(
                        _summary['gift_cards_owned'] ?? _summary['gift_cards'],
                      ),
                    ),
                    if (_completion != null) ...[
                      const SizedBox(height: 20),
                      ProfileCompletion(
                        completion: _completion,
                        onEditProfile: _handleEdit,
                      ),
                    ],
                    const SizedBox(height: 20),
                    ProfileLoyaltySection(
                      tr: tr,
                      giftCardBalance:
                          '${_giftCardBalance.toStringAsFixed(0)} ${tr('currency_short')}',
                      onRewards: _openRewards,
                      onSavedOffers: _openVouchers,
                      onExpiringPoints: _openPoints,
                      onTierPerks: _showNextTierPerks,
                      onStorePrograms: _openLoyaltyTiers,
                      onGiftCards: _openGiftCards,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      tr('profile_orders'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ProfileActionRow(
                      asset: 'assets/pics/bag.png',
                      title: tr('profile_my_orders'),
                      subtitle: tr('profile_my_orders_desc'),
                      onTap: _openOrders,
                    ),
                    ProfileActionRow(
                      asset: 'assets/pics/history.svg',
                      title: tr('profile_activity_log'),
                      subtitle: tr('profile_activity_log_desc'),
                      onTap: _openActivitySheet,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      tr('profile_account_menu'),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ProfileActionRow(
                      asset: 'assets/pics/info.svg',
                      title: tr('profile_my_info'),
                      subtitle: tr('profile_my_info_desc'),
                      onTap: _showInfoSheet,
                    ),
                    ProfileActionRow(
                      asset: 'assets/pics/address.svg',
                      title: tr('profile_addresses'),
                      subtitle: tr('profile_addresses_desc'),
                      onTap: _openAddresses,
                    ),
                    ValueListenableBuilder<Locale>(
                      valueListenable: localeNotifier,
                      builder: (context, locale, _) {
                        final isAr = locale.languageCode == 'ar';
                        return ProfileActionRow(
                          asset: 'assets/pics/lang.svg',
                          title: tr('profile_language'),
                          subtitle: isAr ? 'العربية' : 'English',
                          onTap: toggleLocale,
                        );
                      },
                    ),
                    ProfileActionRow(
                      asset: 'assets/pics/info.svg',
                      title: _isAr ? 'سياسة الخصوصية' : 'Privacy Policy',
                      subtitle: _isAr ? 'إزاي بنتعامل مع بياناتك' : 'How your data is handled',
                      onTap: () => openLegal(privacyUrl),
                    ),
                    ProfileActionRow(
                      asset: 'assets/pics/info.svg',
                      title: _isAr ? 'الشروط والأحكام' : 'Terms and conditions',
                      subtitle: _isAr ? 'شروط استخدام كريدتس' : 'The rules of using Crdts',
                      onTap: () => openLegal(termsUrl),
                    ),
                    ProfileActionRow(
                      asset: 'assets/pics/info.svg',
                      title: _isAr ? 'حذف الحساب' : 'Delete account',
                      subtitle: _isAr ? 'اطلب حذف حسابك وبياناتك' : 'Ask for your account and data to be deleted',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const DeleteAccountScreen()),
                      ),
                    ),
                    ProfileActionRow(
                      asset: 'assets/pics/logout.svg',
                      title: tr('profile_logout'),
                      titleColor: AppColors.error,
                      onTap: _handleLogout,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _UserCard extends StatelessWidget {
  final Map<String, dynamic>? profile;
  final VoidCallback onEdit;
  final VoidCallback onShare;

  const _UserCard({this.profile, required this.onEdit, required this.onShare});

  @override
  Widget build(BuildContext context) {
    final name = profile?['name']?.toString() ?? '';
    final avatarUrl = profile?['avatar_url']?.toString() ?? '';
    return Row(
      children: [
        CircleAvatar(
          radius: 26,
          backgroundColor: AppColors.inputBorder,
          backgroundImage: avatarUrl.isNotEmpty
              ? NetworkImage(ApiConfig.assetUrl(avatarUrl))
              : null,
          child: avatarUrl.isEmpty
              ? const Icon(Icons.person, size: 28, color: AppColors.textHint)
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 12),
        _CircleIconButton(icon: Icons.edit_outlined, onTap: onEdit),
        const SizedBox(width: 10),
        _CircleIconButton(icon: Icons.share_outlined, onTap: onShare),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleIconButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: AppColors.white,
          shape: BoxShape.circle,
          border: Border.all(color: AppColors.inputBorder),
        ),
        child: Icon(icon, size: 18, color: AppColors.textSecondary),
      ),
    );
  }
}
