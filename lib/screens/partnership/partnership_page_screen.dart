import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../services/partnership_page_service.dart';
import '../discover/store_detail/widgets/store_design.dart';
import '../wallet/gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import 'partner_campaign_screen.dart';
import 'partnership_widgets.dart';

/// «صفحة الشراكة»: the two stores, the partnership's banner, and one card per live campaign (its own image, label, title,
/// what to order, and a link to its page). The partnership's link opens it, and anyone can share it.
class PartnershipPageScreen extends StatefulWidget {
  /// The partnership's id or its handle («bazookaXsmoothie»).
  final String pairKey;

  /// Replace the requests and the app's own actions (tests).
  final Future<PartnershipPage?> Function(String key)? loader;
  final Future<PartnerCampaignCard?> Function(String id)? campaignLoader;
  final Future<void> Function(PartnerStoreRef store)? openStore;
  final Future<void> Function(String text, String url)? share;

  const PartnershipPageScreen({super.key, required this.pairKey, this.loader, this.campaignLoader, this.openStore, this.share});

  @override
  State<PartnershipPageScreen> createState() => _PartnershipPageScreenState();
}

class _PartnershipPageScreenState extends State<PartnershipPageScreen> {
  PartnershipPage? _page;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final page = await (widget.loader ?? PartnershipPageService.fetchPage)(widget.pairKey);
    if (!mounted) return;
    setState(() {
      _page = page;
      _loading = false;
    });
  }

  void _open(PartnerStoreRef s) => widget.openStore != null ? widget.openStore!(s) : openPartnerStore(context, s);

  Future<void> _share() async {
    final page = _page;
    if (page == null) return;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final text = isAr ? 'شراكة ${partnerHeroTitle(page)} على كريدتس' : '${partnerHeroTitle(page)}: a partnership on Crdts';
    await (widget.share ?? sharePartnerLink)(text, page.shareUrl);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final page = _page;
    return Scaffold(
      backgroundColor: StoreDesign.page,
      appBar: giftCardAppBar(context, isAr ? 'صفحة الشراكة' : 'Partnership'),
      body: _loading
          ? const SkeletonDetail(heroHeight: 180)
          : page == null
              ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(isAr ? 'الشراكة دي مش متاحة دلوقتي' : 'This partnership is not available right now', textAlign: TextAlign.center, style: const TextStyle(color: StoreDesign.muted))))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
                    children: [
                      _Hero(page: page),
                      const SizedBox(height: 12),
                      PartnerStoreCards(stores: page.stores, onOpen: _open),
                      const SizedBox(height: 22),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(child: Text(isAr ? 'حملات الشراكة' : 'Partnership campaigns', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: StoreDesign.ink))),
                          const SizedBox(width: 8),
                          Text(partnerCampaignsCount(page.campaigns.length, isAr), key: const Key('partner-campaigns-count'), style: const TextStyle(fontSize: 11, color: StoreDesign.muted)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (final c in page.campaigns) ...[
                        _CampaignCard(
                          card: c,
                          onTap: () => Navigator.of(context).push(MaterialPageRoute(
                            builder: (_) => PartnerCampaignScreen(campaignId: c.id, initial: c, loader: widget.campaignLoader, openStore: widget.openStore, share: widget.share),
                          )),
                        ),
                        const SizedBox(height: 12),
                      ],
                      const SizedBox(height: 4),
                      GestureDetector(
                        key: const Key('partner-share-page'),
                        onTap: _share,
                        child: Container(
                          height: 54,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: StoreDesign.hairline, borderRadius: BorderRadius.circular(16)),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.ios_share_rounded, size: 20, color: StoreDesign.ink),
                              const SizedBox(width: 10),
                              Text(isAr ? 'شارك صفحة الشراكة' : 'Share the partnership page', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: StoreDesign.ink)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}

class _Hero extends StatelessWidget {
  final PartnershipPage page;
  const _Hero({required this.page});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    // The partnership's banner (set from the dashboard) is the top of the page: just the picture.
    if ((page.bannerUrl ?? '').isNotEmpty) {
      return ClipRRect(
        key: const Key('partner-hero'),
        borderRadius: BorderRadius.circular(24),
        child: SizedBox(
          height: 190,
          width: double.infinity,
          child: PartnerPicture(key: const Key('partner-banner'), url: page.bannerUrl, fallback: const ColoredBox(color: StoreDesign.cream)),
        ),
      );
    }
    return Container(
      key: const Key('partner-hero'),
      clipBehavior: Clip.antiAlias,
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 16),
      decoration: BoxDecoration(color: StoreDesign.ink, borderRadius: BorderRadius.circular(24)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(isAr ? 'شراكات كريدتس' : 'Crdts partnerships', style: const TextStyle(color: StoreDesign.yellow, fontSize: 12, fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Text(partnerHeroTitle(page), key: const Key('partner-hero-title'), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, height: 1.25)),
                const SizedBox(height: 12),
                Text(isAr ? 'اطلب من براند، واتكافأ عند التاني.' : 'Order from one brand, get rewarded at the other.', style: TextStyle(color: Colors.white.withValues(alpha: 0.62), fontSize: 12)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 120,
            height: 124,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: PartnerPicture(
                key: const Key('partner-banner'),
                url: page.bannerUrl,
                fallback: Stack(
                  children: [
                    for (var i = 0; i < page.stores.length && i < 2; i++)
                      Positioned(
                        top: i == 0 ? 0 : 38,
                        left: i == 0 ? 0 : 34,
                        child: Transform.rotate(angle: i == 0 ? -0.2 : 0.16, child: PartnerLogo(url: page.stores[i].logoUrl, name: page.stores[i].name, size: 70)),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CampaignCard extends StatelessWidget {
  final PartnerCampaignCard card;
  final VoidCallback onTap;
  const _CampaignCard({required this.card, required this.onTap});

  static const _tints = [Color(0xFFEEF0DC), Color(0xFFFCE0D2), Color(0xFFE6ECFA), Color(0xFFF1E9FA)];

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final tint = _tints[(card.number - 1) % _tints.length];
    return GestureDetector(
      key: Key('partner-campaign-${card.id}'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22), border: Border.all(color: StoreDesign.line)),
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  width: 96,
                  height: 96,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(16)),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      PartnerPicture(url: card.imageUrl, fallback: Icon(card.isGift ? Icons.card_giftcard_rounded : Icons.percent_rounded, size: 40, color: StoreDesign.ink.withValues(alpha: 0.55))),
                      PositionedDirectional(top: 8, end: 10, child: Text(card.number.toString().padLeft(2, '0'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: StoreDesign.ink))),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(partnerCardLabel(card, isAr), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: StoreDesign.brown)),
                      const SizedBox(height: 4),
                      Text(partnerCardTitle(card, isAr), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w900, color: StoreDesign.ink, height: 1.3)),
                      const SizedBox(height: 4),
                      Text(partnerCardSubtitle(card, isAr), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: StoreDesign.muted)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Divider(height: 1, color: StoreDesign.hairline),
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 2),
              child: Row(
                children: [
                  const Icon(Icons.chevron_left_rounded, size: 20, color: StoreDesign.muted),
                  const Spacer(),
                  Text(partnerCardDetailsLink(card, isAr), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: StoreDesign.ink)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
