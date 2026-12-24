import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'envelope.dart';
import 'identity.dart';
import 'json.dart';
import 'signaling.dart' show SessionMode;

/// Signature headers for REST calls. They cover method, path, query and body, so a
/// request can't be altered or reused for another resource.
abstract final class RestAuth {
  static const deviceHeader = 'x-ard-device';
  static const timeHeader = 'x-ard-ts';
  static const nonceHeader = 'x-ard-nonce';
  static const signatureHeader = 'x-ard-sig';

  static Future<Map<String, String>> sign({
    required DeviceIdentity identity,
    required String method,
    required Uri url,
    List<int> body = const [],
    DateTime? now,
  }) async {
    final ts = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final nonce = newId();
    final signature = await identity.sign(_input(method, url, body, ts, nonce, identity.deviceId));
    return {
      deviceHeader: identity.deviceId,
      timeHeader: '$ts',
      nonceHeader: nonce,
      signatureHeader: encodeBase64Url(signature),
    };
  }

  /// Returns the caller's device ID or throws a [ProtocolException].
  static Future<String> verify({
    required String method,
    required Uri url,
    required Map<String, String> headers,
    required List<int> body,
    required DevicePublicKey? Function(String deviceId) keyFor,
    required ReplayGuard replayGuard,
  }) async {
    final device = headers[deviceHeader];
    final ts = int.tryParse(headers[timeHeader] ?? '');
    final nonce = headers[nonceHeader];
    final signature = headers[signatureHeader];
    if (device == null || ts == null || nonce == null || signature == null) {
      throw const ProtocolException('unauthenticated');
    }
    if (nonce.length > 64) throw const ProtocolException('unauthenticated');
    final key = keyFor(device);
    if (key == null) throw const ProtocolException('unknown_sender');
    final input = _input(method, url, body, ts, nonce, device);
    if (!await key.verify(input, decodeBase64Url(signature))) {
      throw const ProtocolException('bad_signature');
    }
    replayGuard.check(nonce, ts);
    return device;
  }

  static List<int> _input(
    String method,
    Uri url,
    List<int> body,
    int ts,
    String nonce,
    String device,
  ) {
    final target = url.hasQuery ? '${url.path}?${url.query}' : url.path;
    return utf8.encode(
      'ard-rest-v1\n${method.toUpperCase()}\n$target\n${sha256.convert(body)}\n$ts\n$nonce\n$device',
    );
  }
}

enum SyncKind { shortcutLayout, macro }

/// A record backed up to the server (FR-62). Items belong to a host, so a new phone
/// paired with the same host gets them back. The newest [updatedAt] wins.
class SyncItem {
  const SyncItem({
    required this.hostId,
    required this.kind,
    required this.id,
    required this.updatedAt,
    required this.data,
    this.deleted = false,
  });

  factory SyncItem.fromJson(JsonReader json) => SyncItem(
    hostId: json.string('hostId', max: 64),
    kind: json.enumValue('kind', SyncKind.values),
    id: json.string('id', max: 64),
    updatedAt: json.integer('updatedAt', min: 0),
    data: json.object('data').raw,
    deleted: json.boolean('deleted'),
  );

  static const int maxDataLength = 32 * 1024;

  final String hostId;
  final SyncKind kind;
  final String id;

  /// Milliseconds since the epoch on the device that made the change.
  final int updatedAt;
  final Map<String, Object?> data;
  final bool deleted;

  Map<String, Object?> toJson() => {
    'hostId': hostId,
    'kind': kind.name,
    'id': id,
    'updatedAt': updatedAt,
    'data': data,
    'deleted': deleted,
  };
}

/// How the media path was established, as far as it can be told from the ICE pair.
enum ConnectionKind { local, tailscale, unknown }

/// One finished session (FR-63), reported by the client.
class SessionLogEntry {
  const SessionLogEntry({
    required this.id,
    required this.hostId,
    required this.startedAt,
    required this.durationSeconds,
    required this.mode,
    required this.connection,
    required this.endReason,
    this.averageRttMs,
    this.firstFrameMs,
  });

  factory SessionLogEntry.fromJson(JsonReader json) => SessionLogEntry(
    id: json.string('id', max: 64),
    hostId: json.string('hostId', max: 64),
    startedAt: json.integer('startedAt', min: 0),
    durationSeconds: json.integer('duration', min: 0),
    mode: json.enumValue('mode', SessionMode.values),
    connection: json.enumValue('connection', ConnectionKind.values),
    endReason: json.string('endReason', max: 64),
    averageRttMs: json.integerOrNull('rtt', min: 0),
    firstFrameMs: json.integerOrNull('firstFrame', min: 0),
  );

  final String id;
  final String hostId;
  final int startedAt;
  final int durationSeconds;
  final SessionMode mode;
  final ConnectionKind connection;
  final String endReason;
  final int? averageRttMs;
  final int? firstFrameMs;

  Map<String, Object?> toJson() => {
    'id': id,
    'hostId': hostId,
    'startedAt': startedAt,
    'duration': durationSeconds,
    'mode': mode.name,
    'connection': connection.name,
    'endReason': endReason,
    if (averageRttMs != null) 'rtt': averageRttMs,
    if (firstFrameMs != null) 'firstFrame': firstFrameMs,
  };
}
