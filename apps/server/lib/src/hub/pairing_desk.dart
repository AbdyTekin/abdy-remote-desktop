/// Pairing codes that hosts have on screen, and requests waiting for an answer.
///
/// Kept in memory on purpose: both live for minutes and must not survive a restart.
/// Every method is synchronous, so a code can't be used twice by racing requests.
class PairingDesk {
  PairingDesk({required this.lifetime, required this.answerWindow, DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final Duration lifetime;
  final Duration answerWindow;
  final DateTime Function() _clock;

  final Map<String, _OpenCode> _codes = {};
  final Map<(String, String), DateTime> _awaiting = {};

  /// Opens a code for [hostId] and replaces the host's previous one. Returns false when
  /// another host already uses the same lookup name.
  bool open({required String hostId, required String lookup, required Duration validFor}) {
    _dropExpired();
    final current = _codes[lookup];
    if (current != null && current.hostId != hostId) return false;
    _codes.removeWhere((_, code) => code.hostId == hostId);
    if (validFor <= Duration.zero) return true;
    final capped = validFor > lifetime ? lifetime : validFor;
    _codes[lookup] = _OpenCode(hostId, _clock().add(capped));
    return true;
  }

  void close({required String hostId, required String lookup}) {
    if (_codes[lookup]?.hostId == hostId) _codes.remove(lookup);
  }

  /// The host waiting on [lookup], or null when the code is unknown, used or expired.
  String? hostFor(String lookup) {
    _dropExpired();
    return _codes[lookup]?.hostId;
  }

  /// Uses up the code. The host may answer [clientId] until the answer window ends.
  void consume({required String lookup, required String clientId}) {
    final code = _codes.remove(lookup);
    if (code != null) _awaiting[(code.hostId, clientId)] = _clock().add(answerWindow);
  }

  bool mayAnswer({required String hostId, required String clientId}) {
    _dropExpired();
    return _awaiting.containsKey((hostId, clientId));
  }

  void settle({required String hostId, required String clientId}) =>
      _awaiting.remove((hostId, clientId));

  void _dropExpired() {
    final now = _clock();
    _codes.removeWhere((_, code) => !code.expiresAt.isAfter(now));
    _awaiting.removeWhere((_, expiresAt) => !expiresAt.isAfter(now));
  }
}

class _OpenCode {
  const _OpenCode(this.hostId, this.expiresAt);

  final String hostId;
  final DateTime expiresAt;
}
