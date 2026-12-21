import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/services/offer_service.dart';
import 'package:crdts/services/product_service.dart';

/// An offer the store limits to one use per customer stops discounting once this customer used it.
OfferItem once({int usedByMe = 0}) => OfferItem.fromJson({
  'id': 'o1', 'business_id': 'b1', 'title': '50%', 'discount_type': 'percentage', 'discount_value': 50,
  'usage_limit_per_user': 1, 'product_ids': 'p1,p2', 'used_by_me': usedByMe,
});

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  final avocado = ProductItem(id: 'p1', name: 'Avocado', price: 100);
  final bread = ProductItem(id: 'p2', name: 'Bread', price: 50);

  test('the server count is read: used once of once = used up', () {
    expect(once().usedUp, isFalse);
    expect(once(usedByMe: 1).usedUp, isTrue);
    expect(once(usedByMe: 1).usedByMeUp, isTrue);
  });

  test('not used yet: the offer discounts its products', () {
    final cart = CartService();
    cart.add(avocado, 1, 'b1');
    cart.debugSetOffers([once()]);
    expect(cart.productItems.first.product.hasOffer, isTrue);
    expect(cart.totalPrice, closeTo(50, 0.001));
  });

  test('already used: its products added one by one get no discount', () {
    final cart = CartService();
    cart.add(avocado, 1, 'b1');
    cart.add(bread, 2, 'b1');
    cart.debugSetOffers([once(usedByMe: 1)]);
    expect(cart.productItems.any((i) => i.product.hasOffer), isFalse);
    expect(cart.totalPrice, 200);
    expect(cart.items.every((i) => !i.product.hasOffer), isTrue);
  });

  test('already used: a bundle of it in the cart is charged at regular prices', () {
    final cart = CartService();
    cart.addOffer(once(usedByMe: 1), [avocado, bread], 'b1');
    cart.debugSetOffers([once(usedByMe: 1)]);
    final e = cart.offerEntries.first;
    expect(e.usedUp, isTrue);
    expect(e.discounted, isFalse);
    expect(cart.totalPrice, 150);
    expect(cart.items.every((i) => !i.product.hasOffer), isTrue);
  });

  test('used up by everyone (max usage reached) is the same', () {
    final all = OfferItem.fromJson({
      'id': 'o2', 'business_id': 'b1', 'title': 'x', 'discount_type': 'percentage', 'discount_value': 50,
      'max_usage': 3, 'usage_count': 3, 'product_ids': 'p1',
    });
    expect(all.usedUp, isTrue);
    final cart = CartService();
    cart.add(avocado, 1, 'b1');
    cart.debugSetOffers([all]);
    expect(cart.totalPrice, 100);
  });
}
