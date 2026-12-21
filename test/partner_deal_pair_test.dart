import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/discover/store_detail/widgets/partner_deal_card.dart';
import 'package:crdts/services/partner_deal_service.dart';

/// Both stores of a partnership show it: the two logos side by side (linked), the right wording for the side
/// the customer is on (the details live on the partnerships page the card opens).
void main() {
  // The partnerships request reads the saved sign-in first (signed out here).
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the reward store shows the pair and explains that the reward is used here', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    const deal = PartnerDeal(
      campaignId: 'c1',
      role: 'use',
      partnerId: 'p1',
      partnerName: 'هلي بلي',
      terms: PartnerDealTerms(min: 300, type: 'percent', value: 20, cap: 60, valid: 7, channel: 'الفروع والأونلاين'),
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(20),
            child: PartnerDealCard(businessId: 'b2', storeName: 'بيتزا كينج', loader: (_) async => [deal]),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // the card: two logos together, and the wording for the store where the reward is used
    expect(find.byKey(const Key('partner-logo-pair')), findsOneWidget);
    expect(find.text('مكافأتك من شريكنا، تستخدمها هنا.'), findsOneWidget);
    expect(find.text('طلبك هنا، ومكافأتك عند شريكنا.'), findsNothing);

  });
}
