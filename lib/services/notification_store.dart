import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../config/api_config.dart';
import '../config/token_storage.dart';
import 'socket_service.dart';

/// Local inbox for everything a store sends the customer.
///
/// The server already persists one `notifications` row per user (broadcasts,
/// offers, rewards, vouchers), so this class mirrors that list into
/// SharedPreferences: the bell badge and the inbox survive an app restart
/// offline, and `notifications-change` / FCM kicks a background refresh.
class NotificationStore {
  NotificationStore._();
  static final NotificationStore instance = NotificationStore._();

  static const String _cacheKey = 'notifications_inbox_v1';

  /// Unread badge count on the app bar bell. Screens listen to this.
  final ValueNotifier<int> unreadCount = ValueNotifier<int>(0);

  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> get items => List.unmodifiable(_items);

  bool _inited = false;

  /// Loads the cached inbox instantly, then refreshes from the server and
  /// listens for store pushes. Call once from `main()`; safe to call twice.
  Future<void> init() async {
    if (_inited) return;
    _inited = true;
    await _loadCache();
    SocketService.connect();
    SocketService.socket.on('notifications-change', _onChange);
    await sync();
  }

  void _onChange(dynamic _) {
    sync();
  }

  /// Pulls the latest inbox for the signed-in customer.
  Future<void> sync() async {
    try {
      final token = await getToken();
      if (token == null) return;
      final res = await http
          .get(
            Uri.parse('${ApiConfig.baseUrl}/notifications?limit=50'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return;
      final decoded = jsonDecode(res.body);
      final List<dynamic> data = decoded is Map
          ? (decoded['data'] ?? [])
          : (decoded is List ? decoded : []);
      _items = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _refreshUnread();
      await _persist();
    } catch (_) {}
  }

  /// Called when the customer opens the notifications page: everything stops
  /// counting, locally and on the server.
  Future<void> markAllSeen() async {
    for (final n in _items) {
      n['is_read'] = 1;
    }
    _refreshUnread();
    await _persist();
    await _post('/notifications/read-all');
  }

  /// One notification was opened — usually followed by a store page push.
  Future<void> markRead(String id) async {
    for (final n in _items) {
      if (n['id']?.toString() == id) n['is_read'] = 1;
    }
    _refreshUnread();
    await _persist();
    await _post('/notifications/$id/read');
  }

  Future<void> _post(String path) async {
    try {
      final token = await getToken();
      if (token == null) return;
      await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}$path'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return;
      final List<dynamic> data = jsonDecode(raw);
      _items = data.map((e) => Map<String, dynamic>.from(e as Map)).toList();
      _refreshUnread();
    } catch (_) {}
  }

  Future<void> _persist() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, jsonEncode(_items));
    } catch (_) {}
  }

  /// Drops the cached inbox on logout so the next account never sees it.
  Future<void> clear() async {
    _items = [];
    unreadCount.value = 0;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cacheKey);
    } catch (_) {}
  }

  void _refreshUnread() {
    unreadCount.value = _items.where(_isUnread).length;
  }

  static bool _isUnread(Map<String, dynamic> n) {
    final v = n['is_read'];
    return !(v == 1 || v == '1' || v == true);
  }

  /// Seeds the inbox for widget tests without touching the network.
  @visibleForTesting
  void debugSeed(List<Map<String, dynamic>> rows) {
    _items = rows.map((e) => Map<String, dynamic>.from(e)).toList();
    _refreshUnread();
  }
}
