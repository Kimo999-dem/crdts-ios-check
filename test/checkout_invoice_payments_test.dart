import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/checkout/checkout_invoice_screen.dart';
import 'package:crdts/services/order_service.dart';
import 'package:crdts/services/product_service.dart';
import 'package:crdts/services/socket_service.dart';

import 'support/mock_wallet_http.dart';

const _biz = 'b1';

Map<String, Object?> _card(String id, String title, num balance) => {
  'id': id,
  'business_id': _biz,
  'title': title,
  'value': balance,
  'remaining_value': balance,
  'status': 'active',
  'is_redeemed': 0,
};

/// The invoice (third checkout step), driven against canned API answers.
void main() {
  testWidgets('invoice: gift cards pay, cashback limit, earned points only', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(411, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});

    final mock = MockWalletHttp()
      ..getBodies['/api/public/store-payment-methods/$_biz'] = {'data': <Object?>[]}
      ..getBodies['/api/my-wallet/gift-cards'] = {
        'data': [
          _card('g1', 'بطاقة العيد', 100),
          _card('g2', 'بطاقة الترحيب', 500),
          {..._card('other', 'متجر تاني', 90), 'business_id': 'b2'},
        ],
      }
      ..getBodies['/api/my-cashback-balance'] = {
        'balance': 200,
        'max_per_order': 50,
        'allowed': true,
        'max_order_percent': 15,
        'min_order_amount': 0,
        'allow_with_voucher': true,
      }
      ..postBodies['/api/orders'] = (status: 201, body: {'id': 'o1'})
      ..postBodies['/api/rewards/preview'] = (
        status: 200,
        body: {'pointsEarned': 40, 'rewards': <Object?>[], 'totalDiscount': 0},
      )
      ..postBodies['/api/public/cashback-preview/$_biz'] = (
        status: 200,
        body: {'cashback': 0},
      );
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
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const SizedBox(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    CartProvider.of(
      nav.currentContext!,
    ).add(ProductItem(id: 'p1', name: 'بيتزا', price: 240), 1, _biz);
    nav.currentState!.push(
      MaterialPageRoute<void>(
        builder: (_) => const CheckoutInvoiceScreen(
          shippingFee: 0,
          shippingZoneId: 'z1',
          notes: '',
          freeShipping: true,
          shippingType: 'delivery',
        ),
      ),
    );
    for (var i = 0; i < 6; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }

    // ---- cashback: 15% of 240 is 36, below the 50 per-order amount ----
    expect(find.textContaining('الحد الأقصى: 36'), findsOneWidget);
    expect(find.textContaining('الحد الأقصى: 50'), findsNothing);

    // ---- earnings: only points are earned, so only their chip shows ----
    expect(find.text('40 نقطة'), findsOneWidget);
    expect(find.textContaining('0.00 ج.م').evaluate().where((e) {
      return (e.widget as Text).data == '0.00 ج.م';
    }), isEmpty, reason: 'no zero cashback chip');

    // ---- gift cards: this store's only ----
    expect(find.text('الدفع ببطاقة هدايا'), findsOneWidget);
    expect(find.text('بطاقة العيد'), findsOneWidget);
    expect(find.text('متجر تاني'), findsNothing);

    await tester.ensureVisible(find.text('بطاقة العيد'));
    await tester.tap(find.text('بطاقة العيد'));
    await tester.pump();
    expect(find.text('-100 ج.م'), findsOneWidget);
    expect(find.text('-100.00 ج.م'), findsOneWidget, reason: 'totals row');

    // A second card covers what's left, so no payment method is needed.
    expect(find.text('طريقة الدفع'), findsOneWidget);
    await tester.ensureVisible(find.text('بطاقة الترحيب'));
    await tester.tap(find.text('بطاقة الترحيب'));
    await tester.pump();
    expect(find.text('-140 ج.م'), findsOneWidget);
    expect(find.text('طريقة الدفع'), findsNothing);

    // ---- confirming needs no payment method; the zone and cards reach the server ----
    await tester.tap(find.text('تأكيد الطلب'));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
    final body = mock.lastPostBody('/api/orders');
    expect(body?['gift_card_ids'], ['g1', 'g2']);
    expect(body?['shipping_zone_id'], 'z1');

    expect(tester.takeException(), isNull);

    // ---- server refusal codes read as messages ----
    final t = AppLocalizations.of(nav.currentContext!);
    expect(
      OrderService.errorText(Exception('delivery_closed'), t),
      'التوصيل للمنطقة دي متاح في مواعيد الفرع بس',
    );
    expect(OrderService.errorText(Exception('some failure'), t), 'some failure');

    // The cart opens a socket; close it so its connect timers don't outlive us.
    SocketService.socket.dispose();
    await tester.pump(const Duration(seconds: 25));
  });
}
