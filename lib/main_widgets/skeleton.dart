import 'dart:io' show Platform;

import 'package:flutter/material.dart';

/// Skeleton loading for the whole app: while a page loads it shows grey shapes in the layout of its real content,
/// with a soft light sweeping across them, instead of a spinner on an empty page.
///
/// Build a page's skeleton from [SkeletonBox] / [SkeletonLine] / [SkeletonCircle] (or the ready-made [SkeletonList],
/// [SkeletonGrid], [SkeletonCards], [SkeletonDetail]) inside one [Skeleton], which runs the shimmer once for all.
/// The shimmer stands still under widget tests (so they can settle) and when the phone asks for fewer animations.

const _base = Color(0xFFECEAE3);
const _shine = Color(0xFFF7F6F1);

bool get _underTest {
  try {
    return Platform.environment.containsKey('FLUTTER_TEST');
  } catch (_) {
    return false;
  }
}

/// Runs the shimmer for the grey shapes inside it. Wrap a whole page skeleton once.
class Skeleton extends StatefulWidget {
  final Widget child;

  /// Read by screen readers while the page loads.
  final String? label;

  const Skeleton({super.key, required this.child, this.label});

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1300));
  bool _still = _underTest;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final still = _underTest || (MediaQuery.maybeDisableAnimationsOf(context) ?? false);
    if (still != _still || (!still && !_c.isAnimating)) {
      _still = still;
      if (still) {
        _c.stop();
      } else {
        _c.repeat();
      }
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    return KeyedSubtree(
      key: const Key('skeleton'),
      child: Semantics(
        label: widget.label ?? (isAr ? 'جاري التحميل' : 'Loading'),
        liveRegion: true,
        child: ExcludeSemantics(
          child: _SkeletonScope(animation: _c, still: _still, child: widget.child),
        ),
      ),
    );
  }
}

/// Hands the page's one shimmer animation down to its grey shapes.
class _SkeletonScope extends InheritedNotifier<Animation<double>> {
  final bool still;
  const _SkeletonScope({required Animation<double> animation, required this.still, required super.child}) : super(notifier: animation);

  static _SkeletonScope? of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_SkeletonScope>();

  @override
  bool updateShouldNotify(_SkeletonScope old) => true;
}

/// The fill of a grey shape: flat grey, or a light band sweeping across it while the page loads.
Decoration _fill(BuildContext context, {BorderRadius? radius, BoxShape shape = BoxShape.rectangle}) {
  final scope = _SkeletonScope.of(context);
  if (scope == null || scope.still) {
    return BoxDecoration(color: _base, borderRadius: radius, shape: shape);
  }
  final t = scope.notifier!.value; // 0..1
  return BoxDecoration(
    borderRadius: radius,
    shape: shape,
    gradient: LinearGradient(
      begin: Alignment(-3 + 4 * t, 0),
      end: Alignment(-1 + 4 * t, 0),
      colors: const [_base, _shine, _base],
    ),
  );
}

/// A grey block: a picture, a card, a button.
class SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final EdgeInsetsGeometry? margin;

  const SkeletonBox({super.key, this.width, required this.height, this.radius = 14, this.margin});

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: height,
    margin: margin,
    decoration: _fill(context, radius: BorderRadius.circular(radius)),
  );
}

/// One line of text. [widthFactor] of the available width (1 = full line).
class SkeletonLine extends StatelessWidget {
  final double widthFactor;
  final double height;

  const SkeletonLine({super.key, this.widthFactor = 1, this.height = 12});

  @override
  Widget build(BuildContext context) => FractionallySizedBox(
    alignment: AlignmentDirectional.centerStart,
    widthFactor: widthFactor,
    child: SkeletonBox(height: height, radius: height / 2),
  );
}

/// A round avatar / logo / icon.
class SkeletonCircle extends StatelessWidget {
  final double size;
  const SkeletonCircle({super.key, this.size = 44});

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: _fill(context, shape: BoxShape.circle),
  );
}

/// A white card the way the app draws its cards, holding skeleton shapes.
class SkeletonCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  const SkeletonCard({super.key, required this.child, this.padding = const EdgeInsets.all(14), this.radius = 18});

  @override
  Widget build(BuildContext context) => Container(
    padding: padding,
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: const Color(0xFFEFEDE6)),
    ),
    child: child,
  );
}

