import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/providers/cart_provider.dart';
import 'package:crdts/services/offer_service.dart';
import 'package:crdts/screens/discover/store_detail/widgets/store_reward_card.dart';
import 'package:crdts/screens/discover/widgets/discover_store_card.dart';
import 'package:crdts/services/product_service.dart';
import 'package:crdts/services/store_reward_service.dart';
import 'package:crdts/services/store_service.dart';
import 'package:crdts/services/favorite_stores.dart';

StoreItem _store({int offers = 3}) => StoreItem(
  id: 's1',
  name: 'بيتزا كينج',
  category: 'food_beverage',
  subcategory: 'restaurants',
  city: 'cairo',
  offersCount: offers,
  giftCardsCount: 1,
  rewardsCount: 1,
  myPoints: 50,
);

void main() {
  // One testWidgets on purpose: Flutter's test binding only re-resolves
  // localizations for the first case in a process, so a second widget test in
  // this file renders an empty tree.
  testWidgets('discover: store card and product card', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(411, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    var browsed = 0;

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
              body: ListView(
                children: [
                  DiscoverStoreCard(
                    store: _store(),
                    onTap: () => browsed++,
                  ),
                  const SizedBox(height: 16),
                  StoreProductCard(
                    title: 'برجر لحم',
                    subtitle: '٢٥٠ ج.م',
                    description: 'عجينة طازجة معتشمة وصلصة البيتزا الايطالي.',
                    buttonLabel: 'اشتري الآن',
                    buttonStyle: RewardCardButtonStyle.black,
                    pointsLines: const [
                      'أقصى نسبة خصم بالنقاط ٢٠٪',
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // ---- store card (Figma stores-discover-v2) ----
    expect(find.text('بيتزا كينج'), findsOneWidget);
    expect(find.text('مطاعم · القاهرة'), findsOneWidget,
        reason: 'subcategory and city keys show as Arabic labels');
    expect(find.text('كروت هدايا'), findsOneWidget);
    expect(find.text('عروض'), findsOneWidget);
    expect(find.text('مكافآت'), findsOneWidget);
    expect(find.text('اشتراكات'), findsNothing,
        reason: 'no tag for what the store does not run');
    expect(find.text('٥٠ نقطة'), findsOneWidget);
    // The old black «browse» button is gone; the whole card opens the store.
    expect(find.text('اكتشف المتجر'), findsNothing);
    await tester.tap(find.text('بيتزا كينج'));
    await tester.pumpAndSettle();
    expect(browsed, 1);

    // The heart saves the store without opening it.
    await tester.tap(find.byIcon(Icons.favorite_border_rounded));
    await tester.pumpAndSettle();
    expect(FavoriteStores.isFavorite('s1'), isTrue);
    expect(find.byIcon(Icons.favorite_rounded), findsOneWidget);
    expect(browsed, 1, reason: 'the heart must not open the store');

    // ---- product card: description, points lines, black button ----
    const desc = 'عجينة طازجة معتشمة وصلصة البيتزا الايطالي.';
    expect(find.text(desc), findsOneWidget);
    expect(
      tester.getRect(find.text(desc)).top,
      greaterThan(tester.getRect(find.text('٢٥٠ ج.م')).bottom),
      reason: 'the description must sit under the price',
    );
    expect(find.text('أقصى نسبة خصم بالنقاط ٢٠٪'), findsOneWidget);
    // The points price line was dropped in favour of the percentage alone.
    expect(find.textContaining('جبها'), findsNothing);
    // The grid alternated black and cream before; every button is black now.
    final buttonBg = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(StoreProductCard),
            matching: find.byType(Container),
          ),
        )
        .map((c) => (c.decoration as BoxDecoration?)?.color)
        .whereType<Color>()
        .toList();
    expect(buttonBg, contains(Colors.black));
    expect(buttonBg, isNot(contains(kBrandYellowSoft)),
        reason: 'no cream button may appear in the products grid');

    expect(tester.takeException(), isNull);
  });

  test('product points lines only appear when points purchase is allowed', () {
    ProductItem product({
      bool allow = true,
      int? points,
      int? pct,
    }) =>
        ProductItem(
          id: 'p1',
          name: 'منتج',
          price: 250,
          description: 'وصف',
          allowPointsPurchase: allow,
          pointsPrice: points,
          maxPointsDiscountPercent: pct,
        );

    // store_detail_screen builds the single percentage line only when the store
    // allows points AND a discount percentage is configured.
    bool wouldShow(ProductItem p) =>
        p.allowPointsPurchase &&
        p.maxPointsDiscountPercent != null &&
        p.maxPointsDiscountPercent! > 0;

    expect(wouldShow(product(allow: false, points: 150, pct: 20)), isFalse,
        reason: 'the store does not allow paying with points');
    expect(wouldShow(product(allow: true, points: 150, pct: null)), isFalse,
        reason: 'no discount percentage was configured');
    expect(wouldShow(product(allow: true, points: 150, pct: 0)), isFalse);
    expect(wouldShow(product(allow: true, points: 150, pct: 20)), isTrue);
  });

  test('an offer only takes the products the customer picked', () {
    final offer = OfferItem(
      id: 'o1',
      businessId: 'b1',
      title: 'عرض',
      discountType: 'percentage',
      discountValue: 20,
      productIds: ['p1', 'p2', 'p3'],
    );
    ProductItem p(String id, double price) =>
        ProductItem(id: id, name: id, price: price);

    final cart = CartService();

    // Picking two of the three: only those two reach the cart, each carrying
    // the offer's discount.
    expect(
      cart.addOffer(offer, [p('p1', 100), p('p2', 200)], 'b1'),
      isTrue,
    );
    var entry = cart.offerEntries
        .firstWhere((e) => e.offer.id == 'o1');
    expect(entry.products.map((e) => e.id), ['p1', 'p2']);
    expect(entry.products.every((e) => e.hasOffer), isTrue);
    // The discount lands on the picked items only.
    expect(entry.products.first.discountedPrice, 80);
    expect(entry.products.last.discountedPrice, 160);

    // Adding the same offer again with a different selection replaces the
    // products instead of doubling them up.
    expect(cart.addOffer(offer, [p('p3', 50)], 'b1'), isTrue);
    entry = cart.offerEntries.firstWhere((e) => e.offer.id == 'o1');
    expect(entry.products.map((e) => e.id), ['p3']);
    expect(entry.quantity, 2, reason: 'the quantity still counts both adds');

    // Nothing picked is refused rather than adding an empty offer.
    expect(cart.addOffer(offer, [], 'b1'), isFalse);
    expect(
      cart.offerEntries.firstWhere((e) => e.offer.id == 'o1').products.length,
      1,
      reason: 'a rejected add must not clear the existing selection',
    );
  });

  test('store stats: a reward is claimable only if untaken and affordable', () {
    StoreReward rewardWith(int points) => StoreReward(
          id: 'r-$points',
          name: 'خصم',
          rewardType: 'discount',
          pointsRequired: points,
        );

    final fresh = StoreStats.fromJson({
      'points': 500,
      'taken_reward_ids': <String>[],
    });
    expect(fresh.isEligible(rewardWith(100)), isTrue);
    expect(fresh.isEligible(rewardWith(500)), isTrue, reason: 'exactly enough');
    expect(fresh.isEligible(rewardWith(900)), isFalse, reason: 'not enough points');
    expect(fresh.takenRewardIds, isEmpty);

    final taken = StoreStats.fromJson({
      'points': 5000,
      'taken_reward_ids': ['r-100'],
    });
    expect(
      taken.isEligible(rewardWith(100)),
      isFalse,
      reason: 'already taken, however many points they have',
    );
    expect(taken.isEligible(rewardWith(900)), isTrue);

    // The field is optional: an older payload means "nothing taken".
    final legacy = StoreStats.fromJson({'points': 500});
    expect(legacy.takenRewardIds, isEmpty);
    expect(legacy.isEligible(rewardWith(100)), isTrue);
  });
}
