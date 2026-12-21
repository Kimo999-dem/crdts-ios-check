import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/screens/partnership/partner_campaign_screen.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partnership_page_service.dart';

/// «تفاصيل الحملة»: banner, the three steps, before you order (with the terms), the order button and the share link.
void main() {
  testWidgets('the campaign page tells how to earn the reward and takes the customer to the buying store', (tester) async {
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
      terms: const PartnerDealTerms(min: 300, type: 'gift', value: 1, cap: 1, valid: 7, channel: 'الفروع والأونلاين', gift: 'قهوة'),
      scope: const DealScope(),
      from: pizza,
      to: bun,
      endsAt: DateTime(2026, 12, 31),
      branches: const ['المعادي', 'الزمالك'],
      shareUrl: 'https://bazookaXbun.crdts.app/c/c1',
    );
    final opened = <String>[];
    final shared = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: PartnerCampaignScreen(
          campaignId: 'c1',
          initial: card,
          loader: (_) async => card,
          openStore: (s) async => opened.add(s.id),
          share: (text, url) async => shared.add(url),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('تفاصيل الحملة'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('partner-campaign-kicker'))).data, 'حملة مشتركة / ٠١');
    expect(find.text('مع كل طلب مؤهل من بيتزا كينج'), findsOneWidget);
    expect(find.text('إزاي تكسب الهدية؟'), findsOneWidget);
    expect(find.text('اطلب من بيتزا كينج'), findsNWidgets(2)); // the first step and the button
    expect(find.text('استلم هديتك في ماي كريدتس'), findsOneWidget);
    expect(find.text('استبدلها في كافيه بُن'), findsOneWidget);
    expect(find.text('٣١ ديسمبر ٢٠٢٦'), findsOneWidget);
    expect(find.text('المعادي • الزمالك'), findsOneWidget);

    // the terms open on a tap
    await tester.scrollUntilVisible(find.byKey(const Key('partner-terms')), 200);
    await tester.tap(find.text('كل الشروط والأحكام'));
    await tester.pumpAndSettle();
    expect(find.textContaining('الحد الأدنى للطلب ٣٠٠ ج.م قبل الشحن'), findsOneWidget);

    // the order button opens the BUYING store; the link is shared
    await tester.scrollUntilVisible(find.byKey(const Key('partner-order-cta')), 200);
    await tester.tap(find.byKey(const Key('partner-order-cta')));
    await tester.pump();
    expect(opened, ['b1']);
    await tester.scrollUntilVisible(find.byKey(const Key('partner-share-campaign')), 200);
    await tester.tap(find.byKey(const Key('partner-share-campaign')));
    await tester.pump();
    expect(shared, ['https://bazookaXbun.crdts.app/c/c1']);
  });
}
