import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'dart:io';
import '../config/api_config.dart';
import '../config/app_navigator.dart';
import '../config/token_storage.dart';
import '../firebase_options.dart';
import '../screens/notifications/notifications_screen.dart';
import 'notification_store.dart';
import 'notification_router.dart';
import 'redeem_code_service.dart';

class NotificationService {
  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static const MethodChannel _channel = MethodChannel('crdts/notifications');

  static Future<void> init() async {
    // taps on the notifications the app draws itself
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'tap') _openTap(call.arguments);
    });
    try {
      _openTap(await _channel.invokeMethod('initialTap'));
    } catch (_) {}
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await _requestPermission();
    final token = await _messaging.getToken();
    if (token != null) {
      await _registerToken(token);
    }
    _messaging.onTokenRefresh.listen((newToken) {
      _registerToken(newToken);
    });
    FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleMessageTap);
    final initialMessage = await _messaging.getInitialMessage();
    if (initialMessage != null) {
      _handleMessageTap(initialMessage);
    }
  }

  /// Tapping the OS push opens what it is about, like tapping the row in the inbox.
  static void _handleMessageTap(RemoteMessage message) {
    open(Map<String, dynamic>.from(message.data));
  }

  static void _openTap(dynamic json) {
    if (json is! String || json.isEmpty) return;
    try {
      open(Map<String, dynamic>.from(jsonDecode(json) as Map));
    } catch (_) {}
  }

  /// A tap that arrived before the signed-in pages were there (the app was closed).
  static Map<String, dynamic>? _pending;
  // counted: a new main page is built before the one it replaces goes away
  static int _shells = 0;

  /// Opens a tapped notification now, or keeps it until the main page is on screen: the splash screen replaces
  /// whatever is on top of it, so anything opened before that would be lost.
  static void open(Map<String, dynamic> data) {
    _pending = data;
    if (_shells > 0) _openPending();
  }

  /// The main page says when it is up (and when it goes away, e.g. on sign out).
  static void shellReady(bool ready) {
    _shells += ready ? 1 : -1;
    if (ready) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _openPending());
    }
  }

  static Future<void> _openPending() async {
    final raw = _pending;
    final nav = appNavigatorKey.currentState;
    if (raw == null || nav == null) return;
    _pending = null;
    // The same destinations as tapping the row in the inbox; the inbox itself when the
    // push leads nowhere (no store, or the store/offer/product can't be fetched).
    var opened = false;
    try {
      opened = await openNotificationTarget(
        nav,
        type: raw['type']?.toString(),
        raw: raw,
      );
    } catch (_) {}
    if (!opened) {
      await nav.push(
        MaterialPageRoute(builder: (_) => const NotificationsScreen()),
      );
    }
  }

  static Future<String> _currentLocale() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('app_locale');
      if (saved != null && (saved == 'ar' || saved == 'en')) return saved;
      if (Platform.localeName.split('_').first == 'ar') return 'ar';
    } catch (_) {}
    return 'en';
  }

  static Future<void> syncLocale() async {
    final token = await _messaging.getToken();
    if (token != null) await _registerToken(token);
  }

  static void _handleForegroundMessage(RemoteMessage message) {
    // Keep the in-app inbox/badge in step even when the socket is asleep.
    NotificationStore.instance.sync();
    if (message.data['type'] == 'redeem_code') RedeemCodeService.refresh();
    // data-only pushes are already on screen: the Android service drew them
    final notification = message.notification;
    if (notification == null) return;
    _channel
        .invokeMethod('show', {
          'title': notification.title ?? '',
          'body': notification.body ?? '',
          'id': notification.hashCode & 0x7fffffff,
        })
        .catchError((_) {});
  }

  static Future<void> _requestPermission() async {
    await _messaging.requestPermission(alert: true, badge: true, sound: true);
    try {
      await _channel.invokeMethod('requestPermission');
    } catch (_) {}
  }

  static Future<void> _registerToken(String token) async {
    try {
      final authToken = await getToken();
      if (authToken == null) return;
      final locale = await _currentLocale();
      final res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/device-token'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $authToken',
            },
            body: jsonEncode({
              'token': token,
              // «android-rich»: this build draws data-only pushes itself
              'platform': Platform.isAndroid ? 'android-rich' : 'ios',
              'locale': locale,
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (res.statusCode != 200 && res.statusCode != 201) {
        debugPrint(
          '[NotificationService] register token failed: ${res.statusCode} ${res.body}',
        );
      } else {
        debugPrint('[NotificationService] token registered');
      }
    } catch (e) {
      debugPrint('[NotificationService] register token error: $e');
    }
  }

  static Future<void> unregisterToken() async {
    try {
      final token = await _messaging.getToken();
      final authToken = await getToken();
      if (token == null || authToken == null) return;
      await http.delete(
        Uri.parse('${ApiConfig.baseUrl}/device-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        body: jsonEncode({'token': token}),
      );
    } catch (_) {}
  }
}
