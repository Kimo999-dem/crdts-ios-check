import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/product_service.dart';
import '../services/offer_service.dart';
import '../services/socket_service.dart';
import '../services/wallet_service.dart';

class CartItem {
  ProductItem product;
  final String businessId;
  int quantity;
  final bool fromOffer;
  // Free product granted by a reward: always priced 0 and kept as a separate
  // cart line (never merged with a regular purchase of the same product).
  final bool isFreebie;

  /// How many of [quantity] sell at the offer price. The offer's maximum purchase stops it: past the maximum the rest
  /// goes back to the regular price. null = all of them.
  int? offerQty;

  CartItem({
    required this.product,
    required this.businessId,
    required this.quantity,
    this.fromOffer = false,
    this.isFreebie = false,
  });

  /// The units sold at the offer price.
  int get discountedQty => !product.hasOffer ? 0 : (offerQty == null || offerQty! > quantity ? quantity : offerQty!.clamp(0, quantity));

  double get total => isFreebie
      ? 0
      : product.discountedPrice * discountedQty + product.price * (quantity - discountedQty);
}

/// A complete offer added to the cart as a single bundled line (not its
/// individual products). It expands into its products only when the order is
/// submitted.
class CartOfferEntry {
  final OfferItem offer;
  final List<ProductItem> products;
  final String businessId;
  int quantity;

  CartOfferEntry({
    required this.offer,
    required this.products,
    required this.businessId,
    required this.quantity,
  });

  /// How many of [quantity] bundles sell at the offer price (the offer's maximum purchase stops it). null = all.
  int? offerQty;

  /// How much more (at regular prices, of the offer's own products) the cart needs before the offer's minimum
  /// purchase is reached. 0 = reached (or no minimum): the bundle sells at the offer price; above 0 it sells at the
  /// regular price until the customer adds more.
  double missingForMinimum = 0;
  bool get minimumMet => missingForMinimum <= 0;

  /// The customer already used this offer as many times as the store allows (or everyone used it up): the bundle
  /// is charged at regular prices.
  bool usedUp = false;

  /// Whether the bundle sells at the offer price at all.
  bool get discounted => minimumMet && !usedUp;

  double get unitTotal => discounted
      ? products.fold(0.0, (sum, p) => sum + p.discountedPrice)
      : regularUnitTotal;
  double get regularUnitTotal => products.fold(0.0, (sum, p) => sum + p.price);
  int get discountedQty => !discounted ? 0 : (offerQty == null || offerQty! > quantity ? quantity : offerQty!.clamp(0, quantity));
  double get total => unitTotal * discountedQty + regularUnitTotal * (quantity - discountedQty);
}

class CartService extends ChangeNotifier {
  static const String _storageKey = 'cart_items_v1';

  final List<CartItem> _items = [];
  final List<CartOfferEntry> _offerEntries = [];
  String? _businessId;
  List<OfferItem> _offers = [];
  String? _selectedOfferId;
  bool _offersLoaded = false;
  // True once the store's offers have actually arrived (not merely requested): only then can an offer be
  // attached to, or taken off, a cart line.
  bool _offersReady = false;
  bool _socketListening = false;

  /// Expanded order items: direct products plus each offer expanded into its
  /// linked products (so the backend receives per-product discounted lines).
  List<CartItem> get items {
    final list = <CartItem>[];
    for (final i in _items) {
      final n = i.discountedQty;
      if (i.isFreebie || !i.product.hasOffer || n >= i.quantity) {
        list.add(i);
        continue;
      }
      // Past the offer's maximum purchase: the units that fit stay at the offer price, the rest go at the regular one.
      if (n > 0) list.add(CartItem(product: i.product, businessId: i.businessId, quantity: n, fromOffer: i.fromOffer));
      list.add(CartItem(product: i.product.copyWithoutOffer(), businessId: i.businessId, quantity: i.quantity - n));
    }
    for (final e in _offerEntries) {
      final n = e.discountedQty;
      for (final p in e.products) {
        if (n > 0 && e.discounted) {
          list.add(CartItem(product: p, businessId: e.businessId, quantity: n, fromOffer: true));
        }
        if (e.quantity - n > 0) {
          // Units past the offer's maximum, or the whole bundle while its minimum purchase is not reached.
          list.add(CartItem(product: p.copyWithoutOffer(), businessId: e.businessId, quantity: e.quantity - n));
        }
      }
    }
    return list;
  }

