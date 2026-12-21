import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The two onboarding pictures (design «onboarding»), drawn piece by piece so the pieces can move: the wallet floats,
/// the coins turn, the receipt slides, the till prints and ticks. Everything is laid out on the design's 354×366 card.
///
/// [t] runs 0 → 1 over and over (the idle motion); [enter] runs 0 → 1 once when the page comes on screen.
const artSize = Size(354, 366);

const _ink = Color(0xFF1B1C16);
const _orange = Color(0xFFF75C0A);
const _yellow = Color(0xFFFFE133);
const _paper = Color(0xFFFFFBEA);
const _muted = Color(0xFFC9C4A6);

double _wave(double t, [double phase = 0, int times = 1]) => math.sin((t * times + phase) * 2 * math.pi);

/// 0 before [from], 1 after [to], eased in between.
double _stage(double v, double from, double to, [Curve curve = Curves.easeOutCubic]) => curve.transform(((v - from) / (to - from)).clamp(0.0, 1.0));

/// A piece that drops into place when the page appears and then keeps moving by [dy] and [turn].
class _Piece extends StatelessWidget {
  final double left;
  final double top;
  final double width;
  final double height;
  final double appear; // 0..1
  final double dy;
  final double turn; // radians
  final double stretch; // horizontal scale: a coin turning
  final Widget child;
  const _Piece({
    required this.left,
    required this.top,
    required this.width,
    required this.height,
    required this.child,
    this.appear = 1,
    this.dy = 0,
    this.turn = 0,
    this.stretch = 1,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: left,
      top: top + dy + (1 - appear) * 26,
      width: width,
      height: height,
      child: Opacity(
        opacity: appear.clamp(0.0, 1.0),
        child: Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..rotateZ(turn)
            ..scaleByDouble((0.7 + 0.3 * appear) * stretch, 0.7 + 0.3 * appear, 1, 1),
          child: child,
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Color color;
  final Color dots;
  final CustomPainter lines;
  final List<Widget> children;
  const _Card({required this.color, required this.dots, required this.lines, required this.children});

  @override
  Widget build(BuildContext context) {
    // the picture is a drawing: it reads the same way in Arabic and English
    return Directionality(
      textDirection: TextDirection.ltr,
      child: FittedBox(
        fit: BoxFit.contain,
        child: Container(
          width: artSize.width,
          height: artSize.height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(24)),
          child: Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _Dots(dots))),
              Positioned.fill(child: CustomPaint(painter: lines)),
              ...children,
            ],
          ),
        ),
      ),
    );
  }
}

/// Page 1: the wallet with its coins, card and receipt.
class WalletArt extends StatelessWidget {
  final double t;
  final double enter;
  final String badge;
  const WalletArt({super.key, required this.t, required this.enter, required this.badge});

