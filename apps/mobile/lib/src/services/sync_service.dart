import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart' show ProtocolException;

import '../data/history_repository.dart';
import '../data/host_repository.dart';
import '../data/settings_repository.dart';
import '../data/synced_repository.dart';
import 'api_client.dart';
import 'server_directory.dart';

/// Backs up macros, shortcut bars and the session history (FR-62, FR-63).
///
/// Runs whenever a server comes online and shortly after a local change. Everything that
/// can't be sent stays in the database, so being offline needs no special handling.
class SyncService {
  SyncService({
    required ServerDirectory directory,
    required HostRepository hosts,
    required SyncedRepository records,
    required HistoryRepository history,
    required SettingsRepository settings,
    required ServerApi Function(Uri server) apiFor,
    this.delay = const Duration(seconds: 2),
  }) : _directory = directory,
       _hosts = hosts,
       _records = records,
       _history = history,
       _settings = settings,
       _apiFor = apiFor;

  static const int _pageSize = 100;

  final ServerDirectory _directory;
  final HostRepository _hosts;
  final SyncedRepository _records;
  final HistoryRepository _history;
  final SettingsRepository _settings;
  final ServerApi Function(Uri server) _apiFor;

  /// Waits for the user to finish typing instead of uploading every letter of a name.
  final Duration delay;

  final List<StreamSubscription<Object?>> _subscriptions = [];
  final Map<String, Future<void>> _running = {};
  Timer? _timer;

  void start() {
    _subscriptions
      ..add(_directory.onlineServers.listen((server) => unawaited(syncServer(server))))
      ..add(
        _records.watchPendingCount().listen((count) {
          if (count > 0) requestSync();
        }),
      );
  }

  void requestSync() {
    _timer?.cancel();
    _timer = Timer(delay, () {
      for (final server in _directory.state.servers.keys) {
        if (_directory.state.isServerOnline(server)) unawaited(syncServer(server));
      }
    });
  }

  /// Forgets the position on [server], so that the next run fetches everything. Needed after
  /// pairing: records of the new PC can be older than what this phone has already seen.
  Future<void> restart(Uri server) => _settings.write(_cursorKey(server.toString()), null);

  static String _cursorKey(String server) => 'syncCursor $server';

  /// Runs for one server never overlap; a second request waits for the first.
  Future<void> syncServer(String server) {
    final next = (_running[server] ?? Future<void>.value()).then((_) => _sync(server));
    _running[server] = next;
    return next;
  }

  Future<void> _sync(String server) async {
    final hostIds = [
      for (final host in await _hosts.all())
        if (host.server == server && !host.revoked) host.id,
    ];
    if (hostIds.isEmpty) return;
    final api = _apiFor(Uri.parse(server));
    try {
      await _push(api, hostIds);
      await _pull(api, server);
      await _uploadSessions(api, hostIds);
    } on ApiException {
      return; // Tried again with the next connection or change.
    } on ProtocolException {
      return; // An answer of a newer server; retrying at once wouldn't help.
    }
  }

  Future<void> _push(ServerApi api, List<String> hostIds) async {
    while (true) {
      final items = await _records.pending(hostIds, limit: _pageSize);
      if (items.isEmpty) return;
      // Refused items are older than the server's version, which the following pull brings.
      // The position it returns is not used: it would skip changes made by other phones.
      await api.pushChanges(items);
      await _records.confirm(items);
      if (items.length < _pageSize) return;
    }
  }

  Future<void> _pull(ServerApi api, String server) async {
    final key = _cursorKey(server);
    var cursor = int.tryParse(await _settings.read(key) ?? '') ?? 0;
    while (true) {
      final page = await api.pullChanges(cursor);
      await _records.applyRemote(page.items);
      // Written after the records: a crash in between only repeats harmless work.
      await _settings.write(key, '${page.cursor}');
      if (!page.hasMore || page.cursor == cursor) return;
      cursor = page.cursor;
    }
  }

  Future<void> _uploadSessions(ServerApi api, List<String> hostIds) async {
    for (final entry in await _history.sessionsToUpload(hostIds)) {
      await api.addSession(entry);
      await _history.markUploaded(entry.id);
    }
  }

  Future<void> dispose() async {
    _timer?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
  }
}