/// A row of the usual list: a leading square or circle, two lines of text, and something at the end.
class SkeletonListTile extends StatelessWidget {
  final double leading;
  final bool roundLeading;
  final bool trailing;

  const SkeletonListTile({super.key, this.leading = 52, this.roundLeading = false, this.trailing = true});

  @override
  Widget build(BuildContext context) => SkeletonCard(
    child: Row(
      children: [
        roundLeading ? SkeletonCircle(size: leading) : SkeletonBox(width: leading, height: leading, radius: 12),
        const SizedBox(width: 12),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              SkeletonLine(widthFactor: 0.7, height: 14),
              SizedBox(height: 9),
              SkeletonLine(widthFactor: 0.45, height: 11),
            ],
          ),
        ),
        if (trailing) ...[const SizedBox(width: 12), const SkeletonBox(width: 56, height: 26, radius: 13)],
      ],
    ),
  );
}

/// A page that is a list of rows (orders, vouchers, branches…), optionally under a header block.
class SkeletonList extends StatelessWidget {
  final int count;
  final double leading;
  final bool roundLeading;
  final bool header;
  final EdgeInsetsGeometry padding;

  const SkeletonList({
    super.key,
    this.count = 6,
    this.leading = 52,
    this.roundLeading = false,
    this.header = false,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
  });

  @override
  Widget build(BuildContext context) => Skeleton(
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      children: [
        if (header) ...[const SkeletonBox(height: 150, radius: 22), const SizedBox(height: 18), const SkeletonLine(widthFactor: 0.4, height: 16), const SizedBox(height: 14)],
        for (var i = 0; i < count; i++) ...[
          SkeletonListTile(leading: leading, roundLeading: roundLeading),
          const SizedBox(height: 12),
        ],
      ],
    ),
  );
}

/// A page of tall cards (gift cards, loyalty cards, campaigns, plans…).
class SkeletonCards extends StatelessWidget {
  final int count;
  final double height;
  final bool header;
  final EdgeInsetsGeometry padding;

  const SkeletonCards({
    super.key,
    this.count = 3,
    this.height = 170,
    this.header = false,
    this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24),
  });

  @override
  Widget build(BuildContext context) => Skeleton(
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      children: [
        if (header) ...[const SkeletonLine(widthFactor: 0.55, height: 22), const SizedBox(height: 8), const SkeletonLine(widthFactor: 0.8, height: 12), const SizedBox(height: 18)],
        for (var i = 0; i < count; i++) ...[
          SkeletonCard(
            padding: const EdgeInsets.all(16),
            radius: 22,
            child: SizedBox(
              height: height - 32,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(children: [SkeletonCircle(size: 40), SizedBox(width: 10), Expanded(child: SkeletonLine(widthFactor: 0.5, height: 14))]),
                  Spacer(),
                  SkeletonLine(widthFactor: 0.65, height: 18),
                  SizedBox(height: 10),
                  SkeletonLine(widthFactor: 0.4, height: 12),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
        ],
      ],
    ),
  );
}

/// A two-column grid of tiles (products, games, stores).
class SkeletonGrid extends StatelessWidget {
  final int count;
  final double tileHeight;
  final EdgeInsetsGeometry padding;

  const SkeletonGrid({super.key, this.count = 6, this.tileHeight = 210, this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24)});

  @override
  Widget build(BuildContext context) => Skeleton(
    child: GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      itemCount: count,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 14, crossAxisSpacing: 14, mainAxisExtent: tileHeight),
      itemBuilder: (_, _) => SkeletonCard(
        padding: const EdgeInsets.all(10),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: SkeletonBox(height: double.infinity, radius: 12)),
            SizedBox(height: 10),
            SkeletonLine(widthFactor: 0.8, height: 13),
            SizedBox(height: 7),
            SkeletonLine(widthFactor: 0.45, height: 11),
          ],
        ),
      ),
    ),
  );
}

/// A details page: a picture on top, a title, a few lines, then a couple of blocks.
class SkeletonDetail extends StatelessWidget {
  final double heroHeight;
  final EdgeInsetsGeometry padding;

  const SkeletonDetail({super.key, this.heroHeight = 200, this.padding = const EdgeInsets.fromLTRB(20, 12, 20, 24)});

