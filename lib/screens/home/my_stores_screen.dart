import 'package:flutter/material.dart';

import '../../config/api_config.dart';
import '../../l10n/app_localizations.dart';
import '../../main_widgets/themes/themes.dart';
import '../../services/recent_visit_service.dart';
import '../../services/socket_service.dart';
import '../../services/store_service.dart';
import '../wallet/widgets/wallet_scaffold.dart';

/// The stores this customer has visited before.
///
/// Reads the same `/my-recent-visits` feed the home shortcuts already use, so
/// the list survives a reinstall and shows up on every device the customer
/// signs in on. Re-uses `WalletScaffold` — the shared detail-page chrome — so
/// the back arrow, empty state and pull-to-refresh match every other pushed
/// page in the app.
class MyStoresScreen extends StatefulWidget {
  final ValueChanged<StoreItem>? onStoreSelected;

  const MyStoresScreen({super.key, this.onStoreSelected});

  @override
  State<MyStoresScreen> createState() => _MyStoresScreenState();
}

class _MyStoresScreenState extends State<MyStoresScreen> {
  List<RecentVisit> _visits = [];
  bool _loading = true;
  bool _socketWired = false;

  @override
  void initState() {
    super.initState();
    _load();
    _wireSocket();
  }

  /// The live update is a nicety — the list still loads over HTTP and pulls to
  /// refresh. If the socket cannot be built (no server URL configured, or a
  /// widget test with no dotenv), skip it instead of taking the page down.
  void _wireSocket() {
    try {
      SocketService.connect();
      SocketService.socket.on('store-visits-change', _onVisitsChange);
      _socketWired = true;
    } catch (_) {
      _socketWired = false;
    }
  }

  @override
  void dispose() {
    if (_socketWired) {
      try {
        SocketService.socket.off('store-visits-change', _onVisitsChange);
        SocketService.disconnect();
      } catch (_) {}
    }
    super.dispose();
  }

  Future<void> _load() async {
    final visits = await RecentVisitService.fetch();
    if (!mounted) return;
    setState(() {
      _visits = visits;
      _loading = false;
    });
  }

  /// A visit recorded while the page is open (usually from another device).
  void _onVisitsChange(dynamic _) => _load();

  /// Hand the store back to the shell, which shows it in place of the tab.
  void _openStore(RecentVisit visit) {
    Navigator.of(context).pop();
    widget.onStoreSelected?.call(visit.toStoreItem());
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);

    return WalletScaffold(
      title: t.tr('my_stores_title'),
      loading: _loading,
      isEmpty: _visits.isEmpty,
      emptyText: t.tr('my_stores_empty'),
      emptyIcon: Icons.storefront_outlined,
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        itemCount: _visits.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) =>
            _StoreRow(visit: _visits[i], onTap: () => _openStore(_visits[i])),
      ),
    );
  }
}

class _StoreRow extends StatelessWidget {
  final RecentVisit visit;
  final VoidCallback onTap;

  const _StoreRow({required this.visit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hasLogo = visit.logoUrl != null && visit.logoUrl!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: AppColors.grey100,
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: hasLogo
                  ? Image.network(
                      ApiConfig.assetUrl(visit.logoUrl!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _fallback(),
                    )
                  : _fallback(),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    visit.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  if ((visit.category ?? '').isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      visit.category!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                t
                    .tr('home_visits_times')
                    .replaceAll('{count}', '${visit.visitCount}'),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: AppColors.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallback() {
    return Center(
      child: Text(
        visit.name.isNotEmpty ? visit.name[0].toUpperCase() : '?',
        style: const TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.bold,
          color: AppColors.accent,
        ),
      ),
    );
  }
}
