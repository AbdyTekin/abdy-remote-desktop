import 'dart:async';
import 'dart:io';

import '../hub/device_session.dart';

class SocketLink implements DeviceLink {
  SocketLink(this._socket);

  final WebSocket _socket;
  bool _closing = false;

  @override
  bool get isOpen => !_closing && _socket.readyState == WebSocket.open;

  @override
  void send(String frame) {
    if (isOpen) _socket.add(frame);
  }

  @override
  void close(int code, String reason) {
    if (_closing) return;
    _closing = true;
    // Not awaited: the peer may be gone, and dart:io gives up by itself after a while.
    unawaited(_socket.close(code, reason).then((_) {}, onError: (Object _) {}));
  }
}
