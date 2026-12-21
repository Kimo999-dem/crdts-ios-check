import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/main_widgets/skeleton.dart';

/// The app's loading skeletons: each preset draws in a phone-sized screen without overflowing, stands still under
/// tests (so pumpAndSettle finishes), and says «جاري التحميل» to screen readers.
void main() {
  Future<void> show(WidgetTester t, Widget child) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(backgroundColor: const Color(0xFFF7F6F1), body: SafeArea(child: child)),
    ));
    await t.pumpAndSettle();
  }

  final presets = <String, Widget>{
    'list': const SkeletonList(header: true, roundLeading: true),
    'cards': const SkeletonCards(header: true),
    'grid': const SkeletonGrid(),
    'detail': const SkeletonDetail(),
    'home': const SkeletonHome(),
    'profile': const SkeletonProfile(),
    'section': const Padding(padding: EdgeInsets.all(20), child: SkeletonSection(lines: 3)),
  };

  for (final e in presets.entries) {
    testWidgets('${e.key}: draws on a phone screen and settles', (t) async {
      await show(t, e.value);
      expect(t.takeException(), isNull);
      expect(find.byKey(const Key('skeleton')), findsOneWidget);
      expect(find.bySemanticsLabel('جاري التحميل'), findsOneWidget);
      if (const bool.fromEnvironment('SKELETON_SHOTS')) {
        await expectLater(find.byType(Scaffold), matchesGoldenFile('goldens/skeleton_${e.key}.png'));
      }
    });
  }
}