  List<CartOfferEntry> get offerEntries => List.unmodifiable(_offerEntries);

  /// Standalone product lines only (excludes offer bundles). Use this for cart
  /// rendering; [items] expands offers for order submission.
  List<CartItem> get productItems => List.unmodifiable(_items);
  String? get businessId => _businessId;
  bool get isEmpty => _items.isEmpty && _offerEntries.isEmpty;
  int get totalCount =>
      _items.fold(0, (sum, i) => sum + i.quantity) +
      _offerEntries.fold(0, (sum, e) => sum + e.quantity);
  double get totalPrice =>
      _items.fold(0.0, (sum, i) => sum + i.total) +
      _offerEntries.fold(0.0, (sum, e) => sum + e.total);

  // ----- Offers -----
  List<OfferItem> get offers => List.unmodifiable(_offers);

  bool isOfferApplicable(OfferItem o) {
    if (o.usedUp) return false;
    if (o.minPurchase != null && o.minPurchase! > totalPrice) return false;
    if (o.maxUsage != null && o.usageCount >= o.maxUsage!) return false;
    return true;
  }

  List<OfferItem> get applicableOffers =>
      _offers.where(isOfferApplicable).toList();

  OfferItem? get bestOffer {
    final list = applicableOffers;
    if (list.isEmpty) return null;
    list.sort(
      (a, b) => b.discountFor(totalPrice).compareTo(a.discountFor(totalPrice)),
    );
    return list.first;
  }

  /// The currently active offer (explicit selection if still applicable, else best).
  OfferItem? get selectedOffer {
    if (_selectedOfferId != null) {
      final found = applicableOffers
          .where((o) => o.id == _selectedOfferId)
          .toList();
      if (found.isNotEmpty) return found.first;
    }
    return bestOffer;
  }

  double get discountAmount => selectedOffer?.discountFor(totalPrice) ?? 0;
  double get discountedTotal =>
      (totalPrice - discountAmount).clamp(0, totalPrice);

  void selectOffer(String? id) {
    _selectedOfferId = id;
    notifyListeners();
  }

  Future<void> _ensureOffers() async {
    if (_businessId == null || _offersLoaded) return;
    _offersLoaded = true;
    try {
      _offers = await OfferService.fetchByBusiness(_businessId!);
      _offersReady = true;
      _reapplyProductOffers();
      _reconcileOffer();
    } catch (_) {
      _offers = [];
    }
  }

  /// Listens for live offer changes and re-applies them to cart items.
  void _setupOfferSocket() {
    if (_socketListening) return;
    _socketListening = true;
    try {
      SocketService.connect();
      SocketService.socket.on('offers-change', (_) => _refreshOffers());
      // A gift handed over at the till (or used elsewhere) must leave the cart.
      SocketService.socket.on('rewards-change', (_) => pruneSpentFreebies());
    } catch (_) {}
  }

  /// Test hook: hands the cart the store's offers as if they had just been fetched.
  @visibleForTesting
  void debugSetOffers(List<OfferItem> offers) {
    _offers = offers;
    _offersLoaded = true;
    _offersReady = true;
    _reapplyProductOffers();
    _reconcileOffer();
  }

  Future<void> _refreshOffers() async {
    if (_businessId == null) return;
    try {
      _offers = await OfferService.fetchByBusiness(_businessId!);
      _offersLoaded = true;
      _offersReady = true;
      _reapplyProductOffers();
      _reconcileOffer();
    } catch (_) {}
  }

  /// Re-attaches the best applicable offer to each cart item's product so the
  /// discounted price stays in sync with the latest active offers.
  /// The cart's products at their own (regular) prices, per product id: what offer minimums are measured against.
  Map<String, double> _regularValueByProduct() {
    final byPid = <String, double>{};
    void addValue(String pid, double v) => byPid[pid] = (byPid[pid] ?? 0) + v;
    for (final i in _items) {
      if (!i.isFreebie) addValue(i.product.id, i.product.price * i.quantity);
    }
    for (final e in _offerEntries) {
      for (final p in e.products) {
        addValue(p.id, p.price * e.quantity);
      }
    }
    return byPid;
  }

