import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/games/models/game.dart';
import 'package:crdts/screens/games/widgets/game_kit.dart';
import 'package:crdts/screens/games/widgets/game_result_screen.dart';
import 'package:crdts/screens/games/widgets/game_widget.dart';

import 'support/mock_wallet_http.dart';

GameItem _game(
  String type, {
  int plays = 0,
  int streak = 0,
  bool canPlay = true,
  Map<String, dynamic> config = const {},
}) => GameItem(
  id: 'g1',
  businessId: 'b1',
  gameType: type,
  title: type,
  maxPlaysPerDay: 3,
  playsToday: plays,
  streakDays: streak,
  canPlay: canPlay,
  config: config,
);

void main() {
  testWidgets('games: rules behind the design', (tester) async {
    tester.view.physicalSize = const Size(411, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);
    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});

    final mock = MockWalletHttp()
      ..postBodies['/api/business/games/play'] = (
        status: 200,
        body: {
          'play': {'won': true},
          'prize': {'id': 'p1', 'name': 'a', 'prizeType': 'points', 'value': 50},
        },
      );
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);

    GamePlayResult? played;
    Future<void> show(Widget body) async {
      await tester.pumpWidget(
        MaterialApp(
          key: UniqueKey(),
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: GameHost(
            storeName: 'بيتزا كينج',
            position: 2,
            running: ValueNotifier(false),
            reload: () {},
            child: Scaffold(body: body),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Widget game(GameItem g) =>
        GameWidgetDispatcher(game: g, onResult: (r) => played = r);

    // ---- mystery box: no box picked, nothing to open ----
    await show(game(_game('mystery_box')));
    expect(find.text('لعبة ٢'), findsOneWidget);
    await tester.tap(find.text('اختار صندوق الأول'));
    await tester.pump();
    expect(mock.lastPostBody('/api/business/games/play'), isNull);

    await tester.tap(find.text('٢'));
    await tester.pump();
    expect(find.text('اختيارك: الصندوق ٢'), findsOneWidget);
    await tester.tap(find.text('افتح الصندوق المختار'));
    for (var i = 0; i < 3; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }
    expect(played?.prize?.value, 50);

    // ---- tries used up: the action gives way to the notice ----
    await show(game(_game('mystery_box', canPlay: false)));
    expect(find.text('مفيش محاولات متاحة دلوقتي'), findsOneWidget);
    expect(find.text('اختار صندوق الأول'), findsNothing);

    // ---- daily: the streak leads, today's tile comes after it ----
    await show(game(_game('daily_checkin', streak: 3)));
    expect(find.text('٣ أيام متتالية'), findsOneWidget);
    expect(find.text('النهارده اليوم ٤'), findsOneWidget);
    expect(find.text('استلم مكافأة اليوم'), findsOneWidget);

    // ---- daily, claimed: no second claim, and no «no tries» notice on top ----
    await show(game(_game('daily_checkin', plays: 1, streak: 4, canPlay: false)));
    expect(find.text('تم تسجيل حضورك النهارده'), findsOneWidget);
    expect(find.text('النهارده اليوم ٤'), findsOneWidget);
    expect(find.text('مفيش محاولات متاحة دلوقتي'), findsNothing);

    // ---- a finished seven-day round starts over ----
    await show(game(_game('daily_checkin', streak: 7)));
    expect(find.text('النهارده اليوم ١'), findsOneWidget);

    // ---- results: a win and a `nothing` prize ----
    final item = _game('coin_flip');
    await show(
      GameResultScreen(
        result: GamePlayResult(
          won: true,
          prize: GamePrize(id: 'p', name: 'a', prizeType: 'points', value: 50),
        ),
        game: item,
        storeName: 'بيتزا كينج',
      ),
    );
    expect(find.text('٥٠ نقطة'), findsOneWidget);
    expect(find.text('تمت الإضافة'), findsOneWidget);

    await show(
      GameResultScreen(
        result: GamePlayResult(
          won: true,
          prize: GamePrize(id: 'p', name: 'x', prizeType: 'nothing'),
        ),
        game: item,
        storeName: 'بيتزا كينج',
      ),
    );
    expect(find.text('المرة الجاية أحلى!'), findsOneWidget);
    // Three a day, none before this one: two are left.
    expect(find.text('٢ محاولات'), findsOneWidget);

    // ---- scratch: the direct reveal spends the try and gives the same result ----
    played = null;
    await show(game(_game('scratch_card')));
    await tester.drag(find.byType(CustomPaint).first, const Offset(40, 0));
    await tester.tap(find.text('اكشف المكافأة مباشرة'));
    for (var i = 0; i < 4; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 60)),
      );
      await tester.pump();
    }
    await tester.pump(const Duration(seconds: 1));
    expect(played?.prize?.value, 50);

    // ---- memory: the first flip starts the clock, pause stops it ----
    await show(game(_game('memory_match')));
    await tester.tap(find.byIcon(Icons.card_giftcard_rounded).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(find.text('00:57'), findsOneWidget);
    await tester.tap(find.text('إيقاف مؤقت'));
    await tester.pumpAndSettle();
    expect(find.text('اللعبة متوقفة مؤقتاً'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.tap(find.text('إنهاء المحاولة'));
    await tester.pumpAndSettle();
    expect(find.text('01:00'), findsOneWidget, reason: 'ending deals afresh');

    // ---- gifts: the clock runs, and time out doesn't spend a try ----
    final plays = mock.requests.where((r) => r.method == 'POST').length;
    await show(game(_game('gift_drop', config: {'time_limit': 2})));
    await tester.tap(find.text('ابدأ اللعبة'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('إيقاف مؤقت'), findsOneWidget);
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('حاول تاني'), findsOneWidget);
    expect(mock.requests.where((r) => r.method == 'POST').length, plays);

    expect(tester.takeException(), isNull);
  });
}
