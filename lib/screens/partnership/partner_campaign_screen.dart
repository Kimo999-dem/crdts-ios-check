import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../services/partnership_page_service.dart';
import '../discover/store_detail/widgets/store_design.dart';
import '../wallet/gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import 'partnership_widgets.dart';

/// «تفاصيل الحملة»: the campaign's banner, how the reward is earned in three steps, what to know before ordering, and the
/// button that takes the customer to the buying store.
class PartnerCampaignScreen extends StatefulWidget {
  final String campaignId;

  /// What the partnership page already knew (shown at once); the full card (branches, share link) replaces it.
  final PartnerCampaignCard? initial;

  /// Replace the request and the app's own actions (tests).
  final Future<PartnerCampaignCard?> Function(String id)? loader;
  final Future<void> Function(PartnerStoreRef store)? openStore;
  final Future<void> Function(String text, String url)? share;

  const PartnerCampaignScreen({
    super.key,
    required this.campaignId,
    this.initial,
    this.loader,
    this.openStore,
    this.share,
  });

  @override
  State<PartnerCampaignScreen> createState() => _PartnerCampaignScreenState();
}

class _PartnerCampaignScreenState extends State<PartnerCampaignScreen> {
  PartnerCampaignCard? _card;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _card = widget.initial;
    _load();
  }

  Future<void> _load() async {
    final c = await (widget.loader ?? PartnershipPageService.fetchCampaign)(
      widget.campaignId,
    );
    if (!mounted) return;
    setState(() {
      _card = c ?? _card;
      _loading = false;
    });
  }

  void _open(PartnerStoreRef s) => widget.openStore != null
      ? widget.openStore!(s)
      : openPartnerStore(context, s);

  Future<void> _share() async {
    final c = _card;
    if (c == null || (c.shareUrl ?? '').isEmpty) return;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    await (widget.share ?? sharePartnerLink)(
      partnerCardTitle(c, isAr),
      c.shareUrl!,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final c = _card;
    return Scaffold(
      backgroundColor: StoreDesign.page,
      appBar: giftCardAppBar(
        context,
        isAr ? 'تفاصيل الحملة' : 'Campaign details',
      ),
      body: c == null && _loading
          ? const SkeletonDetail(heroHeight: 220)
          : c == null
          ? Center(
              child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(
                        isAr
                            ? 'الحملة دي مش متاحة دلوقتي'
                            : 'This campaign is not available right now',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: StoreDesign.muted),
                      ),
                    ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
              children: [
                _Banner(card: c),
                const SizedBox(height: 12),
                PartnerStoreCards(stores: [c.from, c.to], onOpen: _open),
                const SizedBox(height: 24),
                Text(
                  isAr
                      ? (c.isGift ? 'إزاي تكسب الهدية؟' : 'إزاي تكسب المكافأة؟')
                      : 'How do you earn it?',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: StoreDesign.ink,
                  ),
                ),
                const SizedBox(height: 12),
                _Steps(steps: partnerCampaignSteps(c, isAr)),
                const SizedBox(height: 24),
                Text(
                  isAr ? 'قبل ما تطلب' : 'Before you order',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: StoreDesign.ink,
                  ),
                ),
                const SizedBox(height: 12),
                _BeforeYouOrder(card: c),
                const SizedBox(height: 18),
                SizedBox(
                  height: 56,
                  child: ElevatedButton.icon(
                    key: const Key('partner-order-cta'),
                    onPressed: () => _open(c.from),
                    icon: const Icon(Icons.shopping_bag_outlined, size: 20),
                    label: Text(
                      isAr
                          ? 'اطلب من ${c.from.name}'
                          : 'Order from ${c.from.name}',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: StoreDesign.ink,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  isAr
                      ? 'افتح الحملة في التطبيق أو حمّل كريدتس'
                      : 'Open the campaign in the app or download Crdts',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: StoreDesign.ink,
                  ),
                ),
                const SizedBox(height: 10),
                GestureDetector(
                  key: const Key('partner-share-campaign'),
                  onTap: _share,
                  behavior: HitTestBehavior.opaque,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.ios_share_rounded,
                        size: 16,
                        color: StoreDesign.muted,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        isAr ? 'مشاركة رابط الحملة' : 'Share the campaign link',
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: StoreDesign.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _Banner extends StatelessWidget {
  final PartnerCampaignCard card;
  const _Banner({required this.card});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    // The campaign's banner (set from the dashboard) is the top of its page: just the picture, no words on it.
    if ((card.bannerUrl ?? '').isNotEmpty) {
      return ClipRRect(
        key: const Key('partner-campaign-banner'),
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 190,
          width: double.infinity,
          child: PartnerPicture(
            url: card.bannerUrl,
            fallback: const ColoredBox(color: StoreDesign.yellow),
          ),
        ),
      );
    }
    return Container(
      key: const Key('partner-campaign-banner'),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: StoreDesign.yellow,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  partnerCampaignKicker(card, isAr),
                  key: const Key('partner-campaign-kicker'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: StoreDesign.ink,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  partnerCampaignHeroTitle(card, isAr),
                  key: const Key('partner-campaign-title'),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    color: StoreDesign.ink,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  partnerCampaignSubline(card, isAr),
                  key: const Key('partner-campaign-subline'),
                  style: const TextStyle(fontSize: 12, color: StoreDesign.sub),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            width: 120,
            height: 120,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: PartnerPicture(
                url: card.bannerUrl,
                fallback: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.5),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    card.isGift
                        ? Icons.card_giftcard_rounded
                        : Icons.local_offer_rounded,
                    size: 54,
                    color: StoreDesign.ink,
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

class _Steps extends StatelessWidget {
  final List<(String, String)> steps;
  const _Steps({required this.steps});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: StoreDesign.line),
      ),
      child: Column(
        children: [
          for (var i = 0; i < steps.length; i++)
            IntrinsicHeight(
              key: Key('partner-step-${i + 1}'),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: const BoxDecoration(
                          color: StoreDesign.cream,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          Localizations.localeOf(context).languageCode == 'ar'
                              ? ['١', '٢', '٣', '٤', '٥'][i]
                              : '${i + 1}',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: StoreDesign.brown,
                          ),
                        ),
                      ),
                      if (i < steps.length - 1)
                        Expanded(
                          child: Container(width: 2, color: StoreDesign.cream),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        bottom: i < steps.length - 1 ? 16 : 0,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            steps[i].$1,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                              color: StoreDesign.ink,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            steps[i].$2,
                            style: const TextStyle(
                              fontSize: 12,
                              color: StoreDesign.muted,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _BeforeYouOrder extends StatelessWidget {
  final PartnerCampaignCard card;
  const _BeforeYouOrder({required this.card});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final rows = partnerBeforeYouOrder(card, isAr);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: StoreDesign.line),
      ),
      child: Column(
        children: [
          for (final r in rows)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    r.$1,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: StoreDesign.muted,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      r.$2,
                      textAlign: TextAlign.end,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: StoreDesign.ink,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          const Divider(height: 1, color: StoreDesign.hairline),
          Material(
            type: MaterialType.transparency,
            child: Theme(
              data: Theme.of(
                context,
              ).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                key: const Key('partner-terms'),
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(bottom: 12),
                title: Text(
                  isAr ? 'كل الشروط والأحكام' : 'All terms and conditions',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: StoreDesign.ink,
                  ),
                ),
                children: [
                  for (final t in partnerTermsList(card, isAr))
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            '•  ',
                            style: TextStyle(color: StoreDesign.muted),
                          ),
                          Expanded(
                            child: Text(
                              t,
                              style: const TextStyle(
                                fontSize: 12,
                                color: StoreDesign.sub,
                                height: 1.45,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
