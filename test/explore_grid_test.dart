import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/main_widgets/themes/themes.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/home/widgets/explore_grid.dart';

Future<void> pumpGrid(
  WidgetTester tester, {
  required Locale locale,
}) async {
  await tester.pumpWidget(
    CartProvider(
      child: MaterialApp(
        locale: locale,
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Directionality(
          textDirection: locale.languageCode == 'ar'
              ? TextDirection.rtl
              : TextDirection.ltr,
          child: const Scaffold(
            body: SingleChildScrollView(child: ExploreGrid()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

/// Helper: the left edge of the tile carrying [label], used to check the
/// reading order of the grid in both directions.
double _tileLeft(WidgetTester tester, String label) =>
    tester.getTopLeft(find.text(label)).dx;

const List<String> kLabelsAr = [
  'كروت الهدايا',
  'العروض',
  'المكافآت',
  'القسائم',
  'الكاش باك',
  'اكسب نقاط',
];

/// Every scenario lives in one testWidgets on purpose: Flutter's test binding
/// only re-resolves localizations for the first case in a process, so
/// splitting them would silently render an empty tree afterwards.
void main() {
  testWidgets('explore grid: six tiles, order, and no overflow',
      (tester) async {
    // Use a real phone width, otherwise an 800px-wide default test surface
    // fits all six tiles in a single row.
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpGrid(tester, locale: const Locale('ar'));

    // The heading is "مزاياك، بضغطة واحدة" now, not "استكشف".
    expect(find.text('مزاياك، بضغطة واحدة'), findsOneWidget);
    expect(find.text('استكشف'), findsNothing);

    // Exactly six tiles.
    expect(find.byType(Image), findsNWidgets(6));
    for (final l in kLabelsAr) {
      expect(find.text(l), findsOneWidget, reason: 'tile "$l" missing');
    }

    // Two rows of three: the first three share a y, the last three share one.
    final ys = [for (final l in kLabelsAr) tester.getTopLeft(find.text(l)).dy];
    expect(ys[0], closeTo(ys[1], 0.5));
    expect(ys[1], closeTo(ys[2], 0.5));
    expect(ys[3], closeTo(ys[4], 0.5));
    expect(ys[4], closeTo(ys[5], 0.5));
    expect(ys[3], greaterThan(ys[2] + 40));

    // RTL reading order: gifts right of offers, offers right of rewards.
    expect(
      _tileLeft(tester, 'العروض'),
      lessThan(_tileLeft(tester, 'كروت الهدايا')),
    );
    expect(
      _tileLeft(tester, 'المكافآت'),
      lessThan(_tileLeft(tester, 'العروض')),
    );

    // The "invite friends" tile is gone — the grid is capped at six.
    expect(find.text('دعوة الأصدقاء'), findsNothing);

    // Tiles are white on the soft off-white page background.
    for (final label in kLabelsAr) {
      final container = tester.widget<Container>(
        find
            .ancestor(
              of: find.text(label),
              matching: find.byType(Container),
            )
            .first,
      );
      final deco = container.decoration as BoxDecoration;
      expect(deco.color, AppColors.white, reason: '"$label" tile must be white');
      expect(deco.border, isNull, reason: 'tiles must have no outline');
    }

    expect(tester.takeException(), isNull, reason: 'a tile overflowed');

    // ---------- English mirrors the wording and the order ----------
    await pumpGrid(tester, locale: const Locale('en'));

    expect(find.text('Gift cards'), findsOneWidget);
    expect(find.text('Offers'), findsOneWidget);
    expect(find.text('Rewards'), findsOneWidget);
    expect(find.text('Vouchers'), findsOneWidget);
    expect(find.text('Cashback'), findsOneWidget);
    expect(find.text('Earn points'), findsOneWidget);
    expect(find.text('Your benefits, in one tap'), findsOneWidget);
    expect(find.text('Explore'), findsNothing);
    expect(
      _tileLeft(tester, 'Offers'),
      greaterThan(_tileLeft(tester, 'Gift cards')),
    );
    expect(tester.takeException(), isNull);

    // ---------- small phone: a tile must never overflow ----------
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await pumpGrid(tester, locale: const Locale('ar'));

    for (final l in kLabelsAr) {
      expect(
        tester.getRect(find.text(l)).height,
        greaterThan(0),
        reason: '"$l" failed to lay out',
      );
    }
    expect(
      tester.takeException(),
      isNull,
      reason: 'a tile overflowed its cell on a 320dp-wide phone',
    );
  });
}
