import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/main_widgets/themes/themes.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/orders/widgets/orders_new_widgets.dart';
import 'package:crdts/services/order_service.dart';

CustomerOrderItem _order({
  String number = 'MUWMCBZI',
  String status = 'delivered',
  int items = 3,
  double total = 600,
  DateTime? createdAt,
  String? businessLogo,
}) {
  return CustomerOrderItem(
    id: 'id-$number',
    orderNumber: number,
    status: status,
    total: total,
    subtotal: total,
    createdAt: createdAt ?? DateTime(2026, 10, 10, 14, 30),
    businessName: 'بيتا كيك',
    businessLogo: businessLogo,
    pointsEarned: 260,
    items: List.generate(
      items,
      (i) => OrderItem(name: 'item $i', quantity: 1, price: total / items),
    ),
  );
}

Future<void> pumpCard(WidgetTester tester, CustomerOrderItem order) async {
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
          child: Scaffold(body: ListView(children: [StoreOrderCard(order: order)])),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('order card: store, status pill, number, date and price',
      (tester) async {
    await pumpCard(tester, _order());

    // ---- store row ----
    expect(find.text('بيتا كيك'), findsOneWidget);
    expect(find.text('طلبات المتجر'), findsOneWidget);
    // Round logo slot is present even without a logo URL.
    expect(find.byIcon(Icons.store), findsOneWidget);
    expect(find.text('تم التسليم'), findsOneWidget);
    // The pill label is black, with no leading icon.
    final pill = tester.widget<Text>(find.text('تم التسليم'));
    expect(pill.style?.color, AppColors.textPrimary);
    expect(find.byIcon(Icons.check_circle), findsNothing);

    // ---- code, date, price ----
    expect(find.text('#MUWMCBZI'), findsOneWidget);
    expect(find.text('١٠ أكتوبر ٢٠٢٦'), findsOneWidget);
    expect(find.text('٦٠٠'), findsOneWidget);

    // The CTA sits on the cream (FFF5D3) colour from the design.
    final cream = tester
        .widgetList<Material>(find.byType(Material))
        .map((m) => m.color)
        .whereType<Color>();
    expect(cream, contains(const Color(0xFFFFF5D3)));
    expect(find.text('عرض تفاصيل الطلب'), findsOneWidget);

    // ---- layout: price on the right, code + date on the left ----
    final codeBox = tester.getRect(find.text('#MUWMCBZI'));
    final priceBox = tester.getRect(find.text('٦٠٠'));
    // Right side == larger x in a left-to-right coordinate space.
    expect(priceBox.left, greaterThan(codeBox.left),
        reason: 'the price must sit on the right in Arabic');

    // The date sits directly under the code, same left side.
    final dateBox = tester.getRect(find.text('١٠ أكتوبر ٢٠٢٦'));
    expect(dateBox.top, greaterThan(codeBox.bottom));
    expect(dateBox.left, closeTo(codeBox.left, 1),
        reason: 'both align to the same side');

    expect(tester.takeException(), isNull);

    // ---- a different status keeps its own pill copy ----
    await pumpCard(tester, _order(status: 'pending', total: 250));
    expect(find.text('بانتظار الموافقة'), findsOneWidget);
    expect(find.text('تم التسليم'), findsNothing);
    expect(find.text('٢٥٠'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // ---- store logo ----
    // No logo URL: the card falls back to the round shop icon.
    await pumpCard(tester, _order());
    expect(find.byIcon(Icons.store), findsOneWidget,
        reason: 'a store with no logo still gets the icon slot');
    expect(tester.takeException(), isNull);

    // The backend aliases the column as business_logo — the old `logo_url`
    // key never existed on this payload, which is why no logo ever showed.
    final parsed = CustomerOrderItem.fromJson({
      'id': 'o1',
      'order_number': 'X1',
      'status': 'delivered',
      'total': 10,
      'subtotal': 10,
      'created_at': '2026-10-10T14:30:00Z',
      'items': [],
      'business_name': 'Store',
      'business_logo': '/uploads/logo/logo_y.webp',
    });
    expect(parsed.businessLogo, '/uploads/logo/logo_y.webp');

    // With a logo present the card tries the network image and falls back to
    // the same icon when it cannot load.
    await pumpCard(tester, _order(businessLogo: '/uploads/logo/logo_x.webp'));
    expect(tester.takeException(), isNull);
  });

  testWidgets('a total of a thousand and more is drawn, not a red error', (tester) async {
    for (final total in [999.5, 1000.0, 1432.5, 250000.0]) {
      await pumpCard(tester, _order(total: total));
      await tester.pump();
      expect(tester.takeException(), isNull, reason: 'total $total');
    }
  });

  // ApiConfig.assetUrl reads flutter_dotenv, and StoreOrderCard calls it for a
  // store logo. Without this any widget test that renders a logo throws
  // NotInitializedError.
  setUpAll(() async {
    dotenv.testLoad(fileInput: File('.env').readAsStringSync());
  });
}
