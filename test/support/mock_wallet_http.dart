import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Canned HTTP answers for the wallet endpoints.
///
/// `TestWidgetsFlutterBinding` replaces every HTTP call with an empty 400
/// response, so a widget test would always see an empty wallet. This mock
/// serves the exact JSON the real endpoints return (and records what the app
/// asked for), so the wallet sheet can be driven for real.
///
/// Usage:
///
/// ```dart
/// final mock = MockWalletHttp()
///   ..getBodies['/api/my-wallet/gift-cards'] = {
///     'data': [ ... ],
///   };
/// final previous = HttpOverrides.global;
/// HttpOverrides.global = mock.overrides;
/// addTearDown(() => HttpOverrides.global = previous);
/// ```
class MockWalletHttp {
  /// GET path (no query string) -> JSON body.
  final Map<String, Map<String, Object?>> getBodies = {};

  /// POST path -> (status code, JSON body).
  final Map<String, ({int status, Map<String, Object?> body})> postBodies = {};

  /// Every request the app made, in order.
  final List<({String method, Uri url, String body})> requests = [];

  HttpOverrides get overrides => _Overrides(this);

  /// The body of the last POST to [path], decoded from JSON.
  Map<String, Object?>? lastPostBody(String path) {
    for (final r in requests.reversed) {
      if (r.method != 'POST' || r.url.path != path) continue;
      final decoded = jsonDecode(r.body);
      if (decoded is Map) return Map<String, Object?>.from(decoded);
    }
    return null;
  }

  Future<_Answer> _respond(String method, Uri url, String body) async {
    requests.add((method: method, url: url, body: body));
    final path = url.path;
    if (method == 'POST') {
      final entry = postBodies[path];
      if (entry == null) return _Answer(404, const {});
      return _Answer(entry.status, entry.body);
    }
    final payload = getBodies[path];
    if (payload == null) return _Answer(404, const {});
    return _Answer(200, payload);
  }
}

class _Answer {
  final int status;
  final Map<String, Object?> body;
  const _Answer(this.status, this.body);
}

class _Overrides extends HttpOverrides {
  _Overrides(this._owner);
  final MockWalletHttp _owner;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      _MockHttpClient(_owner);
}

class _MockHttpClient implements HttpClient {
  _MockHttpClient(this._owner);
  final MockWalletHttp _owner;

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _MockRequest(_owner, method, url);

  @override
  Future<HttpClientRequest> getUrl(Uri url) => openUrl('GET', url);

  @override
  Future<HttpClientRequest> postUrl(Uri url) => openUrl('POST', url);

  @override
  void close({bool force = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockRequest implements HttpClientRequest {
  _MockRequest(this._owner, this.method, this.uri);

  final MockWalletHttp _owner;
  @override
  final String method;
  @override
  final Uri uri;
  @override
  final HttpHeaders headers = _MockHeaders();

  final List<int> _body = [];

  @override
  int contentLength = -1;
  @override
  bool followRedirects = true;
  @override
  int maxRedirects = 5;
  @override
  bool persistentConnection = true;
  @override
  bool bufferOutput = true;
  @override
  Encoding encoding = utf8;

  @override
  void add(List<int> data) => _body.addAll(data);

  @override
  Future<void> addStream(Stream<List<int>> stream) async {
    await for (final chunk in stream) {
      _body.addAll(chunk);
    }
  }

  @override
  void addError(Object error, [StackTrace? stackTrace]) {}

  @override
  void write(Object? obj) => _body.addAll(utf8.encode(obj?.toString() ?? ''));

  @override
  void writeAll(Iterable<dynamic> objects, [String separator = '']) {}

  @override
  void writeCharCode(int charCode) => _body.add(charCode);

  @override
  void writeln([Object? obj = '']) {}

  @override
  Future<void> flush() async {}

  @override
  void abort([Object? exception, StackTrace? stackTrace]) {}

  @override
  Future<HttpClientResponse> get done async => close();

  @override
  Future<HttpClientResponse> close() async {
    final answer = await _owner._respond(method, uri, utf8.decode(_body));
    return _MockResponse(answer.status, answer.body);
  }

  @override
  HttpConnectionInfo? get connectionInfo => null;

  @override
  List<Cookie> get cookies => const [];
}

class _MockResponse extends Stream<List<int>> implements HttpClientResponse {
  _MockResponse(this.statusCode, Map<String, Object?> body)
    : _bytes = Uint8List.fromList(utf8.encode(jsonEncode(body))) {
    // Without a charset the http package falls back to latin1 and every
    // Arabic string comes back as mojibake.
    headers.set('content-type', 'application/json; charset=utf-8');
  }

  final Uint8List _bytes;
  @override
  final int statusCode;
  @override
  final HttpHeaders headers = _MockHeaders();

  @override
  int get contentLength => _bytes.length;

  @override
  bool get isRedirect => false;

  @override
  List<RedirectInfo> get redirects => const [];

  @override
  bool get persistentConnection => false;

  @override
  String get reasonPhrase => '';

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.value(_bytes).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHeaders implements HttpHeaders {
  final Map<String, List<String>> _values = {};

  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {
    _values[name.toLowerCase()] = [value.toString()];
  }

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {
    _values.putIfAbsent(name.toLowerCase(), () => []).add(value.toString());
  }

  @override
  void forEach(void Function(String name, List<String> values) f) {
    _values.forEach(f);
  }

  @override
  List<String>? operator [](String name) => _values[name.toLowerCase()];

  @override
  String? value(String name) {
    final v = _values[name.toLowerCase()];
    return (v == null || v.isEmpty) ? null : v.first;
  }

  @override
  void clear() => _values.clear();

  @override
  void remove(String name, Object value) =>
      _values.remove(name.toLowerCase())?.remove(value.toString());

  @override
  void removeAll(String name) => _values.remove(name.toLowerCase());

  @override
  void noFolding(String name) {}

  @override
  int contentLength = -1;

  @override
  ContentType? contentType;

  @override
  DateTime? date;

  @override
  DateTime? expires;

  @override
  String? host;

  @override
  DateTime? ifModifiedSince;

  @override
  int? port;

  @override
  late bool chunkedTransferEncoding;

  @override
  late bool persistentConnection;
}
