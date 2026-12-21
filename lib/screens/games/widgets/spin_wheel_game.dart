import 'dart:math';

import 'package:flutter/material.dart';

import '../models/game.dart';
import 'base_game.dart';
import 'game_kit.dart';

/// 01 · عجلة الحظ. The server picks the prize; the wheel then lands on it.
class SpinWheelGame extends BaseGameWidget {
  const SpinWheelGame({
    super.key,
    required super.game,
    required super.onResult,
  });

  @override
  State<SpinWheelGame> createState() => _SpinWheelGameState();
}

class _SpinWheelGameState extends State<SpinWheelGame>
    with SingleTickerProviderStateMixin, GamePlayMixin {
  static const _slices = [
    (GameColors.yellow, GameColors.ink),
    (GameColors.orange, Colors.white),
    (GameColors.cream, GameColors.ink),
    (GameColors.ink, Colors.white),
  ];

  late double _rotation = _restAngle(0);
  bool _spinning = false;
  late final AnimationController _controller;
  late Animation<double> _animation;

  List<GamePrize> get _prizes => widget.game.prizes;

  /// The rim as drawn: the store's prizes repeated up to the design's eight
  /// slices, so a short list still reads as a full wheel.
  List<GamePrize> get _rim {
    final prizes = _prizes;
    if (prizes.isEmpty) return const [];
    final count = prizes.length >= 8 ? prizes.length : 8 - 8 % prizes.length;
    return List.generate(count, (i) => prizes[i % prizes.length]);
  }

  /// The wheel angle that centres slice [index] under the pointer.
  double _restAngle(int index) {
    final slices = _rim.isEmpty ? 1 : _rim.length;
    return -pi / 2 - (index + 0.5) * 2 * pi / slices;
  }

  bool get _canSpin =>
      !_spinning &&
      !isPlaying &&
      // The dashboard saves a prize with `remaining` 0, which means «no stock limit» (the server only counts a positive
      // value), so the wheel never gates on it: the server answers when a prize really ran out.
      _prizes.isNotEmpty;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    );
    _animation = const AlwaysStoppedAnimation(0);
    _controller.addListener(() => setState(() => _rotation = _animation.value));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    final rim = _rim;
    if (!_canSpin) return;
    setState(() => _spinning = true);
    final result = await requestPlay();
    if (result == null || !mounted) {
      if (mounted) setState(() => _spinning = false);
      return;
    }
    // Any slice showing the won prize will do.
    final slots = [
      for (var i = 0; i < rim.length; i++)
        if (rim[i].id == result.prize?.id) i,
    ];
    final index = slots.isEmpty
        ? Random().nextInt(rim.length)
        : slots[Random().nextInt(slots.length)];
    final turns = 5 + Random().nextInt(3);
    final wanted = _restAngle(index);
    var delta = (wanted - _rotation) % (2 * pi);
    if (delta < 0) delta += 2 * pi;
    _animation = Tween<double>(
      begin: _rotation,
      end: _rotation + turns * 2 * pi + delta,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));
    _controller.reset();
    await _controller.forward();
    if (mounted) {
      setState(() => _spinning = false);
      widget.onResult(result);
    }
  }

  /// A slice shows the prize's value when it has one, else its short name.
  String _sliceLabel(GamePrize prize, bool isAr) {
    if (prize.prizeType == 'nothing') return isAr ? 'مرة تانية' : 'Try again';
    if (prize.value > 0) {
      final text = prize.valueText.replaceFirst('+', '');
      return isAr ? gameNumber(context, prize.value) : text;
    }
    return prize.displayName;
  }

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final store = GameHost.of(context).storeName;
    final labels = _rim.map((p) => _sliceLabel(p, isAr)).toList();
    return GameFrame(
      game: widget.game,
      headline: isAr ? 'لفة واحدة... وفرحة جديدة' : 'One spin, one more smile',
      subtitle: isAr
          ? 'لف العجلة واكتشف مكافأتك النهارده'
          : "Spin the wheel and see today's reward",
      pills: [
        costLabel(context, widget.game),
        attemptsLabel(context, widget.game),
      ],
      footnote: isAr
          ? 'المكافأة تضاف لرصيدك في $store'
          : 'The reward goes to your balance at $store',
      action: GamePrimaryButton(
        label: isAr ? 'لف العجلة' : 'Spin the wheel',
        loading: _spinning,
        onPressed: _canSpin ? _spin : null,
      ),
      children: [
        LayoutBuilder(
          builder: (context, c) {
            final size = min(c.maxWidth - 16, 300.0);
            return SizedBox(
              height: size + 46,
              child: Stack(
                alignment: Alignment.topCenter,
                children: [
                  Positioned(
                    bottom: 2,
                    child: Container(
                      width: size * 0.8,
                      height: 22,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6E6DF),
                        borderRadius: BorderRadius.circular(40),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12,
                    child: SizedBox.square(
                      dimension: size,
                      child: CustomPaint(
                        painter: _WheelPainter(
                          labels: labels.isEmpty ? const [''] : labels,
                          slices: _slices,
                          rotation: _rotation,
                          fontFamily: DefaultTextStyle.of(
                            context,
                          ).style.fontFamily,
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 12 + size / 2 - 32,
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: GameColors.ink,
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 3),
                      ),
                      child: const Icon(
                        Icons.card_giftcard_rounded,
                        color: GameColors.yellow,
                        size: 30,
                      ),
                    ),
                  ),
                  const Positioned(
                    top: 0,
                    child: CustomPaint(
                      size: Size(26, 30),
                      painter: _PointerPainter(),
                    ),
                  ),
                  const PositionedDirectional(
                    top: 18,
                    end: 8,
                    child: GameSpark(size: 16),
                  ),
                  const PositionedDirectional(
                    bottom: 34,
                    start: 6,
                    child: GameSpark(size: 15),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 8),
        Text(
          isAr ? 'المؤشر هو اللي بيحدد جائزتك' : 'The pointer picks your prize',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11, color: GameColors.muted),
        ),
        const SizedBox(height: 14),
        GameInfoCard(
          title: isAr ? 'كل لفة ليها نتيجتها' : 'Every spin has a result',
          body: isAr
              ? 'مكافآت متنوعة: نقاط، هدايا أو خصومات.\nاعرف نتيجتك بعد ما العجلة تقف.'
              : 'Points, gifts or discounts.\nYour result shows when the wheel stops.',
        ),
      ],
    );
  }
}

class _WheelPainter extends CustomPainter {
  final List<String> labels;
  final List<(Color, Color)> slices;

  /// The labels stay upright however far the wheel has turned.
  final double rotation;

  /// Canvas text has no ambient style, so the app font is passed in.
  final String? fontFamily;

  _WheelPainter({
    required this.labels,
    required this.slices,
    required this.rotation,
    this.fontFamily,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    canvas.drawCircle(center, radius, Paint()..color = GameColors.ink);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);
    canvas.translate(-center.dx, -center.dy);
    final inner = radius - 10;
    final rect = Rect.fromCircle(center: center, radius: inner);
    final sweep = 2 * pi / labels.length;
    final divider = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    for (var i = 0; i < labels.length; i++) {
      final start = i * sweep;
      final (fill, ink) = slices[i % slices.length];
      canvas.drawArc(rect, start, sweep, true, Paint()..color = fill);
      canvas.drawArc(rect, start, sweep, true, divider);

      final mid = start + sweep / 2;
      final spot = center + Offset(cos(mid), sin(mid)) * (inner * 0.66);
      canvas.save();
      canvas.translate(spot.dx, spot.dy);
      canvas.rotate(-rotation);
      final text = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(
            fontFamily: fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
        ),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
        maxLines: 2,
        ellipsis: '…',
      )..layout(maxWidth: inner * 0.5);
      text.paint(canvas, Offset(-text.width / 2, -text.height / 2));
      canvas.restore();
    }

    final dot = Paint()..color = GameColors.yellow;
    final dotAlt = Paint()..color = Colors.white;
    for (var i = 0; i < 24; i++) {
      final a = i * 2 * pi / 24;
      canvas.drawCircle(
        center + Offset(cos(a), sin(a)) * (radius - 5),
        2,
        i.isEven ? dot : dotAlt,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_WheelPainter old) =>
      old.rotation != rotation || old.labels != labels;
}

class _PointerPainter extends CustomPainter {
  const _PointerPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(path, Paint()..color = GameColors.orange);
    canvas.drawPath(
      path,
      Paint()
        ..color = GameColors.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_PointerPainter old) => false;
}
