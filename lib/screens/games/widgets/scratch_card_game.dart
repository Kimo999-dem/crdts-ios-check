import 'dart:math';

import 'package:flutter/material.dart';

import '../models/game.dart';
import 'base_game.dart';
import 'game_kit.dart';

/// 03 · اخدش واكسب. A real scratch surface: the first touch spends the try, so
/// the prize is under the foil, and 60% scratched (or the direct button) shows
/// the same result.
class ScratchCardGame extends BaseGameWidget {
  const ScratchCardGame({
    super.key,
    required super.game,
    required super.onResult,
  });

  @override
  State<ScratchCardGame> createState() => _ScratchCardGameState();
}

class _ScratchCardGameState extends State<ScratchCardGame> with GamePlayMixin {
  static const _goal = 0.6;
  static const _brush = 34.0;
  static const _columns = 24;
  static const _rows = 14;

  final List<Offset?> _strokes = [];
  final Set<int> _cells = {};
  GamePlayResult? _result;
  Future<GamePlayResult?>? _pending;
  bool _finished = false;
  bool _revealed = false;

  double get _progress => _cells.length / (_columns * _rows);

  bool get _started => _pending != null;

  /// The try is spent once, on the first scratch or the direct reveal.
  Future<GamePlayResult?> _ensureResult() {
    return _pending ??= requestPlay().then((r) {
      if (!mounted) return r;
      if (r == null) {
        // Nothing was spent to show: let them start the card again.
        setState(() {
          _pending = null;
          _strokes.clear();
          _cells.clear();
          _revealed = false;
        });
      } else {
        setState(() => _result = r);
      }
      return r;
    });
  }

  void _scratch(Offset point, Size size) {
    if (_finished || _revealed) return;
    _ensureResult();
    final cellW = size.width / _columns;
    final cellH = size.height / _rows;
    final reachX = (_brush / 2 / cellW).ceil();
    final reachY = (_brush / 2 / cellH).ceil();
    final col = (point.dx / cellW).floor();
    final row = (point.dy / cellH).floor();
    setState(() {
      _strokes.add(point);
      for (var x = col - reachX; x <= col + reachX; x++) {
        for (var y = row - reachY; y <= row + reachY; y++) {
          if (x < 0 || y < 0 || x >= _columns || y >= _rows) continue;
          final dx = (x + 0.5) * cellW - point.dx;
          final dy = (y + 0.5) * cellH - point.dy;
          if (dx * dx + dy * dy <= _brush * _brush / 4) {
            _cells.add(y * _columns + x);
          }
        }
      }
    });
    if (_progress >= _goal) _finish();
  }

