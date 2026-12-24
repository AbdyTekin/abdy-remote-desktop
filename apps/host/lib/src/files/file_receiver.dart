import 'dart:async';
import 'dart:collection';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';

import 'receive_worker.dart';

/// Receives the files a phone sends during one session (FR-51).
class FileReceiver {
  FileReceiver({
    required bool Function(FileMessage message) send,
    required String Function() targetFolder,
    this.onFilesSaved,
  }) : _send = send,
       _targetFolder = targetFolder;

  static const int maxActive = 3;
  static const int _maxQueued = 500;

  /// Sending a confirmation for every chunk would only cost traffic.
  static const int _progressStep = 256 * 1024;

  final bool Function(FileMessage message) _send;
  final String Function() _targetFolder;

  /// Called with the saved names once nothing is being transferred any more.
  final void Function(List<String> names)? onFilesSaved;

  final Map<int, _Incoming> _active = {};
  final Queue<FileOffer> _queue = Queue();
  final List<String> _saved = [];

  /// Workers that are still deleting their partial file.
  final Set<Future<void>> _cleanups = {};
  bool _closed = false;

  bool get isIdle => _active.isEmpty && _queue.isEmpty;

  /// Isolates that exist right now.
  @visibleForTesting
  int get workerCount => _active.length + _cleanups.length;

  void onOffer(FileOffer offer) {
    // A repeated number is ignored without an answer, which would be taken for the first.
    if (_closed ||
        _active.containsKey(offer.transfer) ||
        _queue.any((waiting) => waiting.transfer == offer.transfer)) {
      return;
    }
    if (_queue.length >= _maxQueued) {
      _send(FileResult(transfer: offer.transfer, code: 'declined'));
      return;
    }
    _queue.add(offer);
    _startNext();
  }

  void onChunk(FileChunk chunk) {
    final file = _active[chunk.transfer];
    // Chunks may still arrive after a transfer failed; they are dropped.
    if (file == null) return;
    if (!file.ready) return _finish(file, 'bad_chunk');
    file.unwritten += chunk.data.length;
    if (file.unwritten > kFileWindow + kFileChunkSize) {
      // The sender ignores the window and would fill the memory.
      return _finish(file, 'bad_chunk');
    }
    file.worker?.write(chunk.offset, chunk.data);
  }

  void onDone(FileDone done) {
    final file = _active[done.transfer];
    if (file == null) return;
    if (!file.ready) return _finish(file, 'bad_chunk');
    file.worker?.finish(done.sha256);
  }

  void onCancel(FileCancel cancel) {
    _queue.removeWhere((offer) => offer.transfer == cancel.transfer);
    final file = _active[cancel.transfer];
    if (file != null) _remove(file);
  }

  /// Ends every transfer and deletes the partial files.
  Future<void> close() async {
    _closed = true;
    _queue.clear();
    _active.values.forEach(_discard);
    _active.clear();
    await Future.wait(_cleanups);
    _reportSaved();
  }

  void _startNext() {
    // Workers that are still cleaning up count too, so refused offers can't pile them up.
    while (!_closed && workerCount < maxActive && _queue.isNotEmpty) {
      final offer = _queue.removeFirst();
      final file = _Incoming(offer);
      _active[offer.transfer] = file;
      file.starting = _start(file);
    }
  }

  Future<void> _start(_Incoming file) async {
    file.worker = await ReceiveWorker.start(
      folder: _targetFolder(),
      name: file.offer.name,
      size: file.offer.size,
      onEvent: (event) => _onEvent(file, event),
    );
  }

  void _onEvent(_Incoming file, ReceiveEvent event) {
    if (!identical(_active[file.offer.transfer], file)) return;
    switch (event) {
      case ReceiveReady():
        file.ready = true;
        _send(FileAccept(file.offer.transfer));
      case ReceiveProgress(:final received):
        file.unwritten -= received - file.written;
        file.written = received;
        if (received - file.confirmed >= _progressStep || received == file.offer.size) {
          file.confirmed = received;
          _send(FileProgress(transfer: file.offer.transfer, received: received));
        }
      case ReceiveFinished(:final savedName):
        _saved.add(savedName);
        _finish(file, FileResult.okCode, savedName: savedName);
      case ReceiveFailed(:final code):
        _finish(file, code);
    }
  }

  void _finish(_Incoming file, String code, {String? savedName}) {
    _send(FileResult(transfer: file.offer.transfer, code: code, savedName: savedName));
    _remove(file);
  }

  void _remove(_Incoming file) {
    _active.remove(file.offer.transfer);
    _discard(file);
    _startNext();
    if (isIdle) _reportSaved();
  }

  void _discard(_Incoming file) {
    late final Future<void> cleanup;
    cleanup = file.discard().whenComplete(() {
      _cleanups.remove(cleanup);
      _startNext();
    });
    _cleanups.add(cleanup);
  }

  void _reportSaved() {
    if (_saved.isEmpty) return;
    onFilesSaved?.call(List.of(_saved));
    _saved.clear();
  }
}

class _Incoming {
  _Incoming(this.offer);

  final FileOffer offer;
  ReceiveWorker? worker;
  Future<void>? starting;
  bool ready = false;
  int unwritten = 0;
  int written = 0;
  int confirmed = 0;

  /// The worker may still be starting; it must not be left behind.
  Future<void> discard() async {
    await starting;
    await worker?.discard();
  }
}
