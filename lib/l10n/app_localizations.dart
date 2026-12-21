import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AppLocalizations {
  final Locale locale;
  late Map<String, String> _strings;

  AppLocalizations(this.locale);

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  String tr(String key) {
    return _strings[key] ?? key;
  }

  Future<bool> load() async {
    _strings = {};
    final dirs = [
      'auth_screen',
      'profile_completion',
      'bottom_nav',
      'home',
      'profile',
      'wallet',
      'discover',
      'product_details',
      'cart',
      'checkout',
      'orders',
      'offer_details',
      'events',
      'notifications',
      'loyalty_card',
    ];
    for (final dir in dirs) {
      try {
        final jsonString = await rootBundle.loadString(
          'assets/translations/$dir/${locale.languageCode}.json',
        );
        final Map<String, dynamic> jsonMap = json.decode(jsonString);
        _strings.addAll(
          jsonMap.map((key, value) => MapEntry(key, value.toString())),
        );
      } catch (_) {
        // Skip a missing or malformed namespace instead of dropping all translations.
      }
    }
    return true;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['en', 'ar'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    final localizations = AppLocalizations(locale);
    await localizations.load();
    return localizations;
  }

  // The delegate re-reads the JSON assets on every load() call, so it must
  // report itself as reloadable. Returning false made Localizations keep a
  // stale instance and the next locale switch resolved to null, which blew up
  // AppLocalizations.of(context)! into an ErrorWidget.
  @override
  bool shouldReload(_AppLocalizationsDelegate old) => true;
}
