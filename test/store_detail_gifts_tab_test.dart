import 'package:flutter_test/flutter_test.dart';

import 'support/store_page_harness.dart';

/// Store page, gifts tab, against the Figma frame «شراكات». Its own file: a second full-page test in a file finds the page empty.
void main() {
  testWidgets('store page: gifts tab', (tester) async {
    final h = StorePageHarness(tester);
    await h.open(withDeal: true, withPlans: true);
    await h.tapTab(3);
    // The frame of the page, whatever the tab.
    expect(find.text('بيتزا كينج'), findsOneWidget);
    expect(find.text('٧٬٤٣٥ نقطة'), findsOneWidget);
    expect(find.text('٣٩ زيارة'), findsOneWidget);
    expect(find.text('اشتراكات المتجر'), findsOneWidget);
    expect(find.text('شراكات كريدتس'), findsOneWidget);
    expect(find.text('تصفّح المتجر'), findsOneWidget);
    expect(find.text('عن المتجر'), findsOneWidget);
    expect(find.text('غدا على حسابي'), findsOneWidget);
    expect(find.text('٣٠٠ أو ٦٠٠ ج.م'), findsOneWidget);
    expect(find.text('اشتري الآن'), findsOneWidget);
    await h.shoot('app_gifts');
    await h.finish();
  });
}
