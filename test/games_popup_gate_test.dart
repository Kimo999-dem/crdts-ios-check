import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/screens/discover/store_detail/widgets/games_popup_gate.dart';
import 'package:crdts/screens/games/models/game.dart';

GameItem _game({bool playable = true, Object? delay}) => GameItem(
  id: 'g',
  businessId: 'b',
  gameType: 'spin_wheel',
  title: 'g',
  playable: playable,
  config: {if (delay != null) 'popup_delay_seconds': delay},
);

void main() {
  test('the games popup opens once per store visit and only with active games', () {
    final gate = GamesPopupGate();

    // A store with no live games never greets — whatever the timing.
    expect(gate.mayShow(hasGames: false), isFalse);

    // First sight of an active game in this visit pops it up.
    expect(gate.mayShow(hasGames: true), isTrue);
    gate.markShown();

    // Closing it (or any later rebuild/refresh-less update) must not nag.
    expect(gate.mayShow(hasGames: true), isFalse);

    // Pull-to-refresh explicitly re-arms the greeting.
    gate.rearm();
    expect(gate.mayShow(hasGames: true), isTrue);

    // …and "no games" still wins over a re-armed gate.
    expect(gate.mayShow(hasGames: false), isFalse);
  });

  test('nothing greets a customer with no try left', () {
    final gate = GamesPopupGate();

    expect(gate.delayFor(const []), isNull);
    expect(gate.delayFor([_game(playable: false)]), isNull);

    // One game they can still play is enough.
    expect(
      gate.delayFor([_game(playable: false), _game(delay: 8)]),
      const Duration(seconds: 8),
    );

    // Already greeted on this visit: no second time.
    gate.markShown();
    expect(gate.delayFor([_game()]), isNull);
  });

  test('the wait comes from the games the customer can play', () {
    final gate = GamesPopupGate();

    // The soonest playable game sets it; a used-up game doesn't count.
    expect(
      gate.delayFor([
        _game(delay: 20),
        _game(delay: 7),
        _game(playable: false, delay: 1),
      ]),
      const Duration(seconds: 7),
    );

    // 0 opens at once, and a game saved before the option waits 5.
    expect(gate.delayFor([_game(delay: 0)]), Duration.zero);
    expect(gate.delayFor([_game()]), const Duration(seconds: 5));
    expect(gate.delayFor([_game(delay: '12')]), const Duration(seconds: 12));
    expect(gate.delayFor([_game(delay: 999)]), const Duration(seconds: 120));
  });
}
