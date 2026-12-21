import 'package:flutter/material.dart';

class MarqueeText extends StatefulWidget {
  final String text;
  final TextStyle? style;
  final Duration pause;
  final double speed;

  const MarqueeText({
    super.key,
    required this.text,
    this.style,
    this.pause = const Duration(seconds: 5),
    this.speed = 30,
  });

  @override
  State<MarqueeText> createState() => _MarqueeTextState();
}

class _MarqueeTextState extends State<MarqueeText>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  final _containerKey = GlobalKey();
  double _textWidth = 0;
  double _containerWidth = 0;
  bool _overflow = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this);
    _ctrl.addListener(() => setState(() {}));
    WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
  }

  @override
  void didUpdateWidget(MarqueeText old) {
    super.didUpdateWidget(old);
    if (old.text != widget.text || old.style != widget.style) {
      _ctrl.stop();
      _ctrl.reset();
      _overflow = false;
      WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    }
  }

  void _measure() {
    final containerRender =
        _containerKey.currentContext?.findRenderObject() as RenderBox?;
    if (containerRender == null) return;
    _containerWidth = containerRender.size.width;

    final dir = Directionality.maybeOf(context) ?? TextDirection.ltr;
    final tp = TextPainter(
      text: TextSpan(text: widget.text, style: widget.style),
      textDirection: dir,
    )..layout(maxWidth: double.infinity);
    _textWidth = tp.width;

    final ov = _textWidth > _containerWidth;
    if (ov != _overflow) {
      setState(() => _overflow = ov);
    }
    if (ov) _startAnimation();
  }

  void _startAnimation() {
    final distance = _textWidth - _containerWidth;
    final scrollTime = Duration(
      milliseconds: (distance / widget.speed * 1000).round(),
    );
    if (scrollTime.inMilliseconds < 16) return;
    _ctrl.duration = scrollTime;
    _ctrl.addStatusListener((status) async {
      if (status == AnimationStatus.completed) {
        await Future.delayed(widget.pause);
        if (mounted) _ctrl.reverse();
      } else if (status == AnimationStatus.dismissed) {
        await Future.delayed(widget.pause);
        if (mounted && _overflow) _ctrl.forward();
      }
    });
    Future.delayed(widget.pause, () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      key: _containerKey,
      child: _overflow
          ? Transform.translate(
              offset: Offset(-_ctrl.value * (_textWidth - _containerWidth), 0),
              child: Text(widget.text, style: widget.style, softWrap: false),
            )
          : Text(widget.text, style: widget.style, softWrap: false),
    );
  }
}
