import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import 'base_game.dart';
import 'game_kit.dart';

/// 05 · لعبة الذاكرة. Six pairs against the clock; the first flip starts it. The
/// try is spent only on finishing, so running out of time costs nothing.
class MemoryMatchGame extends BaseGameWidget {
  const MemoryMatchGame({
    super.key,
    required super.game,
    required super.onResult,
  });

  @override
  State<MemoryMatchGame> createState() => _MemoryMatchGameState();
}

class _MemoryMatchGameState extends State<MemoryMatchGame> with GamePlayMixin {
  static const _art = [
    'assets/pics/cashback.png',
    'assets/pics/coin.png',
    'assets/pics/rewards.png',
    'assets/pics/percent.png',
    'assets/pics/vouchers.png',
    'assets/pics/stars.png',
  ];

  late List<String> _tiles;
  final Set<int> _matched = {};
  final List<int> _flipped = [];
  bool _busy = false;
  int _moves = 0;
  late int _secondsLeft;
  Timer? _timer;
  bool _running = false;
  bool _timedOut = false;

  int get _limit {
    final v = widget.game.config['time_limit'];
    return (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '')) ?? 60;
  }

  int get _pairs => _matched.length ~/ 2;

  @override
  void initState() {
    super.initState();
    _deal();
  }

  void _deal() {
    _tiles = [..._art, ..._art]..shuffle(Random());
    _matched.clear();
    _flipped.clear();
    _moves = 0;
    _secondsLeft = _limit;
    _timedOut = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setRunning(bool on) {
    _running = on;
    GameHost.of(context).running.value = on;
    _timer?.cancel();
    if (on) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    }
  }

  void _tick() {
    if (!mounted) return;
    setState(() => _secondsLeft--);
    if (_secondsLeft <= 0) {
      _setRunning(false);
      setState(() => _timedOut = true);
    }
  }

  void _onTap(int index) async {
    if (_busy || _timedOut || isPlaying) return;
    if (_matched.contains(index) || _flipped.contains(index)) return;
    if (!_running) _setRunning(true);
    setState(() => _flipped.add(index));
    if (_flipped.length < 2) return;
    _busy = true;
    final a = _flipped[0];
    final b = _flipped[1];
    setState(() => _moves++);
    if (_tiles[a] == _tiles[b]) {
      setState(() {
        _matched.addAll([a, b]);
        _flipped.clear();
      });
      _busy = false;
      if (_matched.length == _tiles.length) {
        _setRunning(false);
        await play();
      }
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 650));
    if (mounted) setState(() => _flipped.clear());
    _busy = false;
  }

  Future<void> _pause() async {
    _setRunning(false);
    final resume = await showGamePausedDialog(context);
    if (!mounted) return;
    if (resume) {
      _setRunning(true);
    } else {
      setState(_deal);
    }
  }

  String _clock(BuildContext context) {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final total = _art.length;
    final pairs = isAr
        ? '${gameNumber(context, _pairs)} من ${gameNumber(context, total)}'
        : '$_pairs of $total';
    return GameFrame(
      game: widget.game,
      headline: isAr ? 'فاكر مكان المكافآت؟' : 'Remember where they are?',
      subtitle: isAr
          ? 'طابق كل الأزواج قبل الوقت ما يخلص'
          : 'Match every pair before time runs out',
      footnote: _running
          ? (isAr
                ? 'اللعبة جارية · $pairs أزواج مكتملة'
                : 'Game on · $pairs pairs matched')
          : (isAr
                ? 'أول كارت تفتحه بيبدأ الوقت'
                : 'Your first flip starts the clock'),
      action: _timedOut
          ? GamePrimaryButton(
              label: isAr ? 'حاول تاني' : 'Try again',
              onPressed: () => setState(_deal),
            )
          : isPlaying
          ? const GamePrimaryButton(label: '', loading: true)
          : _running
          ? GameSecondaryButton(
              label: isAr ? 'إيقاف مؤقت' : 'Pause',
              onPressed: _pause,
            )
          : GamePrimaryButton(
              label: isAr ? 'ابدأ اللعبة' : 'Start the game',
              onPressed: () => setState(() => _setRunning(true)),
            ),
      children: [
        Row(
          children: [
            Expanded(
              child: GameStatTile(
                label: isAr ? 'المحاولات' : 'Moves',
                value: gameNumber(context, _moves),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GameStatTile(
                label: isAr ? 'أزواج مكتملة' : 'Pairs',
                value: pairs,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GameStatTile(
                label: isAr ? 'الوقت المتبقي' : 'Time left',
                value: _clock(context),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
            childAspectRatio: 1.55,
          ),
          itemCount: _tiles.length,
          itemBuilder: (_, i) => _tile(i),
        ),
        const SizedBox(height: 12),
        Text(
          _timedOut
              ? (isAr
                    ? 'الوقت خلص، ومحاولتك لسه موجودة'
                    : "Time's up, and your try wasn't used")
              : (isAr ? 'طابق الرمزين المفتوحين' : 'Match the two open tiles'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: GameColors.muted),
        ),
        const SizedBox(height: 12),
        GameInfoCard(
          art: 'assets/pics/stars.png',
          title: isAr
              ? 'كل زوج بيقربك من المكافأة'
              : 'Each pair brings it closer',
          body: isAr
              ? 'اضغط كارتين وشوف لو نفس الشكل.\nالمكافأة بتتحدد حسب وقت إكمال اللعبة.'
              : 'Tap two tiles and see if they match.\nYour reward shows when you finish.',
        ),
      ],
    );
  }

  Widget _tile(int i) {
    final matched = _matched.contains(i);
    final open = _flipped.contains(i);
    return GestureDetector(
      onTap: widget.game.canPlay ? () => _onTap(i) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: matched
              ? GameColors.cream
              : open
              ? Colors.white
              : GameColors.ink,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: matched ? GameColors.orange : GameColors.line,
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (matched || open)
              Image.asset(_tiles[i], width: 40, height: 40, fit: BoxFit.contain)
            else
              const Icon(
                Icons.card_giftcard_rounded,
                color: GameColors.yellow,
                size: 26,
              ),
            if (matched)
              PositionedDirectional(
                top: 4,
                end: 4,
                child: Container(
                  width: 16,
                  height: 16,
                  decoration: const BoxDecoration(
                    color: GameColors.orange,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, size: 11, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
