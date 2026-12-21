import 'package:flutter/material.dart';

import '../../../config/api_config.dart';
import '../../../shared/arabic_digits.dart';
import '../models/game.dart';

/// The palette of the «تفاصيل سيستم الالعاب» design.
class GameColors {
  static const ink = Color(0xFF151512);
  static const page = Color(0xFFF8F8F5);
  static const orange = Color(0xFFF75C0A);
  static const yellow = Color(0xFFFFE133);
  static const cream = Color(0xFFFFF5D3);
  static const line = Color(0xFFEFEFE9);
  static const muted = Color(0xFF8C8C81);
  static const disabled = Color(0xFFE9E9E2);
}

const String kGiftArt = 'assets/pics/rewards.png';
const String kCoinArt = 'assets/pics/coin.png';

/// What every game screen shares: the store it belongs to, its place in the
/// list, and the ways out of it.
class GameHost extends InheritedWidget {
  final String storeName;
  final String? storeLogo;
  final int position;

  /// True while a timed game runs, so leaving asks first.
  final ValueNotifier<bool> running;
  final VoidCallback reload;

  const GameHost({
    super.key,
    required this.storeName,
    this.storeLogo,
    required this.position,
    required this.running,
    required this.reload,
    required super.child,
  });

  static GameHost of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<GameHost>()!;

  @override
  bool updateShouldNotify(GameHost old) =>
      old.position != position ||
      old.storeName != storeName ||
      old.storeLogo != storeLogo;
}

bool isArabic(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ar';

/// A number in the reader's digits.
String gameNumber(BuildContext context, num value) {
  final text = value % 1 == 0 ? value.toInt().toString() : value.toString();
  return isArabic(context) ? toArabicDigits(text) : text;
}

/// «محاولة واحدة متاحة» from what the store allows today.
String attemptsLabel(BuildContext context, GameItem game) {
  final isAr = isArabic(context);
  final max = game.maxPlaysPerDay;
  if (max == null) return isAr ? 'محاولات غير محدودة' : 'Unlimited tries';
  final left = (max - game.playsToday).clamp(0, max);
  if (!isAr) return left == 1 ? '1 try left' : '$left tries left';
  if (left == 0) return 'مفيش محاولات متاحة';
  if (left == 1) return 'محاولة واحدة متاحة';
  if (left == 2) return 'محاولتين متاحتين';
  return '${gameNumber(context, left)} محاولات متاحة';
}

/// «اللعب مجاني», or what one try costs.
String costLabel(BuildContext context, GameItem game) {
  final isAr = isArabic(context);
  if (game.costPoints <= 0) return isAr ? 'اللعب مجاني' : 'Free to play';
  final cost = gameNumber(context, game.costPoints);
  return isAr ? 'اللعبة بـ $cost نقطة' : '$cost points per try';
}

/// The store row at the head of every game, with a chip on the far side.
class GameStoreRow extends StatelessWidget {
  final String chip;

  const GameStoreRow({super.key, required this.chip});

  @override
  Widget build(BuildContext context) {
    final host = GameHost.of(context);
    final logo = host.storeLogo?.trim() ?? '';
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GameColors.line),
      ),
      child: Row(
        children: [
          ClipOval(
            child: SizedBox(
              width: 28,
              height: 28,
              child: logo.isEmpty
                  ? _letter(host.storeName)
                  : Image.network(
                      ApiConfig.assetUrl(logo),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _letter(host.storeName),
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              host.storeName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: GameColors.ink,
              ),
            ),
          ),
          if (chip.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              decoration: BoxDecoration(
                color: GameColors.cream,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                chip,
                style: const TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                  color: GameColors.ink,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _letter(String name) => Container(
    color: GameColors.cream,
    alignment: Alignment.center,
    child: Text(
      name.isEmpty ? '?' : name.characters.first,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w800,
        color: GameColors.orange,
      ),
    ),
  );
}

/// The screen every game fills in: store row, headline, optional pills, the
/// game itself, then its action and the small line under it. When the store's
/// tries are used up the action gives way to [GameNoAttemptsCard].
class GameFrame extends StatelessWidget {
  final GameItem game;
  final String headline;
  final String subtitle;
  final List<String> pills;
  final List<Widget> children;
  final Widget action;
  final String? footnote;

  /// Off where the screen already says why there's nothing to do today.
  final bool showNoAttempts;

  const GameFrame({
    super.key,
    required this.game,
    required this.headline,
    required this.subtitle,
    this.pills = const [],
    required this.children,
    required this.action,
    this.footnote,
    this.showNoAttempts = true,
  });

  @override
  Widget build(BuildContext context) {
    final host = GameHost.of(context);
    final isAr = isArabic(context);
    final chip = isAr
        ? 'لعبة ${gameNumber(context, host.position)}'
        : 'Game ${host.position}';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      children: [
        GameStoreRow(chip: chip),
        const SizedBox(height: 16),
        Text(
          headline,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: GameColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11.5, color: GameColors.muted),
        ),
        const SizedBox(height: 12),
        if (pills.length == 2) ...[
          Row(
            children: [
              Expanded(child: GamePill(pills[0], filled: true)),
              const SizedBox(width: 10),
              Expanded(child: GamePill(pills[1])),
            ],
          ),
          const SizedBox(height: 14),
        ],
        ...children,
        const SizedBox(height: 14),
        if (game.canPlay)
          action
        else if (showNoAttempts)
          const GameNoAttemptsCard(),
        if (footnote != null && footnote!.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            footnote!,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, color: GameColors.muted),
          ),
        ],
      ],
    );
  }
}

