import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'config/app_navigator.dart';
import 'l10n/app_localizations.dart';
import 'l10n/locale_provider.dart';
import 'main_widgets/themes/themes.dart';
import 'screens/splash_screen/splash_screen.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/main_shell/main_shell.dart';
import 'providers/cart_provider.dart';
import 'screens/cart/cart_screen.dart';
import 'services/notification_service.dart';
import 'services/notification_store.dart';
import 'services/referral_link_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  debugPrint('[main] boot');
  // isOptional: true — a missing/broken .env must NOT abort startup.
  // Without it, flutter_dotenv throws and runApp() is never reached
  // (black screen). ApiConfig falls back to https://crdts.app/api.
  try {
    await dotenv.load(fileName: '.env', isOptional: true);
    debugPrint('[main] dotenv loaded');
  } catch (e) {
    debugPrint('[main] dotenv failed ($e) — using defaults');
  }
  await initLocale();
  debugPrint('[main] locale ready');
  NotificationService.init();
  NotificationStore.instance.init();
  // a friend's referral link: opened links + the Google Play install referrer
  ReferralLinkService.init();
  debugPrint('[main] runApp');
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: localeNotifier,
      builder: (context, locale, _) {
        return CartProvider(
          child: MaterialApp(
            navigatorKey: appNavigatorKey,
            title: 'CRDTS',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light(isAr: locale.languageCode == 'ar'),
            locale: locale,
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: const SplashScreen(),
            routes: {
              '/auth': (_) => const AuthScreen(),
              '/home': (_) => const MainShell(),
              '/cart': (_) => const CartScreen(),
            },
          ),
        );
      },
    );
  }
}
