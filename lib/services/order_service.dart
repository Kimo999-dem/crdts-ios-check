import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../l10n/app_localizations.dart';
import '../config/token_storage.dart';
import '../providers/cart_provider.dart';
import '../services/membership_subscribe_service.dart';

class OrderService {
  static String get _base => ApiConfig.baseUrl;

  static Future<String> uploadReceipt(File file) =>
      MembershipSubscribeService.uploadReceipt(file);

  /// The customer's wording for a refused order. The server answers with codes
  /// (branch delivery rules, a spent gift card); anything else shows as it came.
  static String errorText(Object error, AppLocalizations t) {
    final code = error.toString().replaceFirst('Exception: ', '');
    const keys = {
      'delivery_closed': 'checkout_err_delivery_closed',
      'delivery_disabled': 'checkout_err_delivery_disabled',
      'zone_inactive': 'checkout_err_delivery_disabled',
      'invalid_shipping_zone': 'checkout_err_delivery_disabled',
      'below_min_order': 'checkout_err_below_min_order',
      'gift_card_unavailable': 'checkout_err_gift_card',
    };
    final key = keys[code];
    return key == null ? code : t.tr(key);
  }

  static Future<Map<String, dynamic>> createOrder({
    required String businessId,
    required List<CartItem> items,
    required double subtotal,
    required double shippingFee,
    required double total,
    required String paymentMethod,
    String? paymentMethodId,
    required String notes,
    required String status,
    required int pointsEarned,
    String? shippingAddress,
    String? shippingCity,
    String? shippingMethod,
    String? shippingZoneId,
    String? shippingGovernorate,
    String? shippingDistrict,
    String? shippingHouseNumber,
    String? senderName,
    String? senderPhone,
    String? receiptImageUrl,
    String? branchId,
    double cashbackUsed = 0,
    String? voucherId,
    List<String> voucherIds = const [],
    List<String> giftCardIds = const [],
    String? eventId,
    int pointsToRedeem = 0,
    bool useNetwork = false,
  }) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');

    final payloadItems = items
        .map(
          (e) => {
            'product_id': e.product.id,
            'name': e.product.name,
            'price': e.isFreebie ? 0 : e.product.discountedPrice,
            'original_price': e.product.price,
            // A line is sold under an offer when it came in as an offer bundle OR when the product itself carries
            // an active offer (its price is the offer's price): the server needs the offer id to accept that price.
            'discount': (e.fromOffer || e.product.hasOffer)
                ? (e.product.price - e.product.discountedPrice).clamp(
                    0,
                    e.product.price,
                  )
                : 0,
            'quantity': e.quantity,
            'image_url': e.product.imageUrl,
            if (e.isFreebie) 'is_freebie': true,
            if ((e.fromOffer || e.product.hasOffer) && !e.isFreebie)
              'offer_id': e.product.offerId,
            if ((e.fromOffer || e.product.hasOffer) &&
                e.product.offerTitle != null)
              'offer_title': e.product.offerTitle,
          },
        )
        .toList();

    final body = <String, dynamic>{
      'business_id': businessId,
      'items': payloadItems,
      'subtotal': subtotal,
      'discount': 0,
      'total': total,
      'payment_method': paymentMethod,
      'payment_method_id': paymentMethodId,
      'notes': notes,
      'status': status,
      'shipping_fee': shippingFee,
      'shipping_address': shippingAddress,
      'shipping_city': shippingCity,
      'shipping_method': shippingMethod,
      'shipping_zone_id': shippingZoneId,
      'shipping_governorate': shippingGovernorate,
      'shipping_district': shippingDistrict,
      'shipping_house_number': shippingHouseNumber,
      'branch_id': branchId,
      'points_earned': pointsEarned,
      'sender_name': senderName,
      'sender_phone': senderPhone,
      'receipt_image_url': receiptImageUrl,
      'cashback_used': cashbackUsed,
      'voucher_id': voucherId,
      'voucher_ids': voucherIds,
      'event_id': ?eventId,
      // Sent only when > 0: the server treats 0 as "no points payment" and a
      // missing key the same way, so an absent key keeps the payload minimal.
      if (pointsToRedeem > 0) 'points_to_redeem': pointsToRedeem,
      if (giftCardIds.isNotEmpty) 'gift_card_ids': giftCardIds,
      if (useNetwork) 'use_network': true,
    };

