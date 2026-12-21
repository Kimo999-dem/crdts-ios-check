import 'package:flutter/material.dart';

import '../models/game.dart';
import 'game_kit.dart';

enum GameResultExit { games, store }

/// «مبروك… المكافأة ليك!» and «المرة الجاية أحلى!»: the page a finished try
/// lands on. Pops with where the customer chose to go next.
class GameResultScreen extends StatelessWidget {
  final GamePlayResult result;
  final GameItem game;
  final String storeName;
  final String? storeLogo;

  const GameResultScreen({
    super.key,
    required this.result,
    required this.game,
    required this.storeName,
    this.storeLogo,
  });

  /// A prize of type `nothing` comes back as a play the customer didn't win.
  bool get _won =>
      result.won &&
      result.prize != null &&
      result.prize!.prizeType != 'nothing';

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    return GameHost(
      storeName: storeName,
      storeLogo: storeLogo,
      position: 0,
      running: ValueNotifier(false),
      reload: () {},
      child: Builder(
        builder: (context) => Scaffold(
          backgroundColor: GameColors.page,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            elevation: 0,
            centerTitle: false,
            titleSpacing: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: GameColors.ink),
              onPressed: () => Navigator.of(context).pop(GameResultExit.games),
            ),
            title: Text(
              _won
                  ? (isAr ? 'مكافأتك' : 'Your reward')
                  : (isAr ? 'نتيجة اللعبة' : 'Game result'),
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w800,
                color: GameColors.ink,
              ),
            ),
          ),
          body: SafeArea(child: _won ? _win(context) : _lose(context)),
        ),
      ),
    );
  }

  Widget _gift(double size) =>
      Image.asset(kGiftArt, width: size, height: size, fit: BoxFit.contain);

  /// «٥٠ نقطة», «خصم ١٠٪», or the prize's own name.
  String _prizeText(BuildContext context) {
    final prize = result.prize!;
    final isAr = isArabic(context);
    final value = gameNumber(context, prize.value);
    if (prize.prizeType == 'points' && prize.value > 0) {
      return isAr ? '$value نقطة' : '$value points';
    }
    if (prize.prizeType == 'discount' && prize.value > 0) {
      return isAr ? 'خصم $value٪' : '$value% off';
    }
    return prize.displayName;
  }

  Widget _win(BuildContext context) {
    final isAr = isArabic(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      children: [
        GameStoreRow(chip: isAr ? 'تمت الإضافة' : 'Added'),
        const SizedBox(height: 18),
        SizedBox(
          height: 160,
          child: Stack(
            alignment: Alignment.center,
            children: [
              _gift(150),
              const PositionedDirectional(
                top: 10,
                start: 40,
                child: GameSpark(size: 16),
              ),
              const PositionedDirectional(
                top: 24,
                end: 34,
                child: GameSpark(size: 16),
              ),
              const PositionedDirectional(
                bottom: 18,
                start: 46,
                child: GameSpark(size: 16),
              ),
              const PositionedDirectional(
                bottom: 2,
                end: 30,
                child: GameSpark(size: 16),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isAr ? 'مبروك... المكافأة ليك!' : 'Congrats, the reward is yours!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: GameColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isAr ? 'فرحة اللعب بتكمل مع كريدتس' : 'The fun goes on with Credits',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11.5, color: GameColors.muted),
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
          decoration: BoxDecoration(
            color: GameColors.ink,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Column(
            children: [
              Text(
                isAr ? 'كسبت' : 'You won',
                style: const TextStyle(fontSize: 12, color: GameColors.yellow),
              ),
              const SizedBox(height: 6),
              Text(
                _prizeText(context),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isAr
                    ? 'اتضافت لرصيدك في $storeName'
                    : 'Added to your balance at $storeName',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 10.5,
                  color: Color(0xFFB9B9AE),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: GameColors.cream,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: [
              Image.asset(kCoinArt, width: 36, height: 36),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr
                          ? 'مكافأتك موجودة في ماي كريديتس'
                          : 'Your reward is in My Credits',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: GameColors.ink,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      isAr
                          ? 'افتح رصيد المتجر وشوف تفاصيلها'
                          : 'Open your store balance for the details',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: GameColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        GamePrimaryButton(
          label: isAr ? 'شوف رصيدك في المتجر' : 'See your store balance',
          onPressed: () => Navigator.of(context).pop(GameResultExit.store),
        ),
        const SizedBox(height: 10),
        GameSecondaryButton(
          label: isAr ? 'العودة للألعاب' : 'Back to games',
          onPressed: () => Navigator.of(context).pop(GameResultExit.games),
        ),
      ],
    );
  }

  Widget _lose(BuildContext context) {
    final isAr = isArabic(context);
    final max = game.maxPlaysPerDay;
    // The server counted this try after the game list was loaded.
    final left = max == null ? null : (max - game.playsToday - 1).clamp(0, max);
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      children: [
        const GameStoreRow(chip: ''),
        const SizedBox(height: 40),
        Center(child: _gift(120)),
        const SizedBox(height: 28),
        Text(
          isAr ? 'المرة الجاية أحلى!' : 'Next time will be sweeter!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.w800,
            color: GameColors.ink,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isAr
              ? 'المحاولة دي خلصت من غير مكافأة'
              : 'This try ended without a reward',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 11.5, color: GameColors.muted),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
          decoration: BoxDecoration(
            color: GameColors.cream,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.card_giftcard_rounded,
                color: GameColors.orange,
                size: 28,
              ),
              const SizedBox(height: 8),
              Text(
                isAr ? 'فرصة جديدة مستنياك' : 'A new chance is waiting',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: GameColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                left != null && left > 0
                    ? (isAr
                          ? 'لسه عندك محاولات النهارده'
                          : 'You still have tries today')
                    : (isAr
                          ? 'المحاولة التالية متاحة بكرة'
                          : 'Your next try is tomorrow'),
                style: const TextStyle(fontSize: 10.5, color: GameColors.muted),
              ),
            ],
          ),
        ),
        if (left != null) ...[
          const SizedBox(height: 16),
          Container(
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
                  isAr ? 'محاولاتك المتاحة دلوقتي' : 'Tries available now',
                  style: const TextStyle(fontSize: 11, color: GameColors.muted),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr ? '${gameNumber(context, left)} محاولات' : '$left tries',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: GameColors.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 26),
        GamePrimaryButton(
          label: isAr ? 'استكشف ألعاب المتجر' : "Explore the store's games",
          onPressed: () => Navigator.of(context).pop(GameResultExit.games),
        ),
        const SizedBox(height: 10),
        GameSecondaryButton(
          label: isAr ? 'العودة للمتجر' : 'Back to the store',
          onPressed: () => Navigator.of(context).pop(GameResultExit.store),
        ),
      ],
    );
  }
}
