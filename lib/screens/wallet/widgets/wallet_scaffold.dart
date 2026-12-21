import 'package:flutter/material.dart';
import 'package:crdts/main_widgets/skeleton.dart';
import '../../../main_widgets/themes/themes.dart';

/// Shared scaffold for wallet detail pages: a directional app bar (back arrow
/// on the leading side, title beside it — never centred), the optional
/// header, the list, and an optional pinned bottom action.
class WalletScaffold extends StatelessWidget {
  final String title;
  final bool loading;
  final bool isEmpty;
  final String emptyText;
  final IconData emptyIcon;
  final Widget? child;
  final Widget? header;
  final Widget? footer;
  final Future<void> Function()? onRefresh;

  const WalletScaffold({
    super.key,
    required this.title,
    required this.loading,
    required this.isEmpty,
    required this.emptyText,
    required this.emptyIcon,
    this.child,
    this.header,
    this.footer,
    this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    Widget body;
    if (loading) {
      body = const SkeletonList(count: 5, leading: 44, roundLeading: true, header: true);
    } else if (isEmpty) {
      body = Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              emptyIcon,
              size: 64,
              color: AppColors.textHint.withValues(alpha: 0.5),
            ),
            const SizedBox(height: 12),
            Text(
              emptyText,
              style: const TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    } else {
      body = child ?? const SizedBox.shrink();
    }

    final scrollable = onRefresh != null && !loading
        ? RefreshIndicator(onRefresh: onRefresh!, child: body)
        : body;

    return Scaffold(
      backgroundColor: kPageBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Title on the leading side, arrow before it — matching the design
            // instead of a centred Material app bar.
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(
                      isAr ? Icons.arrow_forward : Icons.arrow_back,
                      color: AppColors.textPrimary,
                      size: 22,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    visualDensity: VisualDensity.compact,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            ?header,
            Expanded(child: scrollable),
            ?footer,
          ],
        ),
      ),
    );
  }
}
