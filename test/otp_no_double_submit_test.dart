import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/auth/otp_verification_screen.dart';

/// A code is checked once: typing or pasting it again while the first request is still running does not send it twice.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the same code is not sent twice while the first request runs', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        routes: {'/home': (_) => const Scaffold(body: Text('home'))},
        home: OtpVerificationScreen(
          phone: '01005791897',
          verifier: (c) async {
            calls += 1;
            await Future<void>.delayed(const Duration(milliseconds: 300));
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final field = find.byType(TextField);
    await tester.enterText(field, '123456');
    await tester.pump(const Duration(milliseconds: 50));
    await tester.enterText(field, '123456');
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('home'), findsOneWidget);
  });
}
