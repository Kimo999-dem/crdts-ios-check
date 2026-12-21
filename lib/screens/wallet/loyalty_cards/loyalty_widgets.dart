import 'dart:async';

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../../services/loyalty_card_service.dart';
import '../../../shared/arabic_digits.dart';
import '../../notifications/notifications_screen.dart';
import 'loyalty_cards_screen.dart' show LcStoreLogo;

/// Tokens of the Figma «تفاصيل سيستم بطاقات الولاء» frames.
class LC {
  static const ink = Color(0xFF151512);
  static const yellow = Color(0xFFFFE133);
  static const orange = Color(0xFFF7681A);
  static const cream = Color(0xFFFFF3C9);
  static const muted = Color(0xFF77776B);
  static const line = Color(0xFFECEDE8);
  static const page = Color(0xFFFAFAF7);
  static const green = Color(0xFF1FA463);
}

bool lcIsAr(BuildContext c) => Localizations.localeOf(c).languageCode == 'ar';

/// Digits follow the app language (Arabic-Indic in Arabic).
String lcDigits(BuildContext c, Object v) =>
    lcIsAr(c) ? toArabicDigits('$v') : '$v';

/// Translates [key] and fills `{name}` placeholders from [params]; numbers are
/// written with the locale's digits.
String lcTr(
  BuildContext c,
  String key, [
  Map<String, Object> params = const {},
]) {
  var s = AppLocalizations.of(c).tr(key);
  params.forEach((k, v) {
    s = s.replaceAll('{$k}', v is num ? lcDigits(c, v) : '$v');
  });
  return s;
}

/// Hours or minutes, whichever reads better, for «a new stamp in …».
String lcWait(BuildContext c, Duration d) {
  if (d.inMinutes >= 90) {
    return lcTr(c, 'lc_unit_hours', {'n': (d.inMinutes / 60).ceil()});
  }
  return lcTr(c, 'lc_unit_minutes', {'n': d.inMinutes < 1 ? 1 : d.inMinutes});
}

/// Page frame shared by every loyalty screen: back circle, centred title and
/// a bell, as in the Figma status area.
class LcScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  final Widget? bottom;
  final Color background;
  final VoidCallback? onBack;

  const LcScaffold({
    super.key,
    required this.title,
    required this.child,
    this.bottom,
    this.background = LC.page,
    this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    final ar = lcIsAr(context);
    Widget circle(IconData icon, VoidCallback onTap, String key) =>
        GestureDetector(
          key: Key(key),
          onTap: onTap,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: LC.line),
            ),
            child: Icon(icon, size: 17, color: LC.ink),
          ),
        );
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
              child: SizedBox(
                height: 38,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: LC.ink,
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: circle(
                        ar
                            ? Icons.arrow_forward_ios_rounded
                            : Icons.arrow_back_ios_new_rounded,
                        onBack ?? () => Navigator.of(context).maybePop(),
                        'lc-back',
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: circle(
                        Icons.notifications_none_rounded,
                        () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const NotificationsScreen(),
                          ),
                        ),
                        'lc-bell',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(child: child),
            ?bottom,
          ],
        ),
      ),
    );
  }
}

/// The black full-width button used at the foot of every screen.
class LcButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final bool outlined;
  final IconData? icon;
  final bool busy;

  const LcButton({
    super.key,
    required this.label,
    required this.onTap,
    this.outlined = false,
    this.icon,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final fg = outlined ? LC.ink : Colors.white;
    return GestureDetector(
      onTap: busy ? null : onTap,
      child: Container(
        height: 54,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: outlined ? Colors.white : LC.ink,
          borderRadius: BorderRadius.circular(18),
          border: outlined ? Border.all(color: LC.line, width: 1.5) : null,
        ),
        child: busy
            ? SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: fg),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 19, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

/// White rounded note with a yellow icon tile, title and a sub line.
class LcNote extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;

  const LcNote({
    super.key,
    required this.icon,
    required this.title,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: LC.line),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: LC.yellow,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, size: 20, color: LC.ink),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: LC.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  sub,
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.4,
                    color: LC.muted,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Round art that stands in for the Figma illustrations (clock / gift / stamp).
class LcBadge extends StatelessWidget {
  final IconData icon;
  final double size;
  final Color color;

  const LcBadge({
    super.key,
    required this.icon,
    this.size = 120,
    this.color = LC.yellow,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: LC.ink, width: 3),
        boxShadow: const [BoxShadow(color: LC.ink, offset: Offset(0, 5))],
      ),
      child: Icon(icon, size: size * 0.5, color: LC.ink),
    );
  }
}

