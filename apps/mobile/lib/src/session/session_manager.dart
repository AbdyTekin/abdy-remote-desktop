import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';

import '../data/history_repository.dart';
import '../data/host_repository.dart';
import '../services/server_directory.dart';
import 'peer_link.dart';
import 'remote_session.dart';
import 'session_status.dart';

/// Shares one session per PC between the screens that need it (FR-40).
///
/// The host allows a single session, so the screen, the PC panel and file transfers can't
/// each open their own. Everybody holds a [SessionLease]; the session ends when the last
/// lease is released.
class SessionManager {
  SessionManager({
    required ServerDirectory directory,
    required HostRepository hosts,
    required HistoryRepository history,
    required PeerLinkFactory openLink,
    required SessionOptions Function() options,
    this.linger = const Duration(seconds: 6),
    this.timeouts = const SessionTimeouts(),
    this.scheduleFlush,
  }) : _directory = directory,
       _hosts = hosts,
       _history = history,
       _openLink = openLink,
       _options = options;

  final ServerDirectory _directory;
  final HostRepository _hosts;
  final HistoryRepository _history;
  final PeerLinkFactory _openLink;
  final SessionOptions Function() _options;

  /// A data session stays open for a moment, so that going from the panel to the files
  /// doesn't connect twice.
  final Duration linger;
  final SessionTimeouts timeouts;
  final void Function(void Function() flush)? scheduleFlush;
  final Map<String, _HostEntry> _entries = {};

  RemoteSession? sessionOf(String hostId) => _entries[hostId]?.current.value;

  Iterable<RemoteSession> get _running => _entries.values
      .map((entry) => entry.current.value)
      .nonNulls
      .where((s) => !s.status.value.isEnded);

  /// Asks for a session with [hostId]. An open screen session also serves [SessionMode.data].
  /// The other way round the data session is replaced, because the host decides at the start
  /// whether it captures the screen.
  SessionLease acquire(String hostId, SessionMode mode) {
    final entry = _entries.putIfAbsent(hostId, () => _HostEntry(hostId));
    entry.lingerTimer?.cancel();
    final lease = SessionLease._(this, entry, mode);
    entry.leases.add(lease);
    _ensure(entry);
    return lease;
  }

  void _ensure(_HostEntry entry) {
    final wanted = entry.wantedMode;
    if (wanted == null) return;
    final current = entry.current.value;
    final isRunning = current != null && !current.status.value.isEnded;
    if (isRunning && (current.mode == SessionMode.screen || wanted == SessionMode.data)) return;
    unawaited(_start(entry, wanted, replaced: isRunning ? current : null));
  }

  Future<void> _start(_HostEntry entry, SessionMode mode, {RemoteSession? replaced}) async {
    if (entry.isStarting) return;
    entry.isStarting = true;
    try {
      await replaced?.close();
      final host = await _hosts.byId(entry.hostId);
      if (host == null || entry.leases.isEmpty) return;
      final session = RemoteSession(
        hostId: host.id,
        mode: entry.wantedMode ?? mode,
        signaling: _directory.portFor(host.serverUrl),
        openLink: _openLink,
        options: _options(),
        timeouts: timeouts,
        scheduleFlush: scheduleFlush,
      );
      _follow(session);
      entry.current.value = session;
      unawaited(session.start());
    } finally {
      entry.isStarting = false;
    }
    // Somebody may have asked for the screen while the data session was being prepared.
    _ensureLater(entry);
  }

  void _ensureLater(_HostEntry entry) {
    final session = entry.current.value;
    if (session != null &&
        !session.status.value.isEnded &&
        session.mode == SessionMode.data &&
        entry.wantedMode == SessionMode.screen) {
      _ensure(entry);
    }
  }

