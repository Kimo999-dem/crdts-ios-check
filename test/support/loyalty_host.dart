import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';

import 'mock_wallet_http.dart';

/// Loads the translations once (outside any test's fake-async zone).
Future<void> loadLoyaltyTranslations() async {
  TestWidgetsFlutterBinding.ensureInitialized();
  await AppLocalizations(const Locale('ar')).load();
  await AppLocalizations(const Locale('en')).load();
}

/// A phone-sized, Arabic app around [home], with the network closed off.
Widget loyaltyHost(Widget home) {
  dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
  SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});
  final mock = MockWalletHttp();
  HttpOverrides.global = mock.overrides;
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
    home: home,
  );
}
