import 'dart:async';
import 'dart:math';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';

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

  /// Isolates that were told to stop but still exist. They count as active, so a phone
  /// can't collect them by asking and cancelling quickly.
  int _closing = 0;
  int _nextTransfer = 1;
  bool _closed = false;

  bool get isIdle => _active.isEmpty;

  /// Isolates that exist right now.
  @visibleForTesting
  int get workerCount => _active.length + _closing;

  Future<void> onGet(FileGet request) async {
    if (_closed) return;
    if (workerCount >= maxActive) {
      _send(FileGetFailed(ref: request.ref, code: 'busy'));
      return;
    }
    final file = _Outgoing(_nextTransfer++, request.ref);
    _active[file.transfer] = file;
    file.starting = SendWorker.start(
      shares: _shares(),
      path: request.path,
      onEvent: (event) => _onEvent(file, event),
    );
    file.worker = await file.starting;
  }

  void onAccept(FileAccept accept) => _allow(_active[accept.transfer], confirmed: 0);

  void onProgress(FileProgress progress) =>
      _allow(_active[progress.transfer], confirmed: progress.received);

  /// Opens the window behind [confirmed]. Nobody can have received more than was sent; a
  /// larger number would make the worker read the whole file into memory.
  void _allow(_Outgoing? file, {required int confirmed}) {
    if (file == null) return;
    final limit = min(confirmed, file.sent) + kFileWindow;
    if (limit <= file.allowed) return;
    file.allowed = limit;
    file.worker?.allowUntil(limit);
  }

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
              // Counted first: the confirmation can arrive before this call returns.
              file.sent = offset + data.length;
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
        _abort(file);
        _send(file.offered ? FileCancel(file.transfer) : FileGetFailed(ref: file.ref, code: code));
    }
  }

  void _abort(_Outgoing file) {
    _active.remove(file.transfer);
    _stop(file);
  }

  void _stop(_Outgoing? file) {
    if (file == null) return;
    _closing++;
    unawaited(file.starting.then((worker) => worker.stop()).whenComplete(() => _closing--));
  }
}

class _Outgoing {
  _Outgoing(this.transfer, this.ref);

  final int transfer;
  final String ref;
  late final Future<SendWorker> starting;
  SendWorker? worker;
  bool offered = false;

  /// Bytes handed to the connection, and the position up to which the worker may read.
  int sent = 0;
  int allowed = 0;
  Future<void> queue = Future.value();
}
