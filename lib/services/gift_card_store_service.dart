import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class LinkedRef {
  final String id;
  final String name;
  final String? imageUrl;
  const LinkedRef({required this.id, required this.name, this.imageUrl});
}

double? _toDoubleSafe(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  if (v is String) return double.tryParse(v);
  return null;
}

/// The structured bits the backend writes at the FRONT of the order `notes`
/// column: `unit_price=250 | payment_method=branch | branch_id=… | <message>`.
///
/// The columns themselves (`unit_price`, `total_price`) are the source of
/// truth, but older orders only have the machine string, so it is parsed here
/// as a fallback. The markers are consumed strictly from the front, exactly
/// like the backend does, so a customer message can never forge a price.
class GiftCardNotes {
  final double? unitPrice;
  final String? paymentMethod;
  final String? message;

  const GiftCardNotes({this.unitPrice, this.paymentMethod, this.message});
}

GiftCardNotes parseGiftCardNotes(String? raw) {
  final parts = (raw ?? '').split(' | ');
  double? unitPrice;
  String? paymentMethod;
  var index = 0;

  for (; index < parts.length; index++) {
    final head = parts[index].trim();
    final unit = RegExp(
      r'^unit_price=(-?[0-9]+(?:\.[0-9]+)?)$',
    ).firstMatch(head);
    if (unit != null) {
      unitPrice = double.tryParse(unit.group(1)!);
      continue;
    }
    final method = RegExp(r'^payment_method=([^|]+)$').firstMatch(head);
    if (method != null) {
      final value = method.group(1)!.trim();
      paymentMethod = value.isEmpty ? null : value;
      continue;
    }
    final branch = RegExp(r'^branch_id=([0-9A-Za-z_-]+)$').firstMatch(head);
    if (branch != null) continue;
    break;
  }

  // `receipt:<url>` is proof for the store, not the customer's words.
  final message = parts
      .sublist(index)
      .where((p) => !p.trim().toLowerCase().startsWith('receipt:'))
      .join(' | ')
      .trim();
  return GiftCardNotes(
    unitPrice: unitPrice,
    paymentMethod: paymentMethod,
    message: message.isEmpty ? null : message,
  );
}

class GiftCardTemplate {
  final String id;
  final String businessId;
  final String name;
  final String? description;
  final String? imageUrl;
  final String? category;
  final List<double> presetAmounts;
  final List<double?> prices;
  final bool allowCustomAmount;
  final double? minCustomAmount;
  final double? maxCustomAmount;
  final bool isActive;
  final List<String> linkedProductIds;
  final List<String> linkedOfferIds;
  final List<LinkedRef> linkedProductNames;
  final List<LinkedRef> linkedOfferTitles;
  final bool activateOffer;

  GiftCardTemplate({
    required this.id,
    required this.businessId,
    required this.name,
    this.description,
    this.imageUrl,
    this.category,
    this.presetAmounts = const [],
    this.prices = const [],
    this.allowCustomAmount = false,
    this.minCustomAmount,
    this.maxCustomAmount,
    this.isActive = true,
    this.linkedProductIds = const [],
    this.linkedOfferIds = const [],
    this.linkedProductNames = const [],
    this.linkedOfferTitles = const [],
    this.activateOffer = false,
  });

  /// The PRICE of [amount]: the template's aligned price, or the value itself
  /// when the template has no override for it (a `null` entry in `prices` means
  /// "the price is the value", exactly like the backend reads it).
  double? priceForAmount(double amount) {
    final idx = presetAmounts.indexOf(amount);
    if (idx < 0) return null;
    if (idx < prices.length) return prices[idx] ?? amount;
    return amount;
  }