  /// Stores what the PC reports, so the list has it while the PC is offline.
  void _follow(RemoteSession session) {
    DateTime? savedAt;
    void onTelemetry() {
      final latest = session.telemetry.value.lastOrNull;
      final now = DateTime.now();
      if (latest == null) return;
      if (savedAt != null && now.difference(savedAt!) < const Duration(seconds: 30)) return;
      savedAt = now;
      unawaited(_hosts.saveInfo(session.hostId, latest, now: now));
    }

    void onHostInfo() {
      final info = session.hostInfo.value;
      if (info != null) unawaited(_hosts.saveApps(session.hostId, info.apps));
    }

    session.telemetry.addListener(onTelemetry);
    session.hostInfo.addListener(onHostInfo);
    unawaited(
      session.ended.then((_) async {
        session.telemetry.removeListener(onTelemetry);
        session.hostInfo.removeListener(onHostInfo);
        final latest = session.telemetry.value.lastOrNull;
        if (latest != null) await _hosts.saveInfo(session.hostId, latest);
        final entry = session.toLogEntry();
        if (entry != null) await _history.addSession(entry);
      }),
    );
  }

  void _release(SessionLease lease) {
    final entry = lease._entry;
    if (!entry.leases.remove(lease) || entry.leases.isNotEmpty) return;
    final session = entry.current.value;
    if (session == null || session.mode == SessionMode.screen || linger == Duration.zero) {
      _close(entry);
    } else {
      entry.lingerTimer = Timer(linger, () => _close(entry));
    }
  }

  void _close(_HostEntry entry) {
    if (entry.leases.isNotEmpty) return;
    final session = entry.current.value;
    entry.current.value = null;
    unawaited(session?.close());
  }

  void onNetworkChanged() {
    for (final session in _running.toList()) {
      session.onNetworkChanged();
    }
  }

  Future<void> closeAll() async {
    for (final session in _running.toList()) {
      await session.close();
    }
  }
}

class _HostEntry {
  _HostEntry(this.hostId);

  final String hostId;
  final List<SessionLease> leases = [];
  final ValueNotifier<RemoteSession?> current = ValueNotifier(null);
  Timer? lingerTimer;
  bool isStarting = false;

  SessionMode? get wantedMode {
    if (leases.isEmpty) return null;
    return leases.any((lease) => lease.mode == SessionMode.screen)
        ? SessionMode.screen
        : SessionMode.data;
  }
}

/// The right to use the session with one PC.
class SessionLease {
  SessionLease._(this._manager, this._entry, this.mode);

  final SessionManager _manager;
  final _HostEntry _entry;
  final SessionMode mode;

  String get hostId => _entry.hostId;

  /// The session behind the lease. It changes when the session is replaced or restarted.
  ValueListenable<RemoteSession?> get current => _entry.current;

  /// Starts again after the session has ended.
  void retry() => _manager._ensure(_entry);

  /// Waits until messages can be sent. Throws a [SessionException].
  Future<RemoteSession> usable() async {
    while (true) {
      final session = await _latest();
      try {
        await session.usable;
        if (!session.status.value.isEnded) return session;
      } on SessionException {
        // A session that was replaced on this phone isn't a failure; its successor counts.
        if (identical(_entry.current.value, session) && !_entry.isStarting) rethrow;
      }
    }
  }

  /// The running session. One that was usable earlier may have ended since; [SessionManager]
  /// has then begun to replace it, and only the new one is of any use.
  Future<RemoteSession> _latest() async {
    final session = _entry.current.value;
    if (session == null || _entry.isStarting) return _next();
    final status = session.status.value;
    if (status.isEnded) throw SessionException(status.problem ?? SessionProblem.connectionLost);
    return session;
  }

  Future<RemoteSession> _next() {
    final completer = Completer<RemoteSession>();
    final before = _entry.current.value;
    void check() {
      final session = _entry.current.value;
      if (session == null || identical(session, before) || completer.isCompleted) return;
      _entry.current.removeListener(check);
      completer.complete(session);
    }

    _entry.current.addListener(check);
    return completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () {
        _entry.current.removeListener(check);
        throw const SessionException(SessionProblem.connectionLost);
      },
    );
  }

  void release() => _manager._release(this);
}
