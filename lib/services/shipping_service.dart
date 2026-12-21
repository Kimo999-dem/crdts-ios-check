import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class ShippingZoneItem {
  final String id;
  final String businessId;
  final String name;
  final String? zoneName;
  final String? zoneNameAr;
  final double shippingFee;
  final double? freeShippingThreshold;
  final int estimatedDaysMin;
  final int estimatedDaysMax;

  // Per-branch delivery (dashboard «إعدادات التوصيل», migration 077).
  final String? governorate;
  final String? branchId;
  final String? branchName;
  final int? etaMinMinutes;
  final int? etaMaxMinutes;

  /// False outside the branch delivery hours — the zone is shown but can't be picked.
  final bool deliveryOpen;
  final double minOrderAmount;

  /// The branch waives the fee from this products value (0 = never).
  final double freeDeliveryFrom;

  ShippingZoneItem({
    required this.id,
    required this.businessId,
    required this.name,
    this.zoneName,
    this.zoneNameAr,
    required this.shippingFee,
    this.freeShippingThreshold,
    this.estimatedDaysMin = 1,
    this.estimatedDaysMax = 3,
    this.governorate,
    this.branchId,
    this.branchName,
    this.etaMinMinutes,
    this.etaMaxMinutes,
    this.deliveryOpen = true,
    this.minOrderAmount = 0,
    this.freeDeliveryFrom = 0,
  });

  static double _d(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '') ?? 0;
  static int? _i(dynamic v) =>
      v == null ? null : (v is int ? v : int.tryParse(v.toString()));

  /// The fee charged on an order whose products are worth [subtotal] — the
  /// same rule the server applies (branch free delivery, or the legacy zone
  /// threshold).
  double feeFor(double subtotal) {
    if (freeDeliveryFrom > 0 && subtotal >= freeDeliveryFrom) return 0;
    final t = freeShippingThreshold ?? 0;
    if (branchId == null && t > 0 && subtotal >= t) return 0;
    return shippingFee;
  }

  /// «٣٠ - ٤٥ دقيقة» when the store set minutes; null otherwise.
  String? etaLabel(bool isAr) {
    final a = etaMinMinutes ?? etaMaxMinutes;
    final b = etaMaxMinutes ?? etaMinMinutes;
    if (a == null || b == null) return null;
    return isAr ? '$a - $b دقيقة' : '$a–$b min';
  }

  factory ShippingZoneItem.fromJson(Map<String, dynamic> json) {
    final fee = json['shipping_fee'] != null
        ? (json['shipping_fee'] is num
              ? (json['shipping_fee'] as num).toDouble()
              : double.tryParse(json['shipping_fee'].toString()) ?? 0)
        : (json['fee'] is num
              ? (json['fee'] as num).toDouble()
              : double.tryParse(json['fee']?.toString() ?? '0') ?? 0);
    final threshold = json['free_shipping_threshold'] != null
        ? (json['free_shipping_threshold'] is num
              ? (json['free_shipping_threshold'] as num).toDouble()
              : double.tryParse(json['free_shipping_threshold'].toString()))
        : null;
    return ShippingZoneItem(
      id: json['id']?.toString() ?? '',
      businessId: json['business_id']?.toString() ?? '',
      name: json['name']?.toString() ?? (json['zone_name']?.toString() ?? ''),
      zoneName: json['zone_name']?.toString(),
      zoneNameAr: json['zone_name_ar']?.toString(),
      shippingFee: fee,
      freeShippingThreshold: threshold,
      estimatedDaysMin: json['estimated_days_min'] is int
          ? json['estimated_days_min'] as int
          : (int.tryParse(json['estimated_days_min']?.toString() ?? '1') ?? 1),
      estimatedDaysMax: json['estimated_days_max'] is int
          ? json['estimated_days_max'] as int
          : (int.tryParse(json['estimated_days_max']?.toString() ?? '3') ?? 3),
      governorate: json['governorate']?.toString(),
      branchId: json['branch_id']?.toString(),
      branchName: json['branch_name']?.toString(),
      etaMinMinutes: _i(json['eta_min_minutes']),
      etaMaxMinutes: _i(json['eta_max_minutes']),
      deliveryOpen: json['delivery_open'] != false,
      minOrderAmount: _d(json['min_order_amount']),
      freeDeliveryFrom: _d(json['free_delivery_from']),
    );
  }

  String displayName(bool isAr) {
    if (isAr && zoneNameAr != null && zoneNameAr!.isNotEmpty)
      return zoneNameAr!;
    if (zoneName != null && zoneName!.isNotEmpty) return zoneName!;
    return name;
  }
}

class ShippingService {
  static Future<List<ShippingZoneItem>> fetchZones(String businessId) async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/public/shipping-zones/$businessId'),
    );
    if (res.statusCode != 200) throw Exception('Failed to load shipping zones');
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => ShippingZoneItem.fromJson(e)).toList();
  }
}
