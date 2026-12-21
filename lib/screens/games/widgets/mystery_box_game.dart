import 'package:flutter/material.dart';

import 'base_game.dart';
import 'game_kit.dart';

/// 02 · ميستري بوكس. The customer picks one of three boxes, then opens it.
class MysteryBoxGame extends BaseGameWidget {
  const MysteryBoxGame({
    super.key,
    required super.game,
    required super.onResult,
  });

  @override
  State<MysteryBoxGame> createState() => _MysteryBoxGameState();
}

class _MysteryBoxGameState extends State<MysteryBoxGame> with GamePlayMixin {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final store = GameHost.of(context).storeName;
    final picked = _picked;
    return GameFrame(
      game: widget.game,
      headline: isAr
          ? 'يا ترى هديتك في أنهي بوكس؟'
          : 'Which box holds your gift?',
      subtitle: isAr
          ? 'اختار صندوق واحد... وسيب المفاجأة علينا'
          : 'Pick one box and leave the surprise to us',
      pills: [
        costLabel(context, widget.game),
        attemptsLabel(context, widget.game),
      ],
      footnote: isAr
          ? 'المكافأة تضاف لرصيدك في $store'
          : 'The reward goes to your balance at $store',
      action: GamePrimaryButton(
        label: picked == null
            ? (isAr ? 'اختار صندوق الأول' : 'Pick a box first')
            : (isAr ? 'افتح الصندوق المختار' : 'Open the chosen box'),
        loading: isPlaying,
        onPressed: picked == null ? null : play,
      ),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(10, 12, 10, 16),
          decoration: BoxDecoration(
            color: GameColors.cream,
            borderRadius: BorderRadius.circular(22),
          ),
          child: Stack(
            children: [
              const PositionedDirectional(
                top: 40,
                end: 18,
                child: GameSpark(size: 16),
              ),
              const PositionedDirectional(
                bottom: 28,
                start: 18,
                child: GameSpark(size: 16),
              ),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text(
                      picked == null
                          ? (isAr ? 'اختار صندوق' : 'Pick a box')
                          : (isAr
                                ? 'اختيارك: الصندوق ${gameNumber(context, picked + 1)}'
                                : 'Your pick: box ${picked + 1}'),
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: GameColors.ink,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    height: 150,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: List.generate(3, (i) {
                        return Expanded(child: _box(context, i));
                      }),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isAr
                        ? 'اختار براحتك قبل ما تفتح'
                        : 'Take your time before opening',
                    style: const TextStyle(
                      fontSize: 11,
                      color: GameColors.muted,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Center(
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: GameColors.line),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 16,
                  color: GameColors.ink,
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    isAr ? 'صندوق واحد لكل محاولة' : 'One box per try',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: GameColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        GameInfoCard(
          art: kGiftArt,
          title: isAr ? 'مفاجأة على ذوقك' : 'A surprise for you',
          body: isAr
              ? 'تقدر تغير اختيارك قبل التأكيد.\nبعد فتح الصندوق، تظهر مكافأتك.'
              : 'You can change your pick before confirming.\nYour reward shows once the box opens.',
        ),
      ],
    );
  }

  Widget _box(BuildContext context, int i) {
    final selected = _picked == i;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: isPlaying || !widget.game.canPlay
          ? null
          : () => setState(() => _picked = i),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        margin: const EdgeInsets.symmetric(horizontal: 3),
        padding: EdgeInsets.symmetric(vertical: selected ? 8 : 18),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? GameColors.orange : Colors.transparent,
          ),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(child: Image.asset(kGiftArt, fit: BoxFit.contain)),
                const SizedBox(height: 6),
                Text(
                  gameNumber(context, i + 1),
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: GameColors.ink,
                  ),
                ),
              ],
            ),
            if (selected)
              PositionedDirectional(
                top: -8,
                end: 2,
                child: Container(
                  width: 20,
                  height: 20,
                  decoration: const BoxDecoration(
                    color: GameColors.orange,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, size: 13, color: Colors.white),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
