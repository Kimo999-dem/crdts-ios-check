import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/config/app_navigator.dart';
import 'package:crdts/main_widgets/app_toast.dart';

Widget _app(Widget home) => MaterialApp(navigatorKey: appNavigatorKey, home: home);

void main() {
  testWidgets('a toast slides in at the top, over the page, then goes away', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1.0;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    late BuildContext ctx;
    await t.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return const Center(child: Text('page'));
            },
          ),
        ),
      ),
    );

    AppToast.show(ctx, 'لسه ما طلبتش من المتجر ده', kind: AppToastKind.error);
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('لسه ما طلبتش من المتجر ده'), findsOneWidget);
    // It sits in the top part of the screen, not at the bottom.
    final box = t.getRect(find.byKey(const Key('app-toast')));
    expect(box.top, lessThan(120));
    expect(box.width, greaterThan(300));

    // A new toast replaces the old one.
    AppToast.show(ctx, 'تمت الإضافة للسلة', kind: AppToastKind.success);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('لسه ما طلبتش من المتجر ده'), findsNothing);
    expect(find.text('تمت الإضافة للسلة'), findsOneWidget);

    await t.pump(const Duration(seconds: 4));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('app-toast')), findsNothing);
  });

  testWidgets('the SnackBar drop-in keeps text, colour kind and action', (t) async {
    var undone = 0;
    late BuildContext ctx;
    await t.pumpWidget(
      _app(
        Builder(
          builder: (c) {
            ctx = c;
            return const Scaffold(body: SizedBox());
          },
        ),
      ),
    );
    AppToast.snack(
      ctx,
      SnackBar(
        content: const Text('تمت إضافة العرض إلى السلة'),
        action: SnackBarAction(label: 'عرض السلة', onPressed: () => undone++),
      ),
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('تمت إضافة العرض إلى السلة'), findsOneWidget);
    await t.tap(find.text('عرض السلة'));
    expect(undone, 1);
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('app-toast')), findsNothing);
  });

  testWidgets('tapping a toast closes it', (t) async {
    late BuildContext ctx;
    await t.pumpWidget(
      _app(
        Builder(
          builder: (c) {
            ctx = c;
            return const Scaffold(body: SizedBox());
          },
        ),
      ),
    );
    AppToast.show(ctx, 'تم');
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('app-toast')));
    await t.pump(const Duration(milliseconds: 400));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('app-toast')), findsNothing);
  });
}
