import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partner_scope.dart';
import 'package:crdts/services/product_service.dart';

/// A partner reward can be about chosen products / offers only: the voucher carries its scope and the checkout
/// discounts just the lines it covers; the public deal says in words what it covers.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a voucher with no scope covers the whole order', () {
    expect(VoucherScope.parse(null), isNull);
    expect(VoucherScope.parse(''), isNull);
    expect(VoucherScope.parse('{"products":[],"offers":[]}'), isNull);
  });

  test('the scope is read from the voucher with its names', () {
    final s = VoucherScope.parse(
      '{"products":["p1"],"offers":["o1"],"names":{"products":[{"id":"p1","name":"لاتيه"}],"offers":[{"id":"o1","name":"عرض الصباح"}]}}',
    )!;
    expect(s.products, ['p1']);
    expect(s.offers, ['o1']);
    expect(s.names, ['لاتيه', 'عرض الصباح']);
  });

  test('only the covered products of the cart are counted', () {
    final cart = CartService();
    cart.add(ProductItem(id: 'p1', name: 'Latte', price: 60), 2, 'b1');
    cart.add(ProductItem(id: 'p2', name: 'Cake', price: 40), 1, 'b1');
    final scope = VoucherScope.parse('{"products":["p1"],"offers":[]}')!;
    expect(scope.coveredAmount(cart), 120);
    expect(VoucherScope.parse('{"products":["zzz"],"offers":[]}')!.coveredAmount(cart), 0);
  });

  test('the public deal lists what it is about', () {
    final d = PartnerDeal.fromJson({
      'campaign_id': 'c1',
      'role': 'earn',
      'partner': {'id': 'p1', 'name': 'بيلي'},
      'terms': {'min': 300, 'type': 'percent', 'value': 20, 'cap': 60, 'valid': 7, 'channel': 'الفروع'},
      'scope': {
        'buy': {
          'products': [
            {'id': 'a', 'name': 'بيتزا'},
          ],
          'offers': [],
        },
        'reward': {
          'products': [
            {'id': 'b', 'name': 'لاتيه'},
          ],
          'offers': [
            {'id': 'c', 'name': 'عرض الصباح'},
          ],
        },
      },
    });
    expect(d.scope.buy, ['بيتزا']);
    expect(d.scope.reward, ['لاتيه', 'عرض الصباح']);
    expect(PartnerDeal.fromJson({'campaign_id': 'c2', 'partner': {'id': 'p', 'name': 'x'}, 'terms': {}}).scope.reward, isEmpty);
  });
}
