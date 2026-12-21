import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/screens/partnership/partnership_page_screen.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partnership_page_service.dart';

/// The partnership page opens on its banner: the picture the stores set, with no words on it.
void main() {
  testWidgets('a partnership with a banner shows the picture at the top and no hero text', (tester) async {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    const pizza = PartnerStoreRef(id: 'b1', name: 'بيتزا كينج');
    const bun = PartnerStoreRef(id: 'b2', name: 'كافيه بُن');
    final page = PartnershipPage(
      pairId: 'p1',
      shareUrl: 'https://x',
      stores: const [pizza, bun],
      bannerUrl: '/uploads/partner-media/partner-media_1795595676366_jq2mze.webp',
      campaigns: [
        PartnerCampaignCard(
          id: 'c1',
          number: 1,
          terms: const PartnerDealTerms(min: 300, type: 'gift', value: 1, cap: 1, valid: 7, channel: 'الفروع', gift: 'قهوة'),
          scope: const DealScope(),
          from: pizza,
          to: bun,
          imageUrl: '/uploads/partner-media/partner-media_1795595689692_3fns53.webp',
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: PartnershipPageScreen(pairKey: 'p1', loader: (_) async => page),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('partner-hero')), findsOneWidget);
    expect(find.byKey(const Key('partner-banner')), findsOneWidget);
    expect(find.byKey(const Key('partner-hero-title')), findsNothing, reason: 'the banner is a picture, not text');
    expect(find.text('اطلب من براند، واتكافأ عند التاني.'), findsNothing);
    // the campaign card (its own image) is still there
    expect(find.byKey(const Key('partner-campaign-c1')), findsOneWidget);
  });
}
