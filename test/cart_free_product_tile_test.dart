import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/cart/widgets/cart_item_tile.dart';
import 'package:crdts/screens/cart/widgets/cart_stepper.dart';
import 'package:crdts/services/product_service.dart';

/// A free product in the cart is the normal card of every product, with a «منتج مجاني» label: 0.00 next to the struck
/// real price, a fixed quantity of one (no stepper) and the same trash button.
void main() {
  testWidgets('a free product is the normal card with a free label', (tester) async {
    SharedPreferences.setMockInitialValues({});
    late CartService cart;
    await tester.pumpWidget(
      CartProvider(
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
          home: Scaffold(
            body: Builder(
              builder: (context) {
                cart = CartProvider.of(context);
                return ListView(
                  children: [for (final i in cart.productItems) CartItemTile(item: i, businessName: 'بيتزا كينج')],
                );
              },
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    cart.add(ProductItem(id: 'p1', name: 'بيتزا', price: 100), 2, 'b1');
    cart.add(ProductItem(id: 'p2', name: 'مشروب', price: 30), 1, 'b1', isFreebie: true);
    await tester.pump();
    await tester.pump();

    // the normal card of p1 has its stepper; the free one has the label instead and no stepper
    expect(find.byType(CartStepper), findsOneWidget);
    expect(find.byKey(const Key('cart-free-label')), findsOneWidget);
    expect(find.text('منتج مجاني'), findsOneWidget);
    expect(find.text('0.00 ج.م'), findsOneWidget);
    expect(find.text('30.00 ج.م'), findsOneWidget);
    expect(find.text('1 ×'), findsOneWidget);
    expect(find.byIcon(Icons.delete_outline), findsNWidgets(2));
    // the old green box is gone: both products sit in white cards with the divider border
    expect(find.text('بيتزا كينج'), findsNWidgets(2));
  });
}
