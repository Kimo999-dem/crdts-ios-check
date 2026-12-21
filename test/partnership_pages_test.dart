import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/screens/partnership/partner_campaign_screen.dart';
import 'package:crdts/screens/partnership/partnership_page_screen.dart';
import 'package:crdts/services/partner_deal_service.dart';
import 'package:crdts/services/partnership_page_service.dart';

/// The app's two partnership pages, from the design «الشراكة 2»: the partnership page (hero banner, the two stores, one card
/// per campaign, share) and the campaign page (banner, three steps, before you order, order button, share).
const pizza = PartnerStoreRef(id: 'b1', name: 'بيتزا كينج', slug: 'bazooka');
const bun = PartnerStoreRef(id: 'b2', name: 'كافيه بُن', slug: 'bun');

PartnerCampaignCard gift() => PartnerCampaignCard(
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

PartnerCampaignCard discount() => PartnerCampaignCard(
  id: 'c2',
  number: 2,
  terms: const PartnerDealTerms(min: 150, type: 'percent', value: 20, cap: 60, valid: 7, channel: 'الفروع'),
  scope: const DealScope(reward: ['البيتزا']),
  from: bun,
  to: pizza,
  imageUrl: '/uploads/partner-media/x.webp',
);

PartnershipPage page({String? banner}) => PartnershipPage(
  pairId: 'p1',
  shareUrl: 'https://bazookaXbun.crdts.app',
  stores: const [pizza, bun],
  bannerUrl: banner,
  campaigns: [gift(), discount()],
);

Widget app(Widget home) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('en'), Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: home,
);

void main() {
  setUp(() => dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api'));

  test('the words of the cards come from the deal', () {
    expect(partnerCardLabel(gift(), true), 'هدية من الشريك');
    expect(partnerCardTitle(gift(), true), 'قهوة على حسابنا');
    expect(partnerCardSubtitle(gift(), true), 'اطلب بـ٣٠٠ ج.م من بيتزا كينج');
    expect(partnerCardDetailsLink(gift(), true), 'تفاصيل حملة قهوة');
    expect(partnerCardLabel(discount(), true), 'خصم من الشريك');
    expect(partnerCardTitle(discount(), true), 'خصم ٢٠٪ على البيتزا');
    expect(partnerCardDetailsLink(discount(), true), 'تفاصيل حملة الخصم');
    expect(partnerCampaignsCount(1, true), 'حملة متاحة');
    expect(partnerCampaignsCount(2, true), 'حملتان متاحتان');
    expect(partnerCampaignsCount(5, true), '٥ حملات متاحة');
    expect(partnerHeroTitle(page()), 'بيتزا كينج × كافيه بُن');
    expect(partnerCampaignHeroTitle(gift(), true), 'قهوة هدية\nمن كافيه بُن.');
    expect(partnerCampaignKicker(gift(), true), 'حملة مشتركة / ٠١');
    final steps = partnerCampaignSteps(gift(), true);
    expect(steps[0], ('اطلب من بيتزا كينج', 'الحد الأدنى للطلب ٣٠٠ ج.م.'));
    expect(steps[2].$1, 'استبدلها في كافيه بُن');
    expect(steps[2].$2, 'اعرض كود القسيمة للكاشير وخد قهوة.');
    final rows = partnerBeforeYouOrder(gift(), true);
    expect(rows[0], ('آخر يوم للحملة', '٣١ ديسمبر ٢٠٢٦'));
    expect(rows[1], ('صلاحية القسيمة', '٧ أيام من وقت اكتسابها'));
    expect(rows[2], ('الفروع المشاركة', 'المعادي • الزمالك'));
    expect(partnerTermsList(discount(), true).any((t) => t.contains('أقصى قيمة للخصم ٦٠')), isTrue);
  });

  test('a campaign page is read from the public endpoint shape', () {
    final p = PartnershipPage.fromJson({
      'pair_id': 'p1',
      'share_url': 'https://bazookaXbun.crdts.app',
      'stores': [
        {'id': 'b1', 'name': 'بيتزا كينج', 'logo_url': '/u/a.png', 'slug': 'bazooka'},
        {'id': 'b2', 'name': 'كافيه بُن'},
      ],
      'banner_url': '/uploads/partner-media/b.webp',
      'campaigns': [
        {
          'id': 'c1',
          'number': 1,
          'terms': {'min': 300, 'type': 'gift', 'valid': 7, 'channel': 'الفروع', 'gift': 'قهوة'},
          'scope': {'buy': null, 'reward': null},
          'image_url': '/uploads/partner-media/i.webp',
          'banner_url': null,
          'from': {'id': 'b1', 'name': 'بيتزا كينج'},
          'to': {'id': 'b2', 'name': 'كافيه بُن'},
          'ends_at': '2026-12-31T00:00:00Z',
        },
      ],
    });
    expect(p.stores.length, 2);
    expect(p.bannerUrl, '/uploads/partner-media/b.webp');
    expect(p.campaigns.single.isGift, isTrue);
    expect(p.campaigns.single.imageUrl, '/uploads/partner-media/i.webp');
    expect(p.campaigns.single.bannerUrl, isNull);
    expect(p.campaigns.single.to.name, 'كافيه بُن');
  });

  testWidgets('the partnership page: hero, the two stores, a card per campaign, share', (tester) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final opened = <String>[];
    final shared = <String>[];
    await tester.pumpWidget(
      app(
        PartnershipPageScreen(
          pairKey: 'bazookaXbun',
          loader: (_) async => page(),
          campaignLoader: (_) async => gift(),
          openStore: (s) async => opened.add(s.id),
          share: (text, url) async => shared.add(url),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('صفحة الشراكة'), findsOneWidget);
    expect(find.byKey(const Key('partner-hero-title')), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('partner-hero-title'))).data, 'بيتزا كينج × كافيه بُن');
    expect(find.text('حملتان متاحتان'), findsOneWidget);
    expect(find.text('قهوة على حسابنا'), findsOneWidget);
    expect(find.text('خصم ٢٠٪ على البيتزا'), findsOneWidget);
    expect(find.text('01'), findsOneWidget);
    expect(find.text('02'), findsOneWidget);

    // a store card opens that store's profile
    await tester.tap(find.byKey(const Key('partner-store-b2')));
    await tester.pump();
    expect(opened, ['b2']);

    // the share button hands the partnership's link to the share sheet
    await tester.scrollUntilVisible(find.byKey(const Key('partner-share-page')), 200);
    await tester.tap(find.byKey(const Key('partner-share-page')));
    await tester.pump();
    expect(shared, ['https://bazookaXbun.crdts.app']);

    // a campaign card opens its page
    await tester.scrollUntilVisible(find.byKey(const Key('partner-campaign-c1')), -200);
    await tester.tap(find.byKey(const Key('partner-campaign-c1')));
    await tester.pumpAndSettle();
    expect(find.text('تفاصيل الحملة'), findsOneWidget);
    expect(tester.widget<Text>(find.byKey(const Key('partner-campaign-title'))).data, 'قهوة هدية\nمن كافيه بُن.');
  });
}
