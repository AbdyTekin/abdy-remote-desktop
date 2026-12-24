import 'dart:async';
import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';

import '../platform/device_files.dart';
import 'remote_session.dart';

/// A transfer that ended without success. [code] comes from the protocol's `result` codes
/// or is `cancelled`, `connection_lost`, `timeout`, `changed` or a [DeviceFileException] code.
class TransferException implements Exception {
  const TransferException(this.code);

  final String code;

  @override
  String toString() => 'TransferException($code)';
}

/// Lets the user stop a running transfer.
class TransferCancellation {
  final Completer<void> _completer = Completer();

  bool get isCancelled => _completer.isCompleted;
  Future<void> get whenCancelled => _completer.future;

  void cancel() {
    if (!_completer.isCompleted) _completer.complete();
  }
}

/// The messages of the `file` channel, as [FileSending] and [FileReceiving] need them.
class FilePort {
  const FilePort({
    required this.send,
    required this.sendChunk,
    required this.messages,
    required this.chunks,
    required this.closed,
  });

  factory FilePort.of(RemoteSession session) => FilePort(
    send: session.sendFileMessage,
    sendChunk: session.sendFileChunk,
    messages: session.fileMessages,
    chunks: session.fileChunks,
    closed: session.ended,
  );

  final bool Function(FileMessage message) send;
  final Future<void> Function(FileChunk chunk) sendChunk;
  final Stream<FileMessage> messages;
  final Stream<FileChunk> chunks;
  final Future<void> closed;

  void sendOrThrow(FileMessage message) {
    if (!send(message)) throw const TransferException('connection_lost');
  }
}

/// How long nothing may happen. Longer than a reconnect may take, because the reliable
/// channel continues where it stopped.
const Duration kTransferPatience = Duration(seconds: 75);

/// Sends one file to the PC (FR-51).
class FileSending {
  FileSending({
    required this.port,
    required this.transfer,
    required this.file,
    required this.files,
    required this.onProgress,
    required this.cancellation,
    this.patience = kTransferPatience,
  });

  final FilePort port;

  /// Number of the transfer, unique within the session.
  final int transfer;
  final PickedFile file;
  final DeviceFiles files;
  final void Function(int bytes) onProgress;
  final TransferCancellation cancellation;
  final Duration patience;

  final Completer<void> _accepted = Completer();
  final Completer<FileResult> _result = Completer();
  Completer<void>? _roomInWindow;
  int _confirmed = 0;

  /// Returns the name under which the PC saved the file.
  Future<String> run() async {
    final subscription = port.messages.listen(_onMessage);
    // The PC may give up at any moment; the error is looked at where it matters.
    _accepted.future.ignore();
    _result.future.ignore();
    FileSource? source;
    try {
      port.sendOrThrow(FileOffer(transfer: transfer, name: _offerName, size: file.size));
      await _wait(_accepted.future);
      source = await files.openSource(file, chunkSize: kFileChunkSize);
      await _sendContent(source);
      final hash = await source.finish();
      source = null;
      port.sendOrThrow(FileDone(transfer: transfer, sha256: hash));
      final result = await _wait(_result.future);
      if (!result.isOk) throw TransferException(result.code);
      return result.savedName ?? file.name;
    } on TransferException {
      // The PC has already forgotten a transfer that it refused itself.
      if (!_result.isCompleted) port.send(FileCancel(transfer));
      rethrow;
    } on DeviceFileException catch (error) {
      port.send(FileCancel(transfer));
      throw TransferException(error.code);
    } on ProtocolException {
      throw const TransferException('connection_lost');
    } finally {
      await subscription.cancel();
      await source?.close();
    }
  }

  /// Names on Android may contain characters the protocol refuses as path separators.
  String get _offerName {
    final name = file.name.replaceAll(
      RegExp(r'[/\\:\x00-\x1f\x7f\u202a-\u202e\u2066-\u2069]'),
      '_',
    );
    return name.length > 200 ? name.substring(name.length - 200) : name;
  }

  Future<void> _sendContent(FileSource source) async {
    var sent = 0;
    while (true) {
      if (cancellation.isCancelled) throw const TransferException('cancelled');
      if (_result.isCompleted) throw TransferException((await _result.future).code);
      final data = await source.read();
      if (data.isEmpty) break;
      // The app that owns the file may still be writing it.
      if (sent + data.length > file.size) throw const TransferException('changed');
      while (sent + data.length - _confirmed > kFileWindow) {
        final room = _roomInWindow = Completer<void>();
        await _wait(room.future);
      }
      await port.sendChunk(FileChunk(transfer: transfer, offset: sent, data: data));
      sent += data.length;
    }
    if (sent != file.size) throw const TransferException('changed');
  }

  void _onMessage(FileMessage message) {
    switch (message) {
      case FileAccept(transfer: final n) when n == transfer:
        if (!_accepted.isCompleted) _accepted.complete();
      case FileProgress(transfer: final n, :final received) when n == transfer:
        if (received <= _confirmed || received > file.size) return;
        _confirmed = received;
        onProgress(received);
        final room = _roomInWindow;
        if (room != null && !room.isCompleted) room.complete();
      case FileResult(transfer: final n) when n == transfer && !_result.isCompleted:
        _result.complete(message);
        if (!_accepted.isCompleted) _accepted.completeError(TransferException(message.code));
      default:
        break;
    }
  }

  /// Waits for [future], but not longer than for the user, the connection or a refusal.
  Future<T> _wait<T>(Future<T> future) => _firstOf(
    future,
    cancellation: cancellation,
    closed: port.closed,
    refused: identical(future, _result.future) ? null : _result.future,
    patience: patience,
  );
}

