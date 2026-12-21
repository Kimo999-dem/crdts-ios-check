import 'package:flutter/material.dart';

import '../../../shared/arabic_digits.dart';
import '../models/game.dart';

/// The official rules of a prize game, inside the app (Google Play: loyalty programs with chance-based rewards must
/// publish their rules and how the prize is chosen). The server draws one prize with these weights.
Map<GamePrize, double> prizeChances(GameItem game) {
  final total = game.prizes.fold<double>(
    0,
    (s, p) => s + (p.probability > 0 ? p.probability : 0),
  );
  return {
    for (final p in game.prizes)
      p: total > 0 && p.probability > 0 ? p.probability * 100 / total : 0,
  };
}

void showGameRules(BuildContext context, GameItem game) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  String d(Object v) => isAr ? toArabicDigits('$v') : '$v';
  String percent(double v) =>
      '${d(v == v.roundToDouble() ? v.toInt() : v.toStringAsFixed(1))}%';
  final cost = game.costPoints.round();
  final rules = <String>[
    cost > 0
        ? (isAr
              ? 'المحاولة الواحدة بـ ${d(cost)} نقطة من نقاطك في المتجر.'
              : 'One try costs $cost of your points at this store.')
        : (isAr
              ? 'اللعب مجاني ومش محتاج تشتري حاجة.'
              : 'Free to play; no purchase is needed.'),
    if (game.maxPlaysPerDay != null)
      isAr
          ? 'أقصى عدد محاولات في اليوم: ${d(game.maxPlaysPerDay!)}.'
          : 'Tries per day: ${game.maxPlaysPerDay}.',
    isAr
        ? 'الجايزة بتتحدد عشوائيًا على السيرفر حسب النسب اللي تحت. الجايزة المحدودة بتخرج من السحب لما تخلص.'
        : 'The prize is drawn at random on our server with the chances below. A limited prize leaves the draw once used up.',
    isAr
        ? 'الجوايز نقاط أو خصومات أو منتجات من المتجر، ومالهاش قيمة نقدية ومينفعش تتحول لفلوس.'
        : 'Prizes are points, discounts or store products; they have no cash value and cannot be exchanged for money.',
    isAr
        ? 'المتجر هو منظم اللعبة. Google مش راعية ولا مشاركة فيها.'
        : 'The store runs the game. Google is not a sponsor of it and is not involved.',
  ];
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
      child: ListView(
        shrinkWrap: true,
        children: [
          Text(
            isAr ? 'قواعد اللعبة' : 'Game rules',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 12),
          for (final r in rules)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '• $r',
                style: const TextStyle(fontSize: 13, height: 1.6),
              ),
            ),
          const SizedBox(height: 8),
          Text(
            isAr ? 'فرصة كل جايزة' : 'Chance of each prize',
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
          ),
          for (final e in prizeChances(game).entries)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      isAr ? e.key.displayName : e.key.name,
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                  Text(
                    percent(e.value),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}
