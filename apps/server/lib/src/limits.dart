import 'package:ard_protocol/ard_protocol.dart';

/// Protective limits. The defaults are the production values; tests shorten the times.
class ServerLimits {
  const ServerLimits({
    this.maxFrameBytes = 256 * 1024,
    this.maxBodyBytes = 1024 * 1024,
    this.helloTimeout = const Duration(seconds: 10),
    this.loginTimeout = const Duration(seconds: 8),
    this.databasePatience = const Duration(seconds: 3),
    this.maxQueuedBytes = 512 * 1024,
    this.maxQueuedFrames = 512,
    this.pingInterval = const Duration(seconds: 4),
    this.maxConnections = 256,
    this.maxUnauthenticated = 64,
    this.maxUnauthenticatedPerAddress = 16,
    this.messageBurst = 200,
    this.messagesPerSecond = 60,
    this.violationBurst = 100,
    this.violationsPerSecond = 2,
    this.pairRequestsPerMinute = 10,
    this.requestBurst = 120,
    this.requestsPerSecond = 20,
    this.pairingLifetime = kPairingLifetime,
    this.pairingAnswerWindow = const Duration(minutes: 3),
    this.lastSeenInterval = const Duration(minutes: 1),
  });

  final int maxFrameBytes;
  final int maxBodyBytes;
  final Duration helloTimeout;

  /// Longest answer to a login. Clients give up after 10 seconds and would then know
  /// nothing about the reason.
  final Duration loginTimeout;

  /// How long a request waits for its turn at the database before it is refused.
  final Duration databasePatience;

  /// Frames of one connection that may wait while an earlier one is being handled.
  final int maxQueuedBytes;
  final int maxQueuedFrames;

  /// A dead peer is noticed after at most two intervals: one until the next ping and one
  /// waiting for the pong. FR-03 allows 10 seconds, so 4 leaves room for delivery.
  final Duration pingInterval;
  final int maxConnections;
  final int maxUnauthenticated;
  final int maxUnauthenticatedPerAddress;
  final int messageBurst;
  final double messagesPerSecond;

  /// Refused messages a connection may cause before it is closed.
  final int violationBurst;
  final double violationsPerSecond;
  final int pairRequestsPerMinute;
  final int requestBurst;
  final double requestsPerSecond;
  final Duration pairingLifetime;

  /// How long a host may take to answer, because a person has to approve the request.
  final Duration pairingAnswerWindow;

  /// How often the last-seen time of connected devices is saved. It limits the error
  /// after a crash, when nobody could record the disconnects.
  final Duration lastSeenInterval;
}
