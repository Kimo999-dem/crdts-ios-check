import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/auth/auth_screen.dart';

import 'support/mock_wallet_http.dart';

/// The reviewers' door refuses a store/staff account and wrong credentials (kept apart from the sign-in test:
/// the widget tree of a test that signs in and navigates away leaves the next one empty).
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

  testWidgets('a store owner account is refused and stays on the page', (tester) async {
    final mock = MockWalletHttp()
      ..postBodies['/api/auth/login'] = (
        status: 200,
        body: {
          'token': 'jwt-token',
          'user': {
            'id': 'u2',
            'roles': ['admin'],
          },
        },
      );
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);

    await pumpAuth(tester);
    await tester.ensureVisible(find.byKey(const Key('reviewer-login')));
    await tester.tap(find.byKey(const Key('reviewer-login')));
    await tester.pumpAndSettle();
    await tester.enterText(find.descendant(of: find.byKey(const Key('review-email')), matching: find.byType(TextField)), 'owner@store.com');
    await tester.enterText(find.descendant(of: find.byKey(const Key('review-password')), matching: find.byType(TextField)), 'secret123');
    await tester.tap(find.byKey(const Key('review-submit')));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsNothing);
    expect(find.text('هذا الحساب غير مخصص لتجربة التطبيق'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token'), isNull);
  });

}
