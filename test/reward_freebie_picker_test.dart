import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/rewards/widgets/freebie_product_picker_sheet.dart';

void main() {
  testWidgets('freebie picker: the customer chooses which product is free', (tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // A "free product" reward that offers a LIST of products.
    final reward = <String, dynamic>{
      'reward_type': 'freebie',
      'discount_type': 'free_product',
      'product_id': 'p-1',
      'product_ids': ['p-1', 'p-2'],
      'freebie_products': [
        {'id': 'p-1', 'name': 'عصير برتقال', 'price': 25},
        {'id': 'p-2', 'name': 'كابتشينو', 'price': 40},
      ],
    };

    final choices = freebieChoicesFromReward(reward);
    expect(choices.length, 2);
    expect(choices.first.id, 'p-1');
    expect(choices.last.name, 'كابتشينو');

    FreebieChoice? picked;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: FreebieProductPickerSheet(
              products: choices,
              onSelected: (choice) => picked = choice,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Both products of the list are offered.
    expect(find.text('عصير برتقال'), findsOneWidget);
    expect(find.text('كابتشينو'), findsOneWidget);
    expect(find.text('اختار المنتج المجاني'), findsOneWidget);

    // The customer picks one of them.
    await tester.tap(find.text('كابتشينو'));
    await tester.pumpAndSettle();

    expect(picked, isNotNull);
    expect(picked!.id, 'p-2');
    expect(picked!.name, 'كابتشينو');

    expect(tester.takeException(), isNull);
  });
}
