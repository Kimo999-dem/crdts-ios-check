import 'dart:convert';

import '../providers/cart_provider.dart';
import 'partner_deal_service.dart';

/// The products / offers a partner reward covers. A voucher issued by a partner deal carries it (as scope_json), and
/// the checkout discounts only the lines it covers; with no scope the reward covers the whole order.
class VoucherScope {
  final List<String> products;
  final List<String> offers;
  final List<String> names;

  const VoucherScope({this.products = const [], this.offers = const [], this.names = const []});

  bool get isEmpty => products.isEmpty && offers.isEmpty;

  static VoucherScope? parse(dynamic raw) {
    try {
      final m = raw is Map ? raw : (raw is String && raw.isNotEmpty ? jsonDecode(raw) : null);
      if (m is! Map) return null;
      List<String> ids(dynamic v) => [for (final x in (v is List ? v : const [])) x.toString()];
      final names = m['names'];
      final n = <String>[];
      if (names is Map) {
        for (final k in const ['products', 'offers']) {
          for (final e in (names[k] is List ? names[k] as List : const [])) {
            if (e is Map && (e['name']?.toString() ?? '').isNotEmpty) n.add(e['name'].toString());
          }
        }
      }
      final s = VoucherScope(products: ids(m['products']), offers: ids(m['offers']), names: n);
      return s.isEmpty ? null : s;
    } catch (_) {
      return null;
    }
  }

  /// What the covered lines of the cart add up to (a bundled offer counts when its offer is chosen).
  double coveredAmount(CartService cart) {
    var total = 0.0;
    for (final i in cart.productItems) {
      if (!i.isFreebie && products.contains(i.product.id)) total += i.total;
    }
    for (final e in cart.offerEntries) {
      if (offers.contains(e.offer.id)) {
        total += e.total;
      } else {
        for (final p in e.products) {
          if (products.contains(p.id)) total += p.discountedPrice * e.quantity;
        }
      }
    }
    return (total * 100).roundToDouble() / 100;
  }
}

/// How much of the cart counts toward a partner deal's minimum: the whole cart, or only the products / offers the deal
/// is about (free products never count).
double dealBuyAmount(PartnerDeal deal, CartService cart) {
  final scope = deal.scope;
  if (scope.buyAll) {
    var total = 0.0;
    for (final i in cart.productItems) {
      if (!i.isFreebie) total += i.total;
    }
    for (final e in cart.offerEntries) {
      total += e.total;
    }
    return (total * 100).roundToDouble() / 100;
  }
  var total = 0.0;
  for (final i in cart.productItems) {
    if (!i.isFreebie && scope.buyProductIds.contains(i.product.id)) total += i.total;
  }
  for (final e in cart.offerEntries) {
    if (scope.buyOfferIds.contains(e.offer.id)) {
      total += e.total;
    } else {
      for (final p in e.products) {
        if (scope.buyProductIds.contains(p.id)) total += p.discountedPrice * e.quantity;
      }
    }
  }
  return (total * 100).roundToDouble() / 100;
}
