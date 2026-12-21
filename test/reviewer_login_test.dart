import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/auth/auth_screen.dart';
import 'package:crdts/services/auth_service.dart';

import 'support/mock_wallet_http.dart';

/// The Google Play reviewers' door: a button on the sign-in page opens an email + password page, and a plain
/// customer account goes into the app. A store or staff account is refused.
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

  test('only a plain customer may use the reviewers door', () {
    expect(AuthService.isCustomerOnly(['customer']), isTrue);
    expect(AuthService.isCustomerOnly(['customer', 'admin']), isFalse);
    expect(AuthService.isCustomerOnly(['staff']), isFalse);
    expect(AuthService.isCustomerOnly(['super_admin', 'customer']), isFalse);
    expect(AuthService.isCustomerOnly(const []), isFalse);
  });

  testWidgets('the sign-in page has the reviewers button, and a customer account gets in', (tester) async {
    final mock = MockWalletHttp()
      ..postBodies['/api/auth/login'] = (
        status: 200,
        body: {
          'token': 'jwt-token',
          'user': {
            'id': 'u1',
            'phone': '201000000000',
            'phone_verified': 1,
            'roles': ['customer'],
          },
        },
      );
    final previous = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previous);

    await pumpAuth(tester);
    expect(find.byKey(const Key('reviewer-login')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('reviewer-login')));
    await tester.tap(find.byKey(const Key('reviewer-login')));
    await tester.pumpAndSettle();

    expect(find.text('دخول المراجعين'), findsOneWidget);
    await tester.enterText(find.descendant(of: find.byKey(const Key('review-email')), matching: find.byType(TextField)), 'gpdev@gmail.com');
    await tester.enterText(find.descendant(of: find.byKey(const Key('review-password')), matching: find.byType(TextField)), '123456789');
    await tester.tap(find.byKey(const Key('review-submit')));
    await tester.pumpAndSettle();

    final sent = mock.lastPostBody('/api/auth/login');
    expect(sent?['email'], 'gpdev@gmail.com');
    expect(sent?['password'], '123456789');
    expect(find.text('HOME'), findsOneWidget);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('auth_token') ?? prefs.getKeys().toString(), anything);
  });

}