  /// A whole offer added from its page («أضف العرض») only sells at the offer price once the offer's own products in
  /// the cart reach its minimum purchase; below it the bundle is charged at regular prices. Returns whether any
  /// bundle changed.
  bool _applyBundleMinimums() {
    if (_offerEntries.isEmpty) return false;
    final byPid = _regularValueByProduct();
    final whole = byPid.values.fold<double>(0, (a, v) => a + v);
    var changed = false;
    for (final e in _offerEntries) {
      // The store's latest version of the offer (its minimum may have changed), else the one stored with the bundle.
      final o = _offers.where((x) => x.id == e.offer.id).firstOrNull ?? e.offer;
      final pids = {...o.productIds, ...e.products.map((p) => p.id)};
      final base = o.productIds.isEmpty ? whole : pids.fold<double>(0, (a, pid) => a + (byPid[pid] ?? 0));
      final min = o.minPurchase ?? 0;
      final missing = min > 0 && base + 0.005 < min ? min - base : 0.0;
      if ((e.missingForMinimum - missing).abs() > 0.004) {
        e.missingForMinimum = missing;
        changed = true;
      }
      if (e.usedUp != o.usedUp) {
        e.usedUp = o.usedUp;
        changed = true;
      }
    }
    return changed;
  }

  void _reapplyProductOffers() {
    if (_applyBundleMinimums()) {
      notifyListeners();
      _persist();
    }
    if ((_items.isEmpty && _offerEntries.isEmpty) || !_offersReady) return;
    // An offer with a minimum purchase (or one that is used up) only applies while the offer's OWN products in the
    // cart, together and at their own prices, are worth that much: below it they all go back to full price. Products
    // outside the offer never count towards its minimum. A store-wide offer (no products listed) counts the whole cart.
    final byPid = <String, double>{};
    void addValue(String pid, double v) => byPid[pid] = (byPid[pid] ?? 0) + v;
    for (final i in _items) {
      if (!i.isFreebie) addValue(i.product.id, i.product.price * i.quantity);
    }
    for (final e in _offerEntries) {
      for (final p in e.products) {
        addValue(p.id, p.price * e.quantity);
      }
    }
    final base = byPid.values.fold<double>(0, (a, v) => a + v);
    double offerBase(OfferItem o) => o.productIds.isEmpty
        ? base
        : o.productIds.toSet().fold<double>(0, (a, pid) => a + (byPid[pid] ?? 0));
    // An offer this customer already used up (e.g. «مرة واحدة لكل عميل») discounts nothing, even on its products
    // added one by one.
    bool qualifies(OfferItem o) =>
        !o.usedUp &&
        (o.minPurchase == null || o.minPurchase! <= 0 || offerBase(o) + 0.005 >= o.minPurchase!);
    final usable = _offers.where(qualifies).toList();
    final storeWide = usable.where((o) => o.productIds.isEmpty).toList();
    final byProduct = <String, List<OfferItem>>{};
    for (final o in usable) {
      for (final pid in o.productIds) {
        byProduct.putIfAbsent(pid, () => []).add(o);
      }
    }
    var changed = false;
    for (final item in _items) {
      // Freebies stay at price 0 — never re-attach offers to them.
      if (item.isFreebie) continue;
      // An offer whose maximum purchase is below even one unit at the offer price cannot apply to this product.
      final candidates = [...byProduct[item.product.id] ?? [], ...storeWide]
          .where((o) => o.maxPurchase == null || o.maxPurchase! <= 0 || o.unitPrice(item.product.price) <= o.maxPurchase!)
          .toList();
      OfferItem? best;
      if (candidates.isNotEmpty) {
        candidates.sort(
          (a, b) => b
              .discountFor(item.product.price)
              .compareTo(a.discountFor(item.product.price)),
        );
        best = candidates.first;
      }
      if (best == null) {
        if (item.product.hasOffer) {
          item.product = item.product.copyWithoutOffer();
          changed = true;
        }
      } else if (best.id != item.product.offerId) {
        item.product = item.product.copyWithOffer(best);
        changed = true;
      }
    }
    if (_applyOfferCaps()) changed = true;
    if (changed) {
      notifyListeners();
      _persist();
    }
  }

