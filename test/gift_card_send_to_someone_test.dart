import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/gift_cards/gift_card_details_screen.dart';
import 'package:crdts/services/gift_card_store_service.dart';

/// «الكارت لمين؟»: buying for someone else needs a number that belongs to a
/// CRDTS account, and the purchase carries that person with it.
void main() {
  testWidgets('gift card: «هدية لحد» needs a found recipient', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final bought = <(double, double?, GiftRecipient?)>[];
    final asked = <String>[];

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: GiftCardDetailsScreen(
          template: GiftCardTemplate(
            id: 't1',
            businessId: 'b1',
            name: 'كارت هدية',
            presetAmounts: const [100, 250, 500, 1000],
          ),
          storeName: 'العبد',
          onBuy: (amount, price, gift) => bought.add((amount, price, gift)),
          lookupRecipient: (phone) async {
            asked.add(phone);
            return phone == '01012345678'
                ? {'name': 'منى'}
                : {'error': 'recipient_not_found'};
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Four values wrap onto a second row; thousands are separated.
    expect(find.text('١,٠٠٠ ج.م'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('gift-amount-250')));
    await tester.pump();

    // For myself: bought straight away, with nobody attached.
    await tester.tap(find.byKey(const ValueKey('gift-buy')));
    expect(bought.single.$1, 250);
    expect(bought.single.$3, isNull);
    bought.clear();

    await tester.ensureVisible(find.byKey(const ValueKey('gift-for-someone')));
    await tester.tap(find.byKey(const ValueKey('gift-for-someone')));
    await tester.pump();

    // No number yet: the button does nothing.
    await tester.tap(find.byKey(const ValueKey('gift-buy')));
    expect(bought, isEmpty);

    // A number with no account says so and still cannot buy.
    final phone = find.byKey(const ValueKey('gift-phone'));
    await tester.ensureVisible(phone);
    await tester.enterText(phone, '01099999999');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(find.text('الرقم ده مش مسجل على كريدتس'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('gift-buy')));
    expect(bought, isEmpty);

    // Arabic digits are read too, and the found name is shown.
    await tester.enterText(phone, '٠١٠١٢٣٤٥٦٧٨');
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();
    expect(asked.last, '01012345678');
    expect(find.text('الهدية هتروح لـ منى'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('gift-buy')));
    expect(bought.single.$1, 250);
    expect(bought.single.$3!.phone, '01012345678');
    expect(bought.single.$3!.name, 'منى');
    expect(tester.takeException(), isNull);
  });
}
