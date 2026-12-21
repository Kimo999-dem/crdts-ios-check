import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/gift_cards/widgets/gift_card_row.dart';

/// A gift card row offers a QR affordance that shows the raw card code, so
/// the customer can let the cashier scan it instead of reading it out.
void main() {
  testWidgets('gift card row: a QR affordance that shows the raw code', (tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final card = <String, dynamic>{
      'id': 'card-ok',
      'title': 'كارت هدية',
      'code': 'GC-OK-1234',
      'remaining_value': 250,
      'is_redeemed': 0,
      'status': 'active',
      'expires_at': '2030-01-01 00:00:00',
      'business_id': 'b1',
      'business_logo': null,
    };

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: SingleChildScrollView(child: GiftCardRow(item: card)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The code is readable straight from the row.
    expect(find.text('GC-OK-1234'), findsOneWidget);
    expect(find.byIcon(Icons.qr_code_2), findsOneWidget);

    // Tapping the affordance opens the scannable code.
    await tester.tap(find.byIcon(Icons.qr_code_2));
    await tester.pumpAndSettle();
    expect(find.byType(QrImageView), findsOneWidget);
    expect(
      find.byKey(const ValueKey('gift-card-qr-GC-OK-1234')),
      findsOneWidget,
    );
    expect(find.text('GC-OK-1234'), findsNWidgets(2));

    expect(tester.takeException(), isNull);
  });
}
