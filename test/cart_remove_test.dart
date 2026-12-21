import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/cart/widgets/cart_item_tile.dart';
import 'package:crdts/services/product_service.dart';

void main() {
  testWidgets('cart: a plain tap on the trash button removes the item', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    late CartService cart;

    await tester.pumpWidget(
      CartProvider(
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Scaffold(
            body: Builder(
              builder: (context) {
                cart = CartProvider.of(context);
                final items = cart.productItems;
                return items.isEmpty
                    ? const Text('empty')
                    : CartItemTile(item: items.first);
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    cart.add(ProductItem(id: 'p1', name: 'بيتزا', price: 100), 2, 'b1');
    await tester.pump();
    expect(find.byIcon(Icons.delete_outline), findsOneWidget);

    // A normal tap — it used to only pop the tooltip.
    await tester.tap(find.byIcon(Icons.delete_outline));
    await tester.pump(const Duration(milliseconds: 300));

    expect(cart.productItems, isEmpty);
    expect(find.text('empty'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
