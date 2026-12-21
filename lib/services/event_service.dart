import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../l10n/app_localizations.dart';

class EventItem {
  final String id;
  final String businessId;
  final String title;
  final String? description;
  final String? imageUrl;
  final String eventType;
  final double multiplier;
  final String cashbackUnit;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isActive;
  final int participantsCount;

  EventItem({
    required this.id,
    required this.businessId,
    required this.title,
    this.description,
    this.imageUrl,
    required this.eventType,
    this.multiplier = 0,
    this.cashbackUnit = 'amount',
    this.startDate,
    this.endDate,
    this.isActive = true,
    this.participantsCount = 0,
  });

  factory EventItem.fromJson(Map<String, dynamic> json) {
    final multiplier = json['multiplier'] != null
        ? (json['multiplier'] is double
              ? json['multiplier'] as double
              : double.tryParse(json['multiplier'].toString()) ?? 0.0)
        : 0.0;
    return EventItem(
      id: json['id']?.toString() ?? '',
      businessId: json['business_id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      description: json['description']?.toString(),
      imageUrl: json['image_url']?.toString(),
      eventType: json['event_type']?.toString() ?? 'double_points',
      multiplier: multiplier,
      cashbackUnit: json['cashback_unit']?.toString() ?? 'amount',
      startDate: json['start_date'] != null
          ? DateTime.tryParse(json['start_date'].toString())
          : null,
      endDate: json['end_date'] != null
          ? DateTime.tryParse(json['end_date'].toString())
          : null,
      isActive: json['is_active'] == 1 || json['is_active'] == true,
      participantsCount: json['participants_count'] is int
          ? json['participants_count'] as int
          : (int.tryParse(json['participants_count']?.toString() ?? '0') ?? 0),
    );
  }

  /// True while now is inside the event's window (an upcoming or just-ended event shows on the store page, but gives nothing).
  bool get isLiveNow {
    final now = DateTime.now();
    final s = startDate;
    final e = endDate;
    return (s == null || !now.isBefore(s)) && (e == null || !now.isAfter(e));
  }

  String get typeLabelKey {
    switch (eventType) {
      case 'double_points':
        return 'event_double_points';
      case 'triple_points':
        return 'event_triple_points';
      case 'bonus_cashback':
        return 'event_bonus_cashback';
      case 'flash_sale':
        return 'event_flash_sale';
      default:
        return 'event_double_points';
    }
  }

  String effectText(AppLocalizations tr) {
    final type = tr.tr(typeLabelKey);
    if (eventType == 'triple_points') return type;
    if (eventType == 'bonus_cashback') {
      return '$type × $multiplier ${cashbackUnit == 'percent' ? '%' : (tr.tr('event_egp'))}';
    }
    return '$type × $multiplier${eventType == 'flash_sale' ? '%' : ''}';
  }
}

class EventService {
  static Future<List<EventItem>> fetchActive(String businessId) async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/public/events/$businessId'),
    );
    if (res.statusCode != 200) return [];
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => EventItem.fromJson(e)).toList();
  }

  /// Only the events that are on right now (what the cart and the invoice may promise).
  static Future<List<EventItem>> fetchLive(String businessId) async =>
      (await fetchActive(businessId)).where((e) => e.isLiveNow).toList();

  static Future<List<EventItem>> fetchForBusiness(String businessId) async {
    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/events?business_id=$businessId'),
    );
    if (res.statusCode != 200) return [];
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data.map((e) => EventItem.fromJson(e)).toList();
  }
}
