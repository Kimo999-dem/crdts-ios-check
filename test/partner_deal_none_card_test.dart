import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/discover/store_detail/widgets/partner_deal_card.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partnership_page_service.dart';

/// With no live deal the card shows only when the store has partnerships (own file: a second widget test finds the page empty).
void main() {
  Future<void> pump(WidgetTester tester, List<PartnerDeal> deals, {List<PartnershipPage> pages = const []}) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: PartnerDealCard(businessId: 'b1', loader: (_) async => deals, partnershipsLoader: (_) async => pages),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('no live deal but a partnership: the card is there, with the Crdts mark', (tester) async {
    await pump(tester, const [], pages: [PartnershipPage.fromJson({'pair_id': 'x1', 'partner': {'id': 'p1', 'name': 'بيلي'}, 'campaigns': [{'id': 'c1'}]})]);
    expect(find.byKey(const Key('partner-deal-card')), findsOneWidget);
    expect(find.text('شراكات كريدتس'), findsOneWidget);
    expect(find.text('اكتشف عرض الشراكة ←'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
  });
}
