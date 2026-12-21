import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:app_links/app_links.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:play_install_referrer/play_install_referrer.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/api_config.dart';
import '../config/app_navigator.dart';
import '../config/token_storage.dart';
import '../l10n/locale_provider.dart';
import '../screens/product_details/product_detail_screen.dart';
import 'product_service.dart';

/// «ابعت لصاحبك رابط، ينزّل الأبلكيشن من خلالك، وتاخد هديتك» — the friend's side.
///
/// A referral code reaches the app two ways:
///  * Google Play: the link page sends a friend without the app to Google Play with `referrer=ref=<code>`; after the
///    install, the Play Install Referrer hands that string back here once (first launch).
///  * An opened link: https://crdts.app/ref/<code> opens the app directly (the page's «افتح في الأبلكيشن» button, or
///    the link itself once Android trusts the domain) — the shared product opens.
/// The code waits in prefs until the friend is signed in with a confirmed phone, then goes to /my-referrals/claim,
/// which ties them to the friend who shared it and pays the gifts (backend services/referralProgram.js).
class ReferralLinkService {
  static const _pendingKey = 'referral_pending_code';
  static const _sourceKey = 'referral_pending_source';
  static const _installCheckedKey = 'referral_install_checked';

  static final AppLinks _links = AppLinks();
  static StreamSubscription<Uri>? _sub;
  static bool _shellReady = false;
  static bool _claiming = false;
  static String? _productToOpen;

  /// From main(): listen for links and read the install referrer once.
  static Future<void> init() async {
    try {
      _sub ??= _links.uriLinkStream.listen(_onLink, onError: (_) {});
    } catch (_) {}
    unawaited(_readInstallReferrer());
  }

  /// `crdts.app/ref/<code>` → `<code>`.
  static String? codeFromUri(Uri uri) {
    final s = uri.pathSegments;
    final i = s.indexOf('ref');
    if (i >= 0 && i + 1 < s.length && s[i + 1].trim().isNotEmpty) {
      return s[i + 1].trim();
    }
    return null;
  }

  /// `ref=<code>&utm_source=…` (what Google Play hands back) → `<code>`.
  static String? codeFromInstallReferrer(String? referrer) {
    if (referrer == null || referrer.isEmpty) return null;
    try {
      final q = Uri.splitQueryString(Uri.decodeComponent(referrer));
      final code = (q['ref'] ?? '').trim();
      return code.isEmpty ? null : code;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _save(String code, String source) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_pendingKey, code);
    await prefs.setString(_sourceKey, source);
  }

  static void _onLink(Uri uri) {
    final code = codeFromUri(uri);
    if (code == null) return;
    _save(code, 'app_link').then((_) {
      _productToOpen = code;
      if (_shellReady) {
        _openProduct();
        claimPending();
      }
    });
  }

  static Future<void> _readInstallReferrer() async {
    if (!Platform.isAndroid) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_installCheckedKey) == true) return;
      final details = await PlayInstallReferrer.installReferrer;
      await prefs.setBool(_installCheckedKey, true);
      final code = codeFromInstallReferrer(details.installReferrer);
      if (code != null && prefs.getString(_pendingKey) == null) {
        await _save(code, 'install');
        _productToOpen ??= code;
        if (_shellReady) {
          _openProduct();
          claimPending();
        }
      }
    } catch (_) {
      // not installed from Google Play (debug / side-loaded): nothing to read
    }
  }

  /// From the signed-in shell: a waiting link opens its product and the code is claimed.
  static void shellReady(bool ready) {
    _shellReady = ready;
    if (!ready) return;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        // the app was opened by a link while closed
        final first = await _links.getInitialLink();
        if (first != null && codeFromUri(first) != null && _productToOpen == null) {
          final prefs = await SharedPreferences.getInstance();
          final code = codeFromUri(first)!;
          if (prefs.getString('referral_opened_$code') == null) {
            await prefs.setString('referral_opened_$code', '1');
            await _save(code, 'app_link');
            _productToOpen = code;
          }
        }
      } catch (_) {}
      _openProduct();
      claimPending();
    });
  }

  static bool get _ar => localeNotifier.value.languageCode == 'ar';

  static void _toast(String text) {
    final ctx = appNavigatorKey.currentContext;
    if (ctx == null) return;
    ScaffoldMessenger.maybeOf(ctx)?.showSnackBar(
      SnackBar(content: Text(text), duration: const Duration(seconds: 5)),
    );
  }

  /// Sends the waiting code (once signed in). Kept when the phone isn't confirmed yet or the network fails.
  static Future<void> claimPending() async {
    if (_claiming) return;
    final token = await getToken();
    if (token == null || token.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString(_pendingKey);
    if (code == null || code.isEmpty) return;
    final source = prefs.getString(_sourceKey) ?? 'app';
    _claiming = true;
    try {
      final res = await http
          .post(
            Uri.parse('${ApiConfig.baseUrl}/my-referrals/claim'),
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json',
            },
            body: jsonEncode({'code': code, 'source': source}),
          )
          .timeout(const Duration(seconds: 15));
      // 401 / 403 (the phone code isn't entered yet) / a server error: keep the code, try again later
      if (res.statusCode == 401 || res.statusCode == 403 || res.statusCode >= 500) return;
      final body = jsonDecode(res.body);
      if (body is Map && body['retry'] == true) return;
      await prefs.remove(_pendingKey);
      await prefs.remove(_sourceKey);
      if (body is Map && body['ok'] == true && body['status'] != null) {
        final who = (body['referrer_name'] ?? '').toString();
        final pts = int.tryParse('${body['friend_points'] ?? 0}') ?? 0;
        final store = (body['business_name'] ?? '').toString();
        _toast(_ar
            ? (pts > 0
                ? 'أهلاً بيك! جيت من رابط ${who.isEmpty ? 'صاحبك' : who}، ووصلتك $pts نقطة هدية من $store 🎉'
                : 'أهلاً بيك! اتسجّلت إنك جيت من رابط ${who.isEmpty ? 'صاحبك' : who} 🎉')
            : (pts > 0
                ? 'Welcome! You came through ${who.isEmpty ? 'a friend' : who}\'s link: $pts points from $store 🎉'
                : 'Welcome! You joined through ${who.isEmpty ? 'a friend' : who}\'s link 🎉'));
      }
    } catch (_) {
      // offline: next start / sign-in tries again
    } finally {
      _claiming = false;
    }
  }

  /// Opens the shared product (what the friend tapped on).
  static Future<void> _openProduct() async {
    final code = _productToOpen;
    final nav = appNavigatorKey.currentState;
    if (code == null || nav == null) return;
    _productToOpen = null;
    try {
      final res = await http
          .get(Uri.parse('${ApiConfig.baseUrl}/public/ref/${Uri.encodeComponent(code)}'))
          .timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return;
      final info = jsonDecode(res.body);
      final productId = (info['product_id'] ?? '').toString();
      final businessId = (info['business_id'] ?? '').toString();
      if (productId.isEmpty || businessId.isEmpty) return;
      final products = await ProductService.fetchProducts(businessId);
      final product = products.where((p) => p.id == productId).firstOrNull;
      if (product == null) return;
      await nav.push(
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(product: product, businessId: businessId),
        ),
      );
    } catch (_) {}
  }
}
