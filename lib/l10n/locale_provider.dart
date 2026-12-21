import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/notification_service.dart';

const _localeKey = 'app_locale';

Future<Locale> _loadLocale() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_localeKey);
    if (saved != null && saved == 'ar') return const Locale('ar');
    if (saved != null && saved == 'en') return const Locale('en');
  } catch (_) {}
  try {
    final code = Platform.localeName.split('_').first;
    if (code == 'ar') return const Locale('ar');
  } catch (_) {}
  return const Locale('en');
}

Future<void> _saveLocale(Locale locale) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_localeKey, locale.languageCode);
  } catch (_) {}
}

final ValueNotifier<Locale> localeNotifier = ValueNotifier(const Locale('en'));
bool _localeInitialized = false;

Future<void> initLocale() async {
  if (_localeInitialized) return;
  localeNotifier.value = await _loadLocale();
  _localeInitialized = true;
}

void toggleLocale() {
  final next = localeNotifier.value.languageCode == 'ar'
      ? const Locale('en')
      : const Locale('ar');
  localeNotifier.value = next;
  _saveLocale(next);
  NotificationService.syncLocale();
}
