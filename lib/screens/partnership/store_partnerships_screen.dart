import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../services/partnership_page_service.dart';
import '../../shared/arabic_digits.dart';
import '../discover/store_detail/widgets/store_design.dart';
import '../wallet/gift_cards/gift_cards_screen.dart' show giftCardAppBar;
import 'partnership_page_screen.dart';
import 'partnership_widgets.dart';

/// «شراكات المتجر» (design 01-Brand-Partnerships): every partnership of the store the customer is looking at, one card each
/// (the partnership's banner, the two brands, what each campaign gives). A card opens that partnership's page.
class StorePartnershipsScreen extends StatefulWidget {
  final String businessId;
  final String storeName;

  /// Replace the request (tests).
  final Future<List<PartnershipPage>> Function(String businessId)? loader;

  /// Replace the request of the partnership page a card opens (tests).
  final Future<PartnershipPage?> Function(String key)? pageLoader;

  const StorePartnershipsScreen({super.key, required this.businessId, this.storeName = '', this.loader, this.pageLoader});

  @override
  State<StorePartnershipsScreen> createState() => _StorePartnershipsScreenState();
}

class _StorePartnershipsScreenState extends State<StorePartnershipsScreen> {
  List<PartnershipPage> _pages = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final list = await (widget.loader ?? PartnershipPageService.fetchStorePartnerships)(widget.businessId);
    if (!mounted) return;
    setState(() {
      _pages = list;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final campaigns = _pages.fold<int>(0, (s, p) => s + p.campaigns.length);
    final name = widget.storeName.trim();
    return Scaffold(
      backgroundColor: StoreDesign.page,
      appBar: giftCardAppBar(context, isAr ? 'شراكات المتجر' : 'Store partnerships'),
      body: _loading
          ? const SkeletonCards(count: 3, height: 160, header: true)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
                children: [
                  if (name.isNotEmpty)
                    Text(
                      isAr ? 'من متجر $name' : 'From $name',
                      key: const Key('store-partnerships-kicker'),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: StoreDesign.brown),
                    ),
                  const SizedBox(height: 6),
                  Text(
                    isAr ? 'مكافآتك عند شركائنا' : 'Your rewards at our partners',
                    key: const Key('store-partnerships-title'),
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: StoreDesign.ink, height: 1.2),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    isAr ? 'اختار الشريك وشوف إيه اللي ممكن تكسبه من طلبك.' : 'Pick a partner and see what you can earn from your order.',
                    style: const TextStyle(fontSize: 13.5, color: StoreDesign.muted, height: 1.4),
                  ),
                  const SizedBox(height: 22),
                  if (_pages.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 40),
                      child: Text(
                        isAr ? 'مفيش شراكات شغالة دلوقتي.' : 'No partnerships right now.',
                        key: const Key('store-partnerships-empty'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 14, color: StoreDesign.muted),
                      ),
                    )
                  else ...[
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Text(
                            isAr ? (name.isEmpty ? 'الشركاء' : 'شركاء $name') : (name.isEmpty ? 'Partners' : '$name partners'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900, color: StoreDesign.ink),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '${partnersCount(_pages.length, isAr)} / ${campaignsTotal(campaigns, isAr)}',
                          key: const Key('store-partnerships-count'),
                          style: const TextStyle(fontSize: 11, color: StoreDesign.muted),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    for (final p in _pages) ...[
                      _PartnershipCard(
                        page: p,
                        thisStoreId: widget.businessId,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => PartnershipPageScreen(pairKey: p.pairId, loader: widget.pageLoader)),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                  ],
                ],
              ),
            ),
    );
  }
}

/// «شريكان» / «٣ شركاء».
String partnersCount(int n, bool isAr) {
  if (isAr) return n == 1 ? 'شريك' : (n == 2 ? 'شريكان' : '${toArabicDigits('$n')} شركاء');
  return n == 1 ? '1 partner' : '$n partners';
}

/// «٣ حملات».
String campaignsTotal(int n, bool isAr) {
  if (isAr) return n == 1 ? 'حملة' : (n == 2 ? 'حملتان' : '${toArabicDigits('$n')} حملات');
  return n == 1 ? '1 campaign' : '$n campaigns';
}

/// «قهوة هدية من بُن، أو خصم على البيتزا من بيتزا كينج.»: what the partnership's campaigns give, in one line.
String partnershipSummary(PartnershipPage p, bool isAr) {
  final parts = <String>[];
  for (final c in p.campaigns) {
    final reward = partnerRewardPhrase(c, isAr);
    final on = c.scope.reward.isNotEmpty ? (isAr ? ' على ${c.scope.reward.join('، ')}' : ' on ${c.scope.reward.join(', ')}') : '';
    parts.add(c.isGift ? (isAr ? '$reward هدية من ${c.to.name}' : '$reward gift from ${c.to.name}') : (isAr ? '$reward$on من ${c.to.name}' : '$reward$on from ${c.to.name}'));
  }
  final seen = <String>{};
  final unique = [for (final x in parts) if (seen.add(x)) x];
  if (unique.isEmpty) return '';
  return '${unique.join(isAr ? '، أو ' : ', or ')}.';
}

class _PartnershipCard extends StatelessWidget {
  final PartnershipPage page;
  final String thisStoreId;
  final VoidCallback onTap;
  const _PartnershipCard({required this.page, required this.thisStoreId, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    // the brand to put on the card is the OTHER store of the pair
    final partner = page.stores.firstWhere((s) => s.id != thisStoreId, orElse: () => page.stores.isNotEmpty ? page.stores.first : const PartnerStoreRef(id: '', name: ''));
    return GestureDetector(
      key: Key('store-partnership-${page.pairId}'),
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: StoreDesign.line)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 140,
              width: double.infinity,
              child: PartnerPicture(
                key: Key('store-partnership-banner-${page.pairId}'),
                url: page.bannerUrl,
                fallback: Container(
                  color: StoreDesign.cream,
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [for (final s in page.stores.take(2)) Padding(padding: const EdgeInsets.symmetric(horizontal: 6), child: PartnerLogo(url: s.logoUrl, name: s.name, size: 56))],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: Row(
                children: [
                  PartnerLogo(url: partner.logoUrl, name: partner.name, size: 36),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(partnerHeroTitle(page), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w900, color: StoreDesign.ink)),
                        const SizedBox(height: 2),
                        Text(partnershipSummary(page, isAr), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5, color: StoreDesign.muted, height: 1.35)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                children: [
                  const Divider(height: 1, color: StoreDesign.hairline),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const Icon(Icons.chevron_left_rounded, size: 20, color: StoreDesign.muted),
                      const Spacer(),
                      Text(partnerCampaignsCount(page.campaigns.length, isAr), style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: StoreDesign.brown)),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
