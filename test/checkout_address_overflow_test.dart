import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/checkout/widgets/delivery_address_section.dart';
import 'package:crdts/services/address_service.dart';

void main() {
  testWidgets(
    'checkout: address card clips long unbreakable address text without overflow',
    (tester) async {
      tester.view.physicalSize = const Size(411, 891);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // عنوان حقيقي طويل من غير مسافات (زي بيانات المستخدم:
      // رقم التليفون ملزوق بالعنوان) — لازم يتقص بسطور محدودة
      // من غير ماصف الردي يفيض ويطلع شرايط الـoverflow.
      final longAddress = '0125151529' * 6;
      final saved = SavedAddress(
        id: 'a1',
        governorate: 'Cairo',
        district: 'Helwan',
        houseNumber: 'X663',
        address: longAddress,
        city: 'Cairo',
        phone: '0125151529',
      );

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
                DeliveryAddressSection(
                  savedAddresses: [saved],
                  selected: saved.toDeliveryAddress(),
                  onSelectSaved: (_) {},
                  onAddNew: () {},
                  onEdit: () {},
                  onDelete: (_) {},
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
