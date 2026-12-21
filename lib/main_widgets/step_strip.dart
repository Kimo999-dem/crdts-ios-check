import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../l10n/app_localizations.dart';
import 'themes/themes.dart';

/// الرأس الأبيض الموحد زي موك المستخدم:
/// سهم الرجوع **يمين** + العدّاد (2 / 3) **شمال** + العنوان الغامق في النص.
/// ويدخل بأنيميشن (سميد + فايد) كل ما الصفحة تتفتح.
class StepHeader extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String counter; // '1 / 3' أو '2 / 3'
  final bool loading;

  const StepHeader({
    super.key,
    required this.title,
    required this.counter,
    this.loading = false,
  });

  @override
  Size get preferredSize => Size.fromHeight(kToolbarHeight + (loading ? 2 : 0));

  @override
  Widget build(BuildContext context) {
    return AppBar(
      backgroundColor: AppColors.white,
      systemOverlayStyle: SystemUiOverlayStyle.dark,
      elevation: 0,
      centerTitle: true,
      // ---------- سهم الرجوع يمين (بداية الـRTL) ----------
      leading: IconButton(
        padding: const EdgeInsetsDirectional.only(start: 14),
        icon: const Directionality(
          textDirection: TextDirection.ltr,
          child: Icon(
            Icons.arrow_forward_ios,
            size: 19,
            color: AppColors.textPrimary,
          ),
        ),
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 19,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
      ),
      // ---------- العدّاد شمال (نهاية الـRTL) — بيدخل بأنيميشن ----------
      actions: [
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration: const Duration(milliseconds: 450),
          curve: Curves.easeOutCubic,
          builder: (context, v, child) => Padding(
            padding: EdgeInsetsDirectional.only(end: 16, top: 8 * (1 - v)),
            child: Opacity(
              opacity: v,
              child: Center(child: child),
            ),
          ),
          child: Text(
            counter,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 0.5,
            ),
          ),
        ),
      ],
      // ---------- شريط لودينغ نحيف وقت التحميل ----------
      bottom: loading
          ? const PreferredSize(
              preferredSize: Size.fromHeight(2),
              child: LinearProgressIndicator(
                minHeight: 2,
                backgroundColor: Colors.transparent,
              ),
            )
          : null,
    );
  }
}

/// شريط المراحل — بعضو سميك فوق كل اسم زي الموك:
/// المرحلة التمة والحالية بخط أسود، والقادمة رمادي،
/// والاسم الحالي أكتر بولد — ويدخل بأنيميشن مع الصفحة.
class StepStrip extends StatelessWidget {
  /// الخطوة النشطة: 0 = السلة، 1 = التوصيل، 2 = الفاتورة.
  final int step;

  const StepStrip({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final labels = [
      t.tr('cart_tab_cart'),
      t.tr('cart_tab_delivery'),
      t.tr('cart_tab_invoice'),
    ];

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, v, child) => Opacity(
        opacity: v,
        child: Transform.translate(
          offset: Offset(0, 8 * (1 - v)),
          child: child,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
        child: Row(
          children: [
            for (var i = 0; i < labels.length; i++) ...[
              Expanded(
                child: _StepCell(
                  label: labels[i],
                  current: i == step,
                  done: i < step,
                ),
              ),
              if (i < labels.length - 1) const SizedBox(width: 14),
            ],
          ],
        ),
      ),
    );
  }
}

class _StepCell extends StatelessWidget {
  final String label;
  final bool current;
  final bool done;

  const _StepCell({
    required this.label,
    required this.current,
    required this.done,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // ---------- البعضو السميك ----------
        Container(
          height: 6,
          width: double.infinity,
          decoration: BoxDecoration(
            color: (current || done) ? AppColors.black : AppColors.divider,
            borderRadius: BorderRadius.circular(999),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: current ? 14 : 13,
            fontWeight: current
                ? FontWeight.w800
                : (done ? FontWeight.w700 : FontWeight.w500),
            color: (current || done)
                ? AppColors.textPrimary
                : AppColors.textHint,
          ),
        ),
      ],
    );
  }
}
