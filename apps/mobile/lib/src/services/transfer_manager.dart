import 'dart:async';
import 'dart:collection';

import 'package:ard_protocol/ard_protocol.dart' show SessionMode, kMaxFileSize, newId;
import 'package:flutter/foundation.dart';

import '../data/history_repository.dart';
import '../data/tables.dart';
import '../platform/device_files.dart';
import '../platform/system_bridge.dart';
import '../session/file_channel.dart';
import '../session/remote_session.dart';
import '../session/session_manager.dart';

/// A transfer that is waiting or running.
class ActiveTransfer {
  const ActiveTransfer({
    required this.id,
    required this.hostId,
    required this.direction,
    required this.name,
    required this.size,
    this.bytes = 0,
    this.isRunning = false,
  });

  final String id;
  final String hostId;
  final TransferDirection direction;
  final String name;
  final int size;
  final int bytes;
  final bool isRunning;

  double get progress => size == 0 ? (isRunning ? 1 : 0) : bytes / size;

  ActiveTransfer copyWith({String? name, int? size, int? bytes, bool? isRunning}) => ActiveTransfer(
    id: id,
    hostId: hostId,
    direction: direction,
    name: name ?? this.name,
    size: size ?? this.size,
    bytes: bytes ?? this.bytes,
    isRunning: isRunning ?? this.isRunning,
  );
}

/// Texts of the notification, in the user's language.
abstract interface class TransferTexts {
  String title(ActiveTransfer transfer, int remaining);
  String progress(ActiveTransfer transfer);
  String doneTitle({required int succeeded, required int failed});
  String doneText({required int succeeded, required int failed});
}

/// Copies files one after another and keeps going while the app is in the background
/// (FR-51, FR-52).
class TransferManager {
  TransferManager({
    required SessionManager sessions,
    required DeviceFiles files,
    required SystemBridge system,
    required HistoryRepository history,
    required TransferTexts Function() texts,
    this.patience = kTransferPatience,
  }) : _sessions = sessions,
       _files = files,
       _system = system,
       _history = history,
       _texts = texts {
    _cancelSubscription = _system.transferCancelled.listen((_) => cancelAll());
  }

  static const Duration _notifyInterval = Duration(milliseconds: 500);

  final SessionManager _sessions;
  final DeviceFiles _files;
  final SystemBridge _system;
  final HistoryRepository _history;
  final TransferTexts Function() _texts;
  final Duration patience;
  late final StreamSubscription<void> _cancelSubscription;

  final ValueNotifier<List<ActiveTransfer>> active = ValueNotifier(const []);
  final Queue<_Job> _queue = Queue();
  _Job? _current;
  bool _isRunning = false;
  int _nextNumber = 1;
  int _succeeded = 0;
  int _failed = 0;
  DateTime? _lastNotice;
  bool _serviceStarted = false;

  /// Why a file of this [size] can't be transferred, or null if it can.
  static String? sizeProblem(int size) => size < 0
      ? 'size_unknown'
      : size > kMaxFileSize
      ? 'too_large'
      : null;

  Future<void> send(String hostId, List<PickedFile> files) async {
    for (final file in files) {
      await _add(
        _Job(
          transfer: ActiveTransfer(
            id: newId(),
            hostId: hostId,
            direction: TransferDirection.send,
            name: file.name,
            size: file.size,
          ),
          file: file,
        ),
      );
    }
    _startQueue();
  }

  Future<void> receive(
    String hostId, {
    required String path,
    required String name,
    int size = 0,
  }) async {
    await _add(
      _Job(
        transfer: ActiveTransfer(
          id: newId(),
          hostId: hostId,
          direction: TransferDirection.receive,
          name: name,
          size: size,
        ),
        path: path,
      ),
    );
    _startQueue();
  }

  Future<void> _add(_Job job) async {
    final transfer = job.transfer;
    await _history.addTransfer(
      id: transfer.id,
      hostId: transfer.hostId,
      direction: transfer.direction,
      name: transfer.name,
      size: transfer.size,
    );
    _queue.add(job);
    _publish();
  }

  void cancel(String id) {
    if (_current?.transfer.id == id) _current!.cancellation.cancel();
    final waiting = _queue.where((job) => job.transfer.id == id).toList();
    for (final job in waiting) {
      _queue.remove(job);
      unawaited(_history.updateTransfer(id, state: TransferState.cancelled));
    }
    _publish();
  }

  void cancelAll() {
    for (final transfer in [...active.value]) {
      cancel(transfer.id);
    }
  }