    final res = await http.post(
      Uri.parse('$_base/orders'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode(body),
    );
    final decoded = jsonDecode(res.body);
    if (res.statusCode != 201 && res.statusCode != 200) {
      final msg = decoded is Map
          ? (decoded['error']?.toString() ?? 'Failed to create order')
          : 'Failed to create order';
      throw Exception(msg);
    }
    return decoded is Map
        ? decoded.cast<String, dynamic>()
        : <String, dynamic>{};
  }

  static Future<List<CustomerOrderItem>> getMyOrders({String? status}) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final uri = Uri.parse('$_base/my-orders').replace(
      queryParameters: {
        if (status != null && status.isNotEmpty) 'status': status,
      },
    );
    final res = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) throw Exception('Failed to load orders');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => CustomerOrderItem.fromJson(e)).toList();
  }

  static Future<List<PointTransactionItem>> getMyTransactions() async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final res = await http.get(
      Uri.parse('$_base/my-transactions'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) throw Exception('Failed to load transactions');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => PointTransactionItem.fromJson(e)).toList();
  }
}

double _toDouble(dynamic v) =>
    v is num ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? 0);

int _toInt(dynamic v) =>
    v is num ? v.toInt() : (int.tryParse(v?.toString() ?? '') ?? 0);

class OrderItem {
  final String name;
  final double price;
  final double originalPrice;
  final int quantity;
  final String? imageUrl;
  final String? offerId;
  final String? offerTitle;
  final bool isFreebie;

  OrderItem({
    required this.name,
    required this.price,
    this.originalPrice = 0,
    required this.quantity,
    this.imageUrl,
    this.offerId,
    this.offerTitle,
    this.isFreebie = false,
  });

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final price = _toDouble(json['price']);
    final original = _toDouble(json['original_price']);
    return OrderItem(
      name: json['name']?.toString() ?? '',
      price: price,
      originalPrice: original > 0 ? original : price,
      quantity: _toInt(json['quantity']),
      imageUrl: json['image_url']?.toString(),
      offerId: json['offer_id']?.toString(),
      offerTitle: json['offer_title']?.toString(),
      isFreebie: json['is_freebie'] == true || json['is_freebie'] == 1,
    );
  }
}

class CustomerOrderItem {
  final String id;
  final String orderNumber;
  final String status;
  final double total;
  final double subtotal;
  final double shippingFee;
  final String? shippingMethod;
  final String? branchId;
  final DateTime createdAt;
  final String? businessName;
  final String? businessLogo;
  final String? businessId;
  final int pointsEarned;
  final String? paymentMethod;
  final List<OrderItem> items;
  final String? shippingAddress;
  final String? shippingGovernorate;
  final String? shippingDistrict;
  final String? shippingCity;
  final String? shippingPhone;
  final String? notes;
  final double discount;
  final String? offerTitle;
  final String? rewardTitle;
  final double rewardDiscount;
  final String? voucherCode;
  final double cashbackUsed;
  final double cashbackEarned;
  final int pointsRedeemed;
  final double pointsDiscount;
  final String? eventId;
  final String? eventTitle;
  final String? rewardTriggerType;
  // Crdts Network: credits that paid part of this order, and what it earns (paid when it completes)
  final int networkCreditsUsed;
  final double networkDiscount;
  final int networkCreditsExpected;
  final int networkCreditsEarned;

  /// What to show as earned: the real figure once paid, else what it will earn (nothing for a cancelled order).
  int get networkCreditsShown {
    if (networkCreditsEarned > 0) return networkCreditsEarned;
    const dead = ['cancelled', 'rejected', 'refunded', 'failed'];
    return dead.contains(status) ? 0 : networkCreditsExpected;
  }

  bool get networkEarnPaid => networkCreditsEarned > 0;

  CustomerOrderItem({
    required this.id,
    required this.orderNumber,
    required this.status,
    required this.total,
    this.subtotal = 0,
    this.shippingFee = 0,
    this.shippingMethod,
    this.branchId,
    required this.createdAt,
    this.businessName,
    this.businessLogo,
    this.businessId,
    this.pointsEarned = 0,
    this.paymentMethod,
    this.items = const [],
    this.shippingAddress,
    this.shippingGovernorate,
    this.shippingDistrict,
    this.shippingCity,
    this.shippingPhone,
    this.notes,
    this.discount = 0,
    this.offerTitle,
    this.rewardTitle,
    this.rewardDiscount = 0,
    this.voucherCode,
    this.cashbackUsed = 0,
    this.cashbackEarned = 0,
    this.pointsRedeemed = 0,
    this.pointsDiscount = 0,
    this.eventId,
    this.eventTitle,
    this.rewardTriggerType,
    this.networkCreditsUsed = 0,
    this.networkDiscount = 0,
    this.networkCreditsExpected = 0,
    this.networkCreditsEarned = 0,
  });

