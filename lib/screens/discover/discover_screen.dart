import 'dart:async';
import 'package:crdts/main_widgets/skeleton.dart';
import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../main_widgets/app_header.dart';
import '../../main_widgets/themes/themes.dart';
import '../../services/favorite_stores.dart';
import '../../services/store_service.dart';
import '../../services/profile_service.dart';
import '../../services/socket_service.dart';
import '../../shared/arabic_digits.dart';
import '../../shared/business_labels.dart';
import '../notifications/notifications_screen.dart';
import 'widgets/category_chips.dart';
import 'widgets/search_field.dart';
import 'widgets/discover_store_card.dart';

/// What the filter sheet can narrow the store list to.
enum _StoreFilter { favorites, offers, giftCards, memberships, rewards }

/// «اكتشف» (Figma stores-discover-v2): greeting, search with a filter button,
/// category chips, then «كل المتاجر» with the store cards.
class DiscoverScreen extends StatefulWidget {
  final ValueChanged<StoreItem>? onStoreSelected;

  const DiscoverScreen({super.key, this.onStoreSelected});

  @override
  State<DiscoverScreen> createState() => _DiscoverScreenState();
}

class _DiscoverScreenState extends State<DiscoverScreen> {
  final _searchController = TextEditingController();
  Timer? _debounce;
  List<StoreItem> _stores = [];
  bool _storesLoading = true;
  String? _storesError;
  Map<String, dynamic>? _profile;

  /// Selected chip: a subcategory/category key, or empty for «الكل».
  String _category = '';
  final Set<_StoreFilter> _filters = {};

  @override
  void initState() {
    super.initState();
    _loadStores();
    _loadProfile();
    FavoriteStores.load();
    SocketService.connect();
    SocketService.socket.on('product-categories-change', (_) => _loadStores());
    SocketService.socket.on('products-change', (_) => _loadStores());
    SocketService.socket.on('branches-change', (_) => _loadStores());
  }

