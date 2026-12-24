import 'dart:async';
import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';

import '../database/device_repository.dart';
import '../limits.dart';
import '../logger.dart';
import '../rate_limit.dart';
import '../serial_lock.dart';
import 'device_session.dart';
import 'pairing_desk.dart';

/// Knows who is connected and passes messages between paired devices.
///
/// Callers hand in messages whose signature, sender and freshness are already checked.
/// Refusals are thrown as [ProtocolException] with a [RelayError] code.
class Hub {
  Hub({
    required DeviceRepository repository,
    required Logger logger,
    this.wakeEnabled = false,
    ServerLimits limits = const ServerLimits(),
    DateTime Function()? clock,
  }) : _repository = repository,
       _logger = logger,
       _limits = limits,
       _clock = clock ?? DateTime.now,
       _pairing = PairingDesk(
         lifetime: limits.pairingLifetime,
         answerWindow: limits.pairingAnswerWindow,
         clock: clock,
       ),
       _pairRequests = KeyedRateLimiter(
         capacity: limits.pairRequestsPerMinute,
         refillPerSecond: limits.pairRequestsPerMinute / 60,
         clock: clock,
       );

  final DeviceRepository _repository;
  final Logger _logger;
  final ServerLimits _limits;
  final DateTime Function() _clock;
  final bool wakeEnabled;
  final PairingDesk _pairing;
  final KeyedRateLimiter _pairRequests;
  final Map<String, DeviceSession> _online = {};

  /// Orders everything that changes who is registered or paired. Relaying doesn't take it.
  final SerialLock _membership = SerialLock();
  Timer? _lastSeenTimer;
  bool _closed = false;

  int get onlineCount => _online.length;

  Future<void> start() async {
    await _repository.markAllOffline();
    _lastSeenTimer = Timer.periodic(_limits.lastSeenInterval, (_) => unawaited(_saveLastSeen()));
  }

  /// Ends every connection and records the devices as offline.
  Future<void> close() async {
    _closed = true;
    _lastSeenTimer?.cancel();
    final sessions = _online.values.toList();
    _online.clear();
    for (final session in sessions) {
      session.link.close(WebSocketStatus.goingAway, 'shutting_down');
    }
    if (sessions.isEmpty) return;
    await _membership.run(
      () => _repository.markOffline(sessions.map((session) => session.deviceId), _clock()),
    );
  }

  /// Registers a device that proved its identity, and tells it and its peers.
  Future<DeviceSession> connect(DeviceRecord device, DeviceLink link, {required String address}) =>
      _membership.run(() async {
        // Nobody waits for this login any more; the database has better things to do.
        if (!link.isOpen) throw const ProtocolException('disconnected');
        final id = device.deviceId;
        if (!await _repository.register(device, _clock())) {
          throw const ProtocolException('kind_changed');
        }
        final peers = await _repository.peersOf(id);
        if (_closed || !link.isOpen) {
          if (!_online.containsKey(id)) await _repository.markOffline([id], _clock());
          throw const ProtocolException('disconnected');
        }
        final session = DeviceSession(
          device: device,
          link: link,
          address: address,
          pairedIds: peers.map((peer) => peer.deviceId),
        );
        // Swap first: when the old link reports its end, it is no longer the current one
        // and disconnect() ignores it.
        final previous = _online[id];
        _online[id] = session;
        previous?.link.close(WebSocketStatus.policyViolation, 'replaced');
        link.send(
          Envelope.fromServer(
            type: SignalType.authOk,
            to: id,
            payload: {'serverTime': _clock().millisecondsSinceEpoch},
          ).encode(),
        );
        session.sendNotice(PresenceUpdate(_describePeers(peers), full: true));
        _announce(session, online: true);
        _logger.info('device_connected', {
          'device': shortId(id),
          'kind': device.kind.name,
          'replaced': previous != null,
        });
        return session;
      }, patience: _limits.databasePatience);

