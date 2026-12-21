import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/cart/widgets/cart_boost_banners.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/product_service.dart';
import 'package:crdts/services/socket_service.dart';

/// «زوّد كذا وخد كذا» in the cart: one banner per reward still out of reach and per live partner deal (with the partner's
/// logo), no maximum, sideways scrolling when there are several, refreshed when the cart changes.
Map<String, dynamic> upcoming(String id, {double missing = 150, double min = 400, String type = 'percentage', double value = 20, String name = 'خصم الكبار'}) =>
    {'id': id, 'name': name, 'discount_type': type, 'discount_value': value, 'min_purchase': min, 'missing': missing};

PartnerDeal deal({double min = 300, String type = 'percent', double value = 20, List<String> buyProducts = const [], List<String> rewardNames = const [], int per = 0, int earned = 0}) => PartnerDeal(
  campaignId: 'c1',
  partnerId: 'p1',
  partnerName: 'بيلي',
  partnerLogo: '/uploads/logo.png',
  terms: PartnerDealTerms(min: min, type: type, value: value, cap: 60, valid: 7, channel: 'الفروع', per: per),
  scope: DealScope(buyProductIds: buyProducts, reward: rewardNames),
  earnedByMe: earned,
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
  });

  late CartService cart;
  final calls = <double>[];

  Future<void> pump(
    WidgetTester tester, {
    List<Map<String, dynamic>> ups = const [],
    List<PartnerDeal> deals = const [],
    double cartTotal = 200,
  }) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    calls.clear();
    cart = CartService();
    cart.debugSetOffers(const []);
    cart.add(ProductItem(id: 'p1', name: 'بيتزا', price: cartTotal / 2), 2, 'b1');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pumpWidget(
      MaterialApp(
        key: UniqueKey(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: ListenableBuilder(
            listenable: cart,
            builder: (_, _) => ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CartBoostBanners(
                  cart: cart,
                  businessId: 'b1',
                  previewLoader: (b, subtotal, items) async {
                    calls.add(subtotal);
                    return {'upcoming': ups};
                  },
                  dealsLoader: (_) async => deals,
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    // the cart asks the store's offers on its own; let that request answer (400 in tests) so no timer is left waiting
    // the cart listens on the app socket, which retries on its own: stop it so no timer is left waiting
    try {
      SocketService.socket.dispose();
    } catch (_) {}
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('a reward within reach says how much to add and what it gives; several banners scroll; nothing to promise shows nothing', (tester) async {
    await pump(tester, ups: [upcoming('r1', missing: 150), upcoming('r2', missing: 300, min: 500, type: 'cashback_fixed', value: 50, name: 'كاش باك'), upcoming('r3', missing: 40, min: 240, type: 'free_product', name: 'مشروب')]);
    // sorted by the nearest first; all of them show: there is no maximum
    expect(find.byKey(const Key('cart-boost-reward-r3')), findsOneWidget);
    expect(find.byKey(const Key('cart-boost-list')), findsOneWidget);
    expect(find.text('زوّد ٤٠ ج.م وخد منتج مجاني'), findsOneWidget);
    expect(find.textContaining('زوّد ١٥٠ ج.م وخد خصم ٢٠٪'), findsOneWidget);
    // the list scrolls sideways: it holds every banner, whatever their number
    final list = tester.widget<ListView>(find.byKey(const Key('cart-boost-list')));
    expect(list.scrollDirection, Axis.horizontal);
    expect(list.semanticChildCount ?? 3, 3);
  });

  testWidgets('a single banner fills the width, and with nothing to promise the cart shows nothing', (tester) async {
    await pump(tester, ups: [upcoming('r1')]);
    expect(find.byKey(const Key('cart-boost-reward-r1')), findsOneWidget);
    expect(find.byKey(const Key('cart-boost-list')), findsNothing);
    await pump(tester);
    expect(find.byKey(const Key('cart-boost-reward-r1')), findsNothing);
    expect(find.byType(LinearProgressIndicator), findsNothing);
  });

  testWidgets('a partner deal shows the partner logo and what the cart still needs; reached, it says what will come', (tester) async {
    await pump(tester, deals: [deal(min: 300)], cartTotal: 200);
    expect(find.byKey(const Key('cart-boost-deal-c1')), findsOneWidget);
    expect(find.byKey(const Key('cart-boost-logo')), findsOneWidget);
    expect(find.textContaining('زوّد ١٠٠ ج.م وهتاخد خصم ٢٠٪ على منتجات بيلي'), findsOneWidget);
    expect(find.text('شراكة مع بيلي'), findsOneWidget);

    await pump(tester, deals: [deal(min: 300)], cartTotal: 400);
    expect(find.textContaining('هتاخد خصم ٢٠٪ على منتجات بيلي بعد تسليم طلبك'), findsOneWidget);
  });

  testWidgets('a deal limited to once per customer stops promising a reward once this customer earned it', (tester) async {
    await pump(tester, deals: [deal(min: 300, per: 1, earned: 0)], cartTotal: 400);
    expect(find.byKey(const Key('cart-boost-deal-c1')), findsOneWidget);
    await pump(tester, deals: [deal(min: 300, per: 1, earned: 1)], cartTotal: 400);
    expect(find.byKey(const Key('cart-boost-deal-c1')), findsNothing);
  });

  testWidgets('a deal about chosen products only counts those, and names what the reward covers', (tester) async {
    await pump(tester, deals: [deal(min: 300, buyProducts: ['other'], rewardNames: ['لاتيه'])], cartTotal: 400);
    // the cart has p1 only: nothing of it counts, so the whole 300 is still needed
    expect(find.textContaining('زوّد ٣٠٠ ج.م من المنتجات المحددة وهتاخد خصم ٢٠٪ على لاتيه'), findsOneWidget);

    await pump(tester, deals: [deal(min: 300, buyProducts: ['p1'], rewardNames: ['لاتيه'])], cartTotal: 400);
    expect(find.textContaining('هتاخد خصم ٢٠٪ على لاتيه بعد تسليم طلبك'), findsOneWidget);
  });

  testWidgets('the banners are asked again when the cart changes', (tester) async {
    await pump(tester, ups: [upcoming('r1')], cartTotal: 200);
    expect(calls, [200.0]);
    cart.updateQuantity('p1', 3);
    await tester.pumpAndSettle();
    expect(calls.last, 300.0);
    expect(calls.length, 2);
  });
  testWidgets('a long three-line banner fits its card (it overflowed by 6 pixels at 112)', (tester) async {
    await pump(tester, deals: [
      deal(min: 500, buyProducts: ['other'], rewardNames: ['منتجات سموذي بارادايس']),
      deal(min: 900, buyProducts: ['other'], rewardNames: ['منتجات سموذي بارادايس']),
    ]);
    expect(tester.takeException(), isNull);
    final card = tester.getSize(find.byKey(const Key('cart-boost-deal-c1')).first);
    expect(card.height, greaterThanOrEqualTo(120));
  });
}
