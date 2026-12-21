import 'dart:convert';
import 'package:crdts/main_widgets/skeleton.dart';

import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../config/api_config.dart';
import '../../../../config/token_storage.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../main_widgets/app_toast.dart';
import '../../../../main_widgets/themes/themes.dart';
import '../../../../services/store_service.dart';
import '../../../../shared/arabic_digits.dart';
import 'store_reward_card.dart';

/// Store reviews as a full page (it used to be a bottom sheet): the average
/// rating with its star breakdown on top, then the approved reviews from
/// the database, then a jump to Google Maps.
class StoreReviewsScreen extends StatefulWidget {
  final StoreItem store;

  const StoreReviewsScreen({super.key, required this.store});

  @override
  State<StoreReviewsScreen> createState() => _StoreReviewsScreenState();
}

class _StoreReviewsScreenState extends State<StoreReviewsScreen> {
  bool _loading = true;
  double _avg = 0;
  int _total = 0;
  List<Map<String, dynamic>> _reviews = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  // what this customer asked not to see (kept on the phone)
  static const _hiddenKey = 'hidden_reviewers';
  Set<String> _hidden = {};

  String _who(Map<String, dynamic> r) => '${r['reviewer_name'] ?? r['id']}';

  Future<void> _report(Map<String, dynamic> r) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    bool sent = false;
    try {
      final token = await getToken();
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/public/store-reviews/${r['id']}/report'),
        headers: {if (token != null) 'Authorization': 'Bearer $token'},
      );
      sent = res.statusCode == 200;
    } catch (_) {}
    if (!mounted) return;
    if (sent) {
      setState(() => _reviews.removeWhere((x) => x['id'] == r['id']));
    }
    AppToast.show(
      context,
      sent
          ? (isAr ? 'وصلنا البلاغ وهنراجعه' : 'Thanks, we will review it')
          : (isAr ? 'تعذّر إرسال البلاغ' : 'The report could not be sent'),
    );
  }

  Future<void> _hide(Map<String, dynamic> r) async {
    final prefs = await SharedPreferences.getInstance();
    final next = {..._hidden, _who(r)};
    await prefs.setStringList(_hiddenKey, next.toList());
    if (mounted) setState(() => _hidden = next);
  }

  Widget _reviewMenu(Map<String, dynamic> r) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert, size: 18, color: AppColors.textHint),
      tooltip: isAr ? 'خيارات التقييم' : 'Review options',
      padding: EdgeInsets.zero,
      onSelected: (v) => v == 'report' ? _report(r) : _hide(r),
      itemBuilder: (_) => [
        PopupMenuItem(value: 'report', child: Text(isAr ? 'إبلاغ عن التقييم' : 'Report review')),
        PopupMenuItem(value: 'hide', child: Text(isAr ? 'حظر: إخفاء تقييمات هذا المستخدم' : 'Block this reviewer')),
      ],
    );
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _hidden = (prefs.getStringList(_hiddenKey) ?? const []).toSet();
      final res = await http.get(
        Uri.parse(
          '${ApiConfig.baseUrl}/public/store-reviews/${widget.store.id}',
        ),
      );
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
        final data = decoded is Map ? decoded['data'] : null;
        if (data is Map && mounted) {
          setState(() {
            _avg = (data['avg_rating'] as num?)?.toDouble() ?? 0;
            _total = (data['total'] as num?)?.toInt() ?? 0;
            final list = data['reviews'];
            _reviews = list is List
                ? list
                      .whereType<Map>()
                      .map((e) => Map<String, dynamic>.from(e))
                      .toList()
                : [];
          });
        }
      }
    } catch (_) {
      // Keep the empty state on failure.
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openGoogleReview() async {
    final q = Uri.encodeComponent(widget.store.name);
    await launchUrl(
      Uri.parse('https://www.google.com/maps/search/$q'),
      mode: LaunchMode.externalApplication,
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        child: Column(
          children: [
            _appBar(t, isAr),
            Expanded(
              child: _loading
                  ? const SkeletonList(count: 5, leading: 40, roundLeading: true)
                  : _reviews.isEmpty
                  ? _emptyState(t)
                  : ListView(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                      children: [
                        _summaryCard(t),
                        const SizedBox(height: 14),
                        ..._reviews.where((r) => !_hidden.contains(_who(r))).map(_reviewCard),
                      ],
                    ),
            ),
            if (!_loading && _reviews.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: GestureDetector(
                  onTap: _openGoogleReview,
                  child: Container(
                    width: double.infinity,
                    height: 50,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.rate_review_outlined,
                          size: 18,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          t.tr('store_review_on_google'),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _appBar(AppLocalizations t, bool isAr) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Icon(
              isAr ? Icons.arrow_forward : Icons.arrow_back,
              color: AppColors.textPrimary,
              size: 22,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              t.tr('store_reviews_title'),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  BoxDecoration _cardDecoration() {
    return BoxDecoration(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: AppColors.black.withValues(alpha: 0.05),
          blurRadius: 16,
          offset: const Offset(0, 4),
        ),
      ],
    );
  }

  Widget _summaryCard(AppLocalizations t) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        children: [
          Row(
            children: [
              Text(
                _avg.toStringAsFixed(1),
                style: const TextStyle(
                  fontSize: 44,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  height: 1,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _stars(_avg.round(), size: 20),
                    const SizedBox(height: 6),
                    Text(
                      '${localizeNumber(context, _total)} ${t.tr('store_reviews_count')}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textHint,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ..._distribution().map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: _distributionRow(t, e),
            ),
          ),
        ],
      ),
    );
  }

  /// rating → how many reviews carry it, counting down from 5 stars.
  List<(int, int)> _distribution() {
    final counts = List<int>.filled(6, 0);
    for (final r in _reviews) {
      final rating = (r['rating'] as num?)?.toInt() ?? 0;
      if (rating >= 1 && rating <= 5) counts[rating]++;
    }
    return [5, 4, 3, 2, 1].map((s) => (s, counts[s])).toList();
  }

  Widget _distributionRow(AppLocalizations t, (int, int) entry) {
    final (stars, count) = entry;
    final ratio = _reviews.isEmpty ? 0.0 : count / _reviews.length;
    return Row(
      children: [
        SizedBox(
          width: 14,
          child: Text(
            localizeNumber(context, stars),
            style: const TextStyle(fontSize: 11, color: AppColors.textHint),
          ),
        ),
        const Icon(Icons.star_rounded, size: 13, color: AppColors.amber),
        const SizedBox(width: 8),
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 6,
              backgroundColor: const Color(0xFFF1F2F4),
              valueColor: const AlwaysStoppedAnimation(AppColors.amber),
            ),
          ),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 24,
          child: Text(
            localizeNumber(context, count),
            textAlign: TextAlign.end,
            style: const TextStyle(fontSize: 11, color: AppColors.textHint),
          ),
        ),
      ],
    );
  }

  Widget _stars(int filled, {double size = 16}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        5,
        (i) => Icon(
          i < filled ? Icons.star_rounded : Icons.star_outline_rounded,
          size: size,
          color: AppColors.amber,
        ),
      ),
    );
  }

  Widget _reviewCard(Map<String, dynamic> r) {
    final t = AppLocalizations.of(context);
    final name = (r['reviewer_name']?.toString() ?? '').isNotEmpty
        ? r['reviewer_name'].toString()
        : t.tr('store_reviews_anonymous');
    final rating = (r['rating'] as num?)?.toInt() ?? 0;
    final comment = r['comment']?.toString() ?? '';
    final isGoogle = r['review_source']?.toString() == 'google';
    final date = _relativeDate(r['created_at']?.toString());

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(16),
      decoration: _cardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                  color: kBrandYellowSoft,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : '?',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: kBrandYellowInk,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                        if (isGoogle) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.blueAccent.withValues(
                                alpha: 0.1,
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              t.tr('store_reviews_google'),
                              style: const TextStyle(
                                fontSize: 10,
                                color: AppColors.blueAccent,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        _stars(rating, size: 14),
                        if (date.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            date,
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textHint,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              _reviewMenu(r),
            ],
          ),
          if (comment.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              comment,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
                height: 1.6,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// "منذ ٣ أيام" style label, falling back to a plain date.
  String _relativeDate(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return '';
    final days = DateTime.now().difference(parsed).inDays;
    if (days <= 0) return _ago(0);
    if (days == 1) return _ago(1);
    if (days < 30) return _ago(days);
    return '${parsed.day}/${parsed.month}/${parsed.year}';
  }

  String _ago(int days) {
    final t = AppLocalizations.of(context);
    final n = localizeNumber(context, days);
    if (days == 0) return t.tr('store_reviews_today');
    if (days == 1) return t.tr('store_reviews_yesterday');
    if (days < 30) {
      return t.tr('store_reviews_days_ago').replaceAll('{days}', n);
    }
    return t
        .tr('store_reviews_months_ago')
        .replaceAll('{months}', localizeNumber(context, days ~/ 30));
  }

  Widget _emptyState(AppLocalizations t) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 40, 20, 28),
      children: [
        Column(
          children: [
            Image.asset(
              'assets/pics/rate.png',
              width: 88,
              height: 88,
              fit: BoxFit.contain,
            ),
            const SizedBox(height: 18),
            Text(
              t.tr('store_reviews_empty_title'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              t.tr('store_reviews_empty_hint'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textHint,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 22),
            GestureDetector(
              onTap: _openGoogleReview,
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  t.tr('store_review_on_google'),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
