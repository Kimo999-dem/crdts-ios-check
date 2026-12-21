import 'dart:io';

import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/services/product_service.dart';

import 'support/mock_wallet_http.dart';

ProductItem _product(String id, String name, double price) =>
    ProductItem(id: id, name: name, price: price);

void main() {
  Future<MockWalletHttp> boot() async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});
    final mock = MockWalletHttp();
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);
    return mock;
  }

  Map<String, Object?> reward(String status, {String product = 'gift'}) => {
    'id': 'cr-$status',
    'status': status,
    'product_id': product,
    'business_id': 'b1',
  };

  test('a gift already handed over leaves the cart; the paid line stays', () async {
    final mock = await boot();
    mock.getBodies['/api/my-wallet/rewards'] = {
      'data': [reward('used')],
    };
    final cart = CartService();
    cart.add(_product('latte', 'لاتيه', 60), 1, 'b1');
    cart.add(_product('gift', 'قهوة الهدية', 40), 1, 'b1', isFreebie: true);
    expect(cart.productItems.length, 2);

    await cart.pruneSpentFreebies();
    expect(cart.productItems.map((i) => i.product.id), ['latte']);
  });

  test('a gift still waiting stays in the cart', () async {
    final mock = await boot();
    mock.getBodies['/api/my-wallet/rewards'] = {
      'data': [reward('active')],
    };
    final cart = CartService();
    cart.add(_product('gift', 'قهوة الهدية', 40), 1, 'b1', isFreebie: true);
    await cart.pruneSpentFreebies();
    expect(cart.productItems.length, 1);
  });

  test('an earlier used gift does not remove a newer one that is waiting', () async {
    final mock = await boot();
    mock.getBodies['/api/my-wallet/rewards'] = {
      'data': [reward('used'), reward('granted')],
    };
    final cart = CartService();
    cart.add(_product('gift', 'قهوة الهدية', 40), 1, 'b1', isFreebie: true);
    await cart.pruneSpentFreebies();
    expect(cart.productItems.length, 1);
  });

  test('an unknown wallet answer leaves the cart alone', () async {
    await boot(); // no /my-wallet/rewards body: the request comes back empty
    final cart = CartService();
    cart.add(_product('gift', 'قهوة الهدية', 40), 1, 'b1', isFreebie: true);
    await cart.pruneSpentFreebies();
    expect(cart.productItems.length, 1);
  });
}
