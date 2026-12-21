import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/store_page_harness.dart';

/// A store with no membership plans and no partnerships shows neither box (own file: the harness serves one page per file).
void main() {
  testWidgets('a store with no plans and no partnerships shows neither box', (tester) async {
    final h = StorePageHarness(tester);
    await h.open();
    expect(find.byKey(const Key('store-membership')), findsNothing);
    expect(find.byKey(const Key('partner-deal-card')), findsNothing);
    expect(find.text('تصفّح المتجر'), findsOneWidget);
    await h.finish();
  });
}
