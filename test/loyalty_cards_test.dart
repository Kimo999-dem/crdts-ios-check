import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/main_widgets/app_toast.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_card_screen.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_checkin_screen.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_cards_row.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_cards_screen.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_redeem_screen.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_result_screens.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_pass_screen.dart';
import 'package:crdts/screens/wallet/loyalty_cards/loyalty_scan_screen.dart';
import 'package:crdts/services/loyalty_card_service.dart';
import 'package:crdts/services/notification_router.dart';

import 'support/mock_wallet_http.dart';

Map<String, Object?> _card({
  int stamps = 3,
  String status = 'active',
  String? id = 'c1',
  String? code,
}) => {
  'id': id,
  'program_id': 'p1',
  'business': {'id': 'b1', 'name': 'كافيه الورد', 'logo_url': null},
  'name': 'بطاقة القهوة',
  'title': 'اشتري ٦ قهوة',
  'stamps_required': 6,
  'color': '#FFE133',
  'stamp_image_url': null,
  'reward': {
    'label': 'قهوة مجانية',
    'quantity': 1,
    'image_url': null,
    'valid_days': 30,
  },
  'rules': {
    'min_hours_between': 12,
    'max_stamps_per_day': 1,
    'card_valid_days': 90,
    'restart_after_reward': true,
  },
  'stamps': stamps,
  'status': status,
  'redeem_code': code,
  'redeem_code_display': code == null ? null : 'LC · 026 418',
};

Future<MockWalletHttp> _boot(WidgetTester t, Widget home, {Locale locale = const Locale('ar')}) async {
  t.view.physicalSize = const Size(390, 1000);
  t.view.devicePixelRatio = 1.0;
  addTearDown(t.view.resetPhysicalSize);
  addTearDown(t.view.resetDevicePixelRatio);
  dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
  addTearDown(dotenv.clean);
  SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});

  final mock = MockWalletHttp();
  final previous = HttpOverrides.current;
  HttpOverrides.global = mock.overrides;
  addTearDown(() => HttpOverrides.global = previous);
  _locale = locale;
  _home = home;
  return mock;
}

late Locale _locale;
late Widget _home;

