import 'package:flutter/material.dart';

import '../../../services/game_service.dart';
import '../models/game.dart';
import 'game_kit.dart';

abstract class BaseGameWidget extends StatefulWidget {
  final GameItem game;
  final void Function(GamePlayResult) onResult;

  const BaseGameWidget({super.key, required this.game, required this.onResult});
}

mixin GamePlayMixin<T extends BaseGameWidget> on State<T> {
  bool _playBusy = false;
  bool get isPlaying => _playBusy;

  /// Spends one try on the server and returns its outcome. A failed call opens
  /// «بنراجع نتيجة محاولتك», and null means there is no result to show.
  Future<GamePlayResult?> requestPlay() async {
    if (_playBusy || !mounted || !widget.game.canPlay) return null;
    setState(() => _playBusy = true);
    try {
      return await GameService.play(
        gameId: widget.game.id,
        businessId: widget.game.businessId,
      );
    } catch (_) {
      if (mounted) {
        final host = GameHost.of(context);
        final checkAgain = await showGamePendingDialog(context);
        if (checkAgain) host.reload();
      }
      return null;
    } finally {
      if (mounted) setState(() => _playBusy = false);
    }
  }

  Future<void> play() async {
    final result = await requestPlay();
    if (result != null && mounted) widget.onResult(result);
  }
}
