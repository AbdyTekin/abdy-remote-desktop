import 'package:ard_protocol/ard_protocol.dart';

enum SessionPhase {
  /// Waiting for the connection to the server.
  reachingServer,

  /// The PC was asked and hasn't answered yet.
  askingHost,

  /// Both ends are looking for a direct path.
  findingPath,

  /// Connected; the first picture is on its way.
  waitingForPicture,
  live,

  /// The path broke and is being rebuilt (FR-07).
  reconnecting,
  ended,
}

/// Why a session couldn't start or didn't go on. Every value has its own text that names
/// the cause and what to do about it (FR-04).
enum SessionProblem {
  serverUnreachable,
  clockSkew,
  hostOffline,
  notPaired,
  busy,
  captureFailed,
  hostError,
  noAnswer,
  noPath,
  connectionLost,
  endedByHost,
  replaced,
  revoked,
  hostShutdown,
}

class SessionStatus {
  const SessionStatus(this.phase, [this.problem]);

  final SessionPhase phase;

  /// Set when [phase] is ended for any other reason than the user leaving.
  final SessionProblem? problem;

  bool get isLive => phase == SessionPhase.live;
  bool get isEnded => phase == SessionPhase.ended;

  /// The channels are open, so messages can be sent.
  bool get isUsable => phase == SessionPhase.live || phase == SessionPhase.waitingForPicture;

  @override
  bool operator ==(Object other) =>
      other is SessionStatus && other.phase == phase && other.problem == problem;

  @override
  int get hashCode => Object.hash(phase, problem);

  @override
  String toString() => 'SessionStatus(${phase.name}, ${problem?.name})';
}

SessionProblem problemForReject(SessionRejectReason reason) => switch (reason) {
  SessionRejectReason.busy => SessionProblem.busy,
  SessionRejectReason.captureFailed => SessionProblem.captureFailed,
  SessionRejectReason.internalError => SessionProblem.hostError,
};

SessionProblem problemForEnd(SessionEndReason reason) => switch (reason) {
  SessionEndReason.hostEnded => SessionProblem.endedByHost,
  SessionEndReason.replaced => SessionProblem.replaced,
  SessionEndReason.revoked => SessionProblem.revoked,
  SessionEndReason.shuttingDown => SessionProblem.hostShutdown,
  SessionEndReason.connectionLost || SessionEndReason.clientLeft => SessionProblem.connectionLost,
};

SessionProblem problemForRelayError(String code) => switch (code) {
  'offline' => SessionProblem.hostOffline,
  'not_paired' => SessionProblem.notPaired,
  _ => SessionProblem.serverUnreachable,
};
