import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/cashback/cashback_screen.dart';
import 'package:crdts/screens/wallet/cashback/cashback_use_page.dart';
import 'package:crdts/services/socket_service.dart';

import 'support/mock_wallet_http.dart';

void main() {
  testWidgets('the balance turns into a code on the use page', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});

    const redeem = '/api/my-wallet/cashback/redeem-code';
    final mock = MockWalletHttp()
      ..getBodies['/api/my-wallet/cashback'] = {
        'data': [
          {'business_id': 'b1', 'business_name': 'كافيه', 'cashback': '120.50'},
          {'business_id': 'b2', 'business_name': 'مطعم', 'cashback': 30},
        ],
      };
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);

    await t.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('en'), Locale('ar')],
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: CashbackScreen(),
      ),
    );
    for (var i = 0; i < 3; i++) {
      await t.runAsync(() => Future.delayed(const Duration(milliseconds: 300)));
      await t.pump();
    }

    // The total across the stores, and each store with its own button.
    expect(find.text('١٥٠٫٥٠ ج.م'), findsOneWidget);
    expect(find.text('١٢٠٫٥٠ ج.م'), findsOneWidget);
    expect(find.text('٣٠ ج.م'), findsOneWidget);
    expect(find.text('٢ متجر'), findsOneWidget);
    final use = AppLocalizations.of(
      t.element(find.byType(CashbackScreen)),
    ).tr('wallet_use_cashback');
    expect(find.text(use), findsNWidgets(2));

    await t.tap(find.text(use).first);
    await t.pumpAndSettle();
    expect(find.byType(CashbackUsePage), findsOneWidget);
    expect(t.takeException(), isNull);

    // Above the balance never reaches the server.
    await t.enterText(find.byType(TextField), '٥٠٠');
    await t.tap(find.text('اعمل الكود'));
    await t.pump();
    expect(find.text('المبلغ أكبر من الرصيد'), findsOneWidget);
    expect(mock.lastPostBody(redeem), isNull);
    ScaffoldMessenger.of(t.element(find.byType(Scaffold).last)).clearSnackBars();
    await t.pump();

    // A refusal keeps the amount box, with the store's reason.
    mock.postBodies[redeem] = (
      status: 400,
      body: {'error': 'cashback exceeds allowed maximum', 'max_per_order': 25},
    );
    await t.enterText(find.byType(TextField), '٣٠');
    await t.tap(find.text('اعمل الكود'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
    await t.pump();
    expect(find.text('أقصى مبلغ للطلب الواحد 25'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    ScaffoldMessenger.of(t.element(find.byType(Scaffold).last)).clearSnackBars();
    await t.pump();

    // The code takes the box's place.
    mock.postBodies[redeem] = (status: 201, body: {'code': '12345678'});
    await t.enterText(find.byType(TextField), '٢٠');
    await t.tap(find.text('اعمل الكود'));
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
    await t.pump();
    expect(mock.lastPostBody(redeem)?['amount'], 20);
    expect(find.text('12345678'), findsOneWidget);
    expect(find.text('قيمة الكود ٢٠ ج.م'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(t.takeException(), isNull);

    SocketService.socket.dispose();
    await t.pump(const Duration(seconds: 25));
  });
}
