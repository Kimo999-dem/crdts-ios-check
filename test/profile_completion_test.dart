import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/profile/widgets/profile_completion.dart';
import 'package:crdts/services/profile_service.dart';

import 'support/mock_wallet_http.dart';

/// The profile page shows the four completion steps (25% each). The server owns
/// the rules: it answers with the percentage, the steps and whether each step
/// is done. The card renders that answer — the finished steps disappear and
/// the button opens the edit page.
void main() {
  testWidgets('profile completion: the percent, the missing steps and the edit button', (tester) async {
    tester.view.physicalSize = const Size(411, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    dotenv.testLoad(fileInput: 'API_BASE_URL=http://127.0.0.1:9/api');
    addTearDown(dotenv.clean);

    SharedPreferences.setMockInitialValues({'auth_token': 'test-token'});

    final mock = MockWalletHttp();
    mock.getBodies['/api/auth/profile-completion'] = {
      'percent': 50,
      'missing': ['photo', 'address'],
      'steps': [
        {
          'key': 'identity',
          'weight': 25,
          'label_ar': 'الاسم وتاريخ الميلاد',
          'label_en': 'Name and birthday',
          'fields': ['name', 'birthday'],
          'done': true,
          'missingFields': <String>[],
        },
        {
          'key': 'photo',
          'weight': 25,
          'label_ar': 'الصورة الشخصية',
          'label_en': 'Profile photo',
          'fields': ['avatar_url'],
          'done': false,
          'missingFields': ['avatar_url'],
        },
        {
          'key': 'phone',
          'weight': 25,
          'label_ar': 'رقم الهاتف',
          'label_en': 'Phone number',
          'fields': ['phone'],
          'done': true,
          'missingFields': <String>[],
        },
        {
          'key': 'address',
          'weight': 25,
          'label_ar': 'العنوان والمحافظة',
          'label_en': 'Address and governorate',
          'fields': ['address', 'governorate'],
          'done': false,
          'missingFields': ['address', 'governorate'],
        },
      ],
      'awarded': null,
    };

    final previousOverrides = HttpOverrides.current;
    HttpOverrides.global = mock.overrides;
    addTearDown(() => HttpOverrides.global = previousOverrides);

    // ---- the card is fed by the API answer ----
    final completion = await ProfileService.getProfileCompletion();
    expect(completion, isNotNull);
    expect(completion!['percent'], 50);

    var editOpened = false;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileCompletion(
              completion: completion,
              onEditProfile: () => editOpened = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ---- the percent comes from the server ----
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('25%'), findsNothing);

    // ---- only the unfinished steps are listed ----
    expect(find.text('الصورة الشخصية'), findsOneWidget);
    expect(find.text('العنوان والمحافظة'), findsOneWidget);
    expect(find.text('الاسم وتاريخ الميلاد'), findsNothing);
    expect(find.text('رقم الهاتف'), findsNothing);

    // ---- the button opens the edit page ----
    expect(find.text('أكمل دلوقتي'), findsOneWidget);
    await tester.tap(find.text('أكمل دلوقتي'));
    await tester.pumpAndSettle();
    expect(editOpened, isTrue);

    expect(tester.takeException(), isNull);
  });
}
