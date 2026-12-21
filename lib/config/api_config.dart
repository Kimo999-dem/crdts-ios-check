import 'package:flutter_dotenv/flutter_dotenv.dart';

class ApiConfig {
  /// Production API root (no trailing slash), used as the default when
  /// `API_BASE_URL` is absent OR blank.
  ///
  /// `dotenv.env['API_BASE_URL'] ?? _default` is NOT enough on its own:
  /// a line like `API_BASE_URL=` in .env yields an empty string, not null,
  /// so `??` would not fire and every request would be built from "".
  static const String _defaultBaseUrl = 'https://crdts.app/api';

  static String get _rawBaseUrl {
    final v = dotenv.env['API_BASE_URL'];
    if (v == null) return _defaultBaseUrl;
    final trimmed = v.trim();
    return trimmed.isEmpty ? _defaultBaseUrl : trimmed;
  }

  /// Normalised to exactly one trailing slash-free path so that
  /// `'${baseUrl}/orders'` never produces a double slash.
  static String get baseUrl {
    var b = _rawBaseUrl;
    while (b.endsWith('/')) {
      b = b.substring(0, b.length - 1);
    }
    return b;
  }

  static String get serverUrl {
    final url = baseUrl;
    if (url.endsWith('/api')) return url.substring(0, url.length - 4);
    if (url.endsWith('/api/')) return url.substring(0, url.length - 5);
    return url;
  }

  static String get googleMapsApiKey => dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
  static String get googleClientId => dotenv.env['GOOGLE_CLIENT_ID'] ?? '';

  static bool _isPrivateLocal(String host) {
    if (host == 'localhost' || host == '127.0.0.1') return true;
    if (host.startsWith('192.168.')) return true;
    if (host.startsWith('10.')) return true;
    if (host.startsWith('172.')) {
      final parts = host.split('.');
      final second = parts.length > 1 ? int.tryParse(parts[1]) : null;
      if (second != null && second >= 16 && second <= 31) return true;
    }
    return false;
  }

  static String assetUrl(String path) {
    if (path.startsWith('http://') || path.startsWith('https://')) {
      try {
        final configured = Uri.parse(serverUrl);
        final stored = Uri.parse(path);
        if (_isPrivateLocal(stored.host) &&
            (stored.host != configured.host ||
                stored.port != configured.port)) {
          final port =
              (configured.hasPort &&
                  configured.port != 80 &&
                  configured.port != 443)
              ? ':${configured.port}'
              : '';
          return '${configured.scheme}://${configured.host}$port${stored.path}${stored.query.isEmpty ? '' : '?${stored.query}'}';
        }
        return path;
      } catch (_) {
        return path;
      }
    }
    return '$serverUrl$path';
  }
}