  @override
  Widget build(BuildContext context) {
    final bob = _wave(t) * 4;
    final wallet = _stage(enter, 0, .45, Curves.easeOutBack);
    final receipt = _stage(enter, .25, .65);
    final card = _stage(enter, .2, .6);
    final coin = _stage(enter, .4, .85, Curves.easeOutBack);
    final smallCoin = _stage(enter, .5, .95, Curves.easeOutBack);
    final tag = _stage(enter, .65, 1, Curves.elasticOut);
    return _Card(
      color: const Color(0xFFFFF0AB),
      dots: const Color(0x33B89B00),
      lines: _Dashes(t, [
        Path()
          ..moveTo(10, 198)
          ..quadraticBezierTo(28, 146, 76, 146),
        Path()
          ..moveTo(176, 66)
          ..quadraticBezierTo(240, 36, 270, 70)
          ..quadraticBezierTo(300, 92, 334, 120),
      ], const Color(0xFFB9A64A), enter),
      children: [
        // shadow under the wallet: tighter when it floats higher
        Positioned(
          left: 70 - bob,
          top: 286,
          width: 208 + bob * 2,
          height: 15,
          child: const DecoratedBox(decoration: BoxDecoration(color: Color(0x2E8A7400), borderRadius: BorderRadius.all(Radius.elliptical(104, 8)))),
        ),
        // the open back of the wallet
        _Piece(
          left: 68, top: 124, width: 194, height: 78, appear: wallet, dy: bob, turn: -0.17,
          child: const DecoratedBox(
            decoration: BoxDecoration(color: Color(0xFF5C5A3C), borderRadius: BorderRadius.all(Radius.circular(18))),
            child: Padding(
              padding: EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: DecoratedBox(decoration: BoxDecoration(color: Color(0xFF3F3E29), borderRadius: BorderRadius.all(Radius.circular(12)))),
            ),
          ),
        ),
        _Piece(
          left: 82, top: 98, width: 78, height: 70, appear: card, dy: bob + _wave(t, .2) * 4, turn: -0.26,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 30, 14, 0),
            decoration: BoxDecoration(color: _orange, borderRadius: BorderRadius.circular(10)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_Bar(40, Color(0xFFFFB68A)), SizedBox(height: 7), _Bar(26, Color(0xFFFFB68A))],
            ),
          ),
        ),
        _Piece(
          left: 146, top: 74, width: 84, height: 104, appear: receipt, dy: bob + _wave(t, .45) * 7 + (1 - receipt) * 40,
          child: Container(
            padding: const EdgeInsets.fromLTRB(10, 14, 10, 0),
            decoration: BoxDecoration(color: _paper, borderRadius: BorderRadius.circular(8)),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [_Bar(50, _orange), SizedBox(height: 6), _Bar(26, _orange), SizedBox(height: 22), _Bar(54, _muted)],
            ),
          ),
        ),
        // the yellow front
        _Piece(
          left: 68, top: 152, width: 207, height: 118, appear: wallet, dy: bob, turn: -0.17,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(color: _yellow, borderRadius: BorderRadius.circular(20), boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 8, offset: Offset(0, 4))]),
                ),
              ),
              const Positioned(left: 12, right: 14, top: 11, child: _Bar(double.infinity, Color(0xFFFFF08A))),
              Positioned(
                right: -6, top: 38, width: 62, height: 44,
                child: Container(
                  decoration: BoxDecoration(color: _orange, borderRadius: BorderRadius.circular(13)),
                  alignment: const Alignment(-.5, 0),
                  child: Container(width: 11, height: 11, decoration: const BoxDecoration(color: Color(0xFFFFE9A0), shape: BoxShape.circle)),
                ),
              ),
              const Positioned(left: 24, bottom: 27, child: _Bar(55, _ink, 5)),
              const Positioned(left: 24, bottom: 16, child: _Bar(32, Color(0xFFCDAE12))),
            ],
          ),
        ),
        // the coins turn as they float
        _Piece(
          left: 57, top: 61, width: 64, height: 64, appear: coin, dy: _wave(t, .1) * 7, stretch: _turning(t, 0),
          child: const _Coin(),
        ),
        _Piece(
          left: 224, top: 42, width: 33, height: 33, appear: smallCoin, dy: _wave(t, .6) * 8, stretch: _turning(t, .5),
          child: const _Coin(),
        ),
        _Piece(
          left: 224, top: 249, width: 82, height: 32, appear: tag.clamp(0.0, 1.0), turn: 0.12 + _wave(t, .3, 2) * 0.04, dy: _wave(t, .7) * 3,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(color: _ink, borderRadius: BorderRadius.circular(20)),
            child: Directionality(
              textDirection: Directionality.of(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(badge, maxLines: 1, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700, height: 1.2)),
                ),
              ),
            ),
          ),
        ),
        _sparkle(44, 124, 18, _orange, t, 0, enter),
        _sparkle(115, 42, 9, _orange, t, .35, enter),
        _sparkle(278, 118, 20, _ink, t, .7, enter),
      ],
    );
  }
}

/// Page 2: the till reads the code and ticks.
class TillArt extends StatelessWidget {
  final double t;
  final double enter;
  final String scanned;
  const TillArt({super.key, required this.t, required this.enter, required this.scanned});

