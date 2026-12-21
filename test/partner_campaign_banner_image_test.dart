import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/screens/partnership/partner_campaign_screen.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partnership_page_service.dart';

/// A campaign page opens on its banner: the picture only (no kicker, title or subtitle over it).
void main() {
  testWidgets('a campaign with a banner shows the picture, not the text banner', (tester) async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    tester.view.physicalSize = const Size(390, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const pizza = PartnerStoreRef(id: 'b1', name: 'بيتزا كينج');
    const bun = PartnerStoreRef(id: 'b2', name: 'كافيه بُن');
    final card = PartnerCampaignCard(
      id: 'c1',
      number: 1,
      terms: const PartnerDealTerms(min: 300, type: 'gift', value: 1, cap: 1, valid: 7, channel: 'الفروع', gift: 'قهوة'),
      scope: const DealScope(),
      from: pizza,
      to: bun,
      bannerUrl: '/uploads/partner-media/partner-media_1795595693040_rls28p.webp',
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: PartnerCampaignScreen(campaignId: 'c1', initial: card, loader: (_) async => card),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('partner-campaign-banner')), findsOneWidget);
    expect(find.byKey(const Key('partner-campaign-title')), findsNothing);
    expect(find.byKey(const Key('partner-campaign-kicker')), findsNothing);
    // the rest of the page is as before
    expect(find.text('إزاي تكسب الهدية؟'), findsOneWidget);
  });
}
