import 'package:flutter_test/flutter_test.dart';

import 'package:crdts/services/notification_router.dart';
import 'package:crdts/services/recovery_voucher.dart';

void main() {
  final now = DateTime(2026, 11, 26, 12);

  test('only a live cart-recovery voucher applies by itself', () {
    expect(recoveryVoucherId([{'id': 'a', 'source': 'manual'}], now: now), isNull);
    expect(recoveryVoucherId([{'id': 'a', 'source': 'cart_recovery', 'is_used': 1}], now: now), isNull);
    expect(recoveryVoucherId([{'id': 'a', 'source': 'cart_recovery', 'expires_at': '2026-11-25T10:00:00'}], now: now), isNull);
    expect(
      recoveryVoucherId([
        {'id': 'x', 'source': 'manual'},
        {'id': 'b', 'source': 'cart_recovery', 'is_used': 0, 'expires_at': '2026-11-27T10:00:00'},
      ], now: now),
      'b',
    );
  });

  test('the cart reminder notification opens the cart', () {
    expect(destinationForType('cart_recovery'), NotificationDestination.cart);
  });
}
