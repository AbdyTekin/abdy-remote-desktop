import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';

import '../core/host_config.dart';
import 'send_worker.dart';

/// Sends shared files to the phone during one session (FR-52).
class FileSender {
  FileSender({
    required bool Function(FileMessage message) send,
    required Future<void> Function(FileChunk chunk) sendChunk,
    required List<SharedFolder> Function() shares,
  }) : _send = send,
       _sendChunk = sendChunk,
       _shares = shares;

  static const int maxActive = 3;

  final bool Function(FileMessage message) _send;
  final Future<void> Function(FileChunk chunk) _sendChunk;
  final List<SharedFolder> Function() _shares;
  final Map<int, _Outgoing> _active = {};
  int _nextTransfer = 1;
  bool _closed = false;

  bool get isIdle => _active.isEmpty;

  Future<void> onGet(FileGet request) async {
    if (_closed) return;
    if (_active.length >= maxActive) {
      _send(FileGetFailed(ref: request.ref, code: 'busy'));
      return;
    }
    final file = _Outgoing(_nextTransfer++, request.ref);
    _active[file.transfer] = file;
    final worker = await SendWorker.start(
      shares: _shares(),
      path: request.path,
      onEvent: (event) => _onEvent(file, event),
    );
    file.worker = worker;
    // The session may have ended while the isolate was starting.
    if (_active[file.transfer] != file) await worker.stop();
  }

  void onAccept(FileAccept accept) => _active[accept.transfer]?.worker?.allowUntil(kFileWindow);

  void onProgress(FileProgress progress) =>
      _active[progress.transfer]?.worker?.allowUntil(progress.received + kFileWindow);

  /// The receiver's last word, also when it gave up in the middle.
  void onResult(FileResult result) => _stop(_active.remove(result.transfer));

  void close() {
    _closed = true;
    _active.values.forEach(_stop);
    _active.clear();
  }

  void _onEvent(_Outgoing file, SendEvent event) {
    if (_active[file.transfer] != file) return;
    switch (event) {
      case SendReady(:final name, :final size):
        file.offered = true;
        _send(FileOffer(transfer: file.transfer, name: name, size: size, ref: file.ref));
      case SendData(:final offset, :final data):
        file.queue = file.queue
            .then((_) async {
              if (_active[file.transfer] != file) return;
              await _sendChunk(FileChunk(transfer: file.transfer, offset: offset, data: data));
            })
            .catchError((Object _) => _abort(file));
      case SendFinished(:final sha256):
        // The hash must not overtake the last chunk.
        file.queue = file.queue.then((_) {
          if (_active[file.transfer] == file) {
            _send(FileDone(transfer: file.transfer, sha256: sha256));
          }
        });
      case SendFailed(:final code):
        _active.remove(file.transfer);
        _send(file.offered ? FileCancel(file.transfer) : FileGetFailed(ref: file.ref, code: code));
    }
  }

  void _abort(_Outgoing file) {
    _active.remove(file.transfer);
    _stop(file);
  }

  void _stop(_Outgoing? file) => unawaited(file?.worker?.stop());
}

class _Outgoing {
  _Outgoing(this.transfer, this.ref);

  final int transfer;
  final String ref;
  SendWorker? worker;
  bool offered = false;
  Future<void> queue = Future.value();
}
