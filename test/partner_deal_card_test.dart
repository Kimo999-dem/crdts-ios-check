import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/discover/store_detail/widgets/partner_deal_card.dart';
import 'package:crdts/services/partner_deal_service.dart';

/// «شراكات كريدتس» on a store's page: one card under the membership strip, the same on every tab; tapping it
/// opens the offer. With no live deal the card still shows (Crdts mark) and opens a short explanation.
void main() {
  // The partnerships request reads the saved sign-in first (signed out here).
  setUp(() => SharedPreferences.setMockInitialValues({}));

  const deal = PartnerDeal(
    campaignId: 'c1',
    partnerId: 'p1',
    partnerName: 'بيلي',
    terms: PartnerDealTerms(min: 300, type: 'percent', value: 20, cap: 60, valid: 7, channel: 'الفروع والأونلاين'),
  );

  Future<void> pump(WidgetTester tester, List<PartnerDeal> deals) async {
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
            child: PartnerDealCard(businessId: 'b1', loader: (_) async => deals),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  test('the terms read back as the customer sees them', () {
    expect(deal.terms.reward(true), 'خصم 20٪');
    expect(deal.terms.reward(false), '20% off');
    const fixed = PartnerDealTerms(min: 200, type: 'fixed', value: 50, cap: 50, valid: 7, channel: '');
    expect(fixed.reward(true), 'خصم 50 ج.م');
    const gift = PartnerDealTerms(min: 200, type: 'gift', value: 1, cap: 1, valid: 7, channel: '', gift: 'قهوة مجانية');
    expect(gift.reward(true), 'قهوة مجانية');
  });

  test('a deal is read from the public endpoint shape', () {
    final d = PartnerDeal.fromJson({
      'campaign_id': 'c9',
      'partner': {'id': 'p9', 'name': 'نون', 'logo_url': '/uploads/n.png', 'slug': 'noon'},
      'terms': {'min': 150, 'type': 'percent', 'value': 15, 'cap': 40, 'valid': 10, 'channel': 'الفروع'},
      'ends_at': '2026-12-01T10:00:00.000Z',
    });
    expect(d.partnerName, 'نون');
    expect(d.terms.valid, 10);
    expect(d.endsAt, isNotNull);
  });

  testWidgets('shows the card with the three lines of the design', (tester) async {
    await pump(tester, const [deal]);
    expect(find.byKey(const Key('partner-deal-card')), findsOneWidget);
    expect(find.text('شراكات كريدتس'), findsOneWidget);
    expect(find.text('طلبك هنا، ومكافأتك عند شريكنا.'), findsOneWidget);
    expect(find.text('اكتشف عرض الشراكة ←'), findsOneWidget);
  });


}