  @override
  Widget build(BuildContext context) => Skeleton(
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: padding,
      children: [
        SkeletonBox(height: heroHeight, radius: 22),
        const SizedBox(height: 20),
        const SkeletonLine(widthFactor: 0.7, height: 22),
        const SizedBox(height: 12),
        const SkeletonLine(widthFactor: 0.95),
        const SizedBox(height: 8),
        const SkeletonLine(widthFactor: 0.8),
        const SizedBox(height: 22),
        const Row(children: [
          Expanded(child: SkeletonBox(height: 78, radius: 16)),
          SizedBox(width: 12),
          Expanded(child: SkeletonBox(height: 78, radius: 16)),
        ]),
        const SizedBox(height: 16),
        const SkeletonBox(height: 120, radius: 18),
        const SizedBox(height: 12),
        const SkeletonBox(height: 120, radius: 18),
      ],
    ),
  );
}

/// A short block inside a page (a section still loading): [lines] text lines in a card.
class SkeletonSection extends StatelessWidget {
  final int lines;
  final double height;
  const SkeletonSection({super.key, this.lines = 3, this.height = 0});

  @override
  Widget build(BuildContext context) => Skeleton(
    child: height > 0
        ? SkeletonBox(height: height, radius: 16)
        : Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < lines; i++) ...[
                const SkeletonListTile(leading: 40, trailing: false),
                if (i < lines - 1) const SizedBox(height: 10),
              ],
            ],
          ),
  );
}

/// The home tab: greeting, the balance card, a row of shortcuts, then a strip of cards and a short list.
class SkeletonHome extends StatelessWidget {
  const SkeletonHome({super.key});

  @override
  Widget build(BuildContext context) => Skeleton(
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 56, 20, 24),
      children: [
        const Row(children: [
          SkeletonCircle(size: 44),
          SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [SkeletonLine(widthFactor: 0.5, height: 14), SizedBox(height: 8), SkeletonLine(widthFactor: 0.3, height: 11)])),
          SkeletonCircle(size: 38),
        ]),
        const SizedBox(height: 22),
        const SkeletonBox(height: 170, radius: 24),
        const SizedBox(height: 22),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          for (var i = 0; i < 4; i++) const Column(children: [SkeletonCircle(size: 54), SizedBox(height: 8), SkeletonBox(width: 50, height: 10, radius: 5)]),
        ]),
        const SizedBox(height: 26),
        const SkeletonLine(widthFactor: 0.4, height: 16),
        const SizedBox(height: 14),
        const SizedBox(
          height: 150,
          child: Row(children: [Expanded(child: SkeletonBox(height: 150, radius: 18)), SizedBox(width: 12), Expanded(child: SkeletonBox(height: 150, radius: 18))]),
        ),
        const SizedBox(height: 26),
        const SkeletonLine(widthFactor: 0.35, height: 16),
        const SizedBox(height: 14),
        const SkeletonListTile(),
        const SizedBox(height: 12),
        const SkeletonListTile(),
      ],
    ),
  );
}

/// A profile page: the picture and name in the middle, then rows of settings.
class SkeletonProfile extends StatelessWidget {
  final int rows;
  const SkeletonProfile({super.key, this.rows = 6});

  @override
  Widget build(BuildContext context) => Skeleton(
    child: ListView(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
      children: [
        const Center(child: SkeletonCircle(size: 88)),
        const SizedBox(height: 14),
        const Center(child: SkeletonBox(width: 150, height: 16, radius: 8)),
        const SizedBox(height: 8),
        const Center(child: SkeletonBox(width: 110, height: 12, radius: 6)),
        const SizedBox(height: 22),
        const Row(children: [
          Expanded(child: SkeletonBox(height: 70, radius: 16)),
          SizedBox(width: 10),
          Expanded(child: SkeletonBox(height: 70, radius: 16)),
          SizedBox(width: 10),
          Expanded(child: SkeletonBox(height: 70, radius: 16)),
        ]),
        const SizedBox(height: 22),
        for (var i = 0; i < rows; i++) ...[const SkeletonListTile(leading: 38, roundLeading: true, trailing: false), const SizedBox(height: 10)],
      ],
    ),
  );
}
