import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/services/offer_service.dart';
import 'package:crdts/services/product_service.dart';

/// The offer's maximum purchase is how much may be sold at the offer price: past it the offer stops and the rest of the
/// units go back to the regular price (cart total and the lines sent with the order).
ProductItem product() => ProductItem(id: 'p1', name: 'سويتي', price: 150);

OfferItem offer({double? min, double? max}) => OfferItem(
  id: 'o1',
  businessId: 'b1',
  title: '20%',
  discountType: 'percentage',
  discountValue: 20,
  minPurchase: min,
  maxPurchase: max,
  productIds: const ['p1'],
);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the units that fit under the maximum stay at the offer price, the rest go back to the regular price', () {
    final cart = CartService();
    cart.add(product(), 8, 'b1');
    cart.debugSetOffers([offer(max: 1000)]);
    // 8 x 120 = 960 <= 1000: all at the offer price
    expect(cart.totalPrice, closeTo(960, 0.001));

    cart.updateQuantity('p1', 9);
    // the 9th would make 1080: 8 x 120 + 1 x 150
    expect(cart.totalPrice, closeTo(1110, 0.001));
    final lines = cart.items;
    expect(lines.length, 2);
    expect(lines[0].quantity, 8);
    expect(lines[0].product.hasOffer, isTrue);
    expect(lines[0].product.discountedPrice, 120);
    expect(lines[1].quantity, 1);
    expect(lines[1].product.hasOffer, isFalse);
    expect(lines[1].product.discountedPrice, 150);

    cart.updateQuantity('p1', 20);
    expect(cart.totalPrice, closeTo(8 * 120 + 12 * 150, 0.001));
  });

  test('an offer without a maximum discounts every unit', () {
    final cart = CartService();
    cart.add(product(), 20, 'b1');
    cart.debugSetOffers([offer()]);
    expect(cart.totalPrice, closeTo(2400, 0.001));
    expect(cart.items.length, 1);
  });

  test('an offer whose maximum is below one unit at the offer price does not apply', () {
    final cart = CartService();
    cart.add(product(), 2, 'b1');
    cart.debugSetOffers([offer(max: 100)]);
    expect(cart.productItems.first.product.hasOffer, isFalse);
    expect(cart.totalPrice, 300);
  });

  test('the offer shows on a product only while its price is inside the offer minimum and maximum', () {
    expect(offer(min: 100, max: 500).coversProductPrice(150), isTrue);
    expect(offer(min: 200).coversProductPrice(150), isFalse);
    expect(offer(max: 100).coversProductPrice(150), isFalse); // 120 at the offer price > 100
    expect(offer().coversProductPrice(150), isTrue);
  });
  test('a store-wide offer only discounts the first part of the cart, up to its maximum purchase', () {
    final o = OfferItem(id: 'o2', businessId: 'b1', title: '20%', discountType: 'percentage', discountValue: 20, minPurchase: 500, maxPurchase: 1000);
    expect(o.discountFor(800), closeTo(160, 0.001));
    expect(o.discountFor(1500), closeTo(200, 0.001)); // 20% of 1000, not of 1500
    final fixed = OfferItem(id: 'o3', businessId: 'b1', title: '50', discountType: 'fixed', discountValue: 50, maxPurchase: 30);
    expect(fixed.discountFor(100), 30);
  });
}
