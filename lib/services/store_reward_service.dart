import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

class StoreReward {
  final String id;
  final String name;
  final String? description;
  final String rewardType;
  final String? discountType;
  final double discountValue;
  final int pointsRequired;
  final double? minPurchase;
  final int? minItems;
  final String? triggerType;
  final String? imageUrl;

  StoreReward({
    required this.id,
    required this.name,
    this.description,
    required this.rewardType,
    this.discountType,
    this.discountValue = 0,
    this.pointsRequired = 0,
    this.minPurchase,
    this.minItems,
    this.triggerType,
    this.imageUrl,
  });

  factory StoreReward.fromJson(Map<String, dynamic> json) {
    double toD(dynamic v) =>
        v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '0') ?? 0;
    int toI(dynamic v) =>
        v is int ? v : int.tryParse(v?.toString() ?? '0') ?? 0;
    return StoreReward(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      rewardType: json['reward_type']?.toString() ?? 'points',
      discountType: json['discount_type']?.toString(),
      discountValue: toD(json['discount_value']),
      pointsRequired: toI(json['points_required']),
      minPurchase: json['min_purchase'] != null
          ? toD(json['min_purchase'])
          : null,
      minItems: json['min_items'] != null ? toI(json['min_items']) : null,
      triggerType: json['trigger_type']?.toString(),
      imageUrl: json['image_url']?.toString(),
    );
  }
}

class StoreStats {
  final int points;
  final int visits;
  final double cashback;
  final bool isCustomer;

  /// Rewards of this store the customer has already taken, so the storefront
  /// can hide them instead of offering something they cannot claim.
  final Set<String> takenRewardIds;

  StoreStats({
    this.points = 0,
    this.visits = 0,
    this.cashback = 0,
    this.isCustomer = false,
    Set<String>? takenRewardIds,
  }) : takenRewardIds = takenRewardIds ?? <String>{};

  factory StoreStats.fromJson(Map<String, dynamic> json) {
    final taken = json['taken_reward_ids'];
    return StoreStats(
      points: json['points'] is int
          ? json['points']
          : int.tryParse(json['points']?.toString() ?? '0') ?? 0,
      visits: json['visits'] is int
          ? json['visits']
          : int.tryParse(json['visits']?.toString() ?? '0') ?? 0,
      cashback: json['cashback'] is num
          ? (json['cashback'] as num).toDouble()
          : double.tryParse(json['cashback']?.toString() ?? '0') ?? 0,
      isCustomer: json['is_customer'] == true,
      takenRewardIds: taken is List
          ? taken.map((e) => e.toString()).where((e) => e.isNotEmpty).toSet()
          : <String>{},
    );
  }

  /// A reward is claimable when the customer has not taken it yet and their
  /// points balance at this store covers what it costs.
  bool isEligible(StoreReward reward) {
    if (takenRewardIds.contains(reward.id)) return false;
    return reward.pointsRequired <= points;
  }
}

class StoreRewardService {
  static String get _base => ApiConfig.baseUrl;

  static Future<List<StoreReward>> fetchByBusiness(String businessId) async {
    try {
      final res = await http.get(
        Uri.parse('$_base/public/rewards/$businessId'),
      );
      if (res.statusCode != 200) return [];
      final decoded = jsonDecode(res.body);
      final List<dynamic> data = decoded is Map ? (decoded['data'] ?? []) : [];
      return data
          .map((e) => StoreReward.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<StoreStats> fetchStats(String businessId) async {
    try {
      final token = await getToken();
      final res = await http.get(
        Uri.parse('$_base/my-store-stats/$businessId'),
        headers: token != null ? {'Authorization': 'Bearer $token'} : {},
      );
      if (res.statusCode != 200) return StoreStats();
      final decoded = jsonDecode(res.body);
      final data = decoded is Map
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
      return StoreStats.fromJson(data);
    } catch (_) {
      return StoreStats();
    }
  }

  /// Records a visit for the logged-in customer and returns the new total.
  static Future<int> recordVisit(String businessId) async {
    try {
      final token = await getToken();
      if (token == null) return 0;
      final res = await http.post(
        Uri.parse('$_base/my-store-visit/$businessId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode != 200) return 0;
      final decoded = jsonDecode(res.body);
      final v = decoded is Map ? decoded['visits'] : null;
      return v is int ? v : int.tryParse(v?.toString() ?? '0') ?? 0;
    } catch (_) {
      return 0;
    }
  }
}
