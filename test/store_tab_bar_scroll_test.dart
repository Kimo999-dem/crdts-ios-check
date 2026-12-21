import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/screens/discover/store_detail/widgets/store_tab_widgets.dart';

/// The tab row under «تصفّح المتجر» no longer overflows on a narrow phone: it scrolls sideways, the last tab can
/// be reached, and a tap selects it.
void main() {
  testWidgets('a narrow screen scrolls the tabs instead of overflowing', (tester) async {
    tester.view.physicalSize = const Size(260, 400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var picked = -1;
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: StoreTabBar(
                tabs: const [
                  (label: 'المنتجات', asset: 'assets/pics/bag.png'),
                  (label: 'العروض', asset: 'assets/pics/offers.png'),
                  (label: 'المكافآت', asset: 'assets/pics/rewards.png'),
                  (label: 'كروت هدية', asset: 'assets/pics/gifts.png'),
                ],
                selected: 0,
                onSelect: (i) => picked = i,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull); // no RenderFlex overflow
    final scroll = tester.state<ScrollableState>(find.descendant(of: find.byKey(const Key('store-tabs-scroll')), matching: find.byType(Scrollable)));
    expect(scroll.position.maxScrollExtent, greaterThan(0)); // there is more to scroll to

    // the last tab is reachable by dragging, and tapping it selects it
    await tester.drag(find.byKey(const Key('store-tabs-scroll')), const Offset(300, 0));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('store-tab-3')));
    expect(picked, 3);
  });
}