class GamePill extends StatelessWidget {
  final String label;
  final bool filled;

  const GamePill(this.label, {super.key, this.filled = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 26,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: filled ? GameColors.cream : Colors.white,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: GameColors.ink,
        ),
      ),
    );
  }
}

/// «كل لفة ليها نتيجتها»: artwork and two lines of how the game works.
class GameInfoCard extends StatelessWidget {
  final String title;
  final String body;
  final String art;

  const GameInfoCard({
    super.key,
    required this.title,
    required this.body,
    this.art = kCoinArt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: GameColors.line),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.asset(art, width: 38, height: 38, fit: BoxFit.contain),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: GameColors.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  body,
                  style: const TextStyle(
                    fontSize: 10.5,
                    height: 1.6,
                    color: GameColors.muted,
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

/// The black action. Null [onPressed] draws the greyed «اختار صندوق الأول»
/// state; [loading] keeps the label and ignores taps («جاري تأكيد المكافأة…»).
class GamePrimaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool loading;

  const GamePrimaryButton({
    super.key,
    required this.label,
    this.onPressed,
    this.loading = false,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return GestureDetector(
      onTap: loading ? null : onPressed,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: enabled || loading ? GameColors.ink : GameColors.disabled,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(
          loading
              ? (isArabic(context)
                    ? 'جاري تأكيد المكافأة...'
                    : 'Confirming your reward...')
              : label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: enabled || loading ? Colors.white : GameColors.muted,
          ),
        ),
      ),
    );
  }
}

class GameSecondaryButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const GameSecondaryButton({super.key, required this.label, this.onPressed});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onPressed,
      behavior: HitTestBehavior.opaque,
      child: Container(
        height: 46,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: GameColors.line),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: GameColors.ink,
          ),
        ),
      ),
    );
  }
}

/// «مفيش محاولات متاحة دلوقتي»: replaces the action when the tries are gone.
class GameNoAttemptsCard extends StatelessWidget {
  const GameNoAttemptsCard({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: GameColors.line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAr ? 'مفيش محاولات متاحة دلوقتي' : 'No tries left right now',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: GameColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isAr ? 'المحاولة القادمة: بكرة' : 'Next try: tomorrow',
            style: const TextStyle(fontSize: 11, color: GameColors.muted),
          ),
        ],
      ),
    );
  }
}

/// A small stat tile of the timed games («الوقت المتبقي ٠٠:٤٢»).
class GameStatTile extends StatelessWidget {
  final String label;
  final String value;