  factory CustomerOrderItem.fromJson(Map<String, dynamic> json) {
    final created = json['created_at']?.toString();
    List<OrderItem> parsedItems = [];
    final rawItems = json['items'];
    if (rawItems is List) {
      parsedItems = rawItems
          .map((e) => OrderItem.fromJson(e is Map<String, dynamic> ? e : {}))
          .toList();
    } else if (rawItems is String) {
      try {
        final decoded = jsonDecode(rawItems);
        if (decoded is List) {
          parsedItems = decoded
              .map(
                (e) => OrderItem.fromJson(e is Map<String, dynamic> ? e : {}),
              )
              .toList();
        }
      } catch (_) {}
    }
    return CustomerOrderItem(
      id: json['id']?.toString() ?? '',
      orderNumber: json['order_number']?.toString() ?? '',
      status: json['status']?.toString() ?? 'pending',
      total: _toDouble(json['total']),
      subtotal: _toDouble(json['subtotal']),
      shippingFee: _toDouble(json['shipping_fee']),
      shippingMethod: json['shipping_method']?.toString(),
      branchId: json['branch_id']?.toString(),
      createdAt: created != null
          ? DateTime.tryParse(created) ?? DateTime.now()
          : DateTime.now(),
      businessName: json['business_name']?.toString(),
      // GET /my-orders aliases the store logo as `business_logo`, not `logo_url`.
      // Reading the wrong key left every order card without a store image.
      businessLogo: json['business_logo']?.toString(),
      businessId: json['business_id']?.toString(),
      pointsEarned: _toInt(json['points_earned']),
      paymentMethod: json['payment_method']?.toString(),
      items: parsedItems,
      shippingAddress: json['shipping_address']?.toString(),
      shippingGovernorate: json['shipping_governorate']?.toString(),
      shippingDistrict: json['shipping_district']?.toString(),
      shippingCity: json['shipping_city']?.toString(),
      shippingPhone: json['shipping_phone']?.toString(),
      notes: json['notes']?.toString(),
      discount: _toDouble(json['discount']),
      offerTitle: json['offer_title']?.toString(),
      rewardTitle: json['reward_title']?.toString(),
      rewardDiscount: _toDouble(json['reward_discount']),
      voucherCode: json['voucher_code']?.toString(),
      cashbackUsed: _toDouble(json['cashback_used']),
      networkCreditsUsed: _toInt(json['network_credits_used']),
      networkDiscount: _toDouble(json['network_discount']),
      networkCreditsExpected: _toInt(json['network_credits_expected']),
      networkCreditsEarned: _toInt(json['network_credits_earned']),
      pointsRedeemed: _toInt(json['points_redeemed']),
      pointsDiscount: _toDouble(json['points_discount']),
      cashbackEarned: _toDouble(json['cashback_earned']),
      eventId: json['event_id']?.toString(),
      eventTitle: json['event_title']?.toString(),
      rewardTriggerType: json['reward_trigger_type']?.toString(),
    );
  }
}

class PointTransactionItem {
  final String id;
  final int pointsEarned;
  final String? businessName;
  final String? description;
  final String? ruleType;
  final DateTime createdAt;

  PointTransactionItem({
    required this.id,
    required this.pointsEarned,
    this.businessName,
    this.description,
    this.ruleType,
    required this.createdAt,
  });

  factory PointTransactionItem.fromJson(Map<String, dynamic> json) {
    final created = json['created_at']?.toString();
    return PointTransactionItem(
      id: json['id']?.toString() ?? '',
      pointsEarned: json['points_earned'] is num
          ? (json['points_earned'] as num).toInt()
          : 0,
      businessName: json['business_name']?.toString(),
      description: json['description']?.toString(),
      ruleType: json['rule_type']?.toString(),
      createdAt: created != null
          ? DateTime.tryParse(created) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
