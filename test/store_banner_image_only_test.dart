import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_page_harness.dart';

/// A store's banner is the merchant's picture and nothing else: no label, headline or link is laid over it.
void main() {
  testWidgets('the banner on the store page carries no text of its own', (tester) async {
    final h = StorePageHarness(tester);
    await h.open();

    final hero = find.byKey(const Key('store-hero'));
    expect(hero, findsOneWidget);
    expect(find.descendant(of: hero, matching: find.byType(Image)), findsWidgets);
    expect(find.descendant(of: hero, matching: find.byType(Text)), findsNothing);
    expect(find.text('عرض المتجر'), findsNothing);
    expect(find.text('اكتشف العروض'), findsNothing);
    expect(find.text('اطلب أكتر،\nوالخصم يكبر.'), findsNothing);
  });
}
