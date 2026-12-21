import 'package:flutter/material.dart';
import '../models/game.dart';
import 'spin_wheel_game.dart';
import 'mystery_box_game.dart';
import 'scratch_card_game.dart';
import 'trivia_quiz_game.dart';
import 'daily_checkin_game.dart';
import 'memory_match_game.dart';
import 'coin_flip_game.dart';
import 'gift_drop_game.dart';

class GameWidgetDispatcher extends StatelessWidget {
  final GameItem game;
  final void Function(GamePlayResult) onResult;

  const GameWidgetDispatcher({
    super.key,
    required this.game,
    required this.onResult,
  });

  @override
  Widget build(BuildContext context) {
    switch (game.gameType) {
      case 'mystery_box':
        return MysteryBoxGame(game: game, onResult: onResult);
      case 'scratch_card':
        return ScratchCardGame(game: game, onResult: onResult);
      case 'trivia_quiz':
        return TriviaQuizGame(game: game, onResult: onResult);
      case 'daily_checkin':
        return DailyCheckinGame(game: game, onResult: onResult);
      case 'memory_match':
        return MemoryMatchGame(game: game, onResult: onResult);
      case 'coin_flip':
        return CoinFlipGame(game: game, onResult: onResult);
      case 'gift_drop':
        return GiftDropGame(game: game, onResult: onResult);
      default:
        return SpinWheelGame(game: game, onResult: onResult);
    }
  }
}
