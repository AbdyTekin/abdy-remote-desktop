import 'dart:async';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/foundation.dart';

import 'host_config.dart';

/// Sends a signed message; throws a [ProtocolException] when the server isn't reachable.
typedef SendSignal = Future<Envelope> Function(String to, SignalPayload payload);

typedef SignalingClientFactory = SignalingClient Function({
  required Uri server,
  required String deviceName,
  required ReplayGuard replayGuard,
});

@immutable
class ServerLinkState {
  const ServerLinkState({
    this.isConfigured = false,
    this.status = SignalingStatus.offline,
    this.error,
  });

  final bool isConfigured;
  final SignalingStatus status;

  /// Code of the last failure, kept while the next attempt runs.
  final String? error;

  bool get isOnline => status == SignalingStatus.online;

  @override
  bool operator ==(Object other) =>
      other is ServerLinkState &&
      other.isConfigured == isConfigured &&
      other.status == status &&
      other.error == error;

  @override
  int get hashCode => Object.hash(isConfigured, status, error);
}

/// Receives what the server delivers.
class ServerLinkHandlers {
  const ServerLinkHandlers({
    required this.onMessage,
    required this.onPairing,
    required this.onPresence,
    required this.onRelayError,
    required this.onRevoked,
  });

  /// Verified messages of paired phones.
  final void Function(Envelope envelope) onMessage;

  /// Unverified `pair.*` messages.
  final void Function(Envelope envelope) onPairing;
  final void Function(PresenceUpdate update) onPresence;
  final void Function(RelayError error) onRelayError;
  final void Function(String deviceId) onRevoked;
}

/// Keeps the connection to the server that is set in the configuration, and starts over
/// when the address or this PC's name changes.
class ServerLink extends ValueNotifier<ServerLinkState> {
  ServerLink({
    required SignalingClientFactory createClient,
    required ServerLinkHandlers handlers,
    DateTime? startedAt,
  }) : _createClient = createClient,
       _handlers = handlers,
       _replayGuard = ReplayGuard(notBefore: startedAt ?? DateTime.now()),
       super(const ServerLinkState());

  final SignalingClientFactory _createClient;
  final ServerLinkHandlers _handlers;

  /// Outlives the connection, so a message can't be replayed after a reconnect.
  final ReplayGuard _replayGuard;
  SignalingClient? _client;
  List<StreamSubscription<Object?>> _subscriptions = [];

  void apply(HostConfig config) {
    final server = config.server;
    final current = _client;
    if (current != null && current.server == server && current.deviceName == config.deviceName) {
      return;
    }
    unawaited(_disconnect());
    if (server == null) {
      value = const ServerLinkState();
      return;
    }
    final client = _client = _createClient(
      server: server,
      deviceName: config.deviceName,
      replayGuard: _replayGuard,
    );
    _subscriptions = [
      client.statuses.listen((_) => _update(client)),
      client.messages.listen(_handlers.onMessage),
      client.pairing.listen(_handlers.onPairing),
      client.presence.listen(_handlers.onPresence),
      client.relayErrors.listen(_handlers.onRelayError),
      client.revocations.listen(_handlers.onRevoked),
    ];
    client.start();
    _update(client);
  }

  void _update(SignalingClient client) {
    if (!identical(client, _client)) return;
    value = ServerLinkState(isConfigured: true, status: client.status, error: client.lastError);
  }

  Future<Envelope> send(String to, SignalPayload payload) {
    final client = _client;
    if (client == null) return Future.error(const ProtocolException('offline'));
    return client.send(to, payload);
  }

  void retryNow() => _client?.retryNow();

  /// Replaces a connection that may be dead without anybody having noticed.
  void reconnect() => _client?.reconnect();

  Future<void> close() async {
    await _disconnect();
    value = const ServerLinkState();
  }

  Future<void> _disconnect() async {
    final client = _client;
    final subscriptions = _subscriptions;
    _client = null;
    _subscriptions = [];
    for (final subscription in subscriptions) {
      await subscription.cancel();
    }
    await client?.dispose();
  }
}
