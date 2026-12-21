import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:crdts/l10n/app_localizations.dart';
import 'package:crdts/screens/wallet/game_gifts/game_gifts_screen.dart';
import 'package:crdts/screens/wallet/rewards/free_product.dart';
import 'package:crdts/services/notification_router.dart';

/// Free products live on the free-gifts page: the ones held (added to the cart there) and the ones the store offers now.
/// Ones not earned yet are not shown.
void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('what counts as a free product', () {
    expect(isFreeProductReward({'reward_type': 'freebie'}), isTrue);
    expect(isFreeProductReward({'reward_type': 'discount', 'discount_type': 'free_product'}), isTrue);
    expect(isFreeProductReward({'reward': {'reward_type': 'freebie'}}), isTrue);
    expect(isFreeProductReward({'reward_type': 'voucher'}), isFalse);
    expect(isFreeProductReward({'reward_type': 'discount', 'discount_type': 'free_shipping'}), isFalse);
  });

  test('a free-product notification opens the free gifts', () {
    expect(destinationForType('free_product'), NotificationDestination.gameGifts);
  });

  testWidgets('held and offered free products; a held one goes to the cart from here', (tester) async {
    tester.view.physicalSize = const Size(390, 2200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final enjoyed = <String>[];
    final added = <String>[];
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [AppLocalizations.delegate, ...GlobalMaterialLocalizations.delegates],
      home: GameGiftsScreen(
        loader: () async => [
          {'id': 'reward:cr1', 'source': 'reward', 'prize_type': 'free_product', 'kind': 'product', 'prize_name_ar': 'قهوة هدية', 'won': 1, 'voucher_used': 0, 'business_id': 'b1'},
          {'id': 'reward:cr0', 'source': 'reward', 'prize_type': 'free_product', 'kind': 'product', 'prize_name_ar': 'كيكة قديمة', 'won': 1, 'voucher_used': 1, 'business_id': 'b1'},
        ],
        rewardsLoader: () async => (
          mine: <Map<String, dynamic>>[
            {'id': 'cr1', 'reward_id': 'r1', 'status': 'granted', 'reward_type': 'freebie', 'name': 'قهوة هدية', 'business_id': 'b1'},
            {'id': 'crv', 'reward_id': 'rv', 'status': 'granted', 'reward_type': 'voucher', 'name': 'فاوتشر'},
          ],
          offered: <Map<String, dynamic>>[
            {'id': 'o1', 'reward_type': 'freebie', 'name': 'عصير ترحيب', 'is_eligible': true, 'is_available': true},
            {'id': 'o2', 'reward_type': 'freebie', 'name': 'بيتزا الطلب التالت', 'is_eligible': false, 'is_available': false, 'trigger_type': 'third_order'},
            {'id': 'o3', 'reward_type': 'voucher', 'name': 'مش منتج', 'is_eligible': true, 'is_available': true},
          ],
          businessId: 'b1',
        ),
        enjoyer: (id) async {
          enjoyed.add(id);
          return {'success': true};
        },
        addToCart: (context, reward, businessId) async {
          added.add('${reward['name']}');
          return true;
        },
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('gift-ticket-reward:cr1')), findsOneWidget);
    expect(find.byKey(const Key('gift-ticket-offer:o1')), findsOneWidget);
    expect(find.byKey(const Key('gift-ticket-offer:o2')), findsNothing, reason: 'not earned yet: nothing «coming up»');
    expect(find.byKey(const Key('gift-ticket-offer:o3')), findsNothing, reason: 'a voucher is not a free product');
    expect(find.byKey(const Key('gift-ticket-reward:cr0')), findsNothing);

    await tester.tap(find.byKey(const Key('gift-enjoy-reward:cr1')));
    await tester.pumpAndSettle();
    expect(enjoyed, ['r1']);
    expect(added, ['قهوة هدية']);

    await tester.tap(find.byKey(const Key('gift-enjoy-offer:o1')));
    await tester.pumpAndSettle();
    expect(enjoyed, ['r1', 'o1']);
    expect(added, ['قهوة هدية', 'عصير ترحيب']);

    await tester.tap(find.byKey(const Key('gifts-tab-history')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('gift-ticket-reward:cr0')), findsOneWidget);
    expect(find.byKey(const Key('gift-ticket-offer:o1')), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
