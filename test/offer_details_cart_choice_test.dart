import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/main_widgets/app_toast.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/offer_details/offer_details_screen.dart';
import 'package:crdts/services/offer_service.dart';
import 'package:crdts/services/socket_service.dart';

import 'support/mock_wallet_http.dart';

final _offerJson = {
  'id': 'o1', 'business_id': 'b1', 'title': 'عرض الصيف', 'discount_type': 'percentage', 'discount_value': 20,
  'product_ids': 'p1,p2',
};
final _products = [
  {'id': 'p1', 'name': 'Avocado', 'price': 90},
  {'id': 'p2', 'name': 'Bread', 'price': 210},
];

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  // Translations are read once outside any test (rootBundle caches futures per test zone); toasts reset between tests.
  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await AppLocalizations(const Locale('ar')).load();
  });
  tearDown(AppToast.reset);

  // The cart already holds the offer with only Avocado chosen (Bread was unticked when it was added).
  Future<void> boot(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({
      'cart_items_v1': jsonEncode([
        {'type': 'offer', 'offer': _offerJson, 'products': [_products.first], 'businessId': 'b1', 'quantity': 2},
      ]),
    });
    final mock = MockWalletHttp()
      ..getBodies['/api/public/products/b1'] = {'data': _products}
      ..getBodies['/api/public/offers/b1'] = {'data': [_offerJson]};
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);

    await t.pumpWidget(
      CartProvider(
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          home: OfferDetailsScreen(offer: OfferItem.fromJson(_offerJson), businessId: 'b1', viewOnly: true),
        ),
      ),
    );
    await _settle(t);
  }

  CartService cartOf(WidgetTester t) => CartProvider.of(t.element(find.byType(OfferDetailsScreen)));

  testWidgets('opened from the cart, the page shows what the cart holds, and a new choice updates the cart', (t) async {
    await boot(t);
    expect(cartOf(t).offerEntry('o1')!.products.map((p) => p.id), ['p1']);
    // Not both ticked again: the button is still «view cart» until the choice changes.
    expect(find.text('عرض السلة'), findsOneWidget);
    expect(find.text('حدّث السلة'), findsNothing);

    // Tick Bread, untick Avocado: the cart is not touched yet, the button offers to update it.
    await t.tap(find.text('Bread'));
    await t.pump();
    await t.tap(find.text('Avocado'));
    await t.pump();
    expect(find.text('حدّث السلة'), findsOneWidget);
    expect(cartOf(t).offerEntry('o1')!.products.map((p) => p.id), ['p1']);

    await t.tap(find.text('حدّث السلة'));
    await t.pump();
    final entry = cartOf(t).offerEntry('o1')!;
    expect(entry.products.map((p) => p.id), ['p2']);
    expect(entry.quantity, 2); // the quantity stays
    expect(entry.products.first.hasOffer, isTrue);
    // 210 at 20% off, two bundles.
    expect(cartOf(t).totalPrice, closeTo(336, 0.001));
    expect(find.text('عرض السلة'), findsOneWidget);
    await _settle(t);
    // Let the toast leave and drop the page before the test ends (no timer left running).
    AppToast.reset();
    SocketService.disconnect(); // the cart's live-offers socket, opened when it loaded
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('choosing back what the cart already has needs no update', (t) async {
    await boot(t);
    await t.tap(find.text('Bread'));
    await t.pump();
    expect(find.text('حدّث السلة'), findsOneWidget);
    await t.tap(find.text('Bread'));
    await t.pump();
    expect(find.text('عرض السلة'), findsOneWidget);
    await _settle(t);
    // Let the toast leave and drop the page before the test ends (no timer left running).
    AppToast.reset();
    SocketService.disconnect(); // the cart's live-offers socket, opened when it loaded
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}
