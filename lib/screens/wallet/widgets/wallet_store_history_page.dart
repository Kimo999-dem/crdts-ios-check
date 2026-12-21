import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';

import '../../../main_widgets/themes/themes.dart';
import '../../../services/wallet_service.dart';
import '../../../shared/arabic_digits.dart';
import 'store_logo.dart';

enum WalletHistoryKind { points, cashback }

/// Opens one store's points / cashback history as a bottom sheet.
void showWalletStoreHistorySheet(
  BuildContext context, {
  required WalletHistoryKind kind,
  required String businessId,
  required String storeName,
  String? storeLogo,
  required String balance,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (_) => WalletStoreHistoryPage(
      kind: kind,
      businessId: businessId,
      storeName: storeName,
      storeLogo: storeLogo,
      balance: balance,
    ),
  );
}

/// One store's points or cashback history, shown in a bottom sheet when its
/// card is tapped on the Points / Cashback pages. Rows are signed by the
/// server: + earned, − spent.
class WalletStoreHistoryPage extends StatefulWidget {
  final WalletHistoryKind kind;
  final String businessId;
  final String storeName;
  final String? storeLogo;

  /// The current balance shown on the card the customer tapped.
  final String balance;

  const WalletStoreHistoryPage({
    super.key,
    required this.kind,
    required this.businessId,
    required this.storeName,
    this.storeLogo,
    required this.balance,
  });

  @override
  State<WalletStoreHistoryPage> createState() => _WalletStoreHistoryPageState();
}

class _WalletStoreHistoryPageState extends State<WalletStoreHistoryPage> {
  List<Map<String, dynamic>> _rows = [];
  bool _loading = true;

  bool get _points => widget.kind == WalletHistoryKind.points;

  @override
  void initState() {
    super.initState();
    _load();
  }

  /// A movement made by the validity rule, not by the customer.
  static bool _isExpiry(Map<String, dynamic> r) =>
      r['type'] == 'expired' || r['kind'] == 'expiry';

  Future<void> _load() async {
    final rows = _points
        ? await WalletService.pointsHistory(widget.businessId)
        : await WalletService.cashbackHistory(widget.businessId);
    if (mounted) {
      setState(() {
        _rows = rows;
        _loading = false;
      });
    }
  }

  String _digits(String s) =>
      Localizations.localeOf(context).languageCode == 'ar'
      ? toArabicDigits(s)
      : s;

  String _amount(num v) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final abs = v.abs();
    final n = _points
        ? abs.toStringAsFixed(0)
        : (abs == abs.roundToDouble()
              ? abs.toStringAsFixed(0)
              : abs.toStringAsFixed(2));
    final unit = _points ? (isAr ? 'نقطة' : 'pts') : (isAr ? 'ج.م' : 'EGP');
    return '${v < 0 ? '−' : '+'} ${_digits(n)} $unit';
  }

  /// A readable title for one movement.
  String _title(Map<String, dynamic> r, bool isAr) {
    final desc = '${r['description'] ?? ''}'.trim();
    final earned = WalletService.toDouble(r['amount']) >= 0;
    if (!_points) {
      final order = '${r['order_number'] ?? ''}'.trim();
      final campaign = '${r['campaign_title'] ?? ''}'.trim();
      if (desc.isNotEmpty) return desc;
      final base = earned
          ? (isAr ? 'كاش باك مكتسب' : 'Cashback earned')
          : (isAr ? 'استخدام الكاش باك' : 'Cashback used');
      if (order.isNotEmpty) return '$base · ${isAr ? 'طلب' : 'Order'} #$order';
      if (campaign.isNotEmpty) return '$base · $campaign';
      return base;
    }
    if (desc.isNotEmpty) return desc;
    return earned
        ? (isAr ? 'نقاط مكتسبة' : 'Points earned')
        : (isAr ? 'استخدام نقاط' : 'Points used');
  }

  String _expiresOn(dynamic v) {
    final d = DateTime.tryParse('${v ?? ''}')?.toLocal();
    if (d == null) return '';
    return _digits('${d.day}/${d.month}/${d.year}');
  }

  String _date(dynamic v) {
    final d = DateTime.tryParse('${v ?? ''}')?.toLocal();
    if (d == null) return '';
    final hh = d.hour.toString().padLeft(2, '0');
    final mm = d.minute.toString().padLeft(2, '0');
    return _digits('${d.day}/${d.month}/${d.year} - $hh:$mm');
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final earnedTotal = _rows.fold<double>(0, (s, r) {
      final v = WalletService.toDouble(r['amount']);
      return v > 0 ? s + v : s;
    });
    final spentTotal = _rows.fold<double>(0, (s, r) {
      final v = WalletService.toDouble(r['amount']);
      return v < 0 && !_isExpiry(r) ? s - v : s;
    });

    return DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      expand: false,
      builder: (context, scroll) => Container(
        decoration: const BoxDecoration(
          color: Color(0xFFFAFAF7),
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        child: ListView(
          controller: scroll,
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            // Drag handle + title + close.
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD9D9D2),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _points
                        ? (isAr ? 'سجل النقاط' : 'Points history')
                        : (isAr ? 'سجل الكاش باك' : 'Cashback history'),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  color: AppColors.textPrimary,
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Black summary: store, current balance, earned / spent totals.
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF151512),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      StoreLogo(logoUrl: widget.storeLogo),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Image.asset(
                        _points
                            ? 'assets/pics/coin.png'
                            : 'assets/pics/cashback.png',
                        width: 34,
                        height: 34,
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    isAr ? 'رصيدك الحالي' : 'Current balance',
                    style: const TextStyle(
                      color: Color(0xFFFFE133),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    widget.balance,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  if (_rows.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        _Stat(
                          label: isAr ? 'اكتسبت' : 'Earned',
                          value: _amount(earnedTotal),
                        ),
                        const SizedBox(width: 10),
                        _Stat(
                          label: isAr ? 'استخدمت' : 'Used',
                          value: _amount(-spentTotal),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            Text(
              isAr ? 'كل الحركات' : 'All activity',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 10),
            if (_loading)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: SkeletonSection(lines: 4),
              )
            else if (_rows.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 30),
                child: Text(
                  isAr
                      ? 'لسه مفيش حركات في المتجر ده'
                      : 'No activity at this store yet',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textHint),
                ),
              )
            else
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFECEDE8)),
                ),
                child: Column(
                  children: [
                    for (var i = 0; i < _rows.length; i++) ...[
                      if (i > 0)
                        const Divider(height: 1, color: Color(0xFFECEDE8)),
                      _row(_rows[i], isAr),
                    ],
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(Map<String, dynamic> r, bool isAr) {
    final v = WalletService.toDouble(r['amount']);
    final earned = v >= 0;
    final expired = _isExpiry(r);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: earned ? const Color(0xFFFFF3C9) : const Color(0xFFF3F3EF),
              shape: BoxShape.circle,
            ),
            child: Icon(
              expired
                  ? Icons.timer_off_outlined
                  : earned
                  ? Icons.south_west_rounded
                  : Icons.north_east_rounded,
              size: 18,
              color: earned ? const Color(0xFFF7681A) : const Color(0xFF77776B),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _title(r, isAr),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _date(r['created_at']),
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _amount(v),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: earned
                      ? const Color(0xFF1E9E5A)
                      : const Color(0xFFD64545),
                ),
              ),
              if (earned && _expiresOn(r['expires_at']).isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  '${isAr ? 'تنتهي في' : 'Expires'} ${_expiresOn(r['expires_at'])}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textHint,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;
  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.6),
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              value,
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
