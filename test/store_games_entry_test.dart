import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:crdts/screens/discover/store_detail/widgets/store_games_entry.dart';
import 'package:crdts/screens/games/models/game.dart';

GameItem game({bool playable = true}) => GameItem(
  id: 'g1',
  businessId: 'b1',
  gameType: 'spin_wheel',
  title: 'play',
  canPlay: playable,
);

Widget host(List<GameItem> games, VoidCallback onTap) => Directionality(
  textDirection: TextDirection.rtl,
  child: Localizations(
    locale: const Locale('ar'),
    delegates: const [DefaultWidgetsLocalizations.delegate, DefaultMaterialLocalizations.delegate],
    child: Material(child: StoreGamesEntry(games: games, onTap: onTap)),
  ),
);

void main() {
  testWidgets('no games: nothing on the page', (tester) async {
    await tester.pumpWidget(host(const [], () {}));
    expect(find.byKey(const Key('store-games')), findsNothing);
  });

  testWidgets('a playable game: the strip invites to play and opens the games', (tester) async {
    var opened = 0;
    await tester.pumpWidget(host([game()], () => opened++));
    expect(find.text('ألعاب المتجر'), findsOneWidget);
    expect(find.text('العب واكسب جوايز'), findsOneWidget);
    await tester.tap(find.byKey(const Key('store-games')));
    expect(opened, 1);
  });

  testWidgets('nothing playable right now: the strip is still there and says to come back', (tester) async {
    await tester.pumpWidget(host([game(playable: false)], () {}));
    expect(find.byKey(const Key('store-games')), findsOneWidget);
    expect(find.text('جرّب تاني لاحقاً'), findsOneWidget);
  });
}
