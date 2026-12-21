import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/screens/onboarding/onboarding_screen.dart';

/// Pictures of the pages for a look by eye: `ONBOARDING_SHOTS=folder flutter test test/onboarding_test.dart`
final _shots = Platform.environment['ONBOARDING_SHOTS'];

Future<void> _fonts() async {
  for (final family in {
    'Vazirmatn': ['Regular', 'Medium', 'SemiBold', 'Bold'].map((w) => 'assets/fonts/Vazirmatn/static/Vazirmatn-$w.ttf'),
    'Poppins': ['Regular', 'Medium', 'SemiBold', 'Bold'].map((w) => 'assets/fonts/Poppins/Poppins-$w.ttf'),
  }.entries) {
    final loader = FontLoader(family.key);
    for (final file in family.value) {
      loader.addFont(Future.value(ByteData.sublistView(File(file).readAsBytesSync())));
    }
    await loader.load();
  }
  final icons = File('${Platform.environment['FLUTTER_ROOT']}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
  }
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Future<void> open(WidgetTester tester, String lang, {VoidCallback? onDone, Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size * 2;
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(fontFamily: lang == 'ar' ? 'Vazirmatn' : 'Poppins'),
      debugShowCheckedModeBanner: false,
      locale: Locale(lang),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: RepaintBoundary(key: const Key('shot'), child: OnboardingScreen(onDone: onDone ?? () {})),
    ));
    // the pictures never stop moving, so time is advanced by hand
    await tester.pump(const Duration(milliseconds: 1500));
  }

  Future<void> next(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('onboarding-next')));
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(milliseconds: 1200));
  }

  Future<void> shot(WidgetTester tester, String name) async {
    if (_shots == null) return;
    await tester.runAsync(() async {
      for (final element in find.byType(Image).evaluate()) {
        await precacheImage((element.widget as Image).image, element);
      }
    });
    await tester.pump();
    await expectLater(find.byKey(const Key('shot')), matchesGoldenFile(Uri.file('$_shots/$name.png')));
  }

  testWidgets('shows once: remembered as soon as it is finished', (tester) async {
    expect(await onboardingSeen(), isFalse);
    var done = 0;
    await open(tester, 'ar', onDone: () => done++);
    expect(await onboardingSeen(), isFalse, reason: 'closing the app half way shows it again');
    await next(tester);
    await next(tester);
    expect(done, 1);
    expect(await onboardingSeen(), isTrue);
  });

  testWidgets('skip finishes too', (tester) async {
    var done = 0;
    await open(tester, 'ar', onDone: () => done++);
    await tester.tap(find.byKey(const Key('onboarding-skip')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(done, 1);
    expect(await onboardingSeen(), isTrue);
  });

  for (final lang in ['ar', 'en']) {
    testWidgets('the two pages in $lang', (tester) async {
      await _fonts();
      await open(tester, lang);
      expect(find.text(lang == 'ar' ? 'خلّيها ترجعلك.' : 'Make it pay you back.'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-art-wallet')), findsOneWidget);
      expect(find.text('01 / 02'), findsOneWidget);
      await shot(tester, '${lang}_1');

      await next(tester);
      expect(find.text(lang == 'ar' ? 'استخدم رصيدك.' : 'Use your balance.'), findsOneWidget);
      expect(find.text(lang == 'ar' ? 'ابدأ مع كريدتس' : 'Start with Crdts'), findsOneWidget);
      expect(find.byKey(const Key('onboarding-skip')), findsNothing);
      await tester.pump(const Duration(milliseconds: 1500));
      await shot(tester, '${lang}_2');

      await tester.tap(find.byKey(const Key('onboarding-back')));
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(find.byKey(const Key('onboarding-art-wallet')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('fits a short phone', (tester) async {
    await _fonts();
    for (final lang in ['ar', 'en']) {
      await open(tester, lang, size: const Size(320, 568));
      expect(tester.takeException(), isNull, reason: lang);
      await next(tester);
      expect(tester.takeException(), isNull, reason: '$lang page 2');
      await tester.pumpWidget(const SizedBox());
    }
  });
}
