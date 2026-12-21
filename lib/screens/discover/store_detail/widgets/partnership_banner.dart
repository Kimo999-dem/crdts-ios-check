import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../config/api_config.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/partnership_service.dart';

class PartnershipBanner extends StatefulWidget {
  final String businessId;
  final String businessName;

  const PartnershipBanner({
    super.key,
    required this.businessId,
    required this.businessName,
  });

  @override
  State<PartnershipBanner> createState() => _PartnershipBannerState();
}

class _PartnershipBannerState extends State<PartnershipBanner>
    with SingleTickerProviderStateMixin {
  List<_BannerItem> _items = [];
  int _currentIndex = 0;
  Timer? _autoScrollTimer;
  late AnimationController _animController;
  late Animation<double> _fadeAnimation;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeInOut,
    );
    _animController.forward();
    _loadData();
  }

  @override
  void dispose() {
    _autoScrollTimer?.cancel();
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    try {
      final partnerships = await PartnershipService.fetchByBusiness(
        widget.businessId,
      );
      if (partnerships.isEmpty || !mounted) {
        setState(() => _isLoading = false);
        return;
      }

      final items = <_BannerItem>[];
      for (final p in partnerships) {
        final partner = p.partnerBusiness.id != widget.businessId
            ? p.partnerBusiness
            : p.business;

        final campaigns = await PartnershipService.fetchCampaigns(p.id);
        for (final c in campaigns) {
          items.add(_BannerItem(partnership: p, partner: partner, campaign: c));
        }
      }

      if (!mounted) return;
      setState(() {
        _items = items;
        _isLoading = false;
      });

      if (items.length > 1) {
        _startAutoScroll();
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startAutoScroll() {
    _autoScrollTimer?.cancel();
    _autoScrollTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (_items.isEmpty) return;
      _animController.reverse().then((_) {
        if (!mounted) return;
        setState(() {
          _currentIndex = (_currentIndex + 1) % _items.length;
        });
        _animController.forward();
      });
    });
  }

  IconData _rewardIcon(String type) {
    switch (type) {
      case 'points':
        return Icons.star_outline;
      case 'discount':
        return Icons.local_offer_outlined;
      case 'cashback':
        return Icons.account_balance_wallet_outlined;
      case 'voucher':
        return Icons.redeem_outlined;
      default:
        return Icons.card_giftcard_outlined;
    }
  }

  String _triggerLabel(String? condition, bool isAr) {
    if (condition == null) return '';
    final labels = {
      'first_purchase': isAr ? 'أول عملية شراء' : 'First Purchase',
      'min_order': isAr ? 'حد أدنى للطلب' : 'Min Order',
      'any_purchase': isAr ? 'أي عملية شراء' : 'Any Purchase',
      'visit_count': isAr ? 'عدد الزيارات' : 'Visits',
      'signup': isAr ? 'التسجيل' : 'Sign Up',
    };
    return labels[condition] ?? condition;
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _items.isEmpty) return const SizedBox.shrink();

    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final item = _items[_currentIndex];
    final partner = item.partner;
    final c = item.campaign;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: GestureDetector(
        onTap: partner.slug != null
            ? () {
                // Navigate to partner store
                // This would need a callback or navigation
              }
            : null,
        child: AnimatedBuilder(
          animation: _fadeAnimation,
          builder: (context, child) {
            return Opacity(opacity: _fadeAnimation.value, child: child);
          },
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.accent.withValues(alpha: 0.08),
                  AppColors.white,
                  AppColors.accent.withValues(alpha: 0.04),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.accent.withValues(alpha: 0.2),
                width: 1,
              ),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    // Partner logo
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.accent.withValues(alpha: 0.15),
                          width: 1.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.black.withValues(alpha: 0.04),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child:
                            partner.logoUrl != null &&
                                partner.logoUrl!.isNotEmpty
                            ? Image.network(
                                ApiConfig.assetUrl(partner.logoUrl!),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _partnerFallback(partner.name),
                              )
                            : _partnerFallback(partner.name),
                      ),
                    ),
                    const SizedBox(width: 12),
                    // Partner name + badge
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.handshake_outlined,
                                size: 14,
                                color: AppColors.accent,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  partner.name,
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.textPrimary,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            isAr ? 'شريك معتمد' : 'Verified Partner',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.accent,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    // Arrow button
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.accent.withValues(alpha: 0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        isAr
                            ? Icons.arrow_back_ios_new
                            : Icons.arrow_forward_ios,
                        size: 14,
                        color: AppColors.white,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Campaign title
                Text(
                  c.title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                // Reward badges
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _badge(
                      icon: _rewardIcon(c.rewardType),
                      label: c.rewardType == 'points'
                          ? '+${c.rewardValue.toInt()} ${isAr ? 'نقطة' : 'pts'}'
                          : c.rewardType == 'discount' ||
                                c.rewardType == 'cashback'
                          ? '${c.rewardValue.toInt()}%'
                          : '${c.rewardValue.toInt()}',
                      color: AppColors.accent,
                    ),
                    if (c.triggerCondition != null)
                      _badge(
                        icon: Icons.bolt_outlined,
                        label: _triggerLabel(c.triggerCondition, isAr),
                        color: AppColors.primary,
                      ),
                  ],
                ),
                if (c.description != null && c.description!.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    c.description!,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge({
    required IconData icon,
    required String label,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _partnerFallback(String name) {
    return Container(
      color: AppColors.accent.withValues(alpha: 0.1),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.accent,
        ),
      ),
    );
  }
}

class _BannerItem {
  final PartnershipItem partnership;
  final PartnershipBusiness partner;
  final PartnershipCampaign campaign;

  _BannerItem({
    required this.partnership,
    required this.partner,
    required this.campaign,
  });
}
