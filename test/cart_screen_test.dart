import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/cart/cart_screen.dart';

void main() {
  testWidgets('cart: header title, 1/3 counter, step strip and empty state',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      CartProvider(
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const CartScreen(),
        ),
      ),
    );
    // ملحوظة: لوتي الحالة الفاضية بتشتغل بالتكرار فمش هتثبت ابدا —
    // بنسحب فرامات بدل pumpAndSettle عشان الاختبار ميعملش تايم أوت.
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(milliseconds: 400));

    // Header: title shown once for the app bar and once for the step tab.
    expect(find.text('السلة'), findsNWidgets(2));
    // Step counter 1/3 (بمسافات زي الموك).
    expect(find.text('1 / 3'), findsOneWidget);

    // The other two steps exist.
    expect(find.text('التوصيل'), findsOneWidget);
    expect(find.text('الفاتورة'), findsOneWidget);

    // Empty cart copy renders untouched.
    expect(find.text('سلتك فارغة'), findsOneWidget);

    expect(tester.takeException(), isNull);
  });
}
