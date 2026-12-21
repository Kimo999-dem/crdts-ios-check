import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/screens/discover/store_detail/widgets/membership_section.dart';
import 'package:crdts/screens/discover/store_detail/widgets/store_design.dart';

import 'support/store_page_harness.dart';

/// The store page follows the Figma frame «شراكات»: hero, memberships, the
/// partnership card (when the store has partnerships), «تصفّح المتجر», the tabs, then «عن المتجر».
void main() {
  testWidgets('store page block order and tab switching', (tester) async {
    final h = StorePageHarness(tester);
    await h.open(withDeal: true, withPlans: true);

    double y(Finder f) => tester.getTopLeft(f).dy;
    final hero = y(find.byKey(const Key('store-hero')));
    final member = y(find.byType(MembershipSection));
    final partner = y(find.byKey(const Key('partner-deal-card')));
    final browse = y(find.text('تصفّح المتجر'));
    final tabs = y(find.byKey(const Key('store-tab-0')));
    final about = y(find.text('عن المتجر'));
    expect(hero, lessThan(member));
    expect(member, lessThan(partner));
    expect(partner, lessThan(browse));
    expect(browse, lessThan(tabs));
    expect(tabs, lessThan(about));

    // Opens on the products tab; the chips filter it.
    expect(find.text('رانش تشيكن'), findsOneWidget);
    await tester.tap(find.byKey(const Key('store-chip-3'))); // مشروبات
    await tester.pump();
    expect(find.text('رانش تشيكن'), findsNothing);
    expect(find.text('كيس شاي أخضر'), findsOneWidget);

    // Search narrows the list.
    await tester.enterText(find.byKey(const Key('store-search')), 'قهوة');
    await tester.pump();
    expect(find.text('كيس شاي أخضر'), findsNothing);
    expect(find.text('قهوة مختصة ٢٥٠ جم'), findsOneWidget);

    // The lit tab is ink, the others muted.
    Color? color(String label) =>
        tester.widget<Text>(find.text(label).first).style?.color;
    expect(color('المنتجات'), StoreDesign.ink);
    await h.tapTab(2);
    expect(color('المكافآت'), StoreDesign.ink);
    expect(color('المنتجات'), StoreDesign.muted);
    expect(find.text('خصم ١٥٪'), findsWidgets);

    await h.finish();
  });

}