  const GameStatTile({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 62,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: GameColors.line),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 10, color: GameColors.muted),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: GameColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

/// The white card of the pause and connection states: round badge, copy, then
/// two buttons, opened as a dialog over the game.
class _StateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final String primary;
  final String secondary;
  final VoidCallback onPrimary;
  final VoidCallback onSecondary;

  const _StateCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.primary,
    required this.secondary,
    required this.onPrimary,
    required this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 54,
                height: 54,
                decoration: const BoxDecoration(
                  color: GameColors.cream,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: GameColors.orange, size: 28),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: GameColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              body,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11.5, color: GameColors.muted),
            ),
            const SizedBox(height: 26),
            GamePrimaryButton(label: primary, onPressed: onPrimary),
            const SizedBox(height: 12),
            GameSecondaryButton(label: secondary, onPressed: onSecondary),
          ],
        ),
      ),
    );
  }
}

/// «اللعبة متوقفة مؤقتاً». True means keep playing, false means end the try.
Future<bool> showGamePausedDialog(BuildContext context) async {
  final isAr = isArabic(context);
  final resume = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _StateCard(
      icon: Icons.pause_rounded,
      title: isAr ? 'اللعبة متوقفة مؤقتاً' : 'Game paused',
      body: isAr
          ? 'لما تكون جاهز، كمّل من مكانك'
          : 'Pick up right where you left off',
      primary: isAr ? 'كمّل اللعب' : 'Keep playing',
      secondary: isAr ? 'إنهاء المحاولة' : 'End this try',
      onPrimary: () => Navigator.of(ctx).pop(true),
      onSecondary: () => Navigator.of(ctx).pop(false),
    ),
  );
  return resume ?? true;
}

/// «بنراجع نتيجة محاولتك»: the connection dropped mid-play. True means check
/// again, false means back to the games.
Future<bool> showGamePendingDialog(BuildContext context) async {
  final isAr = isArabic(context);
  final again = await showDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => _StateCard(
      icon: Icons.priority_high_rounded,
      title: isAr ? 'بنراجع نتيجة محاولتك' : 'Checking your result',
      body: isAr
          ? 'الاتصال انقطع وإحنا بنأكد النتيجة'
          : 'The connection dropped while we confirmed it',
      primary: isAr ? 'إعادة التحقق' : 'Check again',
      secondary: isAr ? 'العودة للألعاب' : 'Back to games',
      onPrimary: () => Navigator.of(ctx).pop(true),
      onSecondary: () => Navigator.of(ctx).pop(false),
    ),
  );
  return again ?? false;
}

/// «تخرج من المحاولة؟». True means leave.
Future<bool> showGameLeaveDialog(BuildContext context) async {
  final isAr = isArabic(context);
  final leave = await showDialog<bool>(
    context: context,
    builder: (ctx) => Dialog(
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 28),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr ? 'تخرج من المحاولة؟' : 'Leave this try?',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: GameColors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isAr
                  ? 'لو أنهيتها دلوقتي، هتخسر تقدمك في المحاولة دي.'
                  : 'If you leave now, you lose your progress in this try.',
              style: const TextStyle(fontSize: 11.5, color: GameColors.muted),
            ),
            const SizedBox(height: 18),
            GamePrimaryButton(
              label: isAr ? 'كمّل اللعب' : 'Keep playing',
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(
                isAr ? 'إنهاء والخروج' : 'End and leave',
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: GameColors.orange,
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
  return leave ?? false;
}

/// An orange four-pointed spark, as scattered around the art in the design.
class GameSpark extends StatelessWidget {
  final double size;

  const GameSpark({super.key, this.size = 14});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: const _SparkPainter());
}

class _SparkPainter extends CustomPainter {
  const _SparkPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.width / 2;
    final path = Path()
      ..moveTo(c, 0)
      ..quadraticBezierTo(c, c, size.width, c)
      ..quadraticBezierTo(c, c, c, size.height)
      ..quadraticBezierTo(c, c, 0, c)
      ..quadraticBezierTo(c, c, c, 0);
    canvas.drawPath(path, Paint()..color = GameColors.orange);
  }

  @override
  bool shouldRepaint(_SparkPainter oldDelegate) => false;
}