  @override
  Widget build(BuildContext context) {
    final till = _stage(enter, 0, .45, Curves.easeOutBack);
    // one «scan» per loop: the receipt comes up, the screen answers, the tick pops
    final up = _stage(t, .05, .38) - _stage(t, .88, 1, Curves.easeIn);
    final answered = _stage(t, .38, .48) - _stage(t, .9, 1);
    final tick = t < .42 ? 0.0 : _stage(t, .42, .62, Curves.elasticOut) - _stage(t, .9, 1);
    final scanLine = t > .12 && t < .42 ? (t - .12) / .30 : -1.0;
    return _Card(
      color: const Color(0xFFFFE2CE),
      dots: const Color(0x33C2713F),
      lines: _Dashes(t, [
        Path()
          ..moveTo(214, 88)
          ..quadraticBezierTo(270, 74, 326, 99),
        Path()
          ..moveTo(19, 240)
          ..quadraticBezierTo(30, 180, 79, 188),
      ], const Color(0xFFB98E73), enter),
      children: [
        const Positioned(
          left: 72, top: 292, width: 197, height: 15,
          child: DecoratedBox(decoration: BoxDecoration(color: Color(0x2E8A4A20), borderRadius: BorderRadius.all(Radius.elliptical(98, 8)))),
        ),
        // the body of the till
        _Piece(
          left: 80, top: 123, width: 192, height: 156, appear: till, turn: -0.15,
          child: DecoratedBox(
            decoration: BoxDecoration(color: const Color(0xFF121310), borderRadius: BorderRadius.circular(22)),
            child: Container(
              margin: const EdgeInsets.only(bottom: 9),
              decoration: BoxDecoration(color: const Color(0xFF34362C), borderRadius: BorderRadius.circular(22)),
              child: Stack(
                children: [
                  Positioned(left: 16, right: 16, top: 14, height: 12, child: DecoratedBox(decoration: BoxDecoration(color: const Color(0xFF121310), borderRadius: BorderRadius.circular(8)))),
                  Positioned(left: 14, right: 14, top: 32, height: 74, child: DecoratedBox(decoration: BoxDecoration(color: const Color(0xFF47493C), borderRadius: BorderRadius.circular(14)))),
                  const Positioned(left: 24, bottom: 14, child: CircleAvatar(radius: 5, backgroundColor: _yellow)),
                  const Positioned(left: 40, bottom: 17, child: _Bar(36, Color(0xFF8B8D7E))),
                  Positioned(right: 20, bottom: 14, width: 19, height: 16, child: DecoratedBox(decoration: BoxDecoration(color: _orange, borderRadius: BorderRadius.circular(5)))),
                ],
              ),
            ),
          ),
        ),
        // the receipt with the code, coming out of the slot
        _Piece(
          left: 110, top: 50, width: 112, height: 103, appear: _stage(enter, .3, .7), dy: (1 - up) * 24, turn: -0.14,
          child: ClipPath(
            clipper: const _TornEdge(),
            child: ColoredBox(
              color: _paper,
              child: Stack(
                children: [
                  const Positioned(left: 12, top: 9, child: _Bar(24, _muted)),
                  const Positioned(right: 12, top: 9, child: _Bar(18, _orange)),
                  Positioned(left: 27, top: 22, width: 62, height: 62, child: CustomPaint(painter: const _Code())),
                  if (scanLine >= 0)
                    Positioned(left: 22, width: 72, top: 22 + 60 * scanLine, height: 3, child: const DecoratedBox(decoration: BoxDecoration(color: _orange, boxShadow: [BoxShadow(color: Color(0x99F75C0A), blurRadius: 8)]))),
                ],
              ),
            ),
          ),
        ),
        // the screen
        _Piece(
          left: 106, top: 180, width: 132, height: 31, appear: till, turn: -0.15,
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Color.lerp(const Color(0xFFB9BEAA), const Color(0xFFE4E9D2), answered), borderRadius: BorderRadius.circular(8)),
            child: Directionality(
              textDirection: Directionality.of(context),
              child: Opacity(
                opacity: answered.clamp(0.0, 1.0),
                child: Text(scanned, maxLines: 1, style: const TextStyle(color: _ink, fontSize: 13, fontWeight: FontWeight.w700, height: 1.2)),
              ),
            ),
          ),
        ),
        Positioned(
          left: 242, top: 103, width: 46, height: 46,
          child: Transform.scale(
            scale: tick.clamp(0.0, 1.3),
            child: const DecoratedBox(decoration: BoxDecoration(color: _yellow, shape: BoxShape.circle), child: Icon(Icons.check_rounded, color: _ink, size: 28)),
          ),
        ),
        _sparkle(52, 92, 18, _orange, t, 0, enter),
        _sparkle(236, 30, 11, _ink, t, .4, enter),
        _sparkle(286, 208, 15, _orange, t, .7, enter),
      ],
    );
  }
}

/// A coin turning on its axis: never quite edge-on.
double _turning(double t, double phase) => 0.35 + 0.65 * math.cos((t + phase) * 2 * math.pi).abs();

