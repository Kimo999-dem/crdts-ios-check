import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

import '../../../config/api_config.dart';
import '../../../config/token_storage.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/loyalty_card_service.dart';
import '../../../services/order_service.dart';
import '../wallet/loyalty_cards/loyalty_checkin_screen.dart';
import '../../main_widgets/app_toast.dart';
import '../legal/legal.dart';

/// تقييم التجربة — بتظهر بعد «العودة للمتجر» من صفحة كود الطلب.
/// نجوم + إيه اللي عجبك (شيبس) + تعليق اختياري → بتبعت ل
/// POST /orders/:id/feedback وبتظهر في داشبورد «تقييمات جوجل».
class FeedbackScreen extends StatefulWidget {
  final CustomerOrderItem order;

  const FeedbackScreen({super.key, required this.order});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen> {
  int _rating = 0;
  final Set<String> _likes = {};
  final TextEditingController _comment = TextEditingController();
  bool _busy = false;

  static const _likeOptions = [
    'checkout_feedback_like_service',
    'checkout_feedback_like_product',
    'checkout_feedback_like_speed',
    'checkout_feedback_like_price',
  ];

  @override
  void dispose() {
    _comment.dispose();
    super.dispose();
  }

  /// After the rating (or skipping it): if the store has loyalty cards for this
  /// customer, offer the check-in page; otherwise leave as before.
  Future<void> _finish({String? thanks}) async {
    final navigator = Navigator.of(context);
    final cards = await LoyaltyCardService.cardsForStore(
      widget.order.businessId,
    );
    if (!mounted) return;
    if (cards.isNotEmpty) {
      navigator.pushReplacement(
        MaterialPageRoute(builder: (_) => LoyaltyCheckinScreen(cards: cards)),
      );
    } else {
      navigator.popUntil((r) => r.isFirst);
    }
    if (thanks != null) {
      AppToast.snack(
        null,
        SnackBar(content: Text(thanks), behavior: SnackBarBehavior.floating),
      );
    }
  }

  Future<void> _submit() async {
    if (_rating < 1 || _busy) return;
    setState(() => _busy = true);
    final t = AppLocalizations.of(context);
    try {
      final token = await getToken();
      if (token == null) throw Exception('auth_required');
      final res = await http.post(
        Uri.parse('${ApiConfig.baseUrl}/orders/${widget.order.id}/feedback'),
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'rating': _rating,
          'highlights': _likes.map((k) => t.tr(k)).toList(),
          'comment': _comment.text.trim(),
        }),
      );
      if (res.statusCode == 201 || res.statusCode == 409) {
        // 409 = التقييم خلص قبل كده — نعتبره تم برضه.
        if (mounted) await _finish(thanks: t.tr('checkout_feedback_thanks'));
        return;
      }
      throw Exception(res.reasonPhrase ?? 'Failed to send');
    } catch (_) {
      if (mounted) {
        setState(() => _busy = false);
        AppToast.snack(
          context,
          SnackBar(
            content: Text(t.tr('checkout_feedback_error')),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final storeName = (widget.order.businessName ?? '').trim();
    final title = storeName.isEmpty
        ? t.tr('checkout_feedback_title_bare')
        : t.tr('checkout_feedback_title').replaceAll('{store}', storeName);

    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark,
        // زرار الإغلاق شمال زي صفحة كود الطلب (الموك).
        leadingWidth: 0,
        leading: const SizedBox.shrink(),
        actions: [
          IconButton(
            icon: const Icon(Icons.close, color: AppColors.textPrimary),
            onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
          ),
          const SizedBox(width: 4),
        ],
        title: Text(
          t.tr('checkout_order_code'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 4, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                t.tr('checkout_feedback_bar'),
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textHint,
                ),
                textAlign: TextAlign.start,
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                  height: 1.35,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                t.tr('checkout_feedback_subtitle'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Image.asset(
                  'assets/pics/stars.png',
                  width: 116,
                  height: 116,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.tr('checkout_feedback_rate_title'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                t.tr('checkout_feedback_rate_hint'),
                style: const TextStyle(fontSize: 12, color: AppColors.textHint),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 14),
              // صف النجوم — برتقالي للاختيار، رمادي فاتح لما مش مختارة
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (i) {
                  final n = i + 1;
                  final on = n <= _rating;
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _rating = n),
                      child: Icon(
                        on ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 44,
                        color: on
                            ? AppColors.accent
                            : AppColors.grey.withValues(alpha: 0.55),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              Text(
                t.tr('checkout_feedback_likes_title'),
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 12),
              // شيبس «إيه اكتر حاجة عجبتك» — المختار كريمي/أصفر زي الموك
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _likeOptions.map((key) {
                  final selected = _likes.contains(key);
                  return GestureDetector(
                    onTap: () => setState(() {
                      selected ? _likes.remove(key) : _likes.add(key);
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: selected
                            ? AppColors.amber.withValues(alpha: 0.35)
                            : AppColors.white,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: selected
                              ? AppColors.amber.withValues(alpha: 0.6)
                              : AppColors.divider,
                        ),
                      ),
                      child: Text(
                        t.tr(key),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? AppColors.accentDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              // تعليق اختياري
              Container(
                decoration: BoxDecoration(
                  color: AppColors.grey100,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _comment,
                  maxLines: 4,
                  maxLength: 500,
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    border: InputBorder.none,
                    // The app theme gives every field a filled, outlined look; here the surrounding box is the field.
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    disabledBorder: InputBorder.none,
                    errorBorder: InputBorder.none,
                    focusedErrorBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.all(14),
                    hintText: t.tr('checkout_feedback_comment_hint'),
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              const LegalConsentLine(ar: 'بإرسال تقييمك', en: 'By sending your review'),
              const SizedBox(height: 10),
              SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: _rating < 1 || _busy ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.black,
                    foregroundColor: AppColors.white,
                    disabledBackgroundColor: AppColors.black.withValues(
                      alpha: 0.35,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 0,
                  ),
                  child: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.white,
                          ),
                        )
                      : Text(
                          t.tr('checkout_feedback_submit'),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 10),
              TextButton(
                onPressed: _busy ? null : () => _finish(),
                child: Text(
                  t.tr('checkout_feedback_skip'),
                  style: const TextStyle(
                    fontSize: 13.5,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