  Future<void> disconnect(DeviceSession session) async {
    final id = session.deviceId;
    if (!identical(_online[id], session)) return;
    _online.remove(id);
    // Peers first: they must hear about it even when the database is down (FR-03).
    _announce(session, online: false);
    _logger.info('device_disconnected', {'device': shortId(id)});
    await _membership.run(() async {
      if (!_online.containsKey(id)) await _repository.markOffline([id], _clock());
    });
  }

  /// Routes one message. [frame] is the text as received; it is forwarded unchanged,
  /// because the recipient checks the sender's signature.
  Future<void> handle(DeviceSession sender, Envelope message, String frame) async {
    if (message.to == kServerAddress) return _handleOwnMessage(sender, message);
    if (message.to.startsWith(kPairAddressPrefix)) return _relayPairRequest(sender, message, frame);
    switch (message.type) {
      case SignalType.pairAccept:
        await _relayPairAccept(sender, message, frame);
      case SignalType.pairReject:
        _requireAwaitedAnswer(sender, message.to);
        _requireOnline(message.to).link.send(frame);
        _pairing.settle(hostId: sender.deviceId, clientId: message.to);
      default:
        if (!sender.pairedIds.contains(message.to)) throw const ProtocolException('not_paired');
        _requireOnline(message.to).link.send(frame);
    }
  }

  /// Ends a pairing. Returns false when the two weren't paired.
  Future<bool> revoke({required String by, required String peerId}) => _membership.run(() async {
    final removed = await _repository.removePairing(by, peerId);
    _pairing
      ..settle(hostId: by, clientId: peerId)
      ..settle(hostId: peerId, clientId: by);
    _online[by]?.pairedIds.remove(peerId);
    _online[peerId]?.pairedIds.remove(by);
    if (!removed) return false;
    _online[peerId]?.link.send(
      Envelope.fromServer(
        type: SignalType.pairRevoked,
        to: peerId,
        payload: PairRevoke(by).toJson(),
      ).encode(),
    );
    await _sendFullPresence([by, peerId]);
    _logger.info('pairing_revoked', {'by': shortId(by), 'peer': shortId(peerId)});
    return true;
  }, patience: _limits.databasePatience);

  Future<List<PeerPresence>> peersOf(String deviceId) async =>
      _describePeers(await _repository.peersOf(deviceId));

  Future<void> _handleOwnMessage(DeviceSession sender, Envelope message) async {
    switch (message.type) {
      case SignalType.pairOpen:
        if (!sender.isHost) throw const ProtocolException('bad_message');
        final open = PairOpen.fromJson(message.reader);
        final opened = _pairing.open(
          hostId: sender.deviceId,
          lookup: open.lookup,
          // Measured on the host's own clock, so a skewed clock can't shorten or stretch it.
          validFor: Duration(milliseconds: open.expiresAt - message.ts),
        );
        if (!opened) throw const ProtocolException('bad_message');
      case SignalType.pairClose:
        _pairing.close(hostId: sender.deviceId, lookup: PairClose.fromJson(message.reader).lookup);
      case SignalType.pairRevoke:
        await revoke(by: sender.deviceId, peerId: PairRevoke.fromJson(message.reader).peerId);
      default:
        _logger.info('unknown_type_ignored', {
          'device': shortId(sender.deviceId),
          'type': safeType(message.type),
        });
    }
  }

  void _relayPairRequest(DeviceSession sender, Envelope message, String frame) {
    if (message.type != SignalType.pairRequest || sender.isHost) {
      throw const ProtocolException('bad_message');
    }
    // Both limits always count: a device ID costs nothing to create, and several phones
    // can share an address.
    final byDevice = _pairRequests.tryTake('device:${sender.deviceId}');
    final byAddress = _pairRequests.tryTake('address:${sender.address}');
    if (!byDevice || !byAddress) throw const ProtocolException('rate_limited');
    if (PairRequest.fromJson(message.reader).publicKey != sender.device.publicKey) {
      throw const ProtocolException('bad_message');
    }
    final lookup = message.to.substring(kPairAddressPrefix.length);
    final hostId = _pairing.hostFor(lookup);
    if (hostId == null) throw const ProtocolException('pair_not_found');
    // Checked before the code is used up, so a short network drop of the host doesn't
    // force the user to start over.
    final host = _requireOnline(hostId);
    _pairing.consume(lookup: lookup, clientId: sender.deviceId);
    host.link.send(frame);
    _logger.info('pair_requested', {'host': shortId(hostId), 'client': shortId(sender.deviceId)});
  }

