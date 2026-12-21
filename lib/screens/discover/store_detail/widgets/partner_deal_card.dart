import 'package:flutter/material.dart';

import '../../../../config/api_config.dart';
import '../../../../services/partner_deal_service.dart';
import '../../../../services/partnership_page_service.dart';
import '../../../../services/socket_service.dart';
import '../../../partnership/store_partnerships_screen.dart';
import 'store_design.dart';

const _cardBg = StoreDesign.cream;
const _label = StoreDesign.brown;
const _ink = StoreDesign.ink;
const _link = StoreDesign.link;
const _ring = StoreDesign.line;

/// «شراكات كريدتس» on a store's page: a customer orders here and the reward is used at a partner brand.
/// It sits under the membership strip, above the heading «تصفّح المتجر», so it shows the same on every tab.
/// It shows only when the store has something to offer there (a live deal, or a partnership with campaigns): a store
/// with none has no card at all. With a live deal it carries the first partner's logo; otherwise the Crdts mark.
/// It opens «شراكات المتجر», the page with every partnership of the store.
class PartnerDealCard extends StatefulWidget {
  final String businessId;

  /// This store, shown next to its partner in the pair of logos.
  final String storeName;
  final String? storeLogo;

  /// Replaces the default way of loading the deals (tests).
  final Future<List<PartnerDeal>> Function(String businessId)? loader;

  /// Replaces the request of the page the card opens (tests).
  final Future<List<PartnershipPage>> Function(String businessId)?
  partnershipsLoader;

  const PartnerDealCard({
    super.key,
    required this.businessId,
    this.storeName = '',
    this.storeLogo,
    this.loader,
    this.partnershipsLoader,
  });

  @override
  State<PartnerDealCard> createState() => _PartnerDealCardState();
}

class _PartnerDealCardState extends State<PartnerDealCard> {
  List<PartnerDeal> _deals = const [];
  // Nothing shows until the store's deals and partnerships are known (no card that pops in and out).
  bool _loaded = false;
  bool _hasPartnerships = false;

  bool _listening = false;

  @override
  void initState() {
    super.initState();
    _load();
    // The stores of a deal change its terms (products, offers, the reward) from the dashboard: show it at once.
    if (widget.loader == null) {
      try {
        SocketService.connect();
        SocketService.socket.on('partner-deals-change', _onChange);
        _listening = true;
      } catch (_) {}
    }
  }

  void _onChange(dynamic payload) {
    final ids = payload is Map ? payload['businessIds'] : null;
    if (ids is List &&
        !ids.map((e) => e.toString()).contains(widget.businessId))
      return;
    _load();
  }

  @override
  void dispose() {
    if (_listening) {
      try {
        SocketService.socket.off('partner-deals-change', _onChange);
        SocketService.disconnect();
      } catch (_) {}
    }
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant PartnerDealCard old) {
    super.didUpdateWidget(old);
    if (old.businessId != widget.businessId) _load();
  }

  Future<void> _load() async {
    final results = await Future.wait<List<Object>>([
      (widget.loader ?? PartnerDealService.fetchForStore)(
        widget.businessId,
      ).catchError((_) => <PartnerDeal>[]),
      (widget.partnershipsLoader ??
              PartnershipPageService.fetchStorePartnerships)(widget.businessId)
          .catchError((_) => <PartnershipPage>[]),
    ]);
    if (!mounted) return;
    setState(() {
      _deals = results[0].cast<PartnerDeal>();
      _hasPartnerships = results[1].isNotEmpty;
      _loaded = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    // No partnerships at this store: no card (and no gap where it would be).
    if (!_loaded || (_deals.isEmpty && !_hasPartnerships))
      return const SizedBox.shrink();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final first = _deals.isEmpty ? null : _deals.first;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Semantics(
        button: true,
        label: isAr ? 'اكتشف عرض الشراكة' : 'See the partnership offer',
        child: GestureDetector(
          key: const Key('partner-deal-card'),
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => StorePartnershipsScreen(
                businessId: widget.businessId,
                storeName: widget.storeName,
                loader: widget.partnershipsLoader,
              ),
            ),
          ),
          child: Container(
            height: 78,
            padding: const EdgeInsetsDirectional.fromSTEB(18, 8, 20, 8),
            decoration: BoxDecoration(
              color: _cardBg,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isAr ? 'شراكات كريدتس' : 'Crdts partnerships',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: _label,
                        ),
                      ),
                      const SizedBox(height: 3),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          first != null && first.usedHere
                              ? (isAr
                                    ? 'مكافأتك من شريكنا، تستخدمها هنا.'
                                    : 'Your reward from our partner, used here.')
                              : (isAr
                                    ? 'طلبك هنا، ومكافأتك عند شريكنا.'
                                    : 'Order here, get your reward at our partner.'),
                          maxLines: 1,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: _ink,
                            height: 1.25,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isAr
                            ? 'اكتشف عرض الشراكة ←'
                            : 'See the partnership offer →',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: _link,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                first == null
                    ? const _PartnerLogo(url: null, name: '', size: 58)
                    : _LogoPair(
                        storeLogo: widget.storeLogo,
                        storeName: widget.storeName,
                        partnerLogo: first.partnerLogo,
                        partnerName: first.partnerName,
                        size: 52,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PartnerLogo extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  const _PartnerLogo({
    required this.url,
    required this.name,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final has = url != null && url!.isNotEmpty;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: _ring),
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: has
          ? Image.network(
              ApiConfig.assetUrl(url!),
              width: size - 7,
              height: size - 7,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _initial(),
            )
          : (name.isEmpty ? _crdtsMark() : _initial()),
    );
  }

  /// No partner logo to show: the Crdts mark stands in.
  Widget _crdtsMark() => Padding(
    padding: EdgeInsets.all(size * 0.2),
    child: Image.asset('assets/pics/Fav.png', fit: BoxFit.contain),
  );

  Widget _initial() => Text(
    name.isEmpty ? '؟' : name.characters.first,
    style: TextStyle(
      fontSize: size * 0.4,
      fontWeight: FontWeight.w800,
      color: _label,
    ),
  );
}

/// The two stores of a partnership, side by side: this store's logo and its partner's, the second one tucked a
/// little over the first with a white rim, so the two circles read as linked.
class _LogoPair extends StatelessWidget {
  final String? storeLogo;
  final String storeName;
  final String? partnerLogo;
  final String partnerName;
  final double size;
  const _LogoPair({
    required this.storeLogo,
    required this.storeName,
    required this.partnerLogo,
    required this.partnerName,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final overlap = size * 0.28;
    return SizedBox(
      key: const Key('partner-logo-pair'),
      width: size * 2 - overlap,
      height: size,
      child: Stack(
        children: [
          // first child of a Stack sits at the start: in RTL that is the right, so this store is on the right
          PositionedDirectional(
            start: 0,
            child: _PartnerLogo(url: storeLogo, name: storeName, size: size),
          ),
          PositionedDirectional(
            end: 0,
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white,
              ),
              padding: const EdgeInsets.all(2.5),
              child: _PartnerLogo(
                url: partnerLogo,
                name: partnerName,
                size: size - 5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
