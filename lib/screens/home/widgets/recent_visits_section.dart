import 'package:flutter/material.dart';
import '../../../l10n/app_localizations.dart';
import '../../../main_widgets/themes/themes.dart';
import '../../../config/api_config.dart';
import '../../../services/recent_visit_service.dart';
import '../../../services/socket_service.dart';
import '../../../services/store_service.dart';

class RecentVisitsSection extends StatefulWidget {
  final ValueChanged<StoreItem>? onStoreSelected;

  const RecentVisitsSection({super.key, this.onStoreSelected});

  @override
  State<RecentVisitsSection> createState() => _RecentVisitsSectionState();
}

class _RecentVisitsSectionState extends State<RecentVisitsSection> {
  List<RecentVisit> _visits = [];

  @override
  void initState() {
    super.initState();
    _load();
    SocketService.connect();
    SocketService.socket.on('store-visits-change', _onVisitsChange);
  }

  @override
  void dispose() {
    SocketService.socket.off('store-visits-change', _onVisitsChange);
    SocketService.disconnect();
    super.dispose();
  }

  Future<void> _load() async {
    final v = await RecentVisitService.fetch();
    if (mounted) setState(() => _visits = v);
  }

  void _onVisitsChange(dynamic payload) {
    if (!mounted) return;
    if (payload is Map) {
      final bid = (payload['businessId'] ?? payload['business_id'])?.toString();
      final raw = payload['visits'];
      final count = raw is int ? raw : int.tryParse(raw?.toString() ?? '');
      if (bid != null && count != null) {
        final idx = _visits.indexWhere((x) => x.businessId == bid);
        if (idx != -1) {
          final old = _visits[idx];
          final updated = RecentVisit(
            businessId: old.businessId,
            name: old.name,
            logoUrl: old.logoUrl,
            coverUrl: old.coverUrl,
            visitCount: count,
            category: old.category,
          );
          setState(() {
            _visits.removeAt(idx);
            _visits.insert(0, updated);
          });
          return;
        }
      }
    }
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    if (_visits.isEmpty) return const SizedBox.shrink();

    final visible = _visits.take(5).toList();
    final hasMore = _visits.length > 5;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Text(
            t.tr('home_recent_visits'),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: visible.length + (hasMore ? 1 : 0),
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (_, i) {
              if (hasMore && i == visible.length) {
                return _ViewMoreCard(onTap: () => _openAll(context, t));
              }
              return _VisitCard(
                visit: visible[i],
                onTap: () =>
                    widget.onStoreSelected?.call(visible[i].toStoreItem()),
              );
            },
          ),
        ),
      ],
    );
  }

  void _openAll(BuildContext context, AppLocalizations t) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _AllVisitsSheet(
        visits: _visits,
        onStoreSelected: (s) {
          Navigator.of(context).pop();
          widget.onStoreSelected?.call(s);
        },
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  final RecentVisit visit;
  final VoidCallback onTap;

  const _VisitCard({required this.visit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hasLogo = visit.logoUrl != null && visit.logoUrl!.isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 108,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: AppColors.black.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.grey100,
                shape: BoxShape.circle,
              ),
              clipBehavior: Clip.antiAlias,
              child: hasLogo
                  ? Image.network(
                      ApiConfig.assetUrl(visit.logoUrl!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _logoFallback(),
                    )
                  : _logoFallback(),
            ),
            const SizedBox(height: 8),
            Text(
              visit.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              t
                  .tr('home_visits_times')
                  .replaceAll('{count}', '${visit.visitCount}'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _logoFallback() {
    return Center(
      child: Text(
        visit.name.isNotEmpty ? visit.name[0].toUpperCase() : '?',
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: AppColors.accent,
        ),
      ),
    );
  }
}

class _ViewMoreCard extends StatelessWidget {
  final VoidCallback onTap;

  const _ViewMoreCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 108,
        decoration: BoxDecoration(
          color: AppColors.accent.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.accent.withValues(alpha: 0.3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.more_horiz, color: AppColors.accent, size: 28),
            const SizedBox(height: 6),
            Text(
              t.tr('home_view_more'),
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: AppColors.accent,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AllVisitsSheet extends StatelessWidget {
  final List<RecentVisit> visits;
  final ValueChanged<StoreItem> onStoreSelected;

  const _AllVisitsSheet({required this.visits, required this.onStoreSelected});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
            width: 42,
            height: 5,
            decoration: BoxDecoration(
              color: AppColors.grey300,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Row(
              children: [
                const Icon(Icons.history, color: AppColors.accent, size: 22),
                const SizedBox(width: 10),
                Text(
                  t.tr('home_all_visits_title'),
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              itemCount: visits.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) => _VisitRow(
                visit: visits[i],
                onTap: () => onStoreSelected(visits[i].toStoreItem()),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VisitRow extends StatelessWidget {
  final RecentVisit visit;
  final VoidCallback onTap;

  const _VisitRow({required this.visit, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final hasLogo = visit.logoUrl != null && visit.logoUrl!.isNotEmpty;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.grey100,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: const BoxDecoration(
                color: AppColors.white,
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
              child: Text(
                visit.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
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