/// The colourful stamp card: store name, the stamp grid, the remaining line.
/// The first stamps are filled; the last slot is the gift.
class LcStampCard extends StatelessWidget {
  final LoyaltyCard card;
  final int? stampsOverride;

  /// Taps on the line under the title: the store's share links, one at a time
  /// (they roll up every few seconds when there are several). Without it the
  /// card shows its plain «N stamps = a free gift» line.
  final ValueChanged<LoyaltyShare>? onShare;

  /// Taps on the bouncing circle that appears once a store confirmed extra stamps.
  final VoidCallback? onBonus;

  const LcStampCard({
    super.key,
    required this.card,
    this.stampsOverride,
    this.onShare,
    this.onBonus,
  });

  @override
  Widget build(BuildContext context) {
    final stamps = stampsOverride ?? card.stamps;
    final total = card.stampsRequired;
    final perRow = total <= 6 ? 3 : (total <= 8 ? 4 : 5);
    final remaining = (total - stamps).clamp(0, total);
    final done = stamps >= total;
    final showBonus = onBonus != null && card.bonusReady > 0 && !done;
    final remainingText = done
        ? lcTr(context, 'lc_card_ready')
        : remaining == 1
        ? lcTr(context, 'lc_remaining_one')
        : remaining == 2
        ? lcTr(context, 'lc_remaining_two')
        : lcTr(context, 'lc_remaining', {'n': remaining});

    final slots = <Widget>[
      for (var i = 0; i < total; i++)
        _Slot(
          index: i,
          filled: i < stamps,
          last: i == total - 1,
          image: card.stampImage,
        ),
      // The extra circle sits after the last slot and jumps until it is tapped.
      if (showBonus) _BonusSlot(count: card.bonusReady, onTap: onBonus!),
    ];
    final rows = <Widget>[];
    for (var i = 0; i < slots.length; i += perRow) {
      final chunk = slots.sublist(i, (i + perRow).clamp(0, slots.length));
      rows.add(
        Padding(
          padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final s in chunk) s,
              for (var k = chunk.length; k < perRow; k++)
                const SizedBox(width: 56, height: 56),
            ],
          ),
        ),
      );
    }

    return Container(
      key: const Key('lc-stamp-card'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        color: card.color,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: LC.ink, width: 2),
        boxShadow: const [BoxShadow(color: LC.ink, offset: Offset(0, 5))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if ((card.storeLogo ?? '').isNotEmpty) ...[
                LcStoreLogo(
                  key: const Key('lc-card-logo'),
                  url: card.storeLogo,
                  size: 40,
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Text(
                  card.title.isEmpty ? card.name : card.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: LC.ink,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: LC.ink,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  lcTr(context, 'lc_progress_of', {'a': stamps, 'b': total}),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            lcTr(context, 'lc_card_sub', {
              'n': total,
              'reward': card.rewardLabel,
            }),
            style: const TextStyle(fontSize: 11.5, color: LC.ink),
          ),
          const SizedBox(height: 16),
          ...rows,
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(
              color: LC.ink,
              borderRadius: BorderRadius.circular(16),
            ),
            alignment: Alignment.center,
            child: _BarTicker(
              items: [
                _BarItem(key: 'main', text: remainingText),
                if (showBonus)
                  _BarItem(
                    key: 'bonus',
                    text: lcTr(context, 'lc_bonus_hint', {
                      'n': card.bonusReady,
                    }),
                    icon: Icons.qr_code_scanner_rounded,
                    onTap: onBonus,
                  ),
                if (onShare != null)
                  for (final sh in card.shares)
                    _BarItem(
                      key: 'share-${sh.id}-${sh.state}',
                      text: sh.pending
                          ? lcTr(context, 'lc_share_pending')
                          : sh.text(lcIsAr(context)),
                      icon: sh.pending ? null : Icons.link_rounded,
                      pending: sh.pending,
                      onTap: () => onShare!(sh),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One line the black bar can show: its own text, the bonus hint, or a share.
class _BarItem {
  final String key;
  final String text;

  /// The cue that the line can be tapped: a link for a share, a scanner for the bonus hint.
  final IconData? icon;
  final bool pending;

  /// Set for the lines that do something when tapped (a share, the bonus hint).
  final VoidCallback? onTap;

  const _BarItem({
    required this.key,
    required this.text,
    this.icon,
    this.pending = false,
    this.onTap,
  });
}

/// The card's black bar. It shows its own line («٥ أختام على هديتك») and, when the
/// store attached shares, the bonus hint and each share in turn: the next line rolls
/// up every [_BarTicker.every]. A line that does something is tappable, the others are not.
class _BarTicker extends StatefulWidget {
  final List<_BarItem> items;

  static const every = Duration(seconds: 3);

  const _BarTicker({required this.items});

  @override
  State<_BarTicker> createState() => _BarTickerState();
}

class _BarTickerState extends State<_BarTicker> {
  int _index = 0;
  Timer? _timer;

  /// The first line is already on screen when the card opens, so it only drops in
  /// word by word once the ticker has moved on at least once.
  bool _rolled = false;

  @override
  void initState() {
    super.initState();
    _restart();
  }

  @override
  void didUpdateWidget(covariant _BarTicker old) {
    super.didUpdateWidget(old);
    if (old.items.length != widget.items.length) {
      _index = 0;
      _restart();
    }
  }

  void _restart() {
    _timer?.cancel();
    _timer = null;
    if (widget.items.length > 1) {
      _timer = Timer.periodic(_BarTicker.every, (_) {
        if (mounted) {
          setState(() {
            _rolled = true;
            _index = (_index + 1) % widget.items.length;
          });
        }
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final item = items[_index % items.length];
    final key = ValueKey(item.key);
    final style = TextStyle(
      fontSize: 13,
      fontWeight: FontWeight.w900,
      color: Colors.white.withValues(alpha: item.pending ? 0.7 : 1),
    );

    return GestureDetector(
      key: const Key('lc-bar'),
      behavior: HitTestBehavior.opaque,
      onTap: item.onTap,
      child: ClipRect(
        child: SizedBox(
          height: 24,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 500),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            // The old line falls out of the bar; the new one is already there and its words
            // drop in one after the other, starting from the first word.
            transitionBuilder: (child, animation) {
              if (child.key == key) {
                return FadeTransition(opacity: animation, child: child);
              }
              final fall = Tween<Offset>(
                begin: const Offset(0, 1),
                end: Offset.zero,
              ).animate(animation);
              return SlideTransition(
                position: fall,
                child: FadeTransition(opacity: animation, child: child),
              );
            },
            layoutBuilder: (current, previous) => Stack(
              alignment: Alignment.center,
              children: [...previous, ?current],
            ),
            child: Row(
              key: key,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (item.pending) ...[
                  const Icon(
                    Icons.hourglass_top_rounded,
                    size: 14,
                    color: LC.yellow,
                  ),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: _rolled
                      ? _DropWords(text: item.text, style: style)
                      : Text(
                          item.text,
                          key: item.key == 'main'
                              ? const Key('lc-remaining')
                              : null,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: style,
                        ),
                ),
                if (item.icon != null) ...[
                  const SizedBox(width: 7),
                  _DropIn(
                    animate: _rolled,
                    child: Icon(
                      item.icon,
                      key: const Key('lc-tap-cue'),
                      size: 17,
                      color: LC.yellow,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A line whose words drop in from above one after the other, the first word first
/// (the right-hand one in Arabic), like pieces falling into place.
class _DropWords extends StatefulWidget {
  final String text;
  final TextStyle style;

  const _DropWords({required this.text, required this.style});

  @override
  State<_DropWords> createState() => _DropWordsState();
}

class _DropWordsState extends State<_DropWords>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final words = widget.text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();
    final n = words.length;
    // Every word takes half of the time; the starts are spread over the other half.
    final gap = n > 1 ? 0.5 / (n - 1) : 0.0;

    Widget word(int i) {
      final curve = CurvedAnimation(
        parent: _c,
        curve: Interval(
          i * gap,
          (i * gap + 0.5).clamp(0.0, 1.0),
          curve: Curves.easeOutBack,
        ),
      );
      return AnimatedBuilder(
        animation: curve,
        builder: (context, child) {
          final v = curve.value;
          return Opacity(
            opacity: v.clamp(0.0, 1.0),
            child: Transform.translate(
              offset: Offset(0, -16 * (1 - v)),
              child: child,
            ),
          );
        },
        child: Text(words[i], style: widget.style, maxLines: 1),
      );
    }

    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < n; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            word(i),
          ],
        ],
      ),
    );
  }
}

/// The tap cue next to a line: it drops in with the line once the ticker is rolling.
class _DropIn extends StatelessWidget {
  final bool animate;
  final Widget child;

  const _DropIn({required this.animate, required this.child});

  @override
  Widget build(BuildContext context) {
    if (!animate) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 600),
      curve: Curves.easeOutBack,
      builder: (context, v, c) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(0, -16 * (1 - v)), child: c),
      ),
      child: child,
    );
  }
}

/// The extra circle: orange, with the number of bonus stamps, jumping on the
/// spot. Tapping it opens the scanner that collects them.
class _BonusSlot extends StatefulWidget {
  final int count;
  final VoidCallback onTap;

  const _BonusSlot({required this.count, required this.onTap});

  @override
  State<_BonusSlot> createState() => _BonusSlotState();
}

class _BonusSlotState extends State<_BonusSlot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      key: const Key('lc-bonus-slot'),
      onTap: widget.onTap,
      child: SizedBox(
        width: 56,
        height: 70,
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, child) {
            // Two quick hops, then a rest: a jump that reads as «tap me».
            final t = _c.value;
            final hop = t < 0.6 ? (t * (1 / 0.3)) % 1.0 : 0.0;
            final lift = t < 0.6
                ? (1 - (2 * hop - 1) * (2 * hop - 1)) * 14
                : 0.0;
            final squash = t < 0.6 ? 1.0 + (lift / 14) * 0.06 : 1.0;
            return Transform.translate(
              offset: Offset(0, -lift),
              child: Transform.scale(scale: squash, child: child),
            );
          },
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: 56,
              height: 56,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: LC.orange,
                border: Border.all(color: LC.ink, width: 2),
                boxShadow: const [
                  BoxShadow(color: LC.ink, offset: Offset(0, 3)),
                ],
              ),
              child: Text(
                '+${lcDigits(context, widget.count)}',
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Slot extends StatelessWidget {
  final int index;
  final bool filled;
  final bool last;
  final String? image;

  const _Slot({
    required this.index,
    required this.filled,
    required this.last,
    this.image,
  });

  @override
  Widget build(BuildContext context) {
    final Widget inner;
    if (last && !filled) {
      inner = const Icon(Icons.card_giftcard_rounded, color: LC.ink, size: 26);
    } else if (filled) {
      inner = image != null && image!.isNotEmpty
          ? ClipOval(
              child: Image.network(
                image!,
                width: 44,
                height: 44,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.check_rounded,
                  color: Colors.white,
                  size: 28,
                ),
              ),
            )
          : const Icon(Icons.check_rounded, color: Colors.white, size: 28);
    } else {
      inner = Text(
        lcDigits(context, index + 1),
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w800,
          color: LC.ink.withValues(alpha: 0.45),
        ),
      );
    }
    return Container(
      key: Key('lc-slot-$index'),
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: filled ? LC.ink : Colors.white.withValues(alpha: 0.55),
        border: Border.all(color: LC.ink, width: filled ? 0 : 1.5),
      ),
      child: inner,
    );
  }
}
