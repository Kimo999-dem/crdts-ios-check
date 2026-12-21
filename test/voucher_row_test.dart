import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/vouchers/widgets/voucher_row.dart';

void main() {
  testWidgets('voucher row: the amount on the card, and only a live voucher opens', (tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final opened = <String>[];

    // Server-shaped rows, as GET /my-wallet/vouchers emits them.
    Map<String, dynamic> voucher({
      required String id,
      required String title,
      int isPercentage = 1,
      double discountValue = 10,
      String? expiresAt,
      Object isUsed = 0,
    }) =>
        {
          'id': id,
          'title': title,
          'code': 'GAME-$id',
          'is_percentage': isPercentage,
          'discount_value': discountValue,
          'expires_at': expiresAt,
          'is_used': isUsed,
          'business_name': 'بيتزا كينج',
          'business_logo': null,
        };

    Widget row(Map<String, dynamic> item) => VoucherRow(
          item: item,
          onTap: () => opened.add(item['id'].toString()),
        );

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
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  // Live percentage voucher — details on the card, tap opens the sheet.
                  row(voucher(id: 'v-1', title: 'خصم 10%', expiresAt: '2027-01-15 12:00:00')),
                  // Live fixed-amount voucher, no expiry.
                  row(voucher(id: 'v-2', title: 'قسيمة 30 جنيه', isPercentage: 0, discountValue: 30)),
                  // Already spent.
                  row(voucher(id: 'v-3', title: 'خصم 20%', discountValue: 20, isUsed: 1)),
                  // Expired.
                  row(voucher(id: 'v-4', title: 'خصم 15%', discountValue: 15, expiresAt: '2026-01-01 12:00:00')),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // The card carries the voucher's own details: title, store, expiry, amount.
    expect(find.text('خصم 10%'), findsOneWidget);
    expect(find.text('بيتزا كينج • ينتهي 15/1/2027'), findsOneWidget);
    expect(find.text('10%'), findsOneWidget);
    expect(find.text('30 ج.م'), findsOneWidget);
    expect(find.text('مستخدم'), findsOneWidget);
    expect(find.text('منتهي'), findsOneWidget);

    // Only live vouchers open the QR/code sheet; used and expired stay inert.
    await tester.tap(find.text('خصم 10%'));
    await tester.pump();
    expect(opened, ['v-1']);

    await tester.tap(find.text('قسيمة 30 جنيه'));
    await tester.pump();
    expect(opened, ['v-1', 'v-2']);

    await tester.tap(find.text('خصم 20%'));
    await tester.tap(find.text('خصم 15%'));
    await tester.pump();
    expect(opened, ['v-1', 'v-2']);

    expect(tester.takeException(), isNull);
  });
}
