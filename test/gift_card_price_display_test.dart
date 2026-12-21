import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/orders/widgets/gift_card_order_card.dart';
import 'package:crdts/screens/wallet/gift_cards/gift_card_details_screen.dart';
import 'package:crdts/services/gift_card_store_service.dart';

/// A gift card has TWO numbers: the VALUE the customer ends up with and the
/// PRICE they pay (a store can sell a 300 card for 250). Both must be visible
/// — showing the value alone is what made the app look like it charged 300.
void main() {
  testWidgets('gift card: the card value and the price paid are both shown', (tester) async {
    tester.view.physicalSize = const Size(411, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // ---- the wallet translations must parse (they carry the new keys) ----
    final walletJson =
        await rootBundle.loadString('assets/translations/wallet/ar.json');
    final walletStrings = json.decode(walletJson) as Map<String, dynamic>;
    expect(walletStrings['gift_card_pay_amount'], 'ادفع {amount}');
    expect(walletStrings['gift_card_bonus_value'], 'قيمة إضافية: {amount}');

    // ---- the template screen: the chip carries the value AND the price ----
    final template = GiftCardTemplate(
      id: 'tpl-1',
      businessId: 'b1',
      name: 'كارت هدية',
      presetAmounts: const [300, 500, 1000],
      prices: const [250, 400, 800],
    );

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: GiftCardDetailsScreen(template: template),
      ),
    );
    await tester.pumpAndSettle();

    // The chip shows the VALUE (300) and, under it, what the customer pays.
    expect(find.text('٣٠٠ ج.م'), findsWidgets);
    expect(find.text('ادفع ٢٥٠ ج.م'), findsOneWidget);

    // The bonus (value - price) is spelled out instead of being hidden.
    expect(find.text('قيمة إضافية: ٥٠ ج.م'), findsOneWidget);

    // ---- the order card: the headline is the price, the value is next to it
    final order = GiftCardOrderItem.fromJson({
      'id': 'o1',
      'business_id': 'b1',
      'template_name': 'كارت هدية',
      'total_value': 600,
      'total_price': 500,
      'quantity': 2,
      'status': 'pending',
      'payment_method': 'branch',
      'buyer_name': 'سارة',
      'created_at': '2026-10-10T14:30:00Z',
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(body: ListView(children: [GiftCardOrderCard(order: order)])),
      ),
    );
    await tester.pumpAndSettle();

    // 500 EGP is what she paid, 600 EGP is what she gets.
    expect(find.text('500 EGP'), findsOneWidget);
    expect(find.text('قيمة بطاقة الهدايا: 600'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
