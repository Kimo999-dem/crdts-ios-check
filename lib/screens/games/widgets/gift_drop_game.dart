import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import 'base_game.dart';
import 'game_kit.dart';

/// 07 · صيد الهدايا. Gifts fall, the basket moves by drag or the side buttons,
/// and reaching the target spends the try. Running out of time costs nothing.
class GiftDropGame extends BaseGameWidget {
  const GiftDropGame({super.key, required super.game, required super.onResult});

  @override
  State<GiftDropGame> createState() => _GiftDropGameState();
}

class _Gift {
  double x;
  double y;
  final double speed;
  final double size;

  _Gift(this.x, this.y, this.speed, this.size);
}

class _GiftDropGameState extends State<GiftDropGame>
    with SingleTickerProviderStateMixin, GamePlayMixin {
  static const _fieldHeight = 310.0;
  static const _basketWidth = 118.0;

  final Random _random = Random();
  final List<_Gift> _gifts = [];
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _spawnIn = 0;
  double _basket = 0.5;
  int _caught = 0;
  double _timeLeft = 0;
  bool _started = false;
  bool _running = false;
  bool _timedOut = false;

  int _configInt(String key, int fallback) {
    final v = widget.game.config[key];
    return (v is num ? v.toInt() : int.tryParse(v?.toString() ?? '')) ??
        fallback;
  }

  int get _target => _configInt('target', 12);
  int get _limit => _configInt('time_limit', 30);

  @override
  void initState() {
    super.initState();
    _timeLeft = _limit.toDouble();
    _ticker = createTicker(_onTick);
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _setRunning(bool on) {
    _running = on;
    GameHost.of(context).running.value = on;
    if (on) {
      _last = Duration.zero;
      if (!_ticker.isActive) _ticker.start();
    } else if (_ticker.isActive) {
      _ticker.stop();
    }
  }

  void _start() {
    setState(() {
      _started = true;
      _timedOut = false;
      _caught = 0;
      _gifts.clear();
      _timeLeft = _limit.toDouble();
      _setRunning(true);
    });
  }

  void _reset() {
    setState(() {
      _setRunning(false);
      _started = false;
      _timedOut = false;
      _caught = 0;
      _gifts.clear();
      _timeLeft = _limit.toDouble();
    });
  }

  void _onTick(Duration now) {
    final dt = _last == Duration.zero
        ? 0.0
        : (now - _last).inMicroseconds / 1e6;
    _last = now;
    if (dt <= 0) return;

    _timeLeft -= dt;
    _spawnIn -= dt;
    if (_spawnIn <= 0) {
      _spawnIn = 0.55 + _random.nextDouble() * 0.4;
      _gifts.add(
        _Gift(
          0.08 + _random.nextDouble() * 0.84,
          -0.1,
          0.28 + _random.nextDouble() * 0.2,
          36 + _random.nextDouble() * 14,
        ),
      );
    }
    var caught = _caught;
    _gifts.removeWhere((g) {
      g.y += g.speed * dt;
      if (g.y > 0.74 && g.y < 0.86 && (g.x - _basket).abs() < 0.17) {
        caught++;
        return true;
      }
      return g.y > 1.05;
    });

    setState(() => _caught = caught);
    if (_caught >= _target) {
      _setRunning(false);
      play();
    } else if (_timeLeft <= 0) {
      _timeLeft = 0;
      _setRunning(false);
      setState(() => _timedOut = true);
    }
  }

  void _move(double delta) {
    if (!_running) return;
    setState(() => _basket = (_basket + delta).clamp(0.1, 0.9));
  }

  Future<void> _pause() async {
    _setRunning(false);
    final resume = await showGamePausedDialog(context);
    if (!mounted) return;
    if (resume) {
      _setRunning(true);
    } else {
      _reset();
    }
  }

  String _clock() {
    final total = _timeLeft.ceil().clamp(0, 5999);
    final m = (total ~/ 60).toString().padLeft(2, '0');
    final s = (total % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final left = max(_target - _caught, 0);
    final target = gameNumber(context, _target);
    return GameFrame(
      game: widget.game,
      headline: isAr ? 'الحق الهدية قبل ما تقع!' : 'Catch it before it drops!',
      subtitle: isAr
          ? 'حرّك السلة يمين وشمال واجمع الهدايا'
          : 'Slide the basket and collect the gifts',
      footnote: isAr
          ? 'اجمع $target هدية قبل انتهاء الوقت'
          : 'Collect $_target gifts before time runs out',
      action: _timedOut
          ? GamePrimaryButton(
              label: isAr ? 'حاول تاني' : 'Try again',
              onPressed: _start,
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
              onPressed: _start,
            ),
      children: [
        Row(
          children: [
            Expanded(
              child: GameStatTile(
                label: isAr ? 'هدفك' : 'Target',
                value: isAr ? '$target هدية' : '$_target gifts',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GameStatTile(
                label: isAr ? 'جمعت' : 'Collected',
                value: isAr
                    ? '${gameNumber(context, _caught)} هدايا'
                    : '$_caught gifts',
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GameStatTile(
                label: isAr ? 'الوقت' : 'Time',
                value: _clock(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _field(),
        const SizedBox(height: 10),
        Text(
          _timedOut
              ? (isAr
                    ? 'الوقت خلص، ومحاولتك لسه موجودة'
                    : "Time's up, and your try wasn't used")
              : (isAr
                    ? 'اسحب السلة بإصبعك'
                    : 'Drag the basket with your finger'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: GameColors.muted),
        ),
        const SizedBox(height: 10),
        // Physical sides in every language, with the arrows on the outer edges.
        Directionality(
          textDirection: TextDirection.ltr,
          child: Row(
            children: [
              Expanded(
                child: _sideButton(
                  Icons.arrow_back,
                  isAr ? 'شمال' : 'Left',
                  () => _move(-0.12),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _sideButton(
                  Icons.arrow_forward,
                  isAr ? 'يمين' : 'Right',
                  () => _move(0.12),
                  iconLast: true,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isAr
              ? 'باقي ${gameNumber(context, left)} هدايا على هدفك'
              : '$left gifts to your target',
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: GameColors.ink,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: (_caught / _target).clamp(0.0, 1.0),
            minHeight: 8,
            color: GameColors.orange,
            backgroundColor: const Color(0xFFE6E6DF),
          ),
        ),
      ],
    );
  }

  Widget _field() {
    return LayoutBuilder(
      builder: (context, c) {
        final width = c.maxWidth;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragUpdate: (d) => _move(d.delta.dx / width),
          child: Container(
            height: _fieldHeight,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: GameColors.cream,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Stack(
              children: [
                if (!_started) ..._restingGifts(width),
                for (final g in _gifts)
                  Positioned(
                    left: g.x * width - g.size / 2,
                    top: g.y * _fieldHeight,
                    child: Image.asset(kGiftArt, width: g.size, height: g.size),
                  ),
                Positioned(
                  left: _basket * width - _basketWidth / 2,
                  bottom: 12,
                  child: const CustomPaint(
                    size: Size(_basketWidth, 76),
                    painter: _BasketPainter(),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// The still scene before the game starts, as drawn in the design.
  List<Widget> _restingGifts(double width) => [
    for (final (x, y, s) in const [
      (0.15, 0.1, 36.0),
      (0.82, 0.18, 38.0),
      (0.47, 0.34, 44.0),
      (0.14, 0.5, 34.0),
      (0.8, 0.56, 32.0),
    ])
      Positioned(
        left: x * width - s / 2,
        top: y * _fieldHeight,
        child: Image.asset(kGiftArt, width: s, height: s),
      ),
    const Positioned(top: 54, left: 90, child: GameSpark(size: 13)),
    const Positioned(top: 150, right: 84, child: GameSpark(size: 12)),
  ];

  Widget _sideButton(
    IconData icon,
    String label,
    VoidCallback onTap, {
    bool iconLast = false,
  }) {
    final arrow = Icon(icon, size: 20, color: GameColors.ink);
    final text = Text(
      label,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: GameColors.ink,
      ),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: GameColors.line),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: iconLast ? [text, arrow] : [arrow, text],
        ),
      ),
    );
  }
}

class _BasketPainter extends CustomPainter {
  const _BasketPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final outline = Paint()
      ..color = GameColors.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4
      ..strokeJoin = StrokeJoin.round;

    final handle = Path()
      ..moveTo(w * 0.2, h * 0.36)
      ..lineTo(w * 0.28, h * 0.04)
      ..lineTo(w * 0.72, h * 0.04)
      ..lineTo(w * 0.8, h * 0.36);
    canvas.drawPath(handle, outline);

    final body = Path()
      ..moveTo(0, h * 0.36)
      ..lineTo(w, h * 0.36)
      ..lineTo(w * 0.9, h)
      ..lineTo(w * 0.1, h)
      ..close();
    canvas.drawPath(body, Paint()..color = GameColors.yellow);
    canvas.drawPath(body, outline);

    final band = Paint()
      ..color = GameColors.orange
      ..strokeWidth = 2.5;
    canvas.drawLine(
      Offset(w * 0.08, h * 0.66),
      Offset(w * 0.92, h * 0.66),
      band,
    );
    canvas.drawLine(
      Offset(w * 0.24, h * 0.44),
      Offset(w * 0.27, h * 0.92),
      band,
    );
    canvas.drawLine(
      Offset(w * 0.76, h * 0.44),
      Offset(w * 0.73, h * 0.92),
      band,
    );

    final star = Path();
    final c = Offset(w / 2, h * 0.66);
    for (var i = 0; i < 10; i++) {
      final r = i.isEven ? h * 0.2 : h * 0.09;
      final a = -pi / 2 + i * pi / 5;
      final p = c + Offset(cos(a), sin(a)) * r;
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    star.close();
    canvas.drawPath(star, Paint()..color = GameColors.ink);
  }

  @override
  bool shouldRepaint(_BasketPainter old) => false;
}
