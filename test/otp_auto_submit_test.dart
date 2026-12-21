import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/auth/otp_verification_screen.dart';

/// The verification code signs the person in at its last digit: there is no button to press. A wrong code is cleared, so
/// the next one can be typed at once and signs in again at its sixth digit.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('five digits wait; the sixth signs in by itself; a wrong code is cleared; the right one opens the app', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final tried = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        routes: {'/home': (_) => const Scaffold(body: Text('home'))},
        home: OtpVerificationScreen(
          phone: '01005791897',
          verifier: (c) async {
            tried.add(c);
            if (c == '111111') throw Exception('الكود غير صحيح');
          },
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    final field = find.byType(TextField);

    // five digits: nothing is sent yet
    await tester.enterText(field, '11111');
    await tester.pump();
    expect(tried, isEmpty);

    // the sixth digit signs in without a tap; a wrong code is refused and cleared
    await tester.enterText(field, '111111');
    await tester.pump(const Duration(milliseconds: 300));
    expect(tried, ['111111']);
    expect(tester.widget<TextField>(field).controller!.text, isEmpty);
    expect(find.text('home'), findsNothing);

    // the next code goes in straight away, and the right one opens the app
    await tester.enterText(field, '222222');
    await tester.pumpAndSettle();
    expect(tried, ['111111', '222222']);
    expect(find.text('home'), findsOneWidget);
  });
}
