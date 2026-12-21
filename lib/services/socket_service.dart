import 'package:socket_io_client/socket_io_client.dart' as io;
import '../config/api_config.dart';

class SocketService {
  static io.Socket? _socket;
  static int _listeners = 0;

  static io.Socket get socket {
    _socket ??= _create();
    return _socket!;
  }

  static io.Socket _create() {
    final s = io.io(ApiConfig.serverUrl, {
      'transports': ['websocket'],
      'autoConnect': false,
    });
    s.connect();
    return s;
  }

  static void connect() {
    _listeners++;
    if (_socket != null && _socket!.connected) return;
    socket.connect();
  }

  static void disconnect() {
    _listeners--;
    if (_listeners <= 0 && _socket != null) {
      _socket!.disconnect();
      _socket!.dispose();
      _socket = null;
    }
  }
}
