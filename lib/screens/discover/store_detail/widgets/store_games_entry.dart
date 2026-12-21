import 'package:flutter/material.dart';

import '../../../games/models/game.dart';
import 'store_design.dart';

/// «ألعاب المتجر»: the way into the store's games, any time (the page used to open them only as a popup, once, a
/// few seconds after entering — miss it, or close it, and there was no way back). It sits under the membership
/// strip, in the same pill, and only exists when the store has games.
class StoreGamesEntry extends StatelessWidget {
  final List<GameItem> games;
  final VoidCallback onTap;

  const StoreGamesEntry({super.key, required this.games, required this.onTap});

  @override
  Widget build(BuildContext context) {
    if (games.isEmpty) return const SizedBox.shrink();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final playable = games.where((g) => g.playable).length;
    final subtitle = playable > 0
        ? (isAr ? 'العب واكسب جوايز' : 'Play and win prizes')
        : (isAr ? 'جرّب تاني لاحقاً' : 'Try again later');
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: GestureDetector(
        key: const Key('store-games'),
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 38,
          padding: const EdgeInsetsDirectional.only(start: 8, end: 10),
          decoration: StoreDesign.card(radius: 19),
          child: Row(
            children: [
              Container(
                width: 26,
                height: 26,
                decoration: const BoxDecoration(color: StoreDesign.cream, shape: BoxShape.circle),
                child: const Icon(Icons.sports_esports_outlined, size: 16, color: StoreDesign.orange),
              ),
              const SizedBox(width: 8),
              Text(
                isAr ? 'ألعاب المتجر' : 'Store games',
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: StoreDesign.ink),
              ),
              const Spacer(),
              Flexible(
                child: Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: playable > 0 ? FontWeight.w700 : FontWeight.w400,
                    color: playable > 0 ? StoreDesign.link : StoreDesign.sub2,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.chevron_left, size: 16, color: StoreDesign.ink),
            ],
          ),
        ),
      ),
    );
  }
}
