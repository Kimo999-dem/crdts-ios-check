import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/orders/widgets/orders_filter_bar.dart';
import 'package:crdts/screens/orders/widgets/orders_new_widgets.dart';

Future<void> pumpPieces(
  WidgetTester tester, {
  required VoidCallback onGoToDiscover,
}) async {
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
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: ListView(
              children: [
                OrdersPromoBanner(onGoToDiscover: onGoToDiscover),
                OrdersFilterBar(selected: '', onSelected: (_) {}),
                OrdersDayHeader(date: DateTime(2026, 9, 16), count: 3),
                OrdersDiscoverStrip(),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('orders pieces: banner copy, filters, summary, day header',
      (tester) async {
    var discoverTaps = 0;
    await pumpPieces(tester, onGoToDiscover: () => discoverTaps++);

    // ---- promo banner copy ----
    expect(find.text('اطلب هديتك'), findsOneWidget);
    expect(
      find.text('موجودة في كل مكان في كل وقت — وكل طلب تجربة حلوة.'),
      findsOneWidget,
    );
    expect(find.byType(Image), findsNWidgets(2)); // bag + discover art

    // Art on the left in Arabic, text block on the right.
    final artBox = tester.getRect(find.byType(Image).first);
    final titleBox = tester.getRect(find.text('اطلب هديتك'));
    expect(artBox.left, lessThan(titleBox.left));

    // Tapping the banner forwards to the shell instead of pushing a route.
    await tester.tap(find.text('اطلب هديتك'));
    await tester.pumpAndSettle();
    expect(discoverTaps, 1);
    expect(tester.takeException(), isNull);

    // ---- four short filters, each with real space between them ----
    final allBox = tester.getRect(find.text('الكل'));
    final progressBox = tester.getRect(find.text('قيد التجهيز'));
    final gap = allBox.left - progressBox.right;
    expect(
      gap,
      greaterThan(8),
      reason: 'filter chips must not be glued together',
    );

    expect(find.text('الكل'), findsOneWidget);
    expect(find.text('قيد التجهيز'), findsOneWidget);
    expect(find.text('تم التسليم'), findsOneWidget);
    expect(find.text('ملغي'), findsOneWidget);
    expect(find.text('بانتظار الموافقة'), findsNothing);

    // ---- day header ----
    expect(find.text('٣ طلبات'), findsOneWidget);
    expect(find.text('الأربع، ١٦ سبتمبر'), findsOneWidget);

    // The promo banner art is deliberately compact now that the strip shrank.
    final bannerArt = tester.getRect(find.byType(Image).first);
    expect(bannerArt.width, 64,
        reason: 'the orders banner art was reduced to 64px');
    final bannerTitle = tester.getRect(find.text('اطلب هديتك'));
    expect(
      tester.getRect(find.byType(OrdersPromoBanner)).height,
      greaterThan(bannerArt.height),
      reason: 'the banner must wrap two lines of copy',
    );
    expect(bannerTitle.height, greaterThan(0));

    // ---- discover strip at the very bottom ----
    expect(find.text('اكتشف متاجر جديدة'), findsOneWidget);
    expect(find.text('عروض ومكافآت بتستناك'), findsOneWidget);
    expect(find.text('استكشف'), findsOneWidget);
    // The old points summary is gone.
    expect(find.text('مجموع النقاط المكتسبة'), findsNothing);

    expect(tester.takeException(), isNull);
  });
}
