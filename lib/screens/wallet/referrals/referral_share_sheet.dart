import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../config/api_config.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../services/referral_service.dart';
import '../../../main_widgets/app_toast.dart';

/// شبكات المشاركة السريعة داخل الشيت.
enum _Social { facebook, x, telegram, whatsapp }

/// شيت المشاركة — يفتح عند الضغط على كارت إحالة منتج في صفحة الإحالات.
/// يعرض: مكافأة الإحالة الجاهزة (هياخد إيه + باقي قد إيه) + QR الكود
/// + صندوق الرابط + مشاركة سريعة (فيسبوك / إكس / تيلجرام / واتساب).
Future<void> showReferralShareSheet(
  BuildContext context, {
  Map<String, dynamic>? item,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ReferralShareSheet(item: item),
  );
}

class _ReferralShareSheet extends StatefulWidget {
  const _ReferralShareSheet({this.item});

  /// كارت الإحالة اللي اتضغط عليه — لو اتبعت الشيت يشتغل بيه على طول
  /// من غير ما يجيب القايمة تاني. لو فاضي يجيب أول إحالة من السيرفر.
  final Map<String, dynamic>? item;

  @override
  State<_ReferralShareSheet> createState() => _ReferralShareSheetState();
}

class _ReferralShareSheetState extends State<_ReferralShareSheet> {
  List<Map<String, dynamic>> _items = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    if (widget.item != null) {
      _items = [widget.item!];
      _loading = false;
    } else {
      _load();
    }
  }

  Future<void> _load() async {
    final items = await ReferralService.myReferrals();
    if (!mounted) return;
    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Map<String, dynamic>? get _firstReferral =>
      _items.isNotEmpty ? _items.first : null;

  String get _link {
    final code = (_firstReferral?['referral_code'] ?? '').toString();
    return code.isEmpty ? '' : 'https://crdts.app/ref/$code';
  }

  AppLocalizations get _t => AppLocalizations.of(context);

  // -----------------------------------------------------------------------
  // مشاركة سريعة — كل شبكة يفتح حسب المنصة، وكلها تحمل الرابط والنص.
  // -----------------------------------------------------------------------
  String _shareText() {
    final t = _t;
    return '${t.tr('wallet_sheet_title')}\n'
        '${t.tr('wallet_sheet_subtitle')}\n\n$_link';
  }

  Future<void> _launch(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  void _openSocial(_Social kind, String link) {
    if (link.isEmpty) return;
    final msg = Uri.encodeComponent(_shareText());
    final url = Uri.encodeComponent(link);
    switch (kind) {
      case _Social.facebook:
        _launch('https://www.facebook.com/sharer/sharer.php?u=$url');
        break;
      case _Social.x:
        _launch('https://twitter.com/intent/tweet?url=$url&text=$msg');
        break;
      case _Social.telegram:
        _launch('https://telegram.me/share/url?url=$url&text=$msg');
        break;
      case _Social.whatsapp:
        _launch('https://wa.me/?text=$msg');
        break;
    }
  }

  Future<void> _copyLink() async {
    if (_link.isEmpty) return;
    // نمسك الـ Messenger قبل القفل — الشيت هيتقفل قبلما الرسالة تظهر.
    final copiedText = _t.tr('wallet_code_copied');
    await Clipboard.setData(ClipboardData(text: _link));
    if (mounted) Navigator.pop(context);
    AppToast.snack(
      null,
      SnackBar(content: Text(copiedText), behavior: SnackBarBehavior.floating),
    );
  }

  Future<void> _shareLink() async {
    if (_link.isEmpty) return;
    final t = _t;
    try {
      await SharePlus.instance.share(
        ShareParams(text: _shareText(), title: t.tr('wallet_sheet_title')),
      );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final item = _firstReferral;

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 18),

                  // الرسمة
                  Center(
                    child: Image.asset(
                      'assets/pics/ehalat.png',
                      width: 92,
                      height: 92,
                      fit: BoxFit.contain,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // العنوان
                  Text(
                    t.tr('wallet_sheet_title'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // الوصف
                  Text(
                    t.tr('wallet_sheet_subtitle'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 16),

                  if (_loading)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 28),
                      child: Center(
                        child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                    )
                  else if (item != null) ...[
                    // ---------- كارت المكافأة اللي هتتحقق ----------
                    _rewardCard(item, t),
                    const SizedBox(height: 16),

                    // ---------- QR ----------
                    Container(
                      padding: const EdgeInsets.all(18),
                      margin: const EdgeInsets.symmetric(horizontal: 28),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.divider),
                      ),
                      child: QrImageView(
                        data: _link,
                        size: 180,
                        backgroundColor: AppColors.white,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // توقيع الـ QR
                    Text(
                      t.tr('wallet_sheet_qr_caption'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: AppColors.textHint,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---------- صندوق الرابط + نسخ ----------
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      decoration: BoxDecoration(
                        color: AppColors.inputBackground,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: AppColors.inputBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Text(
                                _link,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          GestureDetector(
                            onTap: _copyLink,
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: AppColors.orangeLight,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.copy_all_outlined,
                                color: AppColors.accentDark,
                                size: 17,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // ---------- شبكات المشاركة ----------
                    Row(
                      children: [
                        Expanded(
                          child: _socialButton(
                            icon: const FaIcon(
                              FontAwesomeIcons.facebookF,
                              color: AppColors.black,
                              size: 18,
                            ),
                            label: 'فيسبوك',
                            onTap: () => _openSocial(_Social.facebook, _link),
                          ),
                        ),
                        Expanded(
                          child: _socialButton(
                            icon: const FaIcon(
                              FontAwesomeIcons.xTwitter,
                              color: AppColors.black,
                              size: 18,
                            ),
                            label: 'إكس',
                            onTap: () => _openSocial(_Social.x, _link),
                          ),
                        ),
                        Expanded(
                          child: _socialButton(
                            icon: const FaIcon(
                              FontAwesomeIcons.telegram,
                              color: AppColors.black,
                              size: 18,
                            ),
                            label: 'تيلجرام',
                            onTap: () => _openSocial(_Social.telegram, _link),
                          ),
                        ),
                        Expanded(
                          child: _socialButton(
                            icon: const FaIcon(
                              FontAwesomeIcons.whatsapp,
                              color: AppColors.black,
                              size: 18,
                            ),
                            label: 'واتساب',
                            onTap: () => _openSocial(_Social.whatsapp, _link),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                  ] else
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 18),
                      child: Text(
                        t.tr('wallet_sheet_empty'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                          height: 1.55,
                        ),
                      ),
                    ),

                  // ---------- زر المشاركة الأسود ----------
                  SizedBox(
                    height: 52,
                    child: GestureDetector(
                      onTap: _link.isEmpty ? null : () => _shareLink(),
                      child: Container(
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: _link.isEmpty
                              ? const Color(0xFFE5E7EB)
                              : AppColors.black,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.ios_share,
                              color: Colors.white,
                              size: 18,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              t.tr('wallet_sheet_share_btn'),
                              style: const TextStyle(
                                fontSize: 15,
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

            // زر الإغلاق — فوق شمال زي الموك أب
            Positioned(
              top: 12,
              left: 16,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: AppColors.backgroundLight,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: const Icon(
                    Icons.close,
                    color: AppColors.textPrimary,
                    size: 16,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // -------------------------------------------------------------------------
  // كارت المكافأة: اللي هتاخده لو تمت الإحالة + باقي قد إيه عشان تكسبها.
  // -------------------------------------------------------------------------
  Widget _rewardCard(Map<String, dynamic> item, AppLocalizations t) {
    final pill = (item['reward_pill'] ?? '').toString();
    var rewardDisplay = (item['reward_display'] ?? '').toString();
    if (rewardDisplay.isEmpty) {
      final rp = item['reward_points'] is num
          ? (item['reward_points'] as num)
          : 0;
      rewardDisplay = rp > 0
          ? '$rp ${t.tr('wallet_stat_point_word')}'
          : 'مكافأة عند كل إحالة';
    }
    final name = (item['product_name'] ?? '').toString();
    final img = (item['product_image'] ?? '').toString();

    final required = item['max_referrals'] is num
        ? (item['max_referrals'] as num).toInt()
        : null;
    final done =
        item['conversions_done'] is num && (item['conversions_done'] as num) > 0
        ? 1
        : 0;
    final hasProgress = required != null && required > 0;
    final remaining = hasProgress ? (required - done).clamp(0, required) : 0;
    final fraction = hasProgress ? ((done / required).clamp(0.0, 1.0)) : 0.0;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.orangeLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              // صورة المنتج — بديل أيقونة الهدية
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.white,
                  borderRadius: BorderRadius.circular(10),
                ),
                clipBehavior: Clip.antiAlias,
                child: img.isNotEmpty
                    ? Image.network(
                        ApiConfig.assetUrl(img),
                        width: 40,
                        height: 40,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.redeem,
                          color: AppColors.accent,
                          size: 20,
                        ),
                      )
                    : const Icon(
                        Icons.redeem,
                        color: AppColors.accent,
                        size: 20,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name.isNotEmpty ? name : 'مكافأتك',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pill.isNotEmpty
                          ? '$rewardDisplay • $pill'
                          : rewardDisplay,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.accentDark,
                      ),
                    ),
                    if (hasProgress) ...[
                      const SizedBox(height: 4),
                      Text(
                        'بعد $required إحالة من أصحابك',
                        style: const TextStyle(
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (hasProgress) ...[
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$done/$required',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      remaining > 0
                          ? 'باقي $remaining'
                          : t.tr('wallet_referral_status_completed'),
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.accentDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          if (hasProgress) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 6,
                color: AppColors.divider,
                child: FractionallySizedBox(
                  alignment: AlignmentDirectional.centerStart,
                  widthFactor: fraction,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppColors.accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              t.tr('wallet_referral_progress_label'),
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textHint,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _socialButton({
    required Widget icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: AppColors.white,
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.divider),
            ),
            child: Center(child: icon),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 10.5,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
