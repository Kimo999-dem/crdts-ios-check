import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../config/token_storage.dart';

/// «كريدتس نتوركنج»: one balance across every CRDTS store. Every completed order earns it; a store that takes part
/// lets the customer spend it (the toggle on the invoice takes the store's share of the bill automatically).
class NetworkInfo {
  final int balance;
  final double unitValue;
  final bool accepts;
  final int maxPct;
  final bool eligible;
  final String? reason;
  final double earnStep;
  final int earnUnits;

  const NetworkInfo({
    this.balance = 0,
    this.unitValue = 1,
    this.accepts = false,
    this.maxPct = 0,
    this.eligible = false,
    this.reason,
    this.earnStep = 0,
    this.earnUnits = 0,
  });

  factory NetworkInfo.fromJson(Map<String, dynamic> j) {
    double d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
    return NetworkInfo(
      balance: d(j['balance']).floor(),
      unitValue: d(j['unit_value']) > 0 ? d(j['unit_value']) : 1,
      accepts: j['accepts'] == true,
      maxPct: d(j['max_pct']).round(),
      eligible: j['eligible'] == true,
      reason: j['reason']?.toString(),
      earnStep: d(j['earn_step']),
      earnUnits: d(j['earn_units']).floor(),
    );
  }

  /// Credits an amount paid earns (every whole step gives earnUnits) — same sums as the server.
  int creditsFor(double paid) {
    final step = (earnStep * 100).round();
    if (step <= 0 || earnUnits <= 0) return 0;
    final cents = (paid * 100).round();
    return cents <= 0 ? 0 : (cents ~/ step) * earnUnits;
  }

  /// The automatic discount on what is due: the whole balance when it is less than the store's share, else the share.
  ({int credits, double value}) quote(double due) {
    if (!eligible || balance <= 0 || due <= 0) return (credits: 0, value: 0.0);
    final total = (due * 100).round();
    final c = (unitValue * 100).round().clamp(1, 1 << 30);
    final cap = (total * maxPct.clamp(0, 100)) ~/ 100;
    final byCap = cap ~/ c;
    final credits = balance < byCap ? balance : byCap;
    return (credits: credits, value: credits * c / 100);
  }
}

class NetworkService {
  static String get _base => ApiConfig.baseUrl;

  static Future<NetworkInfo> checkout(String businessId) async {
    try {
      final token = await getToken();
      if (token == null) return const NetworkInfo();
      final res = await http.get(
        Uri.parse('$_base/my-network/checkout?business_id=$businessId'),
        headers: {'Authorization': 'Bearer $token'},
      );
      if (res.statusCode != 200) return const NetworkInfo();
      final j = jsonDecode(res.body);
      final data = j is Map ? j['data'] : null;
      return data is Map ? NetworkInfo.fromJson(data.cast<String, dynamic>()) : const NetworkInfo();
    } catch (_) {
      return const NetworkInfo();
    }
  }
}

/// One line of the network history: earned on an order, spent on a bill, given back, or taken back (refund).
class NetworkMove {
  final String type; // earn | spend | refund | reverse
  final int credits;
  final double amount;
  final String? store;
  final String? storeLogo;
  final String? ref;
  final DateTime? at;

  const NetworkMove({required this.type, required this.credits, this.amount = 0, this.store, this.storeLogo, this.ref, this.at});

  factory NetworkMove.fromJson(Map<String, dynamic> j) {
    double d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
    return NetworkMove(
      type: j['type']?.toString() ?? '',
      credits: d(j['credits']).round(),
      amount: d(j['amount']),
      store: j['store']?.toString(),
      storeLogo: j['store_logo']?.toString(),
      ref: j['ref']?.toString(),
      at: DateTime.tryParse('${j['at'] ?? ''}'.replaceFirst(' ', 'T')),
    );
  }
}

/// A store of the network where the balance can be spent.
class NetworkStore {
  final String id;
  final String name;
  final String? logoUrl;
  final int maxPct;
  final bool firstOrderOnly;
  final bool eligible;

  const NetworkStore({required this.id, required this.name, this.logoUrl, this.maxPct = 0, this.firstOrderOnly = false, this.eligible = true});

  factory NetworkStore.fromJson(Map<String, dynamic> j) => NetworkStore(
        id: j['id']?.toString() ?? '',
        name: j['name']?.toString() ?? '',
        logoUrl: j['logo_url']?.toString(),
        maxPct: (j['max_pct'] is num ? (j['max_pct'] as num).round() : int.tryParse('${j['max_pct']}') ?? 0),
        firstOrderOnly: j['first_order_only'] == true,
        eligible: j['eligible'] != false,
      );
}

class NetworkWallet {
  final int balance;
  final double value;
  final double earnStep;
  final int earnUnits;
  final int earnedTotal;
  final int spentTotal;
  final List<NetworkMove> history;
  final List<NetworkStore> stores;

  const NetworkWallet({
    this.balance = 0,
    this.value = 0,
    this.earnStep = 0,
    this.earnUnits = 0,
    this.earnedTotal = 0,
    this.spentTotal = 0,
    this.history = const [],
    this.stores = const [],
  });

  factory NetworkWallet.fromJson(Map<String, dynamic> j) {
    double d(dynamic v) => v is num ? v.toDouble() : double.tryParse('$v') ?? 0;
    List<Map<String, dynamic>> list(dynamic v) =>
        v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];
    return NetworkWallet(
      balance: d(j['balance']).floor(),
      value: d(j['value']),
      earnStep: d(j['earn_step']),
      earnUnits: d(j['earn_units']).floor(),
      earnedTotal: d(j['earned_total']).floor(),
      spentTotal: d(j['spent_total']).floor(),
      history: list(j['history']).map(NetworkMove.fromJson).toList(),
      stores: list(j['stores']).map(NetworkStore.fromJson).toList(),
    );
  }
}

class NetworkWalletService {
  static String get _base => ApiConfig.baseUrl;

  /// GET /my-network: the balance, its value, the earn rule, the history and the stores that take it.
  static Future<NetworkWallet?> wallet() async {
    try {
      final token = await getToken();
      if (token == null) return null;
      final res = await http.get(Uri.parse('$_base/my-network'), headers: {'Authorization': 'Bearer $token'});
      if (res.statusCode != 200) return null;
      final j = jsonDecode(res.body);
      final data = j is Map ? j['data'] : null;
      return data is Map ? NetworkWallet.fromJson(data.cast<String, dynamic>()) : null;
    } catch (_) {
      return null;
    }
  }
}
