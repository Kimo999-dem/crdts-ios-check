import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/main_widgets/bottom_nav_bar.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/screens/home/my_stores_screen.dart';
import 'package:crdts/screens/home/widgets/promo_banners.dart';

void _noop(int _) {}

/// One testWidgets on purpose: Flutter's test binding only re-resolves
/// localizations for the first case in a process.
void main() {
  testWidgets('promo banners + discover icon in the nav bar', (tester) async {
    tester.view.physicalSize = const Size(411, 891);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    // ---------- the two promo banners ----------
    var discoverTapped = false;
    await tester.pumpWidget(
      CartProvider(
        child: MaterialApp(
          locale: const Locale('ar'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: const [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: SingleChildScrollView(
                child: PromoBanners(
                  onGoToDiscover: () => discoverTapped = true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Two banners, two art assets.
    expect(find.byType(Image), findsNWidgets(2));

    expect(find.text('اكتشف المتاجر المفضلة لديك'), findsOneWidget);
    expect(find.text('استكشف المتاجر والعروض المميزة بذكاء'), findsOneWidget);

    // The two cards must not touch: there is a real gap between them.
    final first = tester.getRect(find.text('اكتشف المتاجر المفضلة لديك'));
    final second = tester.getRect(find.text('تجربتك الجاية مستنيك'));
    expect(
      second.top - first.bottom,
      greaterThan(8),
      reason: 'promo cards were glued together',
    );

    // The first banner is the larger one (bigger padding and art).
    final bigArt = tester.getRect(find.byType(Image).first);
    final smallArt = tester.getRect(find.byType(Image).last);
    expect(bigArt.width, greaterThan(smallArt.width));

    expect(find.text('تجربتك الجاية مستنيك'), findsOneWidget);
    expect(find.text('اكتشف متاجر ومكافآت جديدة'), findsOneWidget);
    // Both cards now share the same CTA label, so it appears twice.
    expect(find.text('اكتشف المتاجر'), findsNWidgets(2));

    // Art sits on the far side of the row: in Arabic that is the left.
    final discoverArt = tester.getRect(find.byType(Image).first);
    final titleBox = tester.getRect(find.text('اكتشف المتاجر المفضلة لديك'));
    expect(discoverArt.left, lessThan(titleBox.left));

    expect(tester.takeException(), isNull);

    // The cream card opens the visited-stores page, not Discover.
    // pump(), not pumpAndSettle(): the page shows a spinner while its HTTP
    // fetch is in flight, which never settles in a widget test.
    await tester.tap(find.text('اكتشف المتاجر المفضلة لديك'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MyStoresScreen), findsOneWidget);
    expect(find.text('متاجري'), findsOneWidget);
    expect(discoverTapped, isFalse);

    // Back arrow returns to the banners.
    await tester.tap(find.byType(IconButton).first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(MyStoresScreen), findsNothing);

    // Tapping the second banner hands off to the shell's Discover tab — it no
    // longer opens a "coming soon" sheet.
    await tester.tap(find.text('تجربتك الجاية مستنيك'));
    await tester.pumpAndSettle();

    expect(discoverTapped, isTrue);
    expect(find.text('جاري العمل عليها، هتوصل قريبًا.'), findsNothing);

    // ---------- discover tab is now a search icon ----------
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: const Scaffold(
          body: BottomNavBar(activeIndex: 3, onTap: _noop),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Discover uses the compass artwork (discover.png), tinted like the rest.
    expect(
      find.byWidgetPredicate((w) =>
          w is ImageIcon &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == 'assets/pics/discover.png'),
      findsOneWidget,
    );
    expect(find.text('اكتشف'), findsOneWidget);
    // The four side tabs are tinted image icons; the middle one is the brand
    // mark (Fav.png) drawn in its own colors inside the dark disc, so it is an
    // Image and not an ImageIcon — tinting it would flatten the logo.
    expect(find.byType(ImageIcon), findsNWidgets(4));
    // The middle tab is the brand disc drawn as a plain Image (ImageIcon would
    // tint it monochrome and flatten the logo).
    final brand = find.byWidgetPredicate(
      (w) =>
          w is Image &&
          w.image is AssetImage &&
          (w.image as AssetImage).assetName == 'assets/pics/Fav.png',
    );
    expect(brand, findsOneWidget);
    expect(find.text('ماي كريدتس'), findsOneWidget);

    // The bar has breathing room above the icons: the SafeArea's child
    // Padding carries the top inset.
    final padFinder = find.descendant(
      of: find.byType(SafeArea),
      matching: find.byType(Padding),
    );
    var topInset = 0.0;
    for (final el in padFinder.evaluate()) {
      final p = (el.widget as Padding).padding.resolve(TextDirection.ltr).top;
      if (p > topInset) topInset = p;
    }
    expect(
      topInset,
      greaterThanOrEqualTo(10),
      reason: 'the nav bar needs top padding',
    );
    expect(tester.takeException(), isNull);
  });
}