  @override
  void dispose() {
    SocketService.socket.off('product-categories-change');
    SocketService.socket.off('products-change');
    SocketService.socket.off('branches-change');
    SocketService.disconnect();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _loadStores() async {
    if (!mounted) return;
    setState(() {
      _storesLoading = true;
      _storesError = null;
    });
    try {
      final stores = await StoreService.fetch(
        search: _searchController.text.isNotEmpty
            ? _searchController.text
            : null,
      );
      if (mounted) {
        setState(() {
          _stores = stores;
          _storesLoading = false;
          _storesError = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _storesLoading = false;
          _storesError = e.toString();
        });
      }
    }
  }

  Future<void> _loadProfile() async {
    try {
      final data = await ProfileService.getProfile();
      if (mounted) setState(() => _profile = data);
    } catch (_) {}
  }

  Future<void> _onRefresh() async {
    await _loadStores();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _loadStores();
    });
  }

  /// A store's chip key: its subcategory, else its main category.
  static String _kindOf(StoreItem s) {
    final sub = (s.subcategory ?? '').trim();
    return sub.isNotEmpty ? sub : (s.category ?? '').trim();
  }

  /// «الكل» plus one chip per kind of store actually listed, so every chip
  /// narrows to something.
  List<DiscoverChip> _chips(bool isAr) {
    final seen = <String>{};
    final chips = [DiscoverChip('', isAr ? 'الكل' : 'All')];
    for (final s in _stores) {
      final kind = _kindOf(s);
      if (kind.isEmpty || !seen.add(kind)) continue;
      chips.add(
        DiscoverChip(kind, labelFor(kBusinessCategoryLabels, kind, isAr)),
      );
    }
    return chips;
  }

  bool _passes(StoreItem s, Set<String> favorites) {
    if (_category.isNotEmpty && _kindOf(s) != _category) return false;
    for (final f in _filters) {
      final ok = switch (f) {
        _StoreFilter.favorites => favorites.contains(s.id),
        _StoreFilter.offers => s.offersCount > 0,
        _StoreFilter.giftCards => s.giftCardsCount > 0,
        _StoreFilter.memberships => s.membershipsCount > 0,
        _StoreFilter.rewards => s.rewardsCount > 0,
      };
      if (!ok) return false;
    }
    return true;
  }

  Future<void> _openFilters(bool isAr) async {
    final picked = await showModalBottomSheet<Set<_StoreFilter>>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => _FilterSheet(initial: _filters, isAr: isAr),
    );
    if (picked != null && mounted) {
      setState(() {
        _filters
          ..clear()
          ..addAll(picked);
      });
    }
  }

  Widget _buildSkeleton() {
    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        // the bar floats over the page: content runs beneath it
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Skeleton(
                    child: Row(children: [SkeletonCircle(size: 40), SizedBox(width: 10), SkeletonBox(width: 120, height: 16, radius: 8)]),
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.notifications_outlined,
                      color: AppColors.textHint.withValues(alpha: 0.5),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Icon(
                      Icons.shopping_cart_outlined,
                      color: AppColors.textHint.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: SearchField(
                controller: _searchController,
                onChanged: (_) {},
              ),
            ),
            const Expanded(
              child: SkeletonCards(count: 3, height: 190, padding: EdgeInsets.symmetric(horizontal: 16)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_storesLoading && _stores.isEmpty) {
      return _buildSkeleton();
    }

    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final chips = _chips(isAr);
    // A chip whose stores dropped out of a new search falls back to «الكل».
    if (_category.isNotEmpty && !chips.any((c) => c.value == _category)) {
      _category = '';
    }

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        // the bar floats over the page: content runs beneath it
        bottom: false,
        child: Column(
          children: [
            // Header stays put while the content scrolls under it.
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
              child: AppHeader(
                userName: _profile?['name'] as String? ?? '',
                subtitle: isAr
                    ? 'اكتشف متاجر بتكافئك'
                    : 'Find stores that reward you',
                onProfileTap: () => Navigator.of(context).pushNamed('/profile'),
                onNotificationTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const NotificationsScreen(),
                  ),
                ),
                onCartTap: () => Navigator.of(context).pushNamed('/cart'),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _onRefresh,
                child: ValueListenableBuilder<Set<String>>(
                  valueListenable: FavoriteStores.ids,
                  builder: (context, favorites, _) {
                    final visible = _stores
                        .where((s) => _passes(s, favorites))
                        .toList();
                    return ListView(
                      padding: EdgeInsets.only(top: 20, bottom: 24 + MediaQuery.paddingOf(context).bottom),
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Expanded(
                                child: SearchField(
                                  controller: _searchController,
                                  onChanged: _onSearchChanged,
                                  hintText: isAr
                                      ? 'ابحث عن متجر أو أكلة…'
                                      : 'Search a store or a dish…',
                                ),
                              ),
                              const SizedBox(width: 8),
                              _FilterButton(
                                active: _filters.isNotEmpty,
                                label: isAr ? 'تصفية المتاجر' : 'Filter stores',
                                onTap: () => _openFilters(isAr),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        DiscoverCategoryChips(
                          chips: chips,
                          selected: _category,
                          onSelected: (v) => setState(() => _category = v),
                        ),
                        const SizedBox(height: 28),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  isAr ? 'كل المتاجر' : 'All stores',
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                              ),
                              if (!_storesLoading && _storesError == null)
                                _CountPill(
                                  text: isAr
                                      ? _storesLabel(context, visible.length)
                                      : '${visible.length} stores',
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 10),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          child: _storesLoading
                              ? Column(
                                  children: List.generate(
                                    3,
                                    (_) => const Padding(
                                      padding: EdgeInsets.only(bottom: 12),
                                      child: _StoreCardSkeleton(),
                                    ),
                                  ),
                                )
                              : _storesError != null
                              ? _Message(
                                  icon: Icons.error_outline,
                                  title: t.tr('discover_no_stores'),
                                  actionLabel: t.tr('discover_retry'),
                                  onAction: _loadStores,
                                )
                              : visible.isEmpty
                              ? _Message(
                                  icon: Icons.store_outlined,
                                  title: t.tr('discover_no_stores'),
                                  subtitle: t.tr('discover_no_stores_hint'),
                                )
                              : Column(
                                  children: [
                                    for (final store in visible)
                                      DiscoverStoreCard(
                                        store: store,
                                        onTap: () =>
                                            widget.onStoreSelected?.call(store),
                                      ),
                                  ],
                                ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// «متجر / متجران / ٣ متاجر / ١١ متجر».
String _storesLabel(BuildContext context, int n) {
  if (n == 1) return 'متجر واحد';
  if (n == 2) return 'متجران';
  final word = n >= 3 && n <= 10 ? 'متاجر' : 'متجر';
  return '${localizeNumber(context, n)} $word';
}

/// The black square next to the search box; an orange dot while filters apply.
class _FilterButton extends StatelessWidget {
  final bool active;
  final String label;
  final VoidCallback onTap;

  const _FilterButton({
    required this.active,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
        onTap: onTap,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.authCardDark,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.filter_list_rounded,
                color: AppColors.white,
                size: 20,
              ),
            ),
            if (active)
              PositionedDirectional(
                top: -2,
                end: -2,
                child: Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF7681A),
                    shape: BoxShape.circle,
                    border: Border.all(color: kPageBackground, width: 2),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// «٣ متاجر» beside the section title.
class _CountPill extends StatelessWidget {
  final String text;

  const _CountPill({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: Color(0xFFB7791F),
        ),
      ),
    );
  }
}

/// Bottom sheet behind the filter button: pick what the stores must offer.
class _FilterSheet extends StatefulWidget {
  final Set<_StoreFilter> initial;
  final bool isAr;

  const _FilterSheet({required this.initial, required this.isAr});

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late final Set<_StoreFilter> _picked = Set.of(widget.initial);

  String _label(_StoreFilter f) {
    final ar = widget.isAr;
    return switch (f) {
      _StoreFilter.favorites => ar ? 'المتاجر المفضلة' : 'Favorite stores',
      _StoreFilter.offers => ar ? 'فيها عروض' : 'Has offers',
      _StoreFilter.giftCards => ar ? 'فيها كروت هدايا' : 'Has gift cards',
      _StoreFilter.memberships => ar ? 'فيها اشتراكات' : 'Has memberships',
      _StoreFilter.rewards => ar ? 'فيها مكافآت' : 'Has rewards',
    };
  }

  @override
  Widget build(BuildContext context) {
    final ar = widget.isAr;
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    ar ? 'تصفية المتاجر' : 'Filter stores',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                if (_picked.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(_picked.clear),
                    child: Text(ar ? 'مسح الكل' : 'Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            for (final f in _StoreFilter.values)
              CheckboxListTile(
                value: _picked.contains(f),
                onChanged: (v) => setState(
                  () => v == true ? _picked.add(f) : _picked.remove(f),
                ),
                title: Text(_label(f), style: const TextStyle(fontSize: 14)),
                activeColor: const Color(0xFFF7681A),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                dense: true,
              ),
            const SizedBox(height: 10),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(_picked),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.authCardDark,
                  foregroundColor: AppColors.white,
                  padding: EdgeInsets.zero,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  ar ? 'عرض النتائج' : 'Show results',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreCardSkeleton extends StatelessWidget {
  const _StoreCardSkeleton();

  @override
  Widget build(BuildContext context) {
    // A store card: its cover, then the logo, name and a line of details.
    return const Skeleton(
      child: SkeletonCard(
        padding: EdgeInsets.all(10),
        radius: 20,
        child: SizedBox(
          height: 180,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: SkeletonBox(height: double.infinity, radius: 14)),
              SizedBox(height: 10),
              Row(children: [
                SkeletonCircle(size: 34),
                SizedBox(width: 8),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SkeletonLine(widthFactor: 0.6, height: 13), SizedBox(height: 6), SkeletonLine(widthFactor: 0.4, height: 10)])),
              ]),
            ],
          ),
        ),
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final String? actionLabel;
  final VoidCallback? onAction;

  const _Message({
    required this.icon,
    required this.title,
    this.subtitle,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48),
      child: Column(
        children: [
          Icon(
            icon,
            size: 56,
            color: AppColors.textHint.withValues(alpha: 0.5),
          ),
          const SizedBox(height: 14),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 6),
            Text(
              subtitle!,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, color: AppColors.textHint),
            ),
          ],
          if (actionLabel != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}
