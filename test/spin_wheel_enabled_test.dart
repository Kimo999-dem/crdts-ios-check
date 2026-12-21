import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/games/models/game.dart';
import 'package:crdts/screens/games/widgets/game_kit.dart';
import 'package:crdts/screens/games/widgets/game_widget.dart';

/// The wheel could not be spun at all: the dashboard saves every prize with `remaining` 0 («no stock limit»), and the
/// wheel treated 0 as «out of stock» and kept its button disabled, while every other game ignored the field.
GameItem wheel(List<GamePrize> prizes) => GameItem(
  id: 'g1',
  businessId: 'b1',
  gameType: 'spin_wheel',
  title: 'عجلة الحظ',
  maxPlaysPerDay: 3,
  playsToday: 0,
  streakDays: 0,
  canPlay: true,
  prizes: prizes,
  config: const {},
);

GamePrize prize(String id, {int? remaining}) => GamePrize(id: id, name: 'نقاط $id', prizeType: 'points', value: 50, remaining: remaining);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a wheel whose prizes carry remaining 0 can be spun', (tester) async {
    tester.view.physicalSize = const Size(411, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: GameHost(
          storeName: 'بيتزا كينج',
          position: 1,
          running: ValueNotifier(false),
          reload: () {},
          child: Scaffold(body: GameWidgetDispatcher(game: wheel([prize('a', remaining: 0), prize('b', remaining: 0), prize('c', remaining: 0)]), onResult: (_) {})),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final button = tester.widget<GamePrimaryButton>(find.byType(GamePrimaryButton));
    expect(button.onPressed, isNotNull);
  });
}