  static double? _toDoubleSafe(dynamic v) {
    if (v == null) return null;
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  factory GiftCardTemplate.fromJson(Map<String, dynamic> json) {
    List<double> parseAmounts(dynamic val) {
      if (val is List) return val.map((e) => _toDoubleSafe(e) ?? 0.0).toList();
      if (val is String) {
        try {
          final d = jsonDecode(val);
          if (d is List) return d.map((e) => _toDoubleSafe(e) ?? 0.0).toList();
        } catch (_) {}
      }
      return [];
    }

    List<double?> parsePrices(dynamic val) {
      if (val is List) return val.map((e) => _toDoubleSafe(e)).toList();
      if (val is String) {
        try {
          final d = jsonDecode(val);
          if (d is List) return d.map((e) => _toDoubleSafe(e)).toList();
        } catch (_) {}
      }
      return [];
    }

    List<String> parseIds(dynamic val) {
      List<dynamic>? list;
      if (val is List) {
        list = val;
      } else if (val is String) {
        try {
          final d = jsonDecode(val);
          if (d is List) list = d;
        } catch (_) {}
      }
      if (list == null) return const [];
      return list.where((e) => e != null).map((e) => e.toString()).toList();
    }

    List<LinkedRef> parseRefs(dynamic val) {
      List<dynamic>? list;
      if (val is List) {
        list = val;
      } else if (val is String) {
        try {
          final d = jsonDecode(val);
          if (d is List) list = d;
        } catch (_) {}
      }
      if (list == null) return const [];
      return list.where((e) => e != null).map((e) {
        final m = e as Map<String, dynamic>;
        return LinkedRef(
          id: m['id']?.toString() ?? '',
          name: m['name']?.toString() ?? '',
          imageUrl: m['image_url']?.toString(),
        );
      }).toList();
    }

    return GiftCardTemplate(
      id: json['id']?.toString() ?? '',
      businessId: json['business_id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      imageUrl: json['image_url']?.toString(),
      category: json['category']?.toString(),
      presetAmounts: parseAmounts(json['preset_amounts']),
      prices: parsePrices(json['prices']),
      allowCustomAmount:
          json['allow_custom_amount'] == 1 ||
          json['allow_custom_amount'] == true,
      minCustomAmount: _toDoubleSafe(json['min_custom_amount']),
      maxCustomAmount: _toDoubleSafe(json['max_custom_amount']),
      isActive: json['is_active'] == 1 || json['is_active'] == true,
      linkedProductIds: parseIds(json['linked_product_ids']),
      linkedOfferIds: parseIds(json['linked_offer_ids']),
      linkedProductNames: parseRefs(json['linked_product_names']),
      linkedOfferTitles: parseRefs(json['linked_offer_titles']),
      activateOffer:
          json['activate_offer'] == 1 || json['activate_offer'] == true,
    );
  }
}

class GiftCardStoreService {
  static String get _base => ApiConfig.baseUrl;

  static Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  static Future<List<GiftCardTemplate>> fetchTemplates(
    String businessId,
  ) async {
    try {
      final res = await http.get(
        Uri.parse('$_base/public/gift-card-templates/$businessId'),
      );
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List<dynamic> data = decoded is Map ? (decoded['data'] ?? []) : [];
      return data
          .map((e) => GiftCardTemplate.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  /// Fetch active gift card templates across all businesses (store view).
  static Future<List<GiftCardTemplate>> fetchAllTemplates() async {
    try {
      debugPrint('[GiftCards] baseUrl = $_base');
      final uri = Uri.parse('$_base/public/gift-card-templates');
      debugPrint('[GiftCards] GET $uri');
      final res = await http.get(uri);
      debugPrint('[GiftCards] response status: ${res.statusCode}');
      debugPrint('[GiftCards] response body: ${res.body}');
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List<dynamic> data = decoded is Map ? (decoded['data'] ?? []) : [];
      return data
          .map((e) => GiftCardTemplate.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('[GiftCards] fetchAllTemplates error: $e');
      return [];
    }
  }

  static Future<String> uploadReceipt(File file) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final uri = Uri.parse('$_base/upload');
    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = 'Bearer $token';
    request.fields['prefix'] = 'receipts';
    request.files.add(await http.MultipartFile.fromPath('file', file.path));
    final streamed = await request.send();
    final res = await http.Response.fromStream(streamed);
    if (res.statusCode != 200) throw Exception('Upload failed');
    final decoded = jsonDecode(res.body);
    final url = decoded['url'];
    if (url == null) throw Exception('No url returned');
    return url.toString();
  }

  static Future<Map<String, dynamic>?> placeOrder({
    required String templateId,
    required String businessId,
    required double amount,
    double? price,
    String? recipientName,
    String? recipientPhone,
    String? message,
    required String paymentMethod,
    int quantity = 1,
    String? branchId,
    String? giftPhone,
    String? giftMessage,
    String? buyerName,
    String? buyerPhone,
  }) async {
    try {
      final res = await http.post(
        Uri.parse('$_base/my-wallet/gift-cards/order'),
        headers: await _headers(),
        body: jsonEncode({
          'template_id': templateId,
          'business_id': businessId,
          'amount': amount,
          'price': price,
          'recipient_name': recipientName,
          'recipient_phone': recipientPhone,
          'message': message,
          'payment_method': paymentMethod,
          'quantity': quantity,
          'branch_id': branchId,
          'gift_phone': ?giftPhone,
          'gift_message': ?giftMessage,
          'buyer_name': ?buyerName,
          'buyer_phone': ?buyerPhone,
        }),
      );
      if (res.statusCode == 201) return jsonDecode(res.body);
      return null;
    } catch (_) {
      return null;
    }
  }

  static Future<List<GiftCardOrderItem>> fetchMyOrders({String? status}) async {
    try {
      final uri = Uri.parse('$_base/my-wallet/gift-cards/orders').replace(
        queryParameters: {
          if (status != null && status.isNotEmpty) 'status': status,
        },
      );
      final res = await http.get(uri, headers: await _headers());
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List<dynamic> data = decoded is Map ? (decoded['data'] ?? []) : [];
      return data
          .map((e) => GiftCardOrderItem.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }
}

class GiftCardOrderItem {
  final String id;
  final String businessId;
  final String? templateId;
  final String templateName;
  final String? templateImage;
  final String? templateDescription;

  /// The VALUE of ONE card (what the customer ends up with).
  final double amount;

  /// The VALUE of ALL the cards of the order.
  final double totalValue;

  /// The PRICE of ONE card (what the customer actually pays).
  final double unitPrice;

  /// The PRICE of ALL the cards of the order (what the customer actually pays).
  final double totalPrice;

  /// What the customer gets on top of what they paid (never negative).
  final double bonusValue;

  final String status;
  final String paymentMethod;
  final int quantity;
  final String buyerName;
  final String? buyerPhone;
  final String? notes;

  /// The customer message — NEVER the `unit_price=… | payment_method=…`
  /// machine string.
  final String? customerMessage;

  final DateTime createdAt;
  final String? businessName;
  final String? branchId;
  final String? branchName;
  final String? branchAddress;
  final String? branchCity;
  final String? branchPhone;
  final List<String> presetAmounts;
  final List<String> prices;
  final List<LinkedRef> linkedProductNames;
  final List<LinkedRef> linkedOfferTitles;

  GiftCardOrderItem({
    required this.id,
    required this.businessId,
    this.templateId,
    this.templateName = '',
    this.templateImage,
    this.templateDescription,
    this.amount = 0,
    this.totalValue = 0,
    this.unitPrice = 0,
    this.totalPrice = 0,
    this.bonusValue = 0,
    this.status = 'pending',
    this.paymentMethod = 'cash',
    this.quantity = 1,
    this.buyerName = '',
    this.buyerPhone,
    this.notes,
    this.customerMessage,
    required this.createdAt,
    this.businessName,
    this.branchId,
    this.branchName,
    this.branchAddress,
    this.branchCity,
    this.branchPhone,
    this.presetAmounts = const [],
    this.prices = const [],
    this.linkedProductNames = const [],
    this.linkedOfferTitles = const [],
  });

  /// What the customer pays for the whole order.
  String get unitPriceLabel => totalPrice.toStringAsFixed(0);

  factory GiftCardOrderItem.fromJson(Map<String, dynamic> json) {
    List<String> parseArr(dynamic v) {
      if (v is List) return v.map((e) => e?.toString() ?? '').toList();
      if (v is String) {
        try {
          final d = jsonDecode(v);
          if (d is List) return d.map((e) => e?.toString() ?? '').toList();
        } catch (_) {}
      }
      return [];
    }

    List<LinkedRef> parseRefs(dynamic v) {
      LinkedRef toRef(dynamic e) {
        final m = e as Map<String, dynamic>;
        final raw = m['image_url']?.toString();
        return LinkedRef(
          id: m['id']?.toString() ?? '',
          name: m['name']?.toString() ?? '',
          imageUrl: raw != null && raw.isNotEmpty
              ? ApiConfig.assetUrl(raw)
              : null,
        );
      }

      if (v is List) {
        return v.where((e) => e != null).map(toRef).toList();
      }
      if (v is String) {
        try {
          final d = jsonDecode(v);
          if (d is List) return d.where((e) => e != null).map(toRef).toList();
        } catch (_) {}
      }
      return [];
    }

    final created = json['created_at']?.toString();
    final rawImage = json['template_image']?.toString();

    // ---- value vs price ---------------------------------------------------
    // `total_value` is the card VALUE, `total_price` is what the customer
    // PAID. They differ whenever the store sells a card below its face value
    // (a 300 card for 250), and an old order only carries the price inside the
    // `notes` machine string.
    final notes = parseGiftCardNotes(json['notes']?.toString());
    final quantity = json['quantity'] is num
        ? (json['quantity'] as num).toInt()
        : 1;
    final totalValue = _toDoubleSafe(json['total_value']) ?? 0;
    final unitValue =
        _toDoubleSafe(json['amount']) ??
        (quantity > 0 ? totalValue / quantity : totalValue);
    final unitPrice =
        _toDoubleSafe(json['unit_price']) ?? notes.unitPrice ?? unitValue;
    final totalPrice =
        _toDoubleSafe(json['total_price']) ?? unitPrice * quantity;
    final bonusValue = totalValue - totalPrice;

    // The customer message — the raw `notes` string is never shown as-is,
    // because on an old order it still carries the machine markers.
    final customerMessage =
        json['customer_message']?.toString() ?? notes.message;

    return GiftCardOrderItem(
      id: json['id']?.toString() ?? '',
      businessId: json['business_id']?.toString() ?? '',
      templateId: json['template_id']?.toString(),
      templateName: json['template_name']?.toString() ?? '',
      templateImage: rawImage != null && rawImage.isNotEmpty
          ? ApiConfig.assetUrl(rawImage)
          : null,
      templateDescription: json['template_description']?.toString(),
      amount: unitValue,
      totalValue: totalValue,
      unitPrice: unitPrice,
      totalPrice: totalPrice,
      bonusValue: bonusValue > 0 ? bonusValue : 0,
      status: json['status']?.toString() ?? 'pending',
      paymentMethod:
          json['payment_method']?.toString() ?? notes.paymentMethod ?? 'cash',
      quantity: quantity,
      buyerName: json['buyer_name']?.toString() ?? '',
      buyerPhone: json['buyer_phone']?.toString(),
      notes: customerMessage,
      customerMessage: customerMessage,
      createdAt: created != null
          ? DateTime.tryParse(created) ?? DateTime.now()
          : DateTime.now(),
      businessName: json['business_name']?.toString(),
      branchId: json['branch_id']?.toString(),
      branchName: json['branch_name']?.toString(),
      branchAddress: json['branch_address']?.toString(),
      branchCity: json['branch_city']?.toString(),
      branchPhone: json['branch_phone']?.toString(),
      presetAmounts: parseArr(json['preset_amounts']),
      prices: parseArr(json['prices']),
      linkedProductNames: parseRefs(json['linked_product_names']),
      linkedOfferTitles: parseRefs(json['linked_offer_titles']),
    );
  }
}
