import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/widgets/store_balance_sheet.dart';
import 'package:crdts/services/socket_service.dart';

import 'support/mock_wallet_http.dart';

/// «استخدم رصيدك»: store -> perks (only gift cards that can pay; free products are packed as their claimed voucher, never as
/// a play id) -> the QR, which says how long it lasts.
void main() {
  testWidgets('use your balance: pick the store, pick the perks, show the code', (tester) async {
    tester.view.physicalSize = const Size(411, 2000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});

    final mock = MockWalletHttp();
    mock.getBodies['/api/my-wallet/points'] = {
      'data': [
        {'business_id': 'b1', 'business_name': 'متجر الاختبار', 'points': 520},
      ],
    };
    mock.getBodies['/api/my-wallet/cashback'] = {'data': <Object?>[]};
    mock.getBodies['/api/my-wallet/vouchers'] = {
      'data': [
        {'id': 'v1', 'business_id': 'b1', 'title': 'فاوتشر خصم 20%', 'discount_value': 20, 'is_percentage': 1},
        // the voucher of the claimed free product must not show twice
        {'id': 'vp', 'business_id': 'b1', 'title': 'قهوة مجانية', 'discount_value': 60, 'is_percentage': 0},
      ],
    };
    mock.getBodies['/api/my-wallet/rewards'] = {'data': <Object?>[]};
    mock.getBodies['/api/my-wallet/game-gifts'] = {
      'data': [
        {'id': 'play-1', 'game_id': 'g1', 'prize_type': 'free_product', 'prize_value': 1, 'prize_name_ar': 'قهوة مجانية', 'business_id': 'b1', 'won': 1, 'kind': 'product', 'claimed_voucher_id': 'vp', 'voucher_used': 0},
        {'id': 'play-2', 'game_id': 'g1', 'prize_type': 'free_product', 'prize_value': 1, 'prize_name_ar': 'كيكة مجانية', 'business_id': 'b1', 'won': 1, 'kind': 'product', 'voucher_used': 0},
        {'id': 'play-3', 'game_id': 'g1', 'prize_type': 'points', 'prize_value': 5, 'business_id': 'b1', 'won': 1, 'voucher_used': 0},
      ],
    };
    mock.getBodies['/api/my-wallet/gift-cards'] = {
      'data': [
        {'id': 'card-ok', 'business_id': 'b1', 'template_name': 'كارت صالح', 'remaining_value': 250, 'is_redeemed': 0, 'status': 'active', 'expires_at': '2030-01-01 00:00:00'},
        {'id': 'card-used', 'business_id': 'b1', 'template_name': 'كارت مستخدم', 'remaining_value': 100, 'is_redeemed': 1, 'status': 'active', 'expires_at': '2030-01-01 00:00:00'},
        {'id': 'card-expired', 'business_id': 'b1', 'template_name': 'كارت منتهي', 'remaining_value': 100, 'is_redeemed': 0, 'status': 'active', 'expires_at': '2020-01-01 00:00:00'},
      ],
    };
    mock.postBodies['/api/my-wallet/pay-code'] = (status: 201, body: {'code': 'PAY-ABCD1234'});
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: Builder(
          builder: (context) => Scaffold(body: Center(child: ElevatedButton(onPressed: () => showStoreBalanceSheet(context), child: const Text('open')))),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
        await tester.pump(const Duration(milliseconds: 300));
      }
    }

    await tester.tap(find.text('open'));
    await settle();

    // ---- 01: the stores ----
    expect(find.text('اختار المتجر'), findsOneWidget);
    expect(find.text('متجر الاختبار'), findsOneWidget);
    expect(find.textContaining('٥٢٠ نقطة'), findsOneWidget);
    await tester.tap(find.byKey(const Key('use-store-b1')));
    await settle();

    // ---- 02: the perks ----
    expect(find.text('اختيار المزايا'), findsOneWidget);
    expect(find.text('كارت صالح'), findsOneWidget);
    expect(find.text('كارت مستخدم'), findsNothing);
    expect(find.text('كارت منتهي'), findsNothing);
    expect(find.text('منتجاتك المجانية'), findsOneWidget);
    expect(find.text('قهوة مجانية'), findsOneWidget, reason: 'the claimed product shows once, not again as a voucher');
    expect(find.byKey(const Key('use-claim-play-2')), findsOneWidget, reason: 'a product not collected yet is offered to collect');
    expect(find.byKey(const Key('use-product-play-3')), findsNothing, reason: 'points are already in the balance');
    expect(find.byKey(const Key('use-no-rewards')), findsOneWidget);

    ElevatedButton create() => tester.widget<ElevatedButton>(find.byKey(const Key('use-create')));
    expect(create().onPressed, isNull);
    expect(find.text('لسه ما اخترتش'), findsOneWidget);

    // points: «الكل» takes everything, minus takes one back
    await tester.tap(find.byKey(const Key('use-points-all')));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('use-points-value'))).data, '٥٢٠');
    expect(create().onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('use-card-card-ok')));
    await tester.tap(find.byKey(const Key('use-product-play-1')));
    await tester.tap(find.byKey(const Key('use-voucher-v1')));
    await tester.pump();
    expect(tester.widget<Text>(find.byKey(const Key('use-summary'))).data, '٥٢٠ نقطة + فاوتشر + منتج مجاني + بطاقة هدية');

    // ---- 03: the code ----
    await tester.tap(find.byKey(const Key('use-create')));
    await settle();
    expect(find.text('ورّي الكود للكاشير'), findsOneWidget);
    expect(find.text('PAY-ABCD1234'), findsOneWidget);
    expect(find.textContaining('30 دقيقة'), findsOneWidget);
    expect(find.textContaining('قيمة بطاقات الهدايا'), findsOneWidget);

    final payload = mock.lastPostBody('/api/my-wallet/pay-code')!;
    expect(payload['gift_card_ids'], ['card-ok']);
    expect(payload['voucher_ids'], ['v1', 'vp'], reason: 'the free product goes as its voucher');
    expect(payload['points'], 520);
    expect(payload['game_gift_ids'], isEmpty);
    expect(tester.takeException(), isNull);

    SocketService.socket.dispose();
    await tester.pump(const Duration(seconds: 25));
  });
}
