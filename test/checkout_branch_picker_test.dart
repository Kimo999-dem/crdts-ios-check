import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/checkout/widgets/branch_picker_section.dart';

void main() {
  testWidgets(
    'checkout: branch picker card never overflows with long data and many branches',
    (tester) async {
      tester.view.physicalSize = const Size(411, 891);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final longWord = 'SheratonAswanTowerPlazaHelwanAgricultural0125151529';
      final branches = <Map<String, dynamic>>[];
      for (var i = 0; i < 6; i++) {
        branches.add({
          'id': 'b$i',
          'name': '$longWord $i',
          'address': '$longWord, Al Helwan Industrial Zone, Building X663-XG $i',
          'phone': '0125151529-0125151529-$i$i$i$i',
          'city': 'القاهرة - الحلوان الكبرى - المنطقة الصناعية الطويلة $i',
        });
      }

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                BranchPickerSection(
                  loading: false,
                  branches: branches,
                  distances: const {
                    'b0': 5.4,
                    'b1': 20.2,
                    'b2': 20.2,
                    'b5': 20.2,
                  },
                  selectedBranchId: 'b0',
                  onSelect: (_) {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));

      expect(tester.takeException(), isNull);
    },
  );
}
