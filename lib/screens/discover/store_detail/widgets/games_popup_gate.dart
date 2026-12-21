import '../../../games/models/game.dart';

/// Decides when the games page may greet a visitor of the store details page,
/// so the rule lives in one testable place:
///  - only games this customer can play right now count: with no try left, or
///    no live games at all, nothing opens;
///  - once per page entry: closing it never nags while the visitor stays in the
///    page (rebuilds and socket updates don't re-open it);
///  - an explicit pull-to-refresh (or a new entry) re-arms it.
class GamesPopupGate {
  bool _shown = false;

  bool mayShow({required bool hasGames}) => hasGames && !_shown;

  void markShown() => _shown = true;

  void rearm() => _shown = false;

  /// How long to wait, or null when nothing should open: the soonest delay
  /// among the playable games.
  Duration? delayFor(List<GameItem> games) {
    final playable = games.where((g) => g.playable).toList();
    if (!mayShow(hasGames: playable.isNotEmpty)) return null;
    final seconds = playable
        .map((g) => g.popupDelaySeconds)
        .reduce((a, b) => a < b ? a : b);
    return Duration(seconds: seconds);
  }
}
