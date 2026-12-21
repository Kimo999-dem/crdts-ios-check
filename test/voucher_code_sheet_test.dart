import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/vouchers/widgets/voucher_code_sheet.dart';

void main() {
  testWidgets('voucher code sheet: QR, code, copy and cashier instructions', (tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // A live voucher, as GET /my-wallet/vouchers emits it.
    final item = <String, dynamic>{
      'id': 'v-1',
      'title': 'خصم 10%',
      'code': 'GAME-285SVHGPXT',
      'is_percentage': 1,
      'discount_value': 10,
      'expires_at': '2027-01-15 12:00:00',
      'is_used': 0,
      'business_name': 'بيتزا كينج',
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
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: VoucherCodeSheet(item: item)),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // What the cashier needs: the voucher's name, the store, the QR and the code.
    expect(find.text('خصم 10%'), findsOneWidget);
    expect(find.text('بيتزا كينج'), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('GAME-285SVHGPXT'), findsOneWidget);
    expect(find.textContaining('الكاشير'), findsOneWidget);

    // Copy puts the code on the clipboard and confirms it.
    await tester.tap(find.byTooltip('نسخ'));
    await tester.pumpAndSettle();
    expect(find.text('تم نسخ الكود'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
