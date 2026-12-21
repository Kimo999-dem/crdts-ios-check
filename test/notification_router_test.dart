import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/services/notification_router.dart';

void main() {
  test('each notification type leads to the page it is about', () {
    final cases = <String, NotificationDestination>{
      'points': NotificationDestination.points,
      'points_earned': NotificationDestination.points,
      'tier_reached': NotificationDestination.tiers,
      'cashback': NotificationDestination.cashback,
      'voucher': NotificationDestination.vouchers,
      'create_voucher': NotificationDestination.vouchers,
      'reward': NotificationDestination.rewards,
      'signup_reward': NotificationDestination.rewards,
      'review_reward': NotificationDestination.rewards,
      'free_product': NotificationDestination.gameGifts,
      'gift_card': NotificationDestination.giftCards,
      'free_game': NotificationDestination.gameGifts,
      'game_prize': NotificationDestination.gameGifts,
      'new_order': NotificationDestination.orders,
      'referral': NotificationDestination.referrals,
      'offer': NotificationDestination.offer,
      'update_offer': NotificationDestination.offer,
      'product': NotificationDestination.product,
      'create_product': NotificationDestination.product,
    };
    cases.forEach((type, want) => expect(destinationForType(type), want, reason: type));
  });

  test('a store message, an unknown type or none opens the store', () {
    for (final t in ['store_broadcast', 'text', 'image', 'birthday', 'something_new', '', null]) {
      expect(destinationForType(t), NotificationDestination.store, reason: '$t');
    }
  });

  test('the type is matched however it is written', () {
    expect(destinationForType('  Gift_Card '), NotificationDestination.giftCards);
  });

  test('the ids come from the inbox row, from cached JSON text, or from a push message', () {
    expect(notificationData({'data': {'gift_card_id': 'g1'}})['gift_card_id'], 'g1');
    expect(notificationData({'data': '{"offer_id":"o1"}'})['offer_id'], 'o1');
    expect(notificationData({'product_id': 'p1'})['product_id'], 'p1');
    expect(notificationData({'data': 'not json', 'offer_id': 'o2'})['offer_id'], 'o2');
    expect(notificationData({'data': null}), isEmpty);
    expect(notificationData({'data': {'offer_id': 'row'}, 'offer_id': 'flat'})['offer_id'], 'row');
  });
}