  /// An offer's maximum purchase is how much may be sold at the offer price: lines (and bundles) take it in cart order
  /// and what no longer fits goes back to the regular price. Returns whether any line changed.
  bool _applyOfferCaps() {
    final left = <String, double>{};
    for (final o in _offers) {
      if (o.maxPurchase != null && o.maxPurchase! > 0) left[o.id] = o.maxPurchase!;
    }
    var changed = false;
    int fit(String offerId, double unit, int qty) {
      final room = left[offerId];
      if (room == null) return qty;
      if (unit <= 0) return qty;
      final n = ((room + 0.005) / unit).floor().clamp(0, qty);
      left[offerId] = room - n * unit;
      return n;
    }
    for (final e in _offerEntries) {
      final n = left.containsKey(e.offer.id) ? fit(e.offer.id, e.unitTotal, e.quantity) : null;
      final next = (n == null || n >= e.quantity) ? null : n;
      if (e.offerQty != next) {
        e.offerQty = next;
        changed = true;
      }
    }
    for (final i in _items) {
      if (i.isFreebie || !i.product.hasOffer) {
        if (i.offerQty != null) {
          i.offerQty = null;
          changed = true;
        }
        continue;
      }
      final id = i.product.offerId!;
      final n = left.containsKey(id) ? fit(id, i.product.discountedPrice, i.quantity) : null;
      final next = (n == null || n >= i.quantity) ? null : n;
      if (i.offerQty != next) {
        i.offerQty = next;
        changed = true;
      }
    }
    return changed;
  }

  void _reconcileOffer() {
    // Every change to the cart re-checks which offers its products still qualify for.
    _reapplyProductOffers();
    if (_selectedOfferId != null &&
        !applicableOffers.any((o) => o.id == _selectedOfferId)) {
      _selectedOfferId = bestOffer?.id;
    }
    notifyListeners();
  }

  /// Re-reads the catalogue and replaces the product snapshot of every line.
  /// A cart restored from storage keeps whatever points limits / prices the
  /// product had when it was added; without this the merchant's latest
  /// `max_points_discount_percent` (or an offer change) never reaches it.
  Future<void> refreshProducts() async {
    final biz = _businessId;
    if (biz == null) return;
    try {
      final fresh = await ProductService.fetchProducts(biz);
      if (fresh.isEmpty) return;
      final byId = {for (final p in fresh) p.id: p};
      var changed = false;
      bool differs(ProductItem a, ProductItem b) =>
          a.price != b.price ||
          a.pointsPrice != b.pointsPrice ||
          a.allowPointsPurchase != b.allowPointsPurchase ||
          a.allowPartialPoints != b.allowPartialPoints ||
          a.maxPointsDiscountPercent != b.maxPointsDiscountPercent ||
          a.offerId != b.offerId;
      for (final item in _items) {
        final f = byId[item.product.id];
        if (f == null || !differs(item.product, f)) continue;
        item.product = f;
        changed = true;
      }
      for (final entry in _offerEntries) {
        for (var i = 0; i < entry.products.length; i++) {
          final f = byId[entry.products[i].id];
          if (f == null || !differs(entry.products[i], f)) continue;
          entry.products[i] = f;
          changed = true;
        }
      }
      // The catalogue marks a product with its offer without knowing the cart: put back to full price whatever
      // the cart is too small for (minimum purchase), now that the lines carry the fresh offers.
      if (!_offersReady) {
        try {
          _offers = await OfferService.fetchByBusiness(biz);
          _offersLoaded = true;
          _offersReady = true;
        } catch (_) {}
      }
      _reapplyProductOffers();
      if (changed) {
        notifyListeners();
        _persist();
      }
    } catch (_) {
      // Offline or a failing catalogue call: keep the stored snapshot.
    }
  }

