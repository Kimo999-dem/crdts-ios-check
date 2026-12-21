import 'package:flutter/material.dart';
import '../../l10n/app_localizations.dart';
import '../../main_widgets/themes/themes.dart';
import '../../services/notification_store.dart';
import '../../services/notification_router.dart';
import '../wallet/widgets/store_logo.dart';
import '../../main_widgets/app_toast.dart';

/// The customer's notification inbox: every message a store sent, newest
/// first. Opening this page marks everything seen (the bell badge clears);
/// tapping a row opens what it is about (see notification_router.dart).
class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final NotificationStore _store = NotificationStore.instance;
  List<Map<String, dynamic>> _items = [];

  /// Ids that were unread when the page opened — kept for the accent dot even
  /// though opening the page immediately marks them read.
  final Set<String> _wasUnread = {};
  bool _opening = false;

  @override
  void initState() {
    super.initState();
    _items = List<Map<String, dynamic>>.from(_store.items);
    for (final n in _items) {
      if (_isUnread(n)) _wasUnread.add(n['id']?.toString() ?? '');
    }
    _markSeenAndRefresh();
  }

  Future<void> _markSeenAndRefresh() async {
    // Entering the page is the "seen" event: zero the badge right away, then
    // refresh the list from the server in the background.
    await _store.markAllSeen();
    await _store.sync();
    if (!mounted) return;
    setState(() => _items = List<Map<String, dynamic>>.from(_store.items));
  }

  static bool _isUnread(Map<String, dynamic> n) {
    final v = n['is_read'];
    return !(v == 1 || v == '1' || v == true);
  }

  Future<void> _openNotification(Map<String, dynamic> n) async {
    final id = n['id']?.toString();
    if (id != null && id.isNotEmpty) _store.markRead(id);

    if (_opening) return;

    setState(() => _opening = true);
    try {
      // Each notification opens what it is about: the points page for points, the gift
      // cards for a gift card, the offer or product itself, and the store as a fallback.
      final opened = await openNotificationTarget(
        Navigator.of(context),
        type: n['notification_type']?.toString(),
        raw: n,
      );
      if (!opened &&
          mounted &&
          (n['business_id']?.toString() ?? '').isNotEmpty) {
        AppToast.snack(
          context,
          SnackBar(
            content: Text(
              AppLocalizations.of(context).tr('notifications_store_error'),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _opening = false);
    }
  }

  String _timeLabel(String? raw) {
    final dt = DateTime.tryParse(raw ?? '');
    if (dt == null) return '';
    final local = dt.toLocal();
    final now = DateTime.now();
    final sameDay =
        local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
    if (sameDay) {
      final h = local.hour.toString().padLeft(2, '0');
      final m = local.minute.toString().padLeft(2, '0');
      return '$h:$m';
    }
    return '${local.day}/${local.month}/${local.year}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: AppColors.backgroundLight,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text(
          t.tr('notifications_title'),
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: _items.isEmpty
          ? _buildEmpty(t)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              itemCount: _items.length,
              itemBuilder: (_, i) => _buildRow(_items[i], t),
            ),
    );
  }

  Widget _buildEmpty(AppLocalizations t) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.notifications_none,
            size: 56,
            color: AppColors.textHint,
          ),
          const SizedBox(height: 12),
          Text(
            t.tr('notifications_empty'),
            style: const TextStyle(fontSize: 14, color: AppColors.textHint),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(Map<String, dynamic> n, AppLocalizations t) {
    final id = n['id']?.toString() ?? '';
    final unread = _wasUnread.contains(id);
    final storeName = n['business_name']?.toString() ?? '';
    final time = _timeLabel(n['created_at']?.toString());

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _openNotification(n),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: AppColors.shadow,
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            StoreLogo(logoUrl: n['business_logo'] as String?, size: 44),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          n['title']?.toString() ?? '',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: unread
                                ? FontWeight.w800
                                : FontWeight.w700,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                      if (unread) ...[
                        const SizedBox(width: 6),
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    n['message']?.toString() ?? '',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppColors.textSecondary,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          storeName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                      ),
                      if (time.isNotEmpty)
                        Text(
                          time,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.textHint,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
