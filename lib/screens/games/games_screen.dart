import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../services/game_service.dart';
import '../../services/socket_service.dart';
import 'models/game.dart';
import 'widgets/game_kit.dart';
import 'widgets/game_meta.dart';
import 'widgets/game_result_screen.dart';
import 'widgets/game_widget.dart';
import 'widgets/game_rules_sheet.dart';

/// The store's games as a full page (Figma «تفاصيل سيستم الالعاب»): one screen
/// per game, with a row of dots to move between them when there are several.
/// Swiping is off because the games themselves are played by dragging.
class GamesScreen extends StatefulWidget {
  final String businessId;
  final String? businessName;
  final String? businessLogo;

  /// The customer's points at this store, to say how many a game still needs.
  final int? pointsBalance;
  final VoidCallback onClose;

  const GamesScreen({
    super.key,
    required this.businessId,
    this.businessName,
    this.businessLogo,
    this.pointsBalance,
    required this.onClose,
  });

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  List<GameItem> _games = [];
  bool _loading = true;
  int _page = 0;
  // Bumped after a finished try so the game starts over clean.
  int _round = 0;
  // Set once a try finishes: with nothing left to play the page then closes.
  bool _played = false;
  final ValueNotifier<bool> _running = ValueNotifier(false);

  @override
  void initState() {
    super.initState();
    SocketService.connect();
    SocketService.socket.on('games-change', _onGamesChange);
    _load();
  }

  @override
  void dispose() {
    SocketService.socket.off('games-change', _onGamesChange);
    SocketService.disconnect();
    _running.dispose();
    super.dispose();
  }

  void _onGamesChange(dynamic payload) {
    String? businessId;
    if (payload is Map) {
      if (payload['businessId'] != null) {
        businessId = payload['businessId'].toString();
      }
      final data = payload['data'];
      if (data is Map) {
        if (data['business_id'] != null) {
          businessId = data['business_id'].toString();
        }
        if (data['businessId'] != null) {
          businessId = data['businessId'].toString();
        }
      }
    }
    if (businessId == null || businessId == widget.businessId) {
      if (mounted) _load();
    }
  }

  Future<void> _load() async {
    try {
      final games = await GameService.fetchGames(widget.businessId);
      if (!mounted) return;
      // Every game of the store stays in the list: one that cannot be played right now says why instead of
      // vanishing (the page used to open on «no games» whenever a limit or the points ran out).
      setState(() {
        _games = games;
        if (_page >= games.length) _page = 0;
      });
      if (_played && !games.any((g) => g.playable)) widget.onClose();
    } catch (_) {
      // best-effort
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _onResult(GameItem game, GamePlayResult result) async {
    _running.value = false;
    final exit = await Navigator.of(context).push<GameResultExit>(
      MaterialPageRoute(
        builder: (_) => GameResultScreen(
          result: result,
          game: game,
          storeName: widget.businessName ?? '',
          storeLogo: widget.businessLogo,
        ),
      ),
    );
    if (!mounted) return;
    if (exit == GameResultExit.store) {
      widget.onClose();
      return;
    }
    setState(() {
      _round++;
      _played = true;
    });
    _load();
  }

  GameItem? get _current =>
      _games.isEmpty ? null : _games[_page.clamp(0, _games.length - 1)];

  Future<void> _tryLeave() async {
    if (_running.value && !await showGameLeaveDialog(context)) return;
    _running.value = false;
    if (mounted) widget.onClose();
  }

  Future<void> _openGame(int index) async {
    if (index == _page) return;
    if (_running.value && !await showGameLeaveDialog(context)) return;
    _running.value = false;
    if (mounted) setState(() => _page = index);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final current = _current;
    final title = current == null
        ? (isAr ? 'الألعاب' : 'Games')
        : gameTypeLabel(current.gameType, isAr);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _tryLeave();
      },
      child: Scaffold(
        backgroundColor: GameColors.page,
        appBar: AppBar(
          backgroundColor: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          titleSpacing: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: GameColors.ink),
            onPressed: _tryLeave,
          ),
          actions: [
            if (current != null && current.prizes.isNotEmpty)
              TextButton(
                key: const Key('game-rules'),
                onPressed: () => showGameRules(context, current),
                child: Text(
                  isAr ? 'القواعد' : 'Rules',
                  style: const TextStyle(color: GameColors.ink, fontWeight: FontWeight.w700),
                ),
              ),
          ],
          title: Text(
            title,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: GameColors.ink,
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              if (_games.length > 1) _dots(),
              Expanded(child: _body(current, isAr)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _body(GameItem? current, bool isAr) {
    if (_loading) {
      return const SkeletonGrid(count: 6, tileHeight: 190);
    }
    if (current == null) {
      return Center(
        child: Text(
          isAr ? 'مفيش ألعاب متاحة دلوقتي' : 'No games right now',
          style: const TextStyle(color: GameColors.muted),
        ),
      );
    }
    if (!current.playable) return _locked(current, isAr);
    return GameHost(
      storeName: widget.businessName ?? '',
      storeLogo: widget.businessLogo,
      position: _page + 1,
      running: _running,
      reload: _load,
      child: GameWidgetDispatcher(
        key: ValueKey('${current.id}#$_round'),
        game: current,
        onResult: (r) => _onResult(current, r),
      ),
    );
  }

  /// Why this game cannot be played right now: today's tries are used up, or it costs more points than the customer has.
  Widget _locked(GameItem g, bool isAr) {
    String n(num v) => v == v.roundToDouble() ? '${v.round()}' : '$v';
    final String why;
    if (!g.canPlay) {
      final of = g.maxPlaysPerDay != null ? ' من ${g.maxPlaysPerDay}' : '';
      final ofEn = g.maxPlaysPerDay != null ? ' of ${g.maxPlaysPerDay}' : '';
      why = isAr
          ? 'خلّصت محاولاتك النهاردة في اللعبة دي (${g.playsToday}$of). جرّب بكرة.'
          : "You have used today's tries for this game (${g.playsToday}$ofEn). Try again tomorrow.";
    } else {
      final have = widget.pointsBalance;
      why = isAr
          ? 'اللعبة دي بـ ${n(g.costPoints)} نقطة${have != null ? ' وعندك ${n(have)}' : ''}. اجمع نقاط وارجع تلعب.'
          : 'This game costs ${n(g.costPoints)} points${have != null ? ' and you have ${n(have)}' : ''}. Collect points and come back.';
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 40, color: GameColors.muted),
            const SizedBox(height: 12),
            Text(
              (isAr ? g.titleAr : null) ?? g.title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: GameColors.ink),
            ),
            const SizedBox(height: 8),
            Text(
              why,
              key: const Key('game-locked-reason'),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 13, height: 1.5, color: GameColors.muted),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dots() {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_games.length, (i) {
          final active = i == _page;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => _openGame(i),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: active ? 20 : 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active ? GameColors.orange : const Color(0xFFD8D8CE),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
