import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';
import '../screens/checkout/widgets/address_form_sheet.dart';

class SavedAddress {
  final String id;
  final String governorate;
  final String district;
  final String houseNumber;
  final String address;
  final String city;
  final String phone;

  SavedAddress({
    this.id = '',
    required this.governorate,
    required this.district,
    required this.houseNumber,
    required this.address,
    required this.city,
    required this.phone,
  });

  factory SavedAddress.fromJson(Map<String, dynamic> json) {
    return SavedAddress(
      id: json['id']?.toString() ?? '',
      governorate: json['governorate']?.toString() ?? '',
      district: json['district']?.toString() ?? '',
      houseNumber: json['houseNumber']?.toString() ?? '',
      address: json['address']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
    );
  }

  DeliveryAddress toDeliveryAddress() {
    return DeliveryAddress(
      governorate: governorate,
      city: city,
      district: district,
      houseNumber: houseNumber.isEmpty ? null : houseNumber,
      fullAddress: address.isNotEmpty ? address : null,
    );
  }

  String get label => address.isNotEmpty
      ? address
      : [district, city, governorate].where((e) => e.isNotEmpty).join(' - ');

  bool isSameAs(SavedAddress other) {
    bool eq(String a, String b) =>
        a.trim().toLowerCase() == b.trim().toLowerCase();
    return eq(address, other.address) &&
        eq(city, other.city) &&
        eq(phone, other.phone) &&
        eq(governorate, other.governorate) &&
        eq(district, other.district) &&
        eq(houseNumber, other.houseNumber);
  }
}

class AddressService {
  static String get _base => ApiConfig.baseUrl;

  static Future<List<SavedAddress>> getMyAddresses() async {
    final token = await getToken();
    if (token == null) return [];
    final res = await http.get(
      Uri.parse('$_base/my-addresses'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode != 200) return [];
    final decoded = jsonDecode(res.body);
    final List<dynamic> data = decoded is List
        ? decoded
        : (decoded is Map ? (decoded['data'] ?? []) : []);
    final list = data.map((e) => SavedAddress.fromJson(e)).toList();
    final unique = <SavedAddress>[];
    for (final a in list) {
      if (!unique.any((u) => u.isSameAs(a))) unique.add(a);
    }
    return unique;
  }

  static Future<bool> deleteAddress(String id) async {
    final token = await getToken();
    if (token == null) return false;
    final res = await http.delete(
      Uri.parse('$_base/my-addresses/$id'),
      headers: {'Authorization': 'Bearer $token'},
    );
    return res.statusCode == 200;
  }

  static Future<bool> addAddress({
    required String governorate,
    required String district,
    required String houseNumber,
    required String address,
    required String city,
    String phone = '',
  }) async {
    final token = await getToken();
    if (token == null) return false;
    try {
      final res = await http.post(
        Uri.parse('$_base/my-addresses'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'governorate': governorate,
          'district': district,
          'house_number': houseNumber,
          'address': address,
          'city': city,
          'phone': phone,
        }),
      );
      return res.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
