import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class PointsSettingsItem {
  final double pointsPerCurrency;
  final double defaultPointValue;

  PointsSettingsItem({
    required this.pointsPerCurrency,
    required this.defaultPointValue,
  });

  factory PointsSettingsItem.fromJson(Map<String, dynamic> json) {
    final ppc = json['points_per_currency'];
    final dpv = json['default_point_value'];
    return PointsSettingsItem(
      pointsPerCurrency: ppc is num
          ? ppc.toDouble()
          : (ppc != null ? double.tryParse(ppc.toString()) ?? 10 : 10),
      defaultPointValue: dpv is num
          ? dpv.toDouble()
          : (dpv != null ? double.tryParse(dpv.toString()) ?? 0.1 : 0.1),
    );
  }

  int pointsEarnedFor(double total) => (pointsPerCurrency * total).round();
}

class PointsService {
  static String get _base => ApiConfig.baseUrl;

  static Future<PointsSettingsItem?> getSettings(String businessId) async {
    final res = await http.get(
      Uri.parse('$_base/public/points-settings/$businessId'),
    );
    if (res.statusCode != 200) return null;
    return parseSettings(jsonDecode(res.body)) ??
        PointsSettingsItem(pointsPerCurrency: 10, defaultPointValue: 0.1);
  }

  /// The settings from any shape the server answers with: the row itself, `{data: [row]}`, a bare list, or
  /// nothing (`null` / an empty list for a store that has none yet). Never throws on those.
  static PointsSettingsItem? parseSettings(dynamic decoded) {
    Map<String, dynamic>? row;
    if (decoded is Map) {
      final data = decoded['data'];
      if (data is List && data.isNotEmpty && data.first is Map) {
        row = Map<String, dynamic>.from(data.first as Map);
      } else if (data == null && decoded.containsKey('points_per_currency')) {
        row = Map<String, dynamic>.from(decoded);
      }
    } else if (decoded is List && decoded.isNotEmpty && decoded.first is Map) {
      row = Map<String, dynamic>.from(decoded.first as Map);
    }
    return row == null ? null : PointsSettingsItem.fromJson(row);
  }
}
