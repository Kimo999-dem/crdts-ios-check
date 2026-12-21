import 'package:flutter/material.dart';

import 'store_design.dart';

/// The four tabs under «تصفّح المتجر»: an icon and a label each, a thin rule
/// under the row and an orange bar under the lit one. The row scrolls sideways
/// when the labels do not fit (a long language or a narrow phone), and the lit
/// tab is brought into view.
class StoreTabBar extends StatefulWidget {
  final List<({String label, String asset})> tabs;
  final int selected;
  final ValueChanged<int> onSelect;

  const StoreTabBar({
    super.key,
    required this.tabs,
    required this.selected,
    required this.onSelect,
  });

  @override
  State<StoreTabBar> createState() => _StoreTabBarState();
}

class _StoreTabBarState extends State<StoreTabBar> {
  static const ColorFilter _gray = ColorFilter.matrix(<double>[
    0.2126, 0.7152, 0.0722, 0, 0, //
    0.2126, 0.7152, 0.0722, 0, 0,
    0.2126, 0.7152, 0.0722, 0, 0,
    0, 0, 0, 0.75, 0,
  ]);

  late List<GlobalKey> _keys = List.generate(widget.tabs.length, (_) => GlobalKey());

  @override
  void didUpdateWidget(covariant StoreTabBar old) {
    super.didUpdateWidget(old);
    if (_keys.length != widget.tabs.length) {
      _keys = List.generate(widget.tabs.length, (_) => GlobalKey());
    }
    if (old.selected != widget.selected) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = widget.selected < _keys.length ? _keys[widget.selected].currentContext : null;
        if (ctx != null) {
          Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 220), alignment: 0.5);
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: StoreDesign.line)),
      ),
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          key: const Key('store-tabs-scroll'),
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: ConstrainedBox(
            // the row is at least as wide as the page, so the rule under it always spans the page
            constraints: BoxConstraints(minWidth: box.maxWidth),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < widget.tabs.length; i++) ...[
                  if (i > 0) const SizedBox(width: 14),
                  _tab(i),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _tab(int i) {
    final tabs = widget.tabs;
    final active = i == widget.selected;
    return GestureDetector(
      key: Key('store-tab-$i'),
      behavior: HitTestBehavior.opaque,
      onTap: () => widget.onSelect(i),
      child: Container(
        key: _keys[i],
        padding: const EdgeInsets.fromLTRB(2, 4, 2, 0),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: active ? StoreDesign.orange : Colors.transparent,
              width: 3,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ColorFiltered(
              colorFilter: active
                  ? const ColorFilter.mode(Colors.transparent, BlendMode.dst)
                  : _gray,
              child: Image.asset(tabs[i].asset, width: 18, height: 18),
            ),
            const SizedBox(width: 6),
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                tabs[i].label,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w400,
                  color: active ? StoreDesign.ink : StoreDesign.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «ابحث في المنتجات» with the filter icon on the far side.
class StoreSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final ValueChanged<String> onChanged;
  final VoidCallback onFilter;

  const StoreSearchField({
    super.key,
    required this.controller,
    required this.hint,
    required this.onChanged,
    required this.onFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 38,
      padding: const EdgeInsetsDirectional.only(start: 12, end: 4),
      decoration: StoreDesign.card(radius: 14),
      child: Row(
        children: [
          const Icon(Icons.search, size: 18, color: StoreDesign.muted),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              key: const Key('store-search'),
              controller: controller,
              onChanged: onChanged,
              style: const TextStyle(fontSize: 13, color: StoreDesign.ink),
              decoration: InputDecoration(
                isDense: true,
                border: InputBorder.none,
                // The app theme gives every field a filled, outlined look; here the surrounding box is the field.
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                disabledBorder: InputBorder.none,
                errorBorder: InputBorder.none,
                focusedErrorBorder: InputBorder.none,
                filled: false,
                hintText: hint,
                hintStyle: const TextStyle(
                  fontSize: 13,
                  color: StoreDesign.muted,
                ),
              ),
            ),
          ),
          GestureDetector(
            key: const Key('store-search-filter'),
            onTap: onFilter,
            behavior: HitTestBehavior.opaque,
            child: const Padding(
              padding: EdgeInsets.all(8),
              child: Icon(Icons.tune, size: 18, color: StoreDesign.ink),
            ),
          ),
        ],
      ),
    );
  }
}

/// Category chips: «الكل» is the dark pill when lit; «كل التصنيفات» sits at the
/// far end and clears the filter.
class StoreCategoryChips extends StatelessWidget {
  final List<String> labels; // index 0 is «الكل»
  final int selected;
  final ValueChanged<int> onSelect;
  final String allLabel;

  const StoreCategoryChips({
    super.key,
    required this.labels,
    required this.selected,
    required this.onSelect,
    required this.allLabel,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 30,
      child: Row(
        children: [
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: labels.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, i) {
                final on = i == selected;
                return GestureDetector(
                  key: Key('store-chip-$i'),
                  onTap: () => onSelect(i),
                  behavior: HitTestBehavior.opaque,
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: on ? StoreDesign.ink : Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                        color: on ? StoreDesign.ink : StoreDesign.line,
                      ),
                    ),
                    child: Text(
                      labels[i],
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: on ? FontWeight.w700 : FontWeight.w400,
                        color: on ? Colors.white : StoreDesign.ink,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (labels.length > 1) ...[
            const SizedBox(width: 10),
            GestureDetector(
              key: const Key('store-chip-all-categories'),
              onTap: () => onSelect(0),
              behavior: HitTestBehavior.opaque,
              child: Text(
                allLabel,
                style: const TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w400,
                  color: StoreDesign.link,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// A rewards-tab row: gift square, title, «نوع · قيمة» and a chevron.
class StoreRewardRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const StoreRewardRow({
    super.key,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 72,
        margin: const EdgeInsets.only(bottom: 11),
        padding: const EdgeInsetsDirectional.only(start: 14, end: 16),
        decoration: StoreDesign.card(radius: 16),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: StoreDesign.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.card_giftcard_outlined,
                size: 22,
                color: StoreDesign.orange,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: StoreDesign.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: StoreDesign.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left, size: 18, color: StoreDesign.ink),
          ],
        ),
      ),
    );
  }
}

/// The offers-tab card: wide picture with the yellow discount tag, the scope
/// line, the title, the conditions and a brown «شوف تفاصيل العرض» link.
class StoreOfferTile extends StatelessWidget {
  final String? image;
  final String badge;
  final String scope;
  final String title;
  final String meta;
  final String cta;
  final VoidCallback onTap;

  const StoreOfferTile({
    super.key,
    required this.image,
    required this.badge,
    required this.scope,
    required this.title,
    required this.meta,
    required this.cta,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(8, 7, 8, 14),
        decoration: StoreDesign.card(radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 112,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StoreDesign.picture(
                      image,
                      fallback: Icons.local_offer_outlined,
                    ),
                    PositionedDirectional(
                      top: 11,
                      start: 11,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: StoreDesign.yellow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: StoreDesign.ink,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 12, 8, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scope,
                    style: const TextStyle(
                      fontSize: 11,
                      color: StoreDesign.muted,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 20,
                      height: 1.3,
                      fontWeight: FontWeight.w700,
                      color: StoreDesign.ink,
                    ),
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      meta,
                      style: const TextStyle(
                        fontSize: 12,
                        color: StoreDesign.muted,
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  Text(
                    cta,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: StoreDesign.link,
                    ),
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

/// The gift-card tile: picture, «بطاقة هدية» beside the name, then the value
/// hint and the dark «اشتري الآن» button under a hairline.
class StoreGiftTile extends StatelessWidget {
  final String? image;
  final String kind;
  final String title;
  final String hintLabel;
  final String valueText;
  final String cta;
  final VoidCallback onTap;

  const StoreGiftTile({
    super.key,
    required this.image,
    required this.kind,
    required this.title,
    required this.hintLabel,
    required this.valueText,
    required this.cta,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(10, 9, 10, 12),
        decoration: StoreDesign.card(radius: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              height: 150,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: StoreDesign.picture(
                  image,
                  fallback: Icons.redeem_outlined,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 10, 6, 0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 21,
                        height: 1.3,
                        fontWeight: FontWeight.w700,
                        color: StoreDesign.ink,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    kind,
                    style: const TextStyle(
                      fontSize: 11,
                      color: StoreDesign.brown,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 1,
              margin: const EdgeInsets.fromLTRB(4, 10, 4, 10),
              color: StoreDesign.line,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hintLabel,
                          style: const TextStyle(
                            fontSize: 11,
                            color: StoreDesign.muted,
                          ),
                        ),
                        Text(
                          valueText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: StoreDesign.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    height: 37,
                    width: 104,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: StoreDesign.ink,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      cta,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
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

/// «عن المتجر» tiles: branches, reviews and contact in one white card with
/// hairline dividers, each with its artwork next to the label.
class StoreAboutTiles extends StatelessWidget {
  final String branches;
  final String reviews;
  final String contact;
  final VoidCallback onBranches;
  final VoidCallback onReviews;
  final VoidCallback onContact;

  const StoreAboutTiles({
    super.key,
    required this.branches,
    required this.reviews,
    required this.contact,
    required this.onBranches,
    required this.onReviews,
    required this.onContact,
  });

  @override
  Widget build(BuildContext context) {
    Widget cell(String art, String label, VoidCallback onTap, Key key) {
      return Expanded(
        child: GestureDetector(
          key: key,
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Center(
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(art, width: 27, height: 27, fit: BoxFit.contain),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13,
                      color: StoreDesign.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    Widget divider() =>
        Container(width: 1, height: 22, color: StoreDesign.line);

    return Container(
      height: 51,
      decoration: StoreDesign.card(radius: 16),
      child: Row(
        children: [
          cell('assets/pics/place.png', branches, onBranches, const Key('store-about-branches')),
          divider(),
          cell('assets/pics/rate.png', reviews, onReviews, const Key('store-about-reviews')),
          divider(),
          cell('assets/pics/contact.png', contact, onContact, const Key('store-about-contact')),
        ],
      ),
    );
  }
}
