import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:http/http.dart' as http;

/// A refused or failed call. [code] comes from the server or is `unreachable`.
class ApiException implements Exception {
  const ApiException(this.code);

  final String code;

  @override
  String toString() => 'ApiException($code)';
}

class SyncPull {
  const SyncPull({required this.items, required this.cursor, required this.hasMore});

  final List<SyncItem> items;
  final int cursor;
  final bool hasMore;
}

/// The server's REST interface. Every call is signed with the phone's key.
abstract interface class ServerApi {
  Future<SyncPull> pullChanges(int since);

  /// Returns the IDs the server refused because it has something newer.
  Future<List<String>> pushChanges(List<SyncItem> items);
  Future<void> addSession(SessionLogEntry entry);
  Future<void> wake(String hostId);
  Future<void> removePairing(String peerId);
}

class HttpServerApi implements ServerApi {
  HttpServerApi({required this.server, required this.identity, http.Client? client})
    : _client = client ?? http.Client();

  static const Duration _timeout = Duration(seconds: 12);

  /// A full page of the longest records the server accepts.
  static const int maxAnswerBytes = 500 * (SyncItem.maxDataLength + 1024);

  final Uri server;
  final DeviceIdentity identity;
  final http.Client _client;

  @override
  Future<SyncPull> pullChanges(int since) async {
    final json = await _call('GET', '/v1/sync', query: {'since': '$since'});
    return SyncPull(
      items: json.list('items', (item) => SyncItem.fromJson(JsonReader.of(item))),
      cursor: json.integer('cursor', min: 0),
      hasMore: json.has('more') && json.boolean('more'),
    );
  }

  @override
  Future<List<String>> pushChanges(List<SyncItem> items) async {
    final json = await _call(
      'PUT',
      '/v1/sync',
      body: {
        'items': [for (final item in items) item.toJson()],
      },
    );
    return json.list('rejected', (id) => id is String ? id : '');
  }

  @override
  Future<void> addSession(SessionLogEntry entry) =>
      _call('POST', '/v1/sessions', body: entry.toJson());

  @override
  Future<void> wake(String hostId) => _call('POST', '/v1/wake/$hostId');

  @override
  Future<void> removePairing(String peerId) => _call('DELETE', '/v1/pairings/$peerId');

  /// Stops reading as soon as the answer is too long, instead of filling the memory first.
  static Future<Uint8List> _read(Stream<List<int>> stream) async {
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in stream) {
      bytes.add(chunk);
      if (bytes.length > maxAnswerBytes) throw const ApiException('bad_answer');
    }
    return bytes.takeBytes();
  }

  Future<JsonReader> _call(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, Object?>? body,
  }) async {
    final url = server.replace(path: path, queryParameters: query);
    final bytes = body == null ? const <int>[] : utf8.encode(jsonEncode(body));
    final request = http.Request(method, url)
      ..headers.addAll(
        await RestAuth.sign(identity: identity, method: method, url: url, body: bytes),
      );
    if (body != null) {
      request
        ..headers['content-type'] = 'application/json'
        ..bodyBytes = bytes;
    }
    final int status;
    final Uint8List answer;
    try {
      final response = await _client.send(request).timeout(_timeout);
      status = response.statusCode;
      answer = await _read(response.stream).timeout(_timeout);
    } on ApiException {
      rethrow;
    } on Exception {
      throw const ApiException('unreachable');
    }
    final JsonReader json;
    try {
      json = JsonReader.parse(utf8.decode(answer, allowMalformed: true));
    } on ProtocolException {
      // Something else answered, for example a hotel's login page.
      throw const ApiException('bad_answer');
    }
    if (status >= 400) {
      throw ApiException(json.stringOrNull('error', max: 64) ?? 'http_$status');
    }
    return json;
  }
}
