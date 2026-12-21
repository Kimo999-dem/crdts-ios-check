import 'package:flutter/material.dart';

import 'base_game.dart';
import 'game_kit.dart';

/// 04 · تحدي يومي. The streak comes from the server; a day's points show only
/// when the store set them in `config.day_rewards`, because otherwise the prize
/// is drawn when claimed and no fixed number would be true.
class DailyCheckinGame extends BaseGameWidget {
  const DailyCheckinGame({
    super.key,
    required super.game,
    required super.onResult,
  });

  @override
  State<DailyCheckinGame> createState() => _DailyCheckinGameState();
}

class _DailyCheckinGameState extends State<DailyCheckinGame>
    with GamePlayMixin {
  int get _days {
    final d = widget.game.config['days'];
    final days = d is int ? d : int.tryParse(d?.toString() ?? '') ?? 7;
    return days.clamp(1, 14);
  }

  bool get _claimedToday => widget.game.playsToday > 0;

  /// Today's tile, 0-based. A finished round starts over at day one.
  int get _today {
    final streak = widget.game.streakDays;
    if (!_claimedToday) return streak % _days;
    return streak == 0 ? 0 : (streak - 1) % _days;
  }

  int? _rewardFor(int day) {
    final list = widget.game.config['day_rewards'];
    if (list is! List || day >= list.length) return null;
    return num.tryParse(list[day].toString())?.toInt();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = isArabic(context);
    final store = GameHost.of(context).storeName;
    final days = _days;
    final todayReward = _rewardFor(_today);
    final lastReward = _rewardFor(days - 1);
    return GameFrame(
      game: widget.game,
      showNoAttempts: !_claimedToday,
      headline: isAr
          ? 'كل يوم ترجع... مكافأتك تكبر'
          : 'Come back daily, earn more',
      subtitle: isAr
          ? 'سجّل حضورك وكمّل سلسلة المكافآت'
          : 'Check in and keep your streak going',
      footnote: isAr
          ? 'المكافأة تضاف لرصيدك في $store'
          : 'The reward goes to your balance at $store',
      action: _claimedToday
          ? const SizedBox.shrink()
          : GamePrimaryButton(
              label: isAr
                  ? (todayReward == null
                        ? 'استلم مكافأة اليوم'
                        : 'استلم مكافأة اليوم ${gameNumber(context, todayReward)} نقطة')
                  : "Claim today's reward",
              loading: isPlaying,
              onPressed: play,
            ),
      children: [
        _streakCard(context, isAr),
        const SizedBox(height: 16),
        Text(
          isAr ? 'رحلتك الأسبوع ده' : 'Your journey this week',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            color: GameColors.ink,
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 8,
          crossAxisSpacing: 8,
          childAspectRatio: 0.92,
          children: List.generate(days, (i) => _dayTile(context, i, isAr)),
        ),
        const SizedBox(height: 12),
        if (_claimedToday)
          _claimedCard(isAr)
        else
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: GameColors.cream,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Image.asset(kGiftArt, width: 30, height: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isAr
                        ? (lastReward == null
                              ? 'كمّل ${gameNumber(context, days)} أيام وخد مكافأتك'
                              : 'كمّل ${gameNumber(context, days)} أيام وخد ${gameNumber(context, lastReward)} نقطة في اليوم الأخير')
                        : 'Complete $days days for your reward',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: GameColors.ink,
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 14),
        GameInfoCard(
          title: isAr
              ? 'زيارة صغيرة، مكافأة كل يوم'
              : 'A small visit, a daily reward',
          body: isAr
              ? 'مكافأة واحدة لكل يوم حسب توقيت المتجر.\nمكافأة اليوم متاحة وجاهزة للاستلام.'
              : "One reward a day, by the store's time.\nToday's reward is ready to claim.",
        ),
      ],
    );
  }

  Widget _streakCard(BuildContext context, bool isAr) {
    final streak = widget.game.streakDays;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: GameColors.ink,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'سلسلتك الحالية' : 'Your current streak',
                  style: const TextStyle(
                    fontSize: 11,
                    color: GameColors.yellow,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  isAr
                      ? '${gameNumber(context, streak)} ${streak >= 3 && streak <= 10 ? 'أيام' : 'يوم'} متتالية'
                      : '$streak day streak',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isAr
                      ? 'النهارده اليوم ${gameNumber(context, _today + 1)}'
                      : 'Today is day ${_today + 1}',
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFFB9B9AE),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Image.asset(kCoinArt, width: 76, height: 76),
        ],
      ),
    );
  }

  Widget _dayTile(BuildContext context, int i, bool isAr) {
    final done = _claimedToday ? i <= _today : i < _today;
    final today = !_claimedToday && i == _today;
    final reward = _rewardFor(i);
    final bg = today
        ? GameColors.ink
        : done
        ? GameColors.cream
        : Colors.white;
    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: today ? GameColors.orange : GameColors.line),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            isAr ? 'اليوم ${gameNumber(context, i + 1)}' : 'Day ${i + 1}',
            style: TextStyle(
              fontSize: 9.5,
              color: today ? Colors.white : GameColors.muted,
            ),
          ),
          const SizedBox(height: 5),
          Icon(
            today
                ? Icons.card_giftcard_rounded
                : done
                ? Icons.check_rounded
                : Icons.lock_outline_rounded,
            size: 20,
            color: today
                ? GameColors.yellow
                : done
                ? GameColors.orange
                : GameColors.muted,
          ),
          if (reward != null) ...[
            const SizedBox(height: 5),
            Text(
              isAr ? '${gameNumber(context, reward)} نقطة' : '$reward pts',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: today ? GameColors.yellow : GameColors.ink,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _claimedCard(bool isAr) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: GameColors.cream,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAr ? 'تم تسجيل حضورك النهارده' : "You're checked in today",
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: GameColors.ink,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isAr
                ? 'مكافأة اليوم اتضافت لرصيد المتجر.\nارجع بكرة عشان تكمل سلسلتك.'
                : "Today's reward is in your store balance.\nCome back tomorrow to keep your streak.",
            style: const TextStyle(
              fontSize: 10.5,
              height: 1.6,
              color: GameColors.muted,
            ),
          ),
        ],
      ),
    );
  }
}