  Future<void> _finish() async {
    if (_finished) return;
    _finished = true;
    setState(() => _revealed = true);
    final result = await _ensureResult();
    if (!mounted) return;
    if (result == null) {
      _finished = false;
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (mounted) widget.onResult(result);
  }

  String _prizeText(bool isAr) {
    final prize = _result?.prize;
    if (_result == null) return '...';
    if (!_result!.won || prize == null || prize.prizeType == 'nothing') {
      return isAr ? 'حظ أوفر' : 'Next time';
    }
    final value = gameNumber(context, prize.value);
    if (prize.prizeType == 'points' && prize.value > 0) {
      return isAr ? '$value نقطة' : '$value points';
    }
    if (prize.prizeType == 'discount' && prize.value > 0) {
      return isAr ? 'خصم $value٪' : '$value% off';
    }
    return prize.displayName;
  }

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final store = GameHost.of(context).storeName;
    final shown = _revealed ? 1.0 : min(_progress, 1.0);
    final percent = gameNumber(context, (shown * 100).round());
    return GameFrame(
      game: widget.game,
      headline: isAr ? 'مكافأتك مستخبية هنا' : 'Your reward is hiding here',
      subtitle: isAr
          ? 'حرّك صباعك على الكارت عشان تظهر'
          : 'Rub the card with your finger to reveal it',
      pills: [
        isAr
            ? 'اكشف ${gameNumber(context, (_goal * 100).round())}٪ من الكارت'
            : 'Reveal 60% of the card',
        _started
            ? (isAr ? 'المحاولة بدأت' : 'Try started')
            : attemptsLabel(context, widget.game),
      ],
      footnote: isAr
          ? 'نفس النتيجة سواء بالخدش أو الكشف المباشر'
          : 'Same result whether you scratch or reveal',
      action: GameSecondaryButton(
        label: isAr ? 'اكشف المكافأة مباشرة' : 'Reveal the reward now',
        onPressed: _finished ? null : _finish,
      ),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: GameColors.ink,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              Text(
                isAr ? 'هدية من $store' : 'A gift from $store',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: GameColors.yellow,
                ),
              ),
              const SizedBox(height: 12),
              AspectRatio(
                aspectRatio: 1.42,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: LayoutBuilder(
                    builder: (context, c) {
                      final size = c.biggest;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onPanDown: widget.game.canPlay
                            ? (d) => _scratch(d.localPosition, size)
                            : null,
                        onPanUpdate: widget.game.canPlay
                            ? (d) => _scratch(d.localPosition, size)
                            : null,
                        onPanEnd: (_) => _strokes.add(null),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Container(
                              color: GameColors.cream,
                              alignment: Alignment.center,
                              child: Text(
                                _prizeText(isAr),
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                  color: GameColors.ink,
                                ),
                              ),
                            ),
                            if (!_revealed)
                              CustomPaint(
                                painter: _FoilPainter(
                                  strokes: List.of(_strokes),
                                  brush: _brush,
                                ),
                              ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(
                isAr
                    ? 'كمّل الخدش عشان تعرف النتيجة'
                    : 'Keep scratching to see the result',
                style: const TextStyle(fontSize: 11, color: Colors.white),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: Text(
                isAr ? 'تم كشف $percent٪' : '$percent% revealed',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: GameColors.ink,
                ),
              ),
            ),
            Text(
              isAr ? 'الهدف ٦٠٪' : 'Goal 60%',
              style: const TextStyle(fontSize: 10.5, color: GameColors.muted),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: shown,
            minHeight: 8,
            color: GameColors.orange,
            backgroundColor: const Color(0xFFE6E6DF),
          ),
        ),
        const SizedBox(height: 14),
        GameInfoCard(
          art: 'assets/pics/percent.png',
          title: isAr ? 'اكشف الكارت بطريقتك' : 'Reveal it your way',
          body: isAr
              ? 'امسح الطبقة الذهبية بإصبعك،\nأو استخدم زر الكشف المباشر.'
              : 'Rub off the gold layer with your finger,\nor use the direct reveal button.',
        ),
      ],
    );
  }
}

class _FoilPainter extends CustomPainter {
  final List<Offset?> strokes;
  final double brush;

  _FoilPainter({required this.strokes, required this.brush});

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    canvas.saveLayer(bounds, Paint());
    canvas.drawRect(bounds, Paint()..color = GameColors.yellow);

    final stripe = Paint()
      ..color = const Color(0xFFE9C400)
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    const gap = 28.0;
    for (var y = 12.0; y < size.height; y += gap) {
      for (var x = 8.0; x < size.width; x += gap) {
        canvas.drawLine(Offset(x, y + 14), Offset(x + 14, y), stripe);
      }
    }

    final eraser = Paint()
      ..blendMode = BlendMode.clear
      ..strokeWidth = brush
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    Offset? last;
    for (final p in strokes) {
      if (p != null && last != null) {
        canvas.drawLine(last, p, eraser);
      } else if (p != null) {
        canvas.drawCircle(p, brush / 2, Paint()..blendMode = BlendMode.clear);
      }
      last = p;
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_FoilPainter old) => old.strokes.length != strokes.length;
}