  /// Loads the persisted cart from the device storage. Call once at startup.
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);
      if (raw == null) return;
      final decoded = jsonDecode(raw);
      if (decoded is! List) return;
      _items.clear();
      String? firstBusinessId;
      for (final e in decoded) {
        final map = e as Map<String, dynamic>;
        final type = map['type']?.toString() ?? 'product';
        if (type == 'offer') {
          final offer = OfferItem.fromJson(
            map['offer'] as Map<String, dynamic>,
          );
          final prods = (map['products'] as List)
              .map((p) => ProductItem.fromJson(p as Map<String, dynamic>))
              .toList();
          _offerEntries.add(
            CartOfferEntry(
              offer: offer,
              products: prods,
              businessId: map['businessId']?.toString() ?? '',
              quantity: map['quantity'] is int ? map['quantity'] as int : 1,
            ),
          );
          firstBusinessId ??= map['businessId']?.toString();
        } else {
          final product = ProductItem.fromJson(
            map['product'] as Map<String, dynamic>,
          );
          final item = CartItem(
            product: product,
            businessId: map['businessId']?.toString() ?? '',
            quantity: map['quantity'] is int ? map['quantity'] as int : 1,
            isFreebie: map['isFreebie'] == true,
          );
          _items.add(item);
          firstBusinessId ??= item.businessId;
        }
      }
      _businessId = firstBusinessId;
      await _ensureOffers();
      _setupOfferSocket();
      notifyListeners();
    } catch (_) {
      // Ignore corrupted storage and start empty.
    }
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final list = <Map<String, dynamic>>[
        ..._items.map(
          (i) => {
            'type': 'product',
            'product': i.product.toJson(),
            'businessId': i.businessId,
            'quantity': i.quantity,
            'isFreebie': i.isFreebie,
          },
        ),
        ..._offerEntries.map(
          (e) => {
            'type': 'offer',
            'offer': e.offer.toJson(),
            'products': e.products.map((p) => p.toJson()).toList(),
            'businessId': e.businessId,
            'quantity': e.quantity,
          },
        ),
      ];
      await prefs.setString(_storageKey, jsonEncode(list));
    } catch (_) {
      // Ignore persistence failures; in-memory state stays correct.
    }
  }

  /// Adds a product to the cart. Returns `false` when the product belongs to a
  /// different store than the items already in the cart.
  /// A freebie (reward free product) is kept as its own line and is never
  /// merged with a regular purchase of the same product.
  bool add(
    ProductItem product,
    int quantity,
    String businessId, {
    bool isFreebie = false,
  }) {
    if (_items.isNotEmpty && _businessId != null && _businessId != businessId) {
      return false;
    }
    _businessId = businessId;
    final idx = _items.indexWhere(
      (i) => i.product.id == product.id && i.isFreebie == isFreebie,
    );
    _setupOfferSocket();
    if (idx >= 0) {
      // A reward grants exactly one free unit — don't stack duplicates.
      if (!isFreebie) _items[idx].quantity += quantity;
    } else {
      _items.add(
        CartItem(
          product: product,
          businessId: businessId,
          quantity: quantity,
          isFreebie: isFreebie,
        ),
      );
    }
    _ensureOffers();
    _reconcileOffer();
    notifyListeners();
    _persist();
    return true;
  }

  /// Adds an offer as a single bundled cart line. Returns `false` when the offer
  /// belongs to a different store than the items already in the cart.
  /// Adds [offer] to the cart. [products] are the ones the customer picked — an
  /// offer can carry several products and only the chosen ones go in. Adding the
  /// same offer again replaces its selection and bumps the quantity.
  bool addOffer(
    OfferItem offer,
    List<ProductItem> products,
    String businessId,
  ) {
    if (products.isEmpty) return false;
    if (_businessId != null && _businessId != businessId) return false;
    _businessId = businessId;
    final linked = products.map((p) => p.copyWithOffer(offer)).toList();
    final idx = _offerEntries.indexWhere((e) => e.offer.id == offer.id);
    if (idx >= 0) {
      final entry = _offerEntries[idx];
      entry.quantity += 1;
      entry.products
        ..clear()
        ..addAll(linked);
    } else {
      _offerEntries.add(
        CartOfferEntry(
          offer: offer,
          products: linked,
          businessId: businessId,
          quantity: 1,
        ),
      );
    }
    _reconcileOffer();
    _persist();
    return true;
  }

  /// The offer bundle already in the cart, if any (its chosen products and quantity).
  CartOfferEntry? offerEntry(String offerId) =>
      _offerEntries.where((e) => e.offer.id == offerId).firstOrNull;

  /// Changes WHICH products of an offer already in the cart are taken (the quantity stays). Returns false when the
  /// offer is not in the cart or nothing is chosen.
  bool setOfferProducts(String offerId, List<ProductItem> products) {
    final entry = offerEntry(offerId);
    if (entry == null || products.isEmpty) return false;
    entry.products
      ..clear()
      ..addAll(products.map((p) => p.copyWithOffer(entry.offer)));
    _reconcileOffer();
    _persist();
    return true;
  }

  void updateOfferQuantity(String offerId, int quantity) {
    final idx = _offerEntries.indexWhere((e) => e.offer.id == offerId);
    if (idx < 0) return;
    if (quantity <= 0) {
      _offerEntries.removeAt(idx);
      _maybeClearBusiness();
    } else {
      _offerEntries[idx].quantity = quantity;
    }
    _reconcileOffer();
    _persist();
  }

  void removeOffer(String offerId) {
    _offerEntries.removeWhere((e) => e.offer.id == offerId);
    _maybeClearBusiness();
    _reconcileOffer();
    _persist();
  }

  void _maybeClearBusiness() {
    if (_items.isEmpty && _offerEntries.isEmpty) {
      _businessId = null;
      _offersLoaded = false;
      _offersReady = false;
      _offers = [];
      _selectedOfferId = null;
    }
  }

  void updateQuantity(
    String productId,
    int quantity, {
    bool isFreebie = false,
  }) {
    final idx = _items.indexWhere(
      (i) => i.product.id == productId && i.isFreebie == isFreebie,
    );
    if (idx < 0) return;
    if (quantity <= 0) {
      _items.removeAt(idx);
      _maybeClearBusiness();
    } else {
      _items[idx].quantity = quantity;
    }
    _reconcileOffer();
    notifyListeners();
    _persist();
  }

  /// Drops free-gift lines whose reward was already used (for example the gift
  /// was handed over at the till after it was put in the cart), so it cannot be
  /// taken twice. A freebie is dropped only when the customer's wallet shows a
  /// reward for that product and none of them is still waiting; anything the
  /// wallet cannot explain, and any failed request, leaves the cart alone.
  Future<void> pruneSpentFreebies() async {
    if (!_items.any((i) => i.isFreebie)) return;
    final rewards = await WalletService.rewards();
    if (rewards.isEmpty) return;
    final spent = <CartItem>[];
    for (final item in _items.where((i) => i.isFreebie)) {
      final mine = rewards.where(
        (r) =>
            '${r['product_id'] ?? ''}' == item.product.id &&
            '${r['business_id'] ?? ''}' == item.businessId,
      );
      if (mine.isEmpty) continue;
      final waiting = mine.any((r) {
        final s = '${r['status'] ?? ''}';
        return s == 'granted' || s == 'active';
      });
      if (!waiting) spent.add(item);
    }
    if (spent.isEmpty) return;
    _items.removeWhere(spent.contains);
    _maybeClearBusiness();
    _reconcileOffer();
    notifyListeners();
    _persist();
  }

  void remove(String productId, {bool? isFreebie}) {
    _items.removeWhere(
      (i) =>
          i.product.id == productId &&
          (isFreebie == null || i.isFreebie == isFreebie),
    );
    _maybeClearBusiness();
    // Same as a quantity change to zero: re-check the picked offer.
    _reconcileOffer();
    notifyListeners();
    _persist();
  }

  void clear() {
    _items.clear();
    _offerEntries.clear();
    _businessId = null;
    _offersLoaded = false;
    _offersReady = false;
    _offers = [];
    _selectedOfferId = null;
    notifyListeners();
    _persist();
  }
}

class CartProvider extends InheritedNotifier<CartService> {
  CartProvider({super.key, required super.child})
    : super(notifier: CartService()..load());

  static CartService of(BuildContext context) {
    final provider = context.dependOnInheritedWidgetOfExactType<CartProvider>();
    assert(provider != null, 'No CartProvider found above this context');
    return provider!.notifier!;
  }
}
