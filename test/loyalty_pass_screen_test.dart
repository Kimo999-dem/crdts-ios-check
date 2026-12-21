import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_pass_screen.dart';
import 'package:crdts/services/loyalty_card_service.dart';

import 'support/loyalty_host.dart';

LoyaltyCard card(int stamps, {String status = 'active'}) => LoyaltyCard.fromJson({
  'id': 'c1',
  'program_id': 'p1',
  'business': {'id': 'b1', 'name': 'متجر'},
  'name': 'قهوة',
  'title': 'قهوة',
  'stamps_required': 8,
  'stamps': stamps,
  'status': status,
  'color': '#FFE133',
  'reward': {'label': 'قهوة مجانية', 'quantity': 1, 'valid_days': 30},
  'rules': {'min_hours_between': 0, 'max_stamps_per_day': 1, 'card_valid_days': 90},
});

Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 3; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 80)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(loadLoyaltyTranslations);

  testWidgets('shows the customer their own QR for the cashier', (tester) async {
    await tester.pumpWidget(loyaltyHost(LoyaltyPassScreen(
      loader: () async => LoyaltyPass(code: 'LCP1.abc.123.sig', expiresAt: DateTime.now().add(const Duration(minutes: 2))),
      cardsLoader: () async => [card(2)],
    )));
    await settle(tester);
    expect(find.byKey(const Key('lc-pass-qr')), findsOneWidget);
    expect(find.text('اعرض الكود للكاشير'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a failed request says so and offers a retry', (tester) async {
    await tester.pumpWidget(loyaltyHost(LoyaltyPassScreen(
      loader: () async => null,
      cardsLoader: () async => [card(2)],
    )));
    await settle(tester);
    expect(find.byKey(const Key('lc-pass-failed')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('when the cashier stamps the card, the stamp screen opens by itself', (tester) async {
    var stamps = 2;
    await tester.pumpWidget(loyaltyHost(LoyaltyPassScreen(
      loader: () async => LoyaltyPass(code: 'LCP1.abc.123.sig', expiresAt: DateTime.now().add(const Duration(minutes: 2))),
      cardsLoader: () async => [card(stamps)],
    )));
    await settle(tester);
    stamps = 3; // the cashier scanned
    await tester.pump(const Duration(seconds: 6));
    await settle(tester);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('lc-pass-qr')), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