Future<void> _pump(WidgetTester t) async {
  await t.pumpWidget(
    MaterialApp(
      locale: _locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      home: _home,
    ),
  );
  await _settle(t);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(() => Future.delayed(const Duration(milliseconds: 150)));
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// What the black bar shows: the words of every line in it, joined. From the first roll on, a line is
/// one Text per word (they drop in one after the other), so the whole line is read back from them.
String _bar(WidgetTester t) => t
    .widgetList<Text>(find.descendant(of: find.byKey(const Key('lc-bar')), matching: find.byType(Text)))
    .map((w) => w.data ?? '')
    .join(' ');

void main() {
  const cards = '/api/my-wallet/loyalty-cards';
  const scan = '/api/my-wallet/loyalty-cards/scan';

  // rootBundle caches the futures of loaded strings. Loaded inside a test they
  // would belong to that test's fake-async zone and never finish in the next
  // one, so the translations are read once up front, outside any test.
  tearDown(AppToast.reset);

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    await AppLocalizations(const Locale('ar')).load();
    await AppLocalizations(const Locale('en')).load();
  });

  group('wallet row', () {
    testWidgets('shows the count and opens the loyalty cards', (t) async {
      var taps = 0;
      await _boot(
        t,
        Scaffold(
          body: LoyaltyCardsRow(
            title: 'بطاقات الولاء',
            subtitle: 'اجمع أختام',
            count: 2,
            countLabel: '{n} بطاقة',
            startLabel: 'ابدأ',
            onTap: () => taps++,
          ),
        ),
      );
      await _pump(t);
      expect(find.text('بطاقات الولاء'), findsOneWidget);
      expect(find.text('٢ بطاقة'), findsOneWidget);
      await t.tap(find.byKey(const Key('wallet-loyalty-cards-row')));
      expect(taps, 1);
    });

    testWidgets('a customer without cards sees «ابدأ»', (t) async {
      await _boot(
        t,
        Scaffold(
          body: LoyaltyCardsRow(
            title: 'بطاقات الولاء',
            subtitle: '',
            count: 0,
            countLabel: '{n} بطاقة',
            startLabel: 'ابدأ',
            onTap: () {},
          ),
        ),
      );
      await _pump(t);
      expect(find.text('ابدأ'), findsOneWidget);
    });
  });

  group('cards list', () {
    testWidgets('the store logo is asked from the server and drawn on the card', (t) async {
      final mock = await _boot(t, const LoyaltyCardsScreen());
      mock.getBodies[cards] = {
        'data': [
          _card()..['business'] = {'id': 'b1', 'name': 'كافيه الورد', 'logo_url': '/uploads/logo/a.webp'},
        ],
      };
      await _pump(t);
      String urlOf(Finder f) => (t.widget<Image>(f).image as NetworkImage).url;
      const full = 'http://127.0.0.1:9/uploads/logo/a.webp';
      expect(urlOf(find.byType(Image)), full);

      await t.tap(find.byKey(const Key('lc-row-b1')));
      await t.pumpAndSettle();
      final onCard = find.descendant(of: find.byKey(const Key('lc-card-logo')), matching: find.byType(Image));
      expect(urlOf(onCard), full);
      expect(t.takeException(), isNull);
    });

    testWidgets('lists cards and opens one with its stamps', (t) async {
      final mock = await _boot(t, const LoyaltyCardsScreen());
      mock.getBodies[cards] = {
        'data': [_card()],
      };
      await _pump(t);
      expect(find.text('كافيه الورد'), findsOneWidget);
      expect(find.text('٣ / ٦ أختام'), findsOneWidget);

      await t.tap(find.byKey(const Key('lc-row-b1')));
      await t.pumpAndSettle();
      expect(find.byType(LoyaltyCardScreen), findsOneWidget);
      expect(find.text('قهوة مجانية'), findsOneWidget);
      expect(find.text('٣ من ٦'), findsOneWidget);
      expect(find.text('باقي ٣ أختام على هديتك'), findsOneWidget);
      // Three filled slots show a check, the last one is the gift.
      expect(find.byIcon(Icons.check_rounded), findsNWidgets(3));
      expect(find.byKey(const Key('lc-scan')), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('a store with several cards opens a picker, then the card', (t) async {
      final mock = await _boot(t, const LoyaltyCardsScreen());
      final second = _card(stamps: 1)
        ..['program_id'] = 'p2'
        ..['title'] = 'بطاقة الحلويات';
      final other = _card()
        ..['program_id'] = 'p9'
        ..['business'] = {'id': 'b2', 'name': 'مخبز النور', 'logo_url': null};
      mock.getBodies[cards] = {
        'data': [_card(), second, other],
      };
      await _pump(t);
      // Two stores, not three cards.
      expect(find.byKey(const Key('lc-row-b1')), findsOneWidget);
      expect(find.byKey(const Key('lc-row-b2')), findsOneWidget);
      expect(find.text('٢ بطاقات ولاء'), findsOneWidget);
      expect(find.byIcon(Icons.storefront_rounded), findsNWidgets(2));

      await t.tap(find.byKey(const Key('lc-row-b1')));
      await t.pumpAndSettle();
      expect(find.byType(LoyaltyStoreCardsScreen), findsOneWidget);
      expect(find.byKey(const Key('lc-card-p1')), findsOneWidget);
      expect(find.byKey(const Key('lc-card-p2')), findsOneWidget);

      await t.tap(find.byKey(const Key('lc-card-p2')));
      await t.pumpAndSettle();
      expect(find.byType(LoyaltyCardScreen), findsOneWidget);
      expect(find.text('بطاقة الحلويات'), findsOneWidget);
    });

    testWidgets('no cards: empty state with the scan button', (t) async {
      final mock = await _boot(t, const LoyaltyCardsScreen());
      mock.getBodies[cards] = {'data': <Object?>[]};
      await _pump(t);
      expect(find.text('لسه مفيش بطاقة ولاء'), findsOneWidget);
      expect(find.byKey(const Key('lc-list-scan')), findsOneWidget);
    });

    testWidgets('a failed request offers a retry', (t) async {
      await _boot(t, const LoyaltyCardsScreen());
      await _pump(t);
      expect(find.text('إعادة المحاولة'), findsOneWidget);
    });

    testWidgets('works in English too', (t) async {
      final mock = await _boot(
        t,
        const LoyaltyCardsScreen(),
        locale: const Locale('en'),
      );
      mock.getBodies[cards] = {
        'data': [_card(stamps: 0, status: 'new', id: null)],
      };
      await _pump(t);
      expect(find.text('Loyalty cards'), findsOneWidget);
      expect(find.text('Get your first stamp'), findsOneWidget);
    });
  });

  group('scan flow', () {
    Widget scanScreen() => LoyaltyScanScreen(
      program: LoyaltyCard.fromJson(_card()),
      previewBuilder: (context, onCode) => Center(
        child: TextButton(
          key: const Key('fake-scan'),
          onPressed: () => onCode('LC1.p1.sig'),
          child: const Text('scan'),
        ),
      ),
    );

    testWidgets('a good visit opens «تم تسجيل الزيارة»', (t) async {
      final mock = await _boot(t, scanScreen());
      mock.postBodies[scan] = (
        status: 200,
        body: {
          'status': 'stamped',
          'completed': false,
          'stamp_number': 4,
          'card': _card(stamps: 4),
        },
      );
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      await t.pumpAndSettle();
      expect(mock.lastPostBody(scan)?['code'], 'LC1.p1.sig');
      expect(find.byType(LoyaltyStampAddedScreen), findsOneWidget);
      expect(find.text('زيارة حلوة، وختم جديد!'), findsOneWidget);
      expect(find.text('كده بقى عندك ٤ أختام، الهدية قربت!'), findsOneWidget);
      expect(find.text('باقي ختمين على هديتك'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('the last stamp opens «مكافأتك جاهزة»', (t) async {
      final mock = await _boot(t, scanScreen());
      mock.postBodies[scan] = (
        status: 200,
        body: {
          'status': 'stamped',
          'completed': true,
          'stamp_number': 6,
          'card': _card(stamps: 6, status: 'complete'),
        },
      );
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      await t.pumpAndSettle();
      expect(find.byType(LoyaltyCompleteScreen), findsOneWidget);
      expect(find.text('٦ زيارات... وجات الهدية!'), findsOneWidget);
      expect(find.text('مكافأتك جاهزة!'), findsOneWidget);
      expect(find.byKey(const Key('lc-done-cta')), findsOneWidget);
    });

    testWidgets('a repeat inside the gap opens «زيارتك مسجلة»', (t) async {
      final mock = await _boot(t, scanScreen());
      mock.postBodies[scan] = (
        status: 409,
        body: {
          'error': 'already_counted',
          'next_stamp_at': DateTime.now()
              .add(const Duration(hours: 5))
              .toUtc()
              .toIso8601String(),
          'card': _card(stamps: 4),
        },
      );
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      await t.pumpAndSettle();
      expect(find.byType(LoyaltyCountedScreen), findsOneWidget);
      expect(find.text('الختم اتحسب بالفعل'), findsOneWidget);
      expect(find.text('٤ أختام من ٦ · باقي ٢ على الهدية'), findsOneWidget);
      expect(find.textContaining('ختم جديد بعد'), findsOneWidget);
    });

    testWidgets('a bad code shows the reason and stays on the scanner', (t) async {
      final mock = await _boot(t, scanScreen());
      mock.postBodies[scan] = (status: 400, body: {'error': 'invalid_code'});
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      expect(find.byType(LoyaltyScanScreen), findsOneWidget);
      expect(find.text('الكود ده مش كود بطاقة ولاء'), findsOneWidget);
    });

    testWidgets('a customer who never ordered is told to order first', (t) async {
      final mock = await _boot(t, scanScreen());
      mock.postBodies[scan] = (status: 403, body: {'error': 'no_order'});
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      expect(find.textContaining('اطلب أوردر'), findsOneWidget);
    });

    testWidgets('an order that already earned its stamp asks for a new order', (t) async {
      final mock = await _boot(t, scanScreen());
      mock.postBodies[scan] = (status: 403, body: {'error': 'order_used'});
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      expect(find.textContaining('اعمل طلب جديد'), findsOneWidget);
    });

    testWidgets('a closed program shows its own message', (t) async {
      final mock = await _boot(t, scanScreen());
      mock.postBodies[scan] = (status: 410, body: {'error': 'program_ended'});
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      expect(find.text('برنامج الولاء ده انتهى'), findsOneWidget);
    });
  });

  group('shares (مشاركة)', () {
    Map<String, Object?> share(String id, String ar, String en, {int n = 2, String state = 'available'}) => {
      'id': id,
      'text_ar': ar,
      'text_en': en,
      'url': 'https://g.page/r/pizza/review',
      'bonus_stamps': n,
      'state': state,
    };
    const click = '/api/my-wallet/loyalty-shares/s1/click';

    testWidgets('the line under the card shows the share, and tapping tells the store', (t) async {
      final mock = await _boot(
        t,
        LoyaltyCardScreen(
          card: LoyaltyCard.fromJson(
            _card()..['shares'] = [share('s1', 'قيّم على جوجل واكسب ختمين', 'Rate us on Google')],
          ),
        ),
      );
      mock.postBodies[click] = (status: 200, body: {'url': 'https://g.page/r/pizza/review', 'state': 'pending'});
      await _pump(t);
      // the black bar starts with its own line, and the plain «N stamps = a gift» line stays above
      expect(_bar(t), contains('باقي ٣ أختام على هديتك'));
      expect(find.text('٦ أختام = قهوة مجانية هدية'), findsOneWidget);
      expect(find.byIcon(Icons.link_rounded), findsNothing);

      // after three seconds the share slides into the bar behind the first line
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 300));
      expect(_bar(t), contains('باقي ٣ أختام على هديتك'), reason: 'the old line is still leaving');
      expect(_bar(t), contains('قيّم على جوجل واكسب ختمين'), reason: 'the next one is already coming in');
      await t.pump(const Duration(milliseconds: 700));
      expect(_bar(t), isNot(contains('باقي ٣ أختام على هديتك')));
      expect(_bar(t), contains('قيّم على جوجل واكسب ختمين'));
      // a link icon, not a number, says the line can be touched
      expect(find.byIcon(Icons.link_rounded), findsOneWidget);
      expect(find.text('+٢'), findsNothing);

      await t.tap(find.byKey(const Key('lc-bar')));
      await _settle(t);
      expect(mock.requests.any((r) => r.method == 'POST' && r.url.path == click), isTrue);
      expect(t.takeException(), isNull);
    });

    testWidgets('English shows the English line', (t) async {
      await _boot(
        t,
        LoyaltyCardScreen(
          card: LoyaltyCard.fromJson(
            _card()..['shares'] = [share('s1', 'قيّم على جوجل', 'Rate us on Google and earn 2 stamps')],
          ),
        ),
        locale: const Locale('en'),
      );
      await _pump(t);
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 700));
      expect(_bar(t), contains('Rate us on Google and earn 2 stamps'));
      expect(_bar(t), isNot(contains('قيّم على جوجل')));
    });

    testWidgets('several shares roll through the black bar every three seconds', (t) async {
      await _boot(
        t,
        LoyaltyCardScreen(
          card: LoyaltyCard.fromJson(
            _card()..['shares'] = [
              share('s1', 'قيّم على جوجل', 'Rate us'),
              share('s2', 'تابعنا على انستجرام', 'Follow us', n: 1),
            ],
          ),
        ),
      );
      await _pump(t);
      expect(_bar(t), contains('باقي ٣ أختام على هديتك'));
      expect(_bar(t), isNot(contains('قيّم على جوجل')));

      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 700));
      expect(_bar(t), contains('قيّم على جوجل'));
      expect(_bar(t), isNot(contains('باقي ٣ أختام على هديتك')));

      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 700));
      expect(_bar(t), contains('تابعنا على انستجرام'));
      expect(_bar(t), isNot(contains('قيّم على جوجل')));

      // and round again to the bar's own line
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 700));
      expect(_bar(t), contains('باقي ٣ أختام على هديتك'));
    });

    testWidgets('a new line drops in word by word, the first word first', (t) async {
      await _boot(
        t,
        LoyaltyCardScreen(
          card: LoyaltyCard.fromJson(
            _card()..['shares'] = [share('s1', 'قيّم على جوجل واكسب ختمين', 'Rate us')],
          ),
        ),
      );
      await _pump(t);
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 250));
      double opacityOf(String word) => t
          .widget<Opacity>(find.ancestor(of: find.text(word), matching: find.byType(Opacity)).first)
          .opacity;
      // a moment into the drop the first word is further along than the last
      expect(opacityOf('قيّم'), greaterThan(opacityOf('ختمين')));
      await t.pump(const Duration(seconds: 1));
      expect(opacityOf('ختمين'), 1.0);
    });

    testWidgets('after the tap the line waits for the store; a refusal looks the same', (t) async {
      await _boot(
        t,
        LoyaltyCardScreen(
          card: LoyaltyCard.fromJson(
            _card()..['shares'] = [share('s1', 'قيّم على جوجل', 'Rate us', state: 'pending')],
          ),
        ),
      );
      await _pump(t);
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 700));
      expect(_bar(t), contains('بانتظار تأكيد المتجر…'));
      expect(_bar(t), isNot(contains('قيّم على جوجل')));
    });

    testWidgets('a card with no shares keeps its plain line and no circle', (t) async {
      await _boot(t, LoyaltyCardScreen(card: LoyaltyCard.fromJson(_card())));
      await _pump(t);
      expect(find.byIcon(Icons.link_rounded), findsNothing);
      expect(find.byKey(const Key('lc-bonus-slot')), findsNothing);
      expect(find.text('٦ أختام = قهوة مجانية هدية'), findsOneWidget);
    });

    testWidgets('a confirmed share adds the jumping circle; tapping shows the customer code for the cashier', (t) async {
      final mock = await _boot(
        t,
        LoyaltyCardScreen(card: LoyaltyCard.fromJson(_card()..['bonus_ready'] = 2)),
      );
      mock.postBodies[scan] = (
        status: 200,
        body: {
          'status': 'stamped',
          'completed': false,
          'stamp_number': 5,
          'bonus': 2,
          'card': _card(stamps: 5),
        },
      );
      await _pump(t);
      expect(find.byKey(const Key('lc-bonus-slot')), findsOneWidget);
      expect(find.text('+٢'), findsOneWidget);
      await t.pump(const Duration(seconds: 3));
      await t.pump(const Duration(milliseconds: 700));
      expect(_bar(t), contains('اعرض الكود للكاشير وخد +٢ ختم'));

      await t.tap(find.byKey(const Key('lc-bonus-slot')));
      await t.pumpAndSettle(const Duration(milliseconds: 100), EnginePhase.sendSemanticsUpdate, const Duration(seconds: 2)).catchError((_) => 0);
      // The cashier scans the customer's pass now; the customer no longer scans the store's QR.
      expect(find.byType(LoyaltyPassScreen), findsOneWidget);
      expect(find.text('الكاشير يمسح الكود من شاشته وبتتضاف أختام المشاركة على كارتك'), findsOneWidget);
    });

    testWidgets('scanning in bonus mode sends bonus:true and shows what was added', (t) async {
      final mock = await _boot(
        t,
        LoyaltyScanScreen(
          program: LoyaltyCard.fromJson(_card()),
          bonus: true,
          previewBuilder: (context, onCode) => Center(
            child: TextButton(key: const Key('fake-scan'), onPressed: () => onCode('https://crdts.app/s/pizza'), child: const Text('scan')),
          ),
        ),
      );
      mock.postBodies[scan] = (
        status: 200,
        body: {'status': 'stamped', 'completed': false, 'stamp_number': 5, 'bonus': 2, 'card': _card(stamps: 5)},
      );
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      await t.pumpAndSettle();
      expect(mock.lastPostBody(scan)?['bonus'], true);
      expect(find.byType(LoyaltyStampAddedScreen), findsOneWidget);
      expect(find.text('اتضاف +٢ ختم لبطاقتك'), findsOneWidget);
    });

    testWidgets('a visit scan does not send bonus', (t) async {
      final mock = await _boot(
        t,
        LoyaltyScanScreen(
          program: LoyaltyCard.fromJson(_card()),
          previewBuilder: (context, onCode) => Center(
            child: TextButton(key: const Key('fake-scan'), onPressed: () => onCode('LC1.p1.sig'), child: const Text('scan')),
          ),
        ),
      );
      mock.postBodies[scan] = (status: 409, body: {'error': 'no_bonus'});
      await _pump(t);
      await t.tap(find.byKey(const Key('fake-scan')));
      await _settle(t);
      expect(mock.lastPostBody(scan)?.containsKey('bonus'), isFalse);
      expect(find.text('مفيش أختام مؤكدة ليك لحد دلوقتي'), findsOneWidget);
    });
  });

  group('reward', () {
    testWidgets('a complete card shows its code and the one-time notes', (t) async {
      final mock = await _boot(
        t,
        LoyaltyRedeemScreen(
          card: LoyaltyCard.fromJson(_card(stamps: 6, status: 'complete')),
        ),
      );
      mock.postBodies['$cards/c1/redeem'] = (
        status: 200,
        body: {'card': _card(stamps: 6, status: 'complete', code: '026418')},
      );
      await _pump(t);
      expect(find.byKey(const Key('lc-redeem-code')), findsOneWidget);
      expect(find.text('LC · 026 418'), findsOneWidget);
      expect(find.text('هديتك جاهزة على الكاشير'), findsOneWidget);
      expect(find.text('قهوة مجانية'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('an expired reward says so', (t) async {
      final mock = await _boot(
        t,
        LoyaltyRedeemScreen(
          card: LoyaltyCard.fromJson(_card(stamps: 6, status: 'complete')),
        ),
      );
      mock.postBodies['$cards/c1/redeem'] = (
        status: 410,
        body: {'error': 'reward_expired'},
      );
      await _pump(t);
      expect(find.text('انتهت صلاحية استلام الهدية'), findsOneWidget);
    });

    testWidgets('a full card on the detail screen offers the gift, not the scanner', (t) async {
      await _boot(
        t,
        LoyaltyCardScreen(
          card: LoyaltyCard.fromJson(_card(stamps: 6, status: 'complete')),
        ),
      );
      await _pump(t);
      expect(find.byKey(const Key('lc-gift')), findsOneWidget);
      expect(find.byKey(const Key('lc-scan')), findsNothing);
      expect(find.text('مكافأتك جاهزة!'), findsOneWidget);
    });
  });

  group('check-in after an order', () {
    testWidgets('one card: the stamp card, check-in and back to store', (t) async {
      var back = 0;
      await _boot(
        t,
        LoyaltyCheckinScreen(
          cards: [LoyaltyCard.fromJson(_card())],
          onBackToStore: () => back++,
        ),
      );
      await _pump(t);
      expect(find.text('سجّل حضورك في بطاقة الولاء'), findsOneWidget);
      expect(find.byKey(const Key('lc-stamp-card')), findsOneWidget);
      expect(find.byKey(const Key('lc-checkin-cta')), findsOneWidget);
      await t.tap(find.byKey(const Key('lc-checkin-back')));
      expect(back, 1);
      await t.tap(find.byKey(const Key('lc-checkin-cta')));
      await t.pumpAndSettle();
      expect(find.byType(LoyaltyPassScreen), findsOneWidget);
    });

    testWidgets('several cards: a tile each, tapping opens the customer code', (t) async {
      final second = _card(stamps: 1)..['program_id'] = 'p2';
      await _boot(
        t,
        LoyaltyCheckinScreen(
          cards: [LoyaltyCard.fromJson(_card()), LoyaltyCard.fromJson(second)],
        ),
      );
      await _pump(t);
      expect(find.text('سجّل حضورك في بطاقات ولائك'), findsOneWidget);
      expect(find.byKey(const Key('lc-stamp-card')), findsNothing);
      expect(find.byKey(const Key('lc-checkin-p1')), findsOneWidget);
      expect(find.byKey(const Key('lc-checkin-p2')), findsOneWidget);
      await t.tap(find.byKey(const Key('lc-checkin-cta')));
      await t.pumpAndSettle();
      expect(find.byType(LoyaltyPassScreen), findsOneWidget);
    });

    testWidgets('only the own cards of the store are offered', (t) async {
      final mock = await _boot(t, const SizedBox());
      mock.getBodies[cards] = {
        'data': [_card(), (_card()..['program_id'] = 'x')..['business'] = {'id': 'other', 'name': 'متجر تاني'}],
      };
      final mine = await t.runAsync(() => LoyaltyCardService.cardsForStore('b1'));
      expect(mine!.length, 1);
      expect(mine.first.programId, 'p1');
      expect(await t.runAsync(() => LoyaltyCardService.cardsForStore(null)), isEmpty);
    });
  });

  group('notifications', () {
    test('loyalty_card notifications open the loyalty cards', () {
      expect(
        destinationForType('loyalty_card'),
        NotificationDestination.loyaltyCards,
      );
    });
  });

  test('translations exist in both languages', () {
    // Every key used by the screens is defined for ar and en alike.
    final ar = File('assets/translations/loyalty_card/ar.json').readAsStringSync();
    final en = File('assets/translations/loyalty_card/en.json').readAsStringSync();
    final key = RegExp(r'"(lc_[a-z0-9_]+)"');
    final arKeys = key.allMatches(ar).map((m) => m.group(1)).toSet();
    final enKeys = key.allMatches(en).map((m) => m.group(1)).toSet();
    expect(arKeys, enKeys);
    final used = <String>{};
    for (final f in Directory('lib/screens/wallet/loyalty_cards').listSync()) {
      if (f is! File) continue;
      used.addAll(
        RegExp(r"'(lc_[a-z0-9_]+)'")
            .allMatches(f.readAsStringSync())
            .map((m) => m.group(1)!),
      );
    }
    expect(used.difference(arKeys.cast<String>()), isEmpty);
  });
}
