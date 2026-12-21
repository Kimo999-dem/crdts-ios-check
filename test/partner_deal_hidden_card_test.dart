import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/discover/store_detail/widgets/partner_deal_card.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partnership_page_service.dart';

/// A store with no deal and no partnership has no card (own file: a second widget test finds the page empty).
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

  testWidgets('no deal and no partnership: no card at all', (tester) async {
    await pump(tester, const []);
    expect(find.byKey(const Key('partner-deal-card')), findsNothing);
    expect(find.text('شراكات كريدتس'), findsNothing);
  });
}
