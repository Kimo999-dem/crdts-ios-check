import 'package:flutter/material.dart';

import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';

/// Reward validity: what of the customer's is going to end, and when.
/// Rows come from `/my-wallet/expiring` (soonest first).

/// The batches of one [kind] (and one store, when given).
List<Map<String, dynamic>> expiringOf(
  List<Map<String, dynamic>> rows,
  String kind, [
  String? businessId,
]) => rows
    .where(
      (r) =>
          r['kind'] == kind &&
          (businessId == null || '${r['business_id']}' == businessId),
    )
    .toList();

/// «8/12/2026 · 14:05», in the phone's time.
String expiryDate(BuildContext context, dynamic value) {
  final d = DateTime.tryParse('${value ?? ''}')?.toLocal();
  if (d == null) return '';
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  final s = '${d.day}/${d.month}/${d.year} · $hh:$mm';
  return Localizations.localeOf(context).languageCode == 'ar'
      ? toArabicDigits(s)
      : s;
}

/// «70 ج.م» / «120 نقطة» for one batch.
String expiryAmount(BuildContext context, String kind, dynamic amount) {
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final v = WalletService.toDouble(amount);
  final n = v == v.roundToDouble()
      ? v.toStringAsFixed(0)
      : v.toStringAsFixed(2);
  final unit = kind == 'points'
      ? (isAr ? 'نقطة' : 'pts')
      : (isAr ? 'ج.م' : 'EGP');
  return '${isAr ? toArabicDigits(n) : n} $unit';
}

/// The line under a store's balance: the batch that ends first.
class ExpiryNote extends StatelessWidget {
  /// Batches of this store and kind, soonest first.
  final List<Map<String, dynamic>> rows;
  final String kind;
  const ExpiryNote({super.key, required this.rows, required this.kind});

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) return const SizedBox.shrink();
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final balance = kind == 'points' || kind == 'cashback';
    final what = balance
        ? expiryAmount(context, kind, rows.first['amount'])
        : '${rows.first['label'] ?? ''}'.trim();
    final date = expiryDate(context, rows.first['expires_at']);
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4CC),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.schedule_rounded,
            size: 16,
            color: Color(0xFFB4690E),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              isAr
                  ? '$what ${balance ? 'تنتهي' : '· ينتهي'} $date'
                  : '$what ${balance ? 'expire' : '· ends'} $date',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: Color(0xFF6B4A06),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
