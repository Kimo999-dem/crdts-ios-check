import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';

const Color _kMuted = Color(0xFF9C968B);
const Color _kBright = Color(0xFFFFFFFF);

/// Points card on the home screen: dark panel, tagline + coin, a big
/// points figure, the current loyalty tier, a three-up stats strip and a
/// one-line note about the next tier.
///
/// The constructor signature (`summary` + `tiers`) is unchanged from the
/// previous version, so HomeScreen needs no edits.
class HomeBalanceCard extends StatelessWidget {
  final Map<String, dynamic> summary;
  final List<Map<String, dynamic>> tiers;

  const HomeBalanceCard({
    super.key,
    required this.summary,
    required this.tiers,
  });

  // ---- palette (dark card + gold accents) ----
  static const Color _cardBg = Color(0xFF1A1917);
  static const Color _statsBg = Color(0xFF26241F);
  static const Color _gold = Color(0xFFF5A623);

  Map<String, dynamic>? get _repTier {
    if (tiers.isEmpty) return null;
    final sorted = [...tiers];
    sorted.sort((a, b) {
      final am = WalletService.toInt((a['current_tier'] ?? {})['min_points']);
      final bm = WalletService.toInt((b['current_tier'] ?? {})['min_points']);
      if (am != bm) return bm.compareTo(am);
      return WalletService.toInt(
        b['points_balance'],
      ).compareTo(WalletService.toInt(a['points_balance']));
    });
    return sorted.first;
  }

  Color _parseColor(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    var h = hex.replaceAll('#', '').trim();
    if (h.length == 6) h = 'FF$h';
    final v = int.tryParse(h, radix: 16);
    return v == null ? fallback : Color(v);
  }

  /// Renders [count] with Arabic-Indic digits under Arabic and Western digits
  /// otherwise, so the card matches the locale the user picked.
  String _num(BuildContext context, int count) =>
      localizeNumber(context, count);

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final points = WalletService.toInt(summary['points']);
    final rewards = WalletService.toInt(summary['rewards']);
    final vouchers = WalletService.toInt(summary['vouchers']);
    final giftCards = WalletService.toInt(
      summary['gift_cards_owned'] ?? summary['gift_cards'],
    );

    final rep = _repTier;
    String? tierName;
    Color tierColor = _gold;
    String? progressLabel;

    if (rep != null) {
      final cur = Map<String, dynamic>.from(rep['current_tier'] ?? {});
      final next = rep['next_tier'] == null
          ? null
          : Map<String, dynamic>.from(rep['next_tier']);
      tierName = isAr
          ? (cur['name_ar']?.toString().isNotEmpty == true
                ? cur['name_ar'].toString()
                : cur['name']?.toString())
          : cur['name']?.toString();
      tierColor = _parseColor(cur['color']?.toString(), _gold);
      final bal = WalletService.toInt(rep['points_balance']);
      if (next != null) {
        final nextMin = WalletService.toInt(next['min_points']);
        final remaining = (nextMin - bal).clamp(0, nextMin);
        final nextName = isAr
            ? (next['name_ar']?.toString().isNotEmpty == true
                  ? next['name_ar'].toString()
                  : next['name']?.toString() ?? '')
            : next['name']?.toString() ?? '';
        progressLabel = t
            .tr('home_reach_tier')
            .replaceAll('{points}', _num(context, remaining))
            .replaceAll('{tier}', nextName);
      } else {
        progressLabel = t.tr('home_max_tier');
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: _cardBg,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ---- tagline, gap, figure — all in one column beside the coin,
          // so the coin can stretch to the full height of both lines ----
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.tr('home_tagline'),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: _kMuted,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _num(context, points),
                            style: const TextStyle(
                              fontSize: 40,
                              fontWeight: FontWeight.w800,
                              color: _gold,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 7),
                            child: Text(
                              t.tr('home_points_unit'),
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: _gold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Image.asset(
                  'assets/pics/coin.png',
                  width: 72,
                  fit: BoxFit.cover,
                  filterQuality: FilterQuality.high,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // ---- stats strip (no dividers) ----
          Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
            decoration: BoxDecoration(
              color: _statsBg,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                _Stat(
                  value: _num(context, rewards),
                  label: t.tr('home_count_rewards'),
                ),
                _Stat(
                  value: _num(context, vouchers),
                  label: t.tr('home_count_vouchers'),
                ),
                _Stat(
                  value: _num(context, giftCards),
                  label: t.tr('home_count_giftcards'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String value;
  final String label;

  const _Stat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: _kBright,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: _kMuted),
          ),
        ],
      ),
    );
  }
}