  void _publish() => active.value = [?_current?.transfer, for (final job in _queue) job.transfer];

  void _startQueue() {
    if (_isRunning || _queue.isEmpty) return;
    _isRunning = true;
    unawaited(_run().whenComplete(() => _isRunning = false));
  }

  Future<void> _run() async {
    _succeeded = _failed = 0;
    while (_queue.isNotEmpty) {
      final job = _current = _queue.removeFirst();
      _publish();
      await _notify(job.transfer, force: true);
      try {
        await _runJob(job);
        _succeeded++;
      } on TransferException catch (error) {
        final cancelled = job.cancellation.isCancelled;
        if (!cancelled) _failed++;
        await _history.updateTransfer(
          job.transfer.id,
          state: cancelled ? TransferState.cancelled : TransferState.failed,
          code: cancelled ? null : error.code,
        );
      }
      _current = null;
      _publish();
    }
    await _finishNotification();
  }

  Future<void> _runJob(_Job job) async {
    // The PC would refuse such an offer without being able to say why.
    if (sizeProblem(job.transfer.size) case final code?) throw TransferException(code);
    final lease = _sessions.acquire(job.transfer.hostId, SessionMode.data);
    try {
      final RemoteSession session;
      try {
        session = await Future.any([
          lease.usable(),
          job.cancellation.whenCancelled.then<RemoteSession>(
            (_) => throw const TransferException('cancelled'),
          ),
        ]);
      } on SessionException catch (error) {
        throw TransferException(error.problem.name);
      }
      _update(job, job.transfer.copyWith(isRunning: true));
      await _history.updateTransfer(job.transfer.id, state: TransferState.running);
      final port = FilePort.of(session);
      final path = job.path;
      if (path != null) {
        final saved = await FileReceiving(
          port: port,
          path: path,
          files: _files,
          cancellation: job.cancellation,
          patience: patience,
          onStart: (name, size) => _update(job, job.transfer.copyWith(name: name, size: size)),
          onProgress: (bytes) => _onProgress(job, bytes),
        ).run();
        await _history.updateTransfer(
          job.transfer.id,
          state: TransferState.done,
          name: saved.name,
          size: job.transfer.size,
          savedUri: saved.uri,
        );
      } else {
        final savedName = await FileSending(
          port: port,
          transfer: _nextNumber++,
          file: job.file!,
          files: _files,
          cancellation: job.cancellation,
          patience: patience,
          onProgress: (bytes) => _onProgress(job, bytes),
        ).run();
        await _history.updateTransfer(job.transfer.id, state: TransferState.done, name: savedName);
      }
    } finally {
      lease.release();
    }
  }

  void _onProgress(_Job job, int bytes) {
    _update(job, job.transfer.copyWith(bytes: bytes));
    unawaited(_notify(job.transfer));
  }

  void _update(_Job job, ActiveTransfer transfer) {
    job.transfer = transfer;
    if (identical(job, _current)) _publish();
  }

  Future<void> _notify(ActiveTransfer transfer, {bool force = false}) async {
    final now = DateTime.now();
    final last = _lastNotice;
    if (!force && last != null && now.difference(last) < _notifyInterval) return;
    _lastNotice = now;
    final start = !_serviceStarted;
    _serviceStarted = true;
    if (start) await _system.requestNotifications();
    final texts = _texts();
    await _system.showTransfer(
      title: texts.title(transfer, _queue.length),
      text: texts.progress(transfer),
      progress: transfer.isRunning ? (transfer.progress * 100).round() : -1,
      start: start,
    );
  }

  Future<void> _finishNotification() async {
    _serviceStarted = false;
    final texts = _texts();
    final hasNews = _succeeded + _failed > 0;
    await _system.stopTransfer(
      doneTitle: hasNews ? texts.doneTitle(succeeded: _succeeded, failed: _failed) : null,
      doneText: hasNews ? texts.doneText(succeeded: _succeeded, failed: _failed) : null,
    );
    // Files added while the last notification was being shown.
    if (_queue.isNotEmpty) await _run();
  }

  Future<void> dispose() async {
    await _cancelSubscription.cancel();
    cancelAll();
  }
}

class _Job {
  _Job({required this.transfer, this.file, this.path});

  ActiveTransfer transfer;

  /// Set when sending.
  final PickedFile? file;

  /// Set when receiving.
  final String? path;
  final TransferCancellation cancellation = TransferCancellation();
}