Widget _sparkle(double left, double top, double size, Color color, double t, double phase, double enter) {
  final pulse = 0.75 + 0.25 * _wave(t, phase, 2);
  return Positioned(
    left: left,
    top: top,
    width: size,
    height: size,
    child: Transform.rotate(
      angle: _wave(t, phase) * 0.35,
      child: Transform.scale(scale: pulse * _stage(enter, .55, 1), child: CustomPaint(painter: _Star4(color))),
    ),
  );
}

class _Bar extends StatelessWidget {
  final double width;
  final Color color;
  final double height;
  const _Bar(this.width, this.color, [this.height = 4]);

  @override
  Widget build(BuildContext context) => Container(width: width, height: height, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height)));
}

class _Coin extends StatelessWidget {
  const _Coin();

  @override
  Widget build(BuildContext context) => CustomPaint(painter: const _CoinPainter());
}

class _CoinPainter extends CustomPainter {
  const _CoinPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(c + Offset(r * .09, r * .12), r, Paint()..color = const Color(0xFFF08A00));
    canvas.drawCircle(c, r, Paint()..color = _yellow);
    canvas.drawCircle(c, r * .74, Paint()..color = const Color(0xFFFFCB1F));
    canvas.drawCircle(
      c,
      r * .74,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = r * .07
        ..color = const Color(0xFFF59B00),
    );
    final star = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final d = r * (i.isEven ? .52 : .23);
      final p = c + Offset(math.cos(a) * d, math.sin(a) * d);
      i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(star..close(), Paint()..color = _orange);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _Star4 extends CustomPainter {
  final Color color;
  const _Star4(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;
    final path = Path()
      ..moveTo(w / 2, 0)
      ..quadraticBezierTo(w * .56, h * .44, w, h / 2)
      ..quadraticBezierTo(w * .56, h * .56, w / 2, h)
      ..quadraticBezierTo(w * .44, h * .56, 0, h / 2)
      ..quadraticBezierTo(w * .44, h * .44, w / 2, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _Star4 old) => old.color != color;
}

class _Dots extends CustomPainter {
  final Color color;
  const _Dots(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 16.0; y < size.height; y += 17) {
      for (var x = 16.0; x < size.width; x += 17) {
        canvas.drawCircle(Offset(x, y), 1.1, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Dots old) => old.color != color;
}

/// The dashed trails; they travel along their path.
class _Dashes extends CustomPainter {
  final double t;
  final List<Path> paths;
  final Color color;
  final double enter;
  const _Dashes(this.t, this.paths, this.color, this.enter);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: enter.clamp(0.0, 1.0))
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1.4;
    const dash = 5.0, gap = 6.0;
    final shift = (t * (dash + gap) * 4) % (dash + gap);
    for (final path in paths) {
      for (final metric in path.computeMetrics()) {
        for (var d = shift - (dash + gap); d < metric.length; d += dash + gap) {
          final from = math.max(0.0, d);
          final to = math.min(metric.length, d + dash);
          if (to > from) canvas.drawPath(metric.extractPath(from, to), paint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _Dashes old) => old.t != t || old.enter != enter;
}

/// A stylised code (a picture, not a real QR).
class _Code extends CustomPainter {
  const _Code();

  static const _rows = [
    '1111111010101111111',
    '1000001001101000001',
    '1011101010001011101',
    '1011101001101011101',
    '1011101011001011101',
    '1000001000101000001',
    '1111111010101111111',
    '0000000011000000000',
    '1101011101011010110',
    '0110100010100101001',
    '1011011101101110111',
    '0000000010110100010',
    '1111111011001011101',
    '1000001010111100110',
    '1011101001010111001',
    '1011101011101001110',
    '1011101010010110101',
    '1000001001101101000',
    '1111111011011010111',
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _rows.length;
    final paint = Paint()..color = _ink;
    for (var y = 0; y < _rows.length; y++) {
      for (var x = 0; x < _rows[y].length; x++) {
        if (_rows[y][x] == '1') canvas.drawRect(Rect.fromLTWH(x * cell, y * cell, cell + .3, cell + .3), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// The zigzag at the bottom of a receipt.
class _TornEdge extends CustomClipper<Path> {
  const _TornEdge();

  @override
  Path getClip(Size size) {
    const teeth = 10;
    final step = size.width / teeth;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height - 7);
    for (var i = teeth; i > 0; i--) {
      path
        ..lineTo((i - .5) * step, size.height)
        ..lineTo((i - 1) * step, size.height - 7);
    }
    return path..close();
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}
