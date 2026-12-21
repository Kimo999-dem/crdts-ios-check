import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

class GeocodingService {
  static Future<Map<String, String>> reverseGeocode(
    double lat,
    double lng,
  ) async {
    final key = ApiConfig.googleMapsApiKey;
    if (key.isEmpty) {
      return {};
    }

    final url = Uri.parse(
      'https://maps.googleapis.com/maps/api/geocode/json?latlng=$lat,$lng&key=$key&language=ar',
    );

    try {
      final res = await http.get(url).timeout(const Duration(seconds: 10));

      if (res.statusCode != 200) return {};

      final data = jsonDecode(res.body);
      if (data['status'] != 'OK' || (data['results'] as List).isEmpty) {
        return {};
      }

      final firstResult = data['results'][0];
      final formattedAddress = firstResult['formatted_address'] ?? '';
      final components = firstResult['address_components'] as List;
      final result = <String, String>{};

      for (final c in components) {
        final types = (c['types'] as List).cast<String>();
        if (types.contains('country')) {
          result['country'] = c['long_name'];
        }
        if (types.contains('administrative_area_level_1')) {
          result['governorate'] = c['long_name'];
        }
        if (types.contains('locality')) {
          result['city'] = c['long_name'];
        }
        if (types.contains('sub_locality') ||
            types.contains('sublocality_level_1')) {
          result['district'] = c['long_name'];
        }
        if (types.contains('route')) {
          result['street'] = c['long_name'];
        }
        if (types.contains('street_number')) {
          result['street_number'] = c['long_name'];
        }
      }

      if (formattedAddress.isNotEmpty) {
        result['full_address'] = formattedAddress;
      }
      return result;
    } catch (e) {
      return {};
    }
  }
}
