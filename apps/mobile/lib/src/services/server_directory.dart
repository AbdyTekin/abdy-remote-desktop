import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';

import '../data/database.dart';
import '../data/host_repository.dart';
import 'signaling_port.dart';

/// Live state of all servers and computers, as the home screen shows it.
class DirectoryState {
  const DirectoryState({this.servers = const {}, this.peers = const {}});

  /// Connection state by server address.
  final Map<String, SignalingStatus> servers;

  /// Last presence by device ID. Empty until the server has answered once.
  final Map<String, PeerPresence> peers;

  bool isServerOnline(String server) => servers[server] == SignalingStatus.online;

  /// Null while the state is unknown because the server can't be reached.
  bool? isHostOnline(HostRow host) =>
      isServerOnline(host.server) ? peers[host.id]?.online ?? false : null;
}

/// Keeps one connection per server and follows the paired computers (FR-03).
///
/// Presence is written to the database as it arrives, so that the list has something to
/// show the next time it opens without a network.
class ServerDirectory {
  ServerDirectory({
    required this.identity,
    required this.deviceName,
    required HostRepository hosts,
    required SignalingFactory connect,
  }) : _hosts = hosts,
       _connect = connect;

  final DeviceIdentity identity;
  final String deviceName;
  final HostRepository _hosts;
  final SignalingFactory _connect;

  final Map<String, SignalingPort> _ports = {};
  final Map<String, List<StreamSubscription<Object?>>> _subscriptions = {};
  final Map<String, DevicePublicKey> _keys = {};
  final StreamController<DirectoryState> _states = StreamController.broadcast();
  final StreamController<String> _onlineServers = StreamController.broadcast();
  StreamSubscription<List<HostRow>>? _hostSubscription;
  DirectoryState _state = const DirectoryState();
  Set<String> _wanted = {};

  DirectoryState get state => _state;
  Stream<DirectoryState> get states => _states.stream;

  /// Address of each server that has just accepted the phone.
  Stream<String> get onlineServers => _onlineServers.stream;

  void start() {
    _hostSubscription ??= _hosts.watchAll().listen(_onHosts);
  }

  void _onHosts(List<HostRow> hosts) {
    _keys
      ..clear()
      ..addAll({
        for (final host in hosts)
          if (!host.revoked) host.id: host.key,
      });
    _wanted = {for (final host in hosts) host.server};
    for (final server in _wanted) {
      portFor(Uri.parse(server));
    }
    for (final server in _ports.keys.toList()) {
      if (!_wanted.contains(server) && !_pairingWith.contains(server)) unawaited(_close(server));
    }
  }

  final Set<String> _pairingWith = {};

  /// The connection to [server], opened on first use.
  SignalingPort portFor(Uri server) {
    final address = server.toString();
    return _ports.putIfAbsent(address, () {
      final port = _connect(
        identity: identity,
        server: server,
        deviceName: deviceName,
        keyFor: (id) => _keys[id],
      );
      _subscriptions[address] = [
        port.statuses.listen((status) => _onStatus(address, status)),
        port.presence.listen((update) => unawaited(_onPresence(address, update))),
        port.revocations.listen((id) => unawaited(_onRevocation(address, id))),
      ];
      port.start();
      _setStatus(address, port.status);
      return port;
    });
  }

  /// Like [portFor], but keeps the connection although no computer uses it yet. Must be
  /// followed by [endPairing].
  SignalingPort beginPairing(Uri server) {
    _pairingWith.add(server.toString());
    return portFor(server);
  }

  /// Closes the connection again if pairing didn't add a computer to it.
  void endPairing(Uri server) {
    final address = server.toString();
    _pairingWith.remove(address);
    if (!_wanted.contains(address)) unawaited(_close(address));
  }

  /// Stores a freshly paired computer. Its key is trusted before the database answers,
  /// because the server announces the new pairing right away.
  Future<void> addPaired({
    required DevicePublicKey key,
    required Uri server,
    required String name,
  }) async {
    _keys[key.deviceId] = key;
    _wanted = {..._wanted, server.toString()};
    await _hosts.addPaired(key: key, server: server, name: name);
    // The announcement may have come while there was no row to write it to.
    final presence = _state.peers[key.deviceId];
    if (presence != null) await _hosts.savePresence(presence);
  }

  void retry() {
    for (final port in _ports.values) {
      port.retryNow();
    }
  }

  /// Replaces every connection, because one that looks alive may be dead: after a change of
  /// network, or after Android has frozen the app in the background.
  ///
  /// A server that is part of a pairing is left out. The answer of the PC would be lost with
  /// the connection, and pings notice within seconds if it really is dead.
  Future<void> reconnect() async {
    for (final MapEntry(:key, :value) in _ports.entries.toList()) {
      _pairingWith.contains(key) ? value.retryNow() : await value.reconnect();
    }
  }

  void _onStatus(String server, SignalingStatus status) {
    _setStatus(server, status);
    if (status == SignalingStatus.online) _onlineServers.add(server);
  }

  void _setStatus(String server, SignalingStatus status) =>
      _emit(DirectoryState(servers: {..._state.servers, server: status}, peers: _state.peers));

  Future<void> _onPresence(String server, PresenceUpdate update) async {
    final servers = await _serverOfHosts();
    final hosts = [
      for (final peer in update.peers)
        // Unknown ones are kept: the announcement can arrive before the pairing is stored.
        if (peer.kind == DeviceKind.host && (servers[peer.deviceId] ?? server) == server) peer,
    ];
    _emit(
      DirectoryState(
        servers: _state.servers,
        peers: {..._state.peers, for (final peer in hosts) peer.deviceId: peer},
      ),
    );
    for (final peer in hosts) {
      await _hosts.savePresence(peer);
    }
    if (!update.full) return;
    // The complete list also tells which pairings ended while the phone was away.
    final paired = {for (final peer in hosts) peer.deviceId};
    for (final host in await _hosts.all()) {
      if (host.server == server && !host.revoked && !paired.contains(host.id)) {
        await _onRevoked(host.id);
      }
    }
  }

  /// A server only speaks for the computers that were paired through it. Another one, added
  /// for a second computer, must not be able to cut them off.
  Future<void> _onRevocation(String server, String hostId) async {
    if ((await _serverOfHosts())[hostId] == server) await _onRevoked(hostId);
  }

  Future<Map<String, String>> _serverOfHosts() async => {
    for (final host in await _hosts.all()) host.id: host.server,
  };

  Future<void> _onRevoked(String hostId) async {
    _keys.remove(hostId);
    _emit(DirectoryState(servers: _state.servers, peers: {..._state.peers}..remove(hostId)));
    await _hosts.markRevoked(hostId);
  }

  void _emit(DirectoryState state) {
    _state = state;
    if (!_states.isClosed) _states.add(state);
  }

  Future<void> _close(String server) async {
    final port = _ports.remove(server);
    for (final subscription
        in _subscriptions.remove(server) ?? const <StreamSubscription<Object?>>[]) {
      await subscription.cancel();
    }
    await port?.dispose();
    _emit(DirectoryState(servers: {..._state.servers}..remove(server), peers: _state.peers));
  }

  Future<void> dispose() async {
    await _hostSubscription?.cancel();
    for (final server in _ports.keys.toList()) {
      await _close(server);
    }
    await _states.close();
    await _onlineServers.close();
  }
}
