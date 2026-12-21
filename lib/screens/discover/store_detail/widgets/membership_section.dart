import 'package:flutter/material.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/membership_plan_service.dart';
import '../../../../services/membership_subscription_service.dart';
import '../membership/membership_plans_page.dart';
import 'store_design.dart';

/// «اشتراكات المتجر / خطط العضوية»: the white membership pill of the store page.
/// Opens the plans page; with a live or pending subscription the second line
/// says so instead. A store with no plans (and no subscription of this customer) has no pill at all.
class MembershipSection extends StatefulWidget {
  final String businessId;
  final String storeName;
  final String? storeLogo;

  /// Replaces the request for the store's plans (tests).
  final Future<List<MembershipPlanItem>> Function(String businessId)?
  plansLoader;

  const MembershipSection({
    super.key,
    required this.businessId,
    this.storeName = '',
    this.storeLogo,
    this.plansLoader,
  });

  @override
  State<MembershipSection> createState() => _MembershipSectionState();
}

class _MembershipSectionState extends State<MembershipSection> {
  String? _subStatus;
  String? _subPlanName;
  // Hidden until the store's plans are known; stays hidden when it has none.
  bool _plansKnown = false;
  bool _hasPlans = false;

  @override
  void initState() {
    super.initState();
    _loadPlans();
    _loadStatus();
  }

  Future<void> _loadPlans() async {
    List<MembershipPlanItem> plans = const [];
    try {
      plans =
          await (widget.plansLoader ?? MembershipPlanService.fetchByBusiness)(
            widget.businessId,
          );
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _plansKnown = true;
      _hasPlans = plans.isNotEmpty;
    });
  }

  Future<void> _loadStatus() async {
    try {
      final mine = await MembershipSubscriptionService.fetchMine(
        businessId: widget.businessId,
      );
      if (!mounted) return;
      int priority(MySubscriptionItem s) {
        if (s.status == 'active') return 2;
        if (s.status == 'pending') return 1;
        return 0;
      }

      MySubscriptionItem? best;
      for (final s in mine) {
        if (best == null || priority(s) > priority(best)) best = s;
      }
      if (best != null) {
        final sub = best;
        setState(() {
          _subStatus = sub.status;
          _subPlanName = sub.planName;
        });
      }
    } catch (_) {
      // best-effort: leave the pill in its default state
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final isSubbed = _subStatus == 'active' || _subStatus == 'pending';
    // No plans at this store: no pill (and no gap). A customer already subscribed still sees theirs.
    if (!isSubbed && (!_plansKnown || !_hasPlans))
      return const SizedBox.shrink();
    final String subtitle;
    if (_subStatus == 'active') {
      subtitle = _subPlanName != null && _subPlanName!.isNotEmpty
          ? '${t.tr('membership_status_active')} • $_subPlanName'
          : t.tr('membership_status_active');
    } else if (_subStatus == 'pending') {
      subtitle = t.tr('membership_status_pending');
    } else {
      subtitle = isAr ? 'خطط العضوية' : 'Membership plans';
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: GestureDetector(
        key: const Key('store-membership'),
        behavior: HitTestBehavior.opaque,
        onTap: _openPlansSheet,
        child: Container(
          height: 38,
          padding: const EdgeInsetsDirectional.only(start: 8, end: 10),
          decoration: StoreDesign.card(radius: 19),
          child: Row(
            children: [
              Image.asset(
                'assets/pics/cashback.png',
                width: 26,
                height: 26,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 8),
              Text(
                t.tr('store_subscriptions'),
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: StoreDesign.ink,
                ),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: isSubbed ? FontWeight.w700 : FontWeight.w400,
                    color: StoreDesign.sub2,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_left, size: 16, color: StoreDesign.ink),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens the plans as a full page (Figma «العضويات»).
  Future<void> _openPlansSheet() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MembershipPlansPage(
          businessId: widget.businessId,
          storeName: widget.storeName,
          storeLogo: widget.storeLogo,
        ),
      ),
    );
    _loadStatus();
  }
}
