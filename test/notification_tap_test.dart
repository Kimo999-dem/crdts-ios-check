import 'package:flutter_test/flutter_test.dart';
import 'package:crdts/services/notification_router.dart';

void main() {
  test('every kind a store sends leads to its page', () {
    expect(destinationForType('new_offer'), NotificationDestination.offer);
    expect(destinationForType('new_product'), NotificationDestination.product);
    expect(destinationForType('new_voucher'), NotificationDestination.announcedVoucher);
    expect(destinationForType('partner_reward'), NotificationDestination.vouchers);
    expect(destinationForType('points'), NotificationDestination.points);
    expect(destinationForType('cashback'), NotificationDestination.cashback);
    expect(destinationForType('free_product'), NotificationDestination.gameGifts);
    expect(destinationForType('store_broadcast'), NotificationDestination.store);
    expect(destinationForType('push'), NotificationDestination.store);
  });

  test('a campaign says what it is about, from the push or from the inbox row', () {
    expect(notificationData({'entity_type': 'offer', 'entity_id': 'o1'})['offer_id'], 'o1');
    expect(notificationData({'data': '{"voucher_id":"v1"}'})['voucher_id'], 'v1');
    expect(notificationData({'entity_type': '', 'entity_id': ''}), isEmpty);
  });
}
