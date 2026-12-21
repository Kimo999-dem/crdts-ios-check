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
  'product_ids': 'p1,p2', 'usage_limit_per_user': 1, 'used_by_me': 1,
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

  // The customer already used this «once per customer» offer.
  Future<void> boot(WidgetTester t) async {
    t.view.physicalSize = const Size(390, 1400);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({});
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
          home: OfferDetailsScreen(offer: OfferItem.fromJson(_offerJson), businessId: 'b1'),
        ),
      ),
    );
    await _settle(t);
  }

  testWidgets('an offer the customer already used says so and can not be added', (t) async {
    await boot(t);
    expect(find.byKey(const Key('offer-used-label')), findsOneWidget);
    expect(find.text('تم استخدام العرض'), findsOneWidget);
    expect(find.text('أضف العرض للسلة'), findsNothing);
    await t.tap(find.text('تم استخدام العرض'));
    await t.pump();
    expect(CartProvider.of(t.element(find.byType(OfferDetailsScreen))).offerEntries, isEmpty);
    SocketService.disconnect();
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 10));
  });
}
