import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/services/offer_service.dart';
import 'package:crdts/services/product_service.dart';

ProductItem product() => ProductItem(id: 'p1', name: 'Avocado', price: 90);

OfferItem offer({double? min}) => OfferItem(
  id: 'o1',
  businessId: 'b1',
  title: '30%',
  discountType: 'percentage',
  discountValue: 30,
  minPurchase: min,
  productIds: const ['p1'],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('an offer with a minimum only discounts the cart once the products reach it', () {
    final cart = CartService();
    cart.add(product(), 1, 'b1');
    cart.debugSetOffers([offer(min: 400)]);
    // 1 x 90 = 90 < 400: full price.
    expect(cart.productItems.first.product.hasOffer, isFalse);
    expect(cart.totalPrice, 90);

    // 5 x 90 = 450 >= 400: the 30% applies.
    cart.updateQuantity('p1', 5);
    expect(cart.productItems.first.product.hasOffer, isTrue);
    expect(cart.totalPrice, closeTo(315, 0.001));

    // Back under the minimum: the discount goes away again.
    cart.updateQuantity('p1', 2);
    expect(cart.productItems.first.product.hasOffer, isFalse);
    expect(cart.totalPrice, 180);
  });

  test('only the offer\'s own products count towards its minimum', () {
    final cart = CartService();
    cart.add(product(), 3, 'b1'); // 270 inside the offer
    cart.add(ProductItem(id: 'p2', name: 'Bread', price: 50), 4, 'b1'); // 200 outside it
    cart.debugSetOffers([offer(min: 400)]);
    // 270 + 200 = 470 overall, but only 270 is in the offer: full price.
    expect(cart.productItems.first.product.hasOffer, isFalse);
    expect(cart.totalPrice, 470);
  });

  test('the offer\'s products together reach the minimum and all get the discount', () {
    final cart = CartService();
    cart.add(product(), 3, 'b1'); // 270
    cart.add(ProductItem(id: 'p2', name: 'Bread', price: 50), 4, 'b1'); // 200
    cart.debugSetOffers([
      OfferItem(
        id: 'o1', businessId: 'b1', title: '30%', discountType: 'percentage', discountValue: 30,
        minPurchase: 400, productIds: const ['p1', 'p2'],
      ),
    ]);
    // 270 + 200 = 470 >= 400 across the offer's products: both lines get 30% off.
    expect(cart.productItems.every((i) => i.product.hasOffer), isTrue);
    expect(cart.totalPrice, closeTo(329, 0.001));
    // Taking bread down to 1 leaves 270 + 50 = 320 < 400: both go back to full price.
    cart.updateQuantity('p2', 1);
    expect(cart.productItems.any((i) => i.product.hasOffer), isFalse);
    expect(cart.totalPrice, 320);
  });

  test('a whole offer added from its page waits for its minimum before the discount applies', () {
    final cart = CartService();
    final half = OfferItem(
      id: 'o50', businessId: 'b1', title: '50%', discountType: 'percentage', discountValue: 50,
      minPurchase: 1200, productIds: const ['p1', 'p2'],
    );
    final bread = ProductItem(id: 'p2', name: 'Bread', price: 210);
    // One bundle = 90 + 210 = 300 at regular prices: under 1200, no discount.
    cart.addOffer(half, [product(), bread], 'b1');
    expect(cart.offerEntries.first.minimumMet, isFalse);
    expect(cart.totalPrice, 300);
    expect(cart.offerEntries.first.missingForMinimum, closeTo(900, 0.001));
    // What goes to the server is at full price too.
    expect(cart.items.every((i) => !i.product.hasOffer), isTrue);

    // Four bundles = 1200: the minimum is reached, 50% applies.
    cart.updateOfferQuantity('o50', 4);
    expect(cart.offerEntries.first.minimumMet, isTrue);
    expect(cart.totalPrice, closeTo(600, 0.001));
    expect(cart.items.every((i) => i.product.hasOffer), isTrue);

    // Back to three (900): full price again.
    cart.updateOfferQuantity('o50', 3);
    expect(cart.totalPrice, 900);
  });

  test('products of the offer added on their own count towards the bundle\'s minimum', () {
    final cart = CartService();
    final half = OfferItem(
      id: 'o50', businessId: 'b1', title: '50%', discountType: 'percentage', discountValue: 50,
      minPurchase: 1200, productIds: const ['p1', 'p2'],
    );
    final bread = ProductItem(id: 'p2', name: 'Bread', price: 210);
    cart.addOffer(half, [product(), bread], 'b1'); // 300
    cart.add(bread, 3, 'b1'); // +630 = 930, still under
    cart.debugSetOffers([half]);
    expect(cart.offerEntries.first.minimumMet, isFalse);
    cart.add(product(), 3, 'b1'); // +270 = 1200
    expect(cart.offerEntries.first.minimumMet, isTrue);
    // A product outside the offer does not help.
    final other = CartService();
    other.addOffer(half, [product(), bread], 'b1');
    other.add(ProductItem(id: 'p9', name: 'Other', price: 5000), 1, 'b1');
    other.debugSetOffers([half]);
    expect(other.offerEntries.first.minimumMet, isFalse);
  });

  test('an offer without a minimum applies at once', () {
    final cart = CartService();
    cart.add(product(), 1, 'b1');
    cart.debugSetOffers([offer()]);
    expect(cart.productItems.first.product.hasOffer, isTrue);
    expect(cart.totalPrice, closeTo(63, 0.001));
  });
}
