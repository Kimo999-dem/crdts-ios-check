import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/partnership/store_partnerships_screen.dart';

/// The partnerships page with none live (they ended while it was open) says so. The store page itself shows no card
/// when the store has no partnerships (partner_deal_hidden_card_test.dart).
void main() {
  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: StorePartnershipsScreen(businessId: 'b1', storeName: 'بيتزا كينج', loader: (_) async => const []),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('no live partnership: the page says so', (tester) async {
    await pump(tester);
    expect(find.byKey(const Key('store-partnerships-empty')), findsOneWidget);
    expect(find.text('مفيش شراكات شغالة دلوقتي.'), findsOneWidget);
    expect(find.byKey(const Key('store-partnerships-title')), findsOneWidget);
  });
}
