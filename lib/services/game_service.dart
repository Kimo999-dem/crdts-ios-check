import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';
import '../screens/games/models/game.dart';

class GameService {
  static String get _base => ApiConfig.baseUrl;

  static Future<List<GameItem>> fetchGames(String businessId) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final res = await http.get(
      Uri.parse('$_base/business/games?businessId=$businessId'),
      headers: {'Authorization': 'Bearer $token'},
    );
    final decoded = jsonDecode(res.body);
    if (res.statusCode != 200) {
      final msg = decoded is Map
          ? (decoded['error']?.toString() ?? 'Failed to load games')
          : 'Failed to load games';
      throw Exception(msg);
    }
    final List<dynamic> data = decoded is Map
        ? (decoded['data'] ?? [])
        : decoded;
    return data
        .map((e) => GameItem.fromJson(e is Map<String, dynamic> ? e : {}))
        .toList();
  }

  static Future<GamePlayResult> play({
    required String gameId,
    required String businessId,
  }) async {
    final token = await getToken();
    if (token == null) throw Exception('auth_required');
    final res = await http.post(
      Uri.parse('$_base/business/games/play'),
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/json',
      },
      body: jsonEncode({'gameId': gameId, 'businessId': businessId}),
    );
    final decoded = jsonDecode(res.body);
    if (res.statusCode != 200 && res.statusCode != 201) {
      final msg = decoded is Map
          ? (decoded['error']?.toString() ?? 'Failed to play')
          : 'Failed to play';
      throw Exception(msg);
    }
    return GamePlayResult.fromJson(
      decoded is Map ? decoded.cast<String, dynamic>() : <String, dynamic>{},
    );
  }
}
