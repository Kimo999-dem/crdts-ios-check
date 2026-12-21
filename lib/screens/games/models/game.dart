class GamePrize {
  final String id;
  final String name;
  final String? labelAr;
  final String prizeType;
  final double value;
  final double probability;
  final String? color;
  final String? icon;
  final String? imageUrl;
  final int? remaining;
  final int? maxWinners;

  GamePrize({
    required this.id,
    required this.name,
    this.labelAr,
    required this.prizeType,
    this.value = 0,
    this.probability = 0,
    this.color,
    this.icon,
    this.imageUrl,
    this.remaining,
    this.maxWinners,
  });

  factory GamePrize.fromJson(Map<String, dynamic> json) => GamePrize(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? '',
    labelAr: json['labelAr']?.toString(),
    prizeType: json['prizeType']?.toString() ?? 'points',
    value: _toDouble(json['value']),
    probability: _toDouble(json['probability']),
    color: json['color']?.toString(),
    icon: json['icon']?.toString(),
    imageUrl: json['imageUrl']?.toString(),
    remaining: json['remaining'] is int
        ? json['remaining'] as int
        : int.tryParse(json['remaining']?.toString() ?? ''),
    maxWinners: json['maxWinners'] is int
        ? json['maxWinners'] as int
        : int.tryParse(json['maxWinners']?.toString() ?? ''),
  );

  String get displayName =>
      labelAr != null && labelAr!.isNotEmpty ? labelAr! : name;

  String get valueText {
    if (prizeType == 'points') return value > 0 ? '+${_format(value)}' : '';
    if (prizeType == 'discount') return value > 0 ? '${_format(value)}%' : '';
    if (value > 0) return _format(value);
    return '';
  }

  static String _format(double v) =>
      (v % 1 == 0) ? v.toInt().toString() : v.toStringAsFixed(1);
}

class GameItem {
  final String id;
  final String businessId;
  final String gameType;
  final String title;
  final String? titleAr;
  final String? description;
  final Map<String, dynamic> config;
  final double costPoints;
  final int? maxPlaysPerDay;
  final List<GamePrize> prizes;
  final int playsToday;

  /// Consecutive days played, for «تحدي يومي».
  final int streakDays;
  final bool canPlay;

  /// A try left today and enough points for it. Only such games greet the
  /// customer or show in the games page.
  final bool playable;

  GameItem({
    required this.id,
    required this.businessId,
    required this.gameType,
    required this.title,
    this.titleAr,
    this.description,
    this.config = const {},
    this.costPoints = 0,
    this.maxPlaysPerDay,
    this.prizes = const [],
    this.playsToday = 0,
    this.streakDays = 0,
    this.canPlay = true,
    bool? playable,
  }) : playable = playable ?? canPlay;

  /// Seconds after entering the store before this game greets the customer,
  /// set per game in the dashboard. Games saved before the option wait 5.
  int get popupDelaySeconds {
    final v = config['popup_delay_seconds'];
    final seconds = v is num ? v.toInt() : int.tryParse(v?.toString() ?? '');
    return (seconds ?? 5).clamp(0, 120);
  }

  factory GameItem.fromJson(Map<String, dynamic> json) {
    final rawPrizes = json['prizes'];
    List<GamePrize> parsedPrizes = [];
    if (rawPrizes is List) {
      parsedPrizes = rawPrizes
          .map((e) => GamePrize.fromJson(e is Map<String, dynamic> ? e : {}))
          .toList();
    }
    final rawConfig = json['config'];
    Map<String, dynamic> parsedConfig = {};
    if (rawConfig is Map) {
      rawConfig.forEach((k, v) => parsedConfig[k.toString()] = v);
    }
    return GameItem(
      id: json['id']?.toString() ?? '',
      businessId: json['businessId']?.toString() ?? '',
      gameType: json['gameType']?.toString() ?? 'spin_wheel',
      title: json['title']?.toString() ?? '',
      titleAr: json['titleAr']?.toString(),
      description: json['description']?.toString(),
      config: parsedConfig,
      costPoints: _toDouble(json['costPoints']),
      maxPlaysPerDay: json['maxPlaysPerDay'] is int
          ? json['maxPlaysPerDay'] as int
          : int.tryParse(json['maxPlaysPerDay']?.toString() ?? ''),
      prizes: parsedPrizes,
      playsToday: json['playsToday'] is int
          ? json['playsToday'] as int
          : int.tryParse(json['playsToday']?.toString() ?? '') ?? 0,
      streakDays: json['streakDays'] is int
          ? json['streakDays'] as int
          : int.tryParse(json['streakDays']?.toString() ?? '') ?? 0,
      canPlay: json['canPlay'] is bool ? json['canPlay'] as bool : true,
      playable: json['playable'] is bool ? json['playable'] as bool : null,
    );
  }

  String get displayTitle =>
      titleAr != null && titleAr!.isNotEmpty ? titleAr! : title;
}

class GamePlayResult {
  final bool won;
  final GamePrize? prize;
  final double pointsAwarded;

  GamePlayResult({required this.won, this.prize, this.pointsAwarded = 0});

  factory GamePlayResult.fromJson(Map<String, dynamic> json) => GamePlayResult(
    won: json['play'] is Map ? (json['play']['won'] == true) : false,
    prize: json['prize'] is Map
        ? GamePrize.fromJson(json['prize'] as Map<String, dynamic>)
        : null,
    pointsAwarded: _toDouble(json['pointsAwarded']),
  );
}

double _toDouble(dynamic v) =>
    v is num ? v.toDouble() : (double.tryParse(v?.toString() ?? '') ?? 0);
