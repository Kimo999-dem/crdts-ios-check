import 'package:flutter_test/flutter_test.dart';
import 'package:crdts/screens/orders/order_details_page.dart';
import 'package:crdts/services/order_service.dart';

void main() {
  test('what came off the order is listed and adds up', () {
    final order = CustomerOrderItem.fromJson({
      'id': 'o', 'order_number': '1', 'status': 'preparing', 'total': '2000', 'subtotal': '3000',
      'discount': '1000', 'points_redeemed': 5000, 'points_discount': '500', 'cashback_used': '200',
      'voucher_code': 'SAVE10', 'items': [], 'created_at': '2026-11-30T10:00:00Z',
    });
    final lines = orderDiscountLines(order);
    expect(lines.map((l) => l.$1).toList(), ['خصم النقاط (5000 نقطة)', 'كاش باك', 'قسيمة SAVE10']);
    expect(lines.fold<double>(0, (s, l) => s + l.$2), 1000);
  });

  test('an order without a discount shows none', () {
    final order = CustomerOrderItem.fromJson({'id': 'o', 'order_number': '1', 'status': 'delivered', 'total': 50, 'subtotal': 50, 'items': []});
    expect(orderDiscountLines(order), isEmpty);
    expect(orderPaymentLabel('cash'), 'كاش');
    expect(orderPaymentLabel('الدفع عند الاستلام'), 'الدفع عند الاستلام');
  });
}
