import 'package:flutter_test/flutter_test.dart';

import 'support/store_page_harness.dart';

/// Store page, products tab, against the Figma frame «شراكات». Its own file: a second full-page test in a file finds the page empty.
void main() {
  testWidgets('store page: products tab', (tester) async {
    final h = StorePageHarness(tester);
    await h.open(withDeal: true, withPlans: true);
    
    // The frame of the page, whatever the tab.
    expect(find.text('بيتزا كينج'), findsOneWidget);
    expect(find.text('٧٬٤٣٥ نقطة'), findsOneWidget);
    expect(find.text('٣٩ زيارة'), findsOneWidget);
    expect(find.text('اشتراكات المتجر'), findsOneWidget);
    expect(find.text('شراكات كريدتس'), findsOneWidget);
    expect(find.text('تصفّح المتجر'), findsOneWidget);
    expect(find.text('عن المتجر'), findsOneWidget);
    expect(find.text('رانش تشيكن'), findsOneWidget);
    expect(find.text('ابحث في المنتجات'), findsOneWidget);
    expect(find.text('إضافات'), findsOneWidget);
    expect(find.text('٢٠٪ بالنقاط'), findsOneWidget);
    await h.shoot('app_products');
    await h.finish();
  });
}
