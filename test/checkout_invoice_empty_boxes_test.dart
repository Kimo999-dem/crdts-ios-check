import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/checkout/checkout_invoice_screen.dart';
import 'package:crdts/services/product_service.dart';
import 'package:crdts/services/socket_service.dart';

import 'support/mock_wallet_http.dart';

const _biz = 'b1';
const _titles = ['الدفع بفاوتشر', 'الدفع بالكاش باك', 'الدفع بالنقاط', 'الدفع ببطاقة هدايا'];

/// The invoice shows a «pay with …» box only for what the customer really has at this store: an empty way of paying
/// leaves no box (and no gap), what they have stays.
Future<void> _open(WidgetTester tester, MockWalletHttp mock) async {
  tester.view.physicalSize = const Size(411, 2400);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
  addTearDown(dotenv.clean);
  SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});
  final previous = HttpOverrides.current;
  HttpOverrides.global = mock.overrides;
  addTearDown(() => HttpOverrides.global = previous);

  final nav = GlobalKey<NavigatorState>();
  await tester.pumpWidget(
    CartProvider(
      child: MaterialApp(
        navigatorKey: nav,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: const SizedBox(),
      ),
    ),
  );
  await tester.pumpAndSettle();
  CartProvider.of(nav.currentContext!).add(ProductItem(id: 'p1', name: 'بيتزا', price: 240), 1, _biz);
  nav.currentState!.push(
    MaterialPageRoute<void>(
      builder: (_) => const CheckoutInvoiceScreen(shippingFee: 0, shippingZoneId: 'z1', notes: '', freeShipping: true, shippingType: 'delivery'),
    ),
  );
  for (var i = 0; i < 6; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
  }
}

Future<void> _close(WidgetTester tester) async {
  SocketService.socket.dispose();
  await tester.pump(const Duration(seconds: 25));
}

MockWalletHttp _baseMock() => MockWalletHttp()
  ..getBodies['/api/public/store-payment-methods/$_biz'] = {'data': <Object?>[]}
  ..postBodies['/api/rewards/preview'] = (status: 200, body: {'pointsEarned': 0, 'rewards': <Object?>[], 'totalDiscount': 0})
  ..postBodies['/api/public/cashback-preview/$_biz'] = (status: 200, body: {'cashback': 0});

void main() {
  testWidgets('a wallet with nothing in it leaves no pay boxes at all', (tester) async {
    final mock = _baseMock()
      ..getBodies['/api/my-wallet/gift-cards'] = {'data': <Object?>[]}
      ..getBodies['/api/my-cashback-balance'] = {'balance': 0, 'max_per_order': 0, 'allowed': true};
    await _open(tester, mock);
    for (final title in _titles) {
      expect(find.text(title), findsNothing, reason: title);
    }
    expect(tester.takeException(), isNull);
    await _close(tester);
  });

}