  Future<void> _relayPairAccept(DeviceSession host, Envelope message, String frame) async {
    final hostId = host.deviceId;
    final clientId = message.to;
    _requireAwaitedAnswer(host, clientId);
    if (PairAccept.fromJson(message.reader).publicKey != host.device.publicKey) {
      throw const ProtocolException('bad_message');
    }
    await _membership.run(() async {
      // A phone that never receives the answer doesn't know the host's key, so there is
      // no point in recording a pairing it can't use.
      _requireOnline(clientId);
      final added = await _repository.addPairing(hostId: hostId, clientId: clientId);
      final client = _online[clientId];
      if (client == null) {
        if (added) await _repository.removePairing(hostId, clientId);
        throw const ProtocolException('offline');
      }
      _pairing.settle(hostId: hostId, clientId: clientId);
      host.pairedIds.add(clientId);
      // The host may have reconnected while the row was written.
      _online[hostId]?.pairedIds.add(clientId);
      client.pairedIds.add(hostId);
      client.link.send(frame);
      _logger.info('paired', {'host': shortId(hostId), 'client': shortId(clientId)});
      await _sendFullPresence([hostId, clientId]);
    }, patience: _limits.databasePatience);
  }

  void _requireAwaitedAnswer(DeviceSession sender, String clientId) {
    if (!sender.isHost || !_pairing.mayAnswer(hostId: sender.deviceId, clientId: clientId)) {
      throw const ProtocolException('not_paired');
    }
  }

  DeviceSession _requireOnline(String deviceId) =>
      _online[deviceId] ?? (throw const ProtocolException('offline'));

  Future<void> _sendFullPresence(List<String> deviceIds) async {
    for (final id in deviceIds) {
      if (!_online.containsKey(id)) continue;
      final peers = await _repository.peersOf(id);
      _online[id]?.sendNotice(PresenceUpdate(_describePeers(peers), full: true));
    }
  }

  /// Tells the connected peers of [session] about its new state.
  void _announce(DeviceSession session, {required bool online}) {
    final device = session.device;
    final update = PresenceUpdate([
      PeerPresence(
        deviceId: device.deviceId,
        name: device.name,
        kind: device.kind,
        online: online,
        lastSeen: _clock(),
        canWake: _canWake(device.kind, device.macAddresses.isNotEmpty),
      ),
    ]);
    for (final peerId in session.pairedIds) {
      _online[peerId]?.sendNotice(update);
    }
  }

  List<PeerPresence> _describePeers(List<PeerRecord> peers) => [
    for (final peer in peers)
      PeerPresence(
        deviceId: peer.deviceId,
        name: peer.name,
        kind: peer.kind,
        online: _online.containsKey(peer.deviceId),
        lastSeen: _online.containsKey(peer.deviceId) ? _clock() : peer.lastSeen,
        canWake: _canWake(peer.kind, peer.hasMacAddress),
      ),
  ];

  bool _canWake(DeviceKind kind, bool hasMacAddress) =>
      wakeEnabled && kind == DeviceKind.host && hasMacAddress;

  Future<void> _saveLastSeen() async {
    if (_online.isEmpty) return;
    try {
      await _membership.run(() => _repository.touch(_online.keys.toList(), _clock()));
    } on Exception catch (error) {
      _logger.failure('last_seen_not_saved', error);
    }
  }
}
