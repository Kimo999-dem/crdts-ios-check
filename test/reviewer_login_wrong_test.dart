import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/auth/auth_screen.dart';

import 'support/mock_wallet_http.dart';

/// Wrong credentials show the error on the reviewers' page (one test per file: a second widget test in the same
/// file finds the sign-in page empty).
void main() {
  Future<void> pumpAuth(WidgetTester tester) async {
    tester.view.physicalSize = const Size(411, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        routes: {'/home': (_) => const Scaffold(body: Text('HOME'))},
        home: const AuthScreen(),
      ),
    );
    await tester.pumpAndSettle();
    if (find.byType(AuthScreen).evaluate().isEmpty) {
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pumpAndSettle();
    }
  }

  setUp(() {
    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    SharedPreferences.setMockInitialValues({});
  });
  tearDown(dotenv.clean);

  testWidgets('wrong credentials show the error', (tester) async {
    final mock = MockWalletHttp()
      ..postBodies['/api/auth/login'] = (status: 401, body: {'error': 'Invalid credentials'});
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);

    await pumpAuth(tester);
    await tester.ensureVisible(find.byKey(const Key('reviewer-login')));
    await tester.tap(find.byKey(const Key('reviewer-login')));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byKey(const Key('review-email')), matching: find.byType(TextField)), 'x@y.com');
    await tester.enterText(find.descendant(of: find.byKey(const Key('review-password')), matching: find.byType(TextField)), 'nope');
    await tester.tap(find.byKey(const Key('review-submit')));
    await tester.pumpAndSettle();
    expect(find.text('البريد الإلكتروني أو كلمة المرور غير صحيحة'), findsOneWidget);
  });
}
