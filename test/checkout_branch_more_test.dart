import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/checkout/widgets/branch_picker_section.dart';

void main() {
  testWidgets('checkout: only the nearest branch shows, «عرض المزيد» reveals the rest', (tester) async {
    tester.view.physicalSize = const Size(411, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final branches = [
      {'id': 'far', 'name': 'الفرع البعيد'},
      {'id': 'near', 'name': 'الفرع القريب'},
      {'id': 'mid', 'name': 'الفرع المتوسط'},
    ];
    String? chosen;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
        home: Scaffold(
          body: ListView(children: [
            BranchPickerSection(
              loading: false,
              branches: branches,
              distances: const {'far': 30.0, 'near': 1.5, 'mid': 9.0},
              selectedBranchId: null,
              onSelect: (id) => chosen = id,
            ),
          ]),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('الفرع القريب'), findsOneWidget);
    expect(find.text('الفرع المتوسط'), findsNothing);
    expect(find.text('الفرع البعيد'), findsNothing);
    expect(find.byKey(const Key('branches-toggle')), findsOneWidget);

    await tester.tap(find.byKey(const Key('branches-toggle')));
    await tester.pump();
    expect(find.text('الفرع المتوسط'), findsOneWidget);
    expect(find.text('الفرع البعيد'), findsOneWidget);
    // nearest first
    expect(tester.getTopLeft(find.text('الفرع القريب')).dy, lessThan(tester.getTopLeft(find.text('الفرع المتوسط')).dy));

    await tester.tap(find.text('الفرع المتوسط'));
    expect(chosen, 'mid');
  });
}
