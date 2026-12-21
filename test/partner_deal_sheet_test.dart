import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/discover/store_detail/widgets/partner_deal_card.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partnership_page_service.dart';

/// Tapping the card on the store page opens «شراكات المتجر» (a page, not a sheet): a card per partnership, with its banner,
/// the two brands and what its campaigns give (its own file: a second widget test in a file finds the page empty).
void main() {
  const deal = PartnerDeal(
    campaignId: 'c1',
    partnerId: 'p1',
    partnerName: 'كافيه بُن',
    terms: PartnerDealTerms(min: 300, type: 'gift', value: 1, cap: 1, valid: 7, channel: 'الفروع', gift: 'قهوة'),
  );
  const pizza = PartnerStoreRef(id: 'b1', name: 'بيتزا كينج');
  const bun = PartnerStoreRef(id: 'p1', name: 'كافيه بُن');
  final page = PartnershipPage(
    pairId: 'pair1',
    shareUrl: 'https://x',
    stores: const [pizza, bun],
    campaigns: [
      PartnerCampaignCard(
        id: 'c1',
        number: 1,
        terms: const PartnerDealTerms(min: 300, type: 'gift', value: 1, cap: 1, valid: 7, channel: 'الفروع', gift: 'قهوة'),
        scope: const DealScope(),
        from: pizza,
        to: bun,
      ),
      PartnerCampaignCard(
        id: 'c2',
        number: 2,
        terms: const PartnerDealTerms(min: 150, type: 'percent', value: 20, cap: 60, valid: 7, channel: 'الفروع'),
        scope: const DealScope(reward: ['البيتزا']),
        from: bun,
        to: pizza,
      ),
    ],
  );

  testWidgets('tapping opens the store partnerships page', (tester) async {
    tester.view.physicalSize = const Size(390, 1200);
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
            child: PartnerDealCard(
              businessId: 'b1',
              storeName: 'بيتزا كينج',
              loader: (_) async => const [deal],
              partnershipsLoader: (_) async => [page],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('partner-deal-card')));
    await tester.pumpAndSettle();

    expect(find.text('شراكات المتجر'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('store-partnerships-kicker'))).data, 'من متجر بيتزا كينج');
    expect(tester.widget<Text>(find.byKey(const Key('store-partnerships-title'))).data, 'مكافآتك عند شركائنا');
    expect(find.text('شركاء بيتزا كينج'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('store-partnerships-count'))).data, 'شريك / حملتان');
    expect(find.byKey(const Key('store-partnership-pair1')), findsOneWidget);
    expect(find.text('بيتزا كينج × كافيه بُن'), findsOneWidget);
    expect(find.text('قهوة هدية من كافيه بُن، أو خصم ٢٠٪ على البيتزا من بيتزا كينج.'), findsOneWidget);
    expect(find.text('حملتان متاحتان'), findsOneWidget);
  });
}
