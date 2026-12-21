import 'dart:math';

import 'package:flutter/material.dart';

import 'base_game.dart';
import 'game_kit.dart';

/// 06 · رمي العملة. The customer calls a side, the server decides the outcome,
/// and the coin lands to match: their side on a win, the other on a loss.
class CoinFlipGame extends BaseGameWidget {
  const CoinFlipGame({super.key, required super.game, required super.onResult});

  @override
  State<CoinFlipGame> createState() => _CoinFlipGameState();
}

class _CoinFlipGameState extends State<CoinFlipGame>
    with SingleTickerProviderStateMixin, GamePlayMixin {
  bool _callHeads = true;
  bool _showHeads = true;
  bool _flipping = false;
  late final AnimationController _spin;

  @override
  void initState() {
    super.initState();
    _spin = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
  }

  @override
  void dispose() {
    _spin.dispose();
    super.dispose();
  }

  Future<void> _flip() async {
    if (isPlaying || _flipping) return;
    setState(() => _flipping = true);
    final result = await requestPlay();
    if (result == null || !mounted) {
      if (mounted) setState(() => _flipping = false);
      return;
    }
    final won = result.won && result.prize?.prizeType != 'nothing';
    _showHeads = won ? _callHeads : !_callHeads;
    await _spin.forward(from: 0);
    if (!mounted) return;
    setState(() => _flipping = false);
    await Future<void>.delayed(const Duration(milliseconds: 400));
    if (mounted) widget.onResult(result);
  }

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final store = GameHost.of(context).storeName;
    return GameFrame(
      game: widget.game,
      headline: isAr
          ? 'وش ولا ظهر؟ اختار إحساسك'
          : 'Heads or tails? Trust your gut',
      subtitle: isAr
          ? 'اختار جانب العملة، ولو صح تكسب'
          : 'Call a side, and win if you are right',
      pills: [
        costLabel(context, widget.game),
        attemptsLabel(context, widget.game),
      ],
      footnote: isAr
          ? 'المكافأة تضاف لرصيدك في $store'
          : 'The reward goes to your balance at $store',
      action: GamePrimaryButton(
        label: isAr ? 'ارم العملة' : 'Flip the coin',
        loading: _flipping,
        onPressed: _flip,
      ),
      children: [
        SizedBox(
          height: 190,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                bottom: 8,
                child: Container(
                  width: 150,
                  height: 22,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6E6DF),
                    borderRadius: BorderRadius.circular(40),
                  ),
                ),
              ),
              AnimatedBuilder(
                animation: _spin,
                builder: (_, _) {
                  final angle = _spin.value * 8 * pi;
                  final faceHeads = cos(angle) >= 0 == _showHeads;
                  return Transform(
                    alignment: Alignment.center,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.002)
                      ..rotateX(angle),
                    child: Image.asset(
                      faceHeads ? kCoinArt : kGiftArt,
                      width: 160,
                      height: 160,
                      fit: BoxFit.contain,
                    ),
                  );
                },
              ),
              const PositionedDirectional(
                top: 40,
                start: 40,
                child: GameSpark(size: 18),
              ),
              const PositionedDirectional(
                bottom: 50,
                end: 46,
                child: GameSpark(size: 14),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isAr ? 'اختيارك قبل الرمية' : 'Your call before the flip',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: GameColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _option(isAr, heads: true)),
            const SizedBox(width: 10),
            Expanded(child: _option(isAr, heads: false)),
          ],
        ),
        const SizedBox(height: 14),
        GameInfoCard(
          title: isAr ? 'اختيار واحد قبل الرمية' : 'One call before the flip',
          body: isAr
              ? 'الوش عليه النجمة، والظهر عليه الهدية.\nلو توقعك صح، تظهر مكافأتك.'
              : 'Heads shows the star, tails the gift.\nCall it right and your reward appears.',
        ),
      ],
    );
  }

  Widget _option(bool isAr, {required bool heads}) {
    final selected = _callHeads == heads;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _flipping ? null : () => setState(() => _callHeads = heads),
      child: Container(
        height: 82,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? GameColors.cream : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: selected ? GameColors.orange : GameColors.line,
          ),
        ),
        child: Row(
          children: [
            Image.asset(heads ? kCoinArt : kGiftArt, width: 38, height: 38),
            const Spacer(),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  heads ? (isAr ? 'وش' : 'Heads') : (isAr ? 'ظهر' : 'Tails'),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: GameColors.ink,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      selected
                          ? (isAr ? 'اختيارك' : 'Your call')
                          : (isAr ? 'اضغط للاختيار' : 'Tap to choose'),
                      style: TextStyle(
                        fontSize: 10,
                        color: selected ? GameColors.orange : GameColors.muted,
                      ),
                    ),
                    if (selected) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.check_rounded,
                        size: 14,
                        color: GameColors.orange,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