/// Fetches one file from a shared folder of the PC (FR-52).
class FileReceiving {
  FileReceiving({
    required this.port,
    required this.path,
    required this.files,
    required this.onStart,
    required this.onProgress,
    required this.cancellation,
    this.patience = kTransferPatience,
  });

  /// Confirming every chunk would only cost traffic.
  static const int _progressStep = 256 * 1024;

  final FilePort port;

  /// Path on the PC: share, folders and file name, separated by `/`.
  final String path;
  final DeviceFiles files;

  /// Called with the name and size once the PC has found the file.
  final void Function(String name, int size) onStart;
  final void Function(int bytes) onProgress;
  final TransferCancellation cancellation;
  final Duration patience;

  final String _ref = newId();
  final Completer<FileOffer> _offered = Completer();
  final Completer<String> _done = Completer();
  final Completer<void> _failed = Completer();
  FileSink? _sink;
  int? _transfer;
  int _size = 0;
  int _received = 0;
  int _written = 0;
  int _reported = 0;
  Future<void> _writes = Future.value();

  Future<SavedFile> run() async {
    final messages = port.messages.listen(_onMessage);
    final chunks = port.chunks.listen(_onChunk);
    for (final future in [_offered.future, _done.future, _failed.future]) {
      future.ignore();
    }
    try {
      port.sendOrThrow(FileGet(ref: _ref, path: path));
      final offer = await _wait(_offered.future);
      // The PC is trusted to run commands, but not to choose where on the phone it writes.
      final name = sanitizeFileName(offer.name);
      _size = offer.size;
      onStart(name, offer.size);
      _sink = await files.createDownload(name);
      port.sendOrThrow(FileAccept(offer.transfer));
      final hash = await _wait(_done.future);
      await _writes;
      if (_failed.isCompleted) await _failed.future;
      if (_received != _size) throw const TransferException('bad_chunk');
      final sink = _sink!;
      _sink = null;
      final saved = await sink.finish(hash);
      if (saved == null) throw const TransferException('hash_mismatch');
      port.send(FileResult(transfer: offer.transfer, code: FileResult.okCode));
      return saved;
    } on TransferException catch (error) {
      _refuse(error.code == 'cancelled' ? 'declined' : error.code);
      rethrow;
    } on ProtocolException catch (error) {
      _refuse(error.code);
      throw TransferException(error.code);
    } on DeviceFileException {
      _refuse('write_failed');
      throw const TransferException('write_failed');
    } finally {
      await messages.cancel();
      await chunks.cancel();
      await _writes.catchError((Object _) {});
      await _sink?.abort();
    }
  }

  void _refuse(String code) {
    final transfer = _transfer;
    if (transfer != null) port.send(FileResult(transfer: transfer, code: code));
  }

  void _onMessage(FileMessage message) {
    switch (message) {
      case FileOffer(ref: final ref, :final transfer) when ref == _ref && !_offered.isCompleted:
        _transfer = transfer;
        _offered.complete(message);
      case FileGetFailed(ref: final ref, :final code) when ref == _ref:
        _fail(TransferException(code));
      case FileDone(:final transfer, :final sha256)
          when transfer == _transfer && !_done.isCompleted:
        _done.complete(sha256);
      case FileCancel(:final transfer) when transfer == _transfer:
        _fail(const TransferException('read_failed'));
      default:
        break;
    }
  }

  void _onChunk(FileChunk chunk) {
    final sink = _sink;
    if (chunk.transfer != _transfer || _failed.isCompleted) return;
    if (sink == null || chunk.offset != _received || _received + chunk.data.length > _size) {
      _fail(const TransferException('bad_chunk'));
      return;
    }
    _received += chunk.data.length;
    // The data is a view of a buffer that the plugin may reuse.
    final data = Uint8List.fromList(chunk.data);
    _writes = _writes
        .then((_) async {
          if (_failed.isCompleted) return;
          await sink.write(data);
          _written += data.length;
          onProgress(_written);
          if (_written - _reported >= _progressStep || _written == _size) {
            _reported = _written;
            port.send(FileProgress(transfer: chunk.transfer, received: _written));
          }
        })
        .catchError((Object _) => _fail(const TransferException('write_failed')));
  }

  void _fail(TransferException error) {
    if (!_failed.isCompleted) _failed.completeError(error);
  }

  Future<T> _wait<T>(Future<T> future) => _firstOf(
    future,
    cancellation: cancellation,
    closed: port.closed,
    refused: _failed.future,
    patience: patience,
    progress: () => _received,
  );
}

/// The first of: the awaited [future], a cancellation, a lost connection, a refusal, or
/// [patience] running out without any [progress].
Future<T> _firstOf<T>(
  Future<T> future, {
  required TransferCancellation cancellation,
  required Future<void> closed,
  required Future<Object?>? refused,
  required Duration patience,
  int Function()? progress,
}) {
  final result = Completer<T>();
  void fail(Object error) {
    if (!result.isCompleted) result.completeError(error);
  }

  var last = progress?.call();
  final timer = Timer.periodic(patience, (_) {
    final now = progress?.call();
    if (now == last) fail(const TransferException('timeout'));
    last = now;
  });
  unawaited(
    future.then((value) {
      if (!result.isCompleted) result.complete(value);
    }, onError: fail),
  );
  unawaited(cancellation.whenCancelled.then((_) => fail(const TransferException('cancelled'))));
  unawaited(closed.then((_) => fail(const TransferException('connection_lost'))));
  unawaited(
    refused?.then(
      (value) => fail(TransferException(value is FileResult ? value.code : 'declined')),
      onError: fail,
    ),
  );
  return result.future.whenComplete(timer.cancel);
}
