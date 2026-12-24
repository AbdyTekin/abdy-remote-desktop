import 'dart:convert';
import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import '../database/device_repository.dart';
import '../database/session_log_repository.dart';
import '../database/sync_repository.dart';
import '../hub/hub.dart';
import '../input_rules.dart';
import '../logger.dart';
import '../version.dart';
import '../wake/wake_on_lan.dart';
import 'rest_api.dart';

/// The HTTP endpoints. `/ws` is handled separately, before shelf sees the request.
class ApiRoutes {
  const ApiRoutes({
    required this.guard,
    required this.hub,
    required this.devices,
    required this.sync,
    required this.sessionLogs,
    required this.wakeSender,
    required this.databaseIsUp,
    required this.logger,
  });

  static const int _maxSyncItems = 200;
  static const int _maxSessionLogs = 200;

  final ApiGuard guard;
  final Hub hub;
  final DeviceRepository devices;
  final SyncRepository sync;
  final SessionLogRepository sessionLogs;
  final WakeSender wakeSender;
  final Future<bool> Function() databaseIsUp;
  final Logger logger;

  Handler get handler {
    final router = Router(notFoundHandler: (_) => errorResponse(HttpStatus.notFound, 'not_found'))
      ..get('/health', _health)
      ..get('/v1/devices', _guarded(_listDevices))
      ..get('/v1/sync', _guarded(_pullItems))
      ..put('/v1/sync', _guarded(_pushItems))
      ..get('/v1/sessions', _guarded(_listSessions))
      ..post('/v1/sessions', _guarded(_addSession))
      ..delete(
        '/v1/pairings/<peerId>',
        (Request request, String peerId) => guard(request, (call) => _removePairing(call, peerId)),
      )
      ..post(
        '/v1/wake/<hostId>',
        (Request request, String hostId) => guard(request, (call) => _wake(call, hostId)),
      );
    return router.call;
  }

  Handler _guarded(Future<Response> Function(ApiCall call) route) =>
      (request) => guard(request, route);

  /// Open to anyone in the tailnet, so it says nothing about devices.
  Future<Response> _health(Request request) async {
    final up = await databaseIsUp();
    return jsonResponse({
      'status': up ? 'ok' : 'degraded',
      'version': kServerVersion,
      'database': up ? 'up' : 'down',
    }, status: up ? HttpStatus.ok : HttpStatus.serviceUnavailable);
  }

  Future<Response> _listDevices(ApiCall call) async {
    final peers = await hub.peersOf(call.deviceId);
    return jsonResponse({
      'peers': [for (final peer in peers) peer.toJson()],
    });
  }

  Future<Response> _removePairing(ApiCall call, String peerId) async =>
      jsonResponse({'removed': await hub.revoke(by: call.deviceId, peerId: _deviceId(peerId))});

  Future<Response> _pullItems(ApiCall call) async {
    final since = call.integer('since', fallback: 0, min: 0, max: _maxInteger);
    final page = await sync.changesSince(call.deviceId, since);
    return jsonResponse({
      'items': [for (final item in page.items) item.toJson()],
      'cursor': page.cursor,
      'more': page.hasMore,
    });
  }

  Future<Response> _pushItems(ApiCall call) async {
    final items = call.json.list('items', _decodeItem, max: _maxSyncItems);
    final latest = DateTime.now().add(kMaxClockSkew).millisecondsSinceEpoch;
    final result = await sync.store(call.deviceId, items, latest: latest);
    return jsonResponse({'cursor': result.cursor, 'rejected': result.rejected});
  }

  Future<Response> _listSessions(ApiCall call) async {
    final limit = call.integer('limit', fallback: 50, min: 1, max: _maxSessionLogs);
    final entries = await sessionLogs.recent(call.deviceId, limit: limit);
    return jsonResponse({
      'items': [for (final entry in entries) entry.toJson()],
    });
  }

  Future<Response> _addSession(ApiCall call) async {
    final entry = SessionLogEntry.fromJson(call.json);
    requireNoControlCharacters(entry.id, 'id');
    requireNoControlCharacters(entry.endReason, 'endReason');
    await _requirePaired(call.deviceId, entry.hostId);
    await sessionLogs.add(call.deviceId, entry);
    return jsonResponse(const {'ok': true});
  }

  Future<Response> _wake(ApiCall call, String hostId) async {
    await _requirePaired(call.deviceId, hostId);
    if (!wakeSender.isEnabled) throw const ApiException(HttpStatus.conflict, 'wake_disabled');
    final macAddresses = await devices.macAddressesOf(hostId);
    if (macAddresses.isEmpty) throw const ApiException(HttpStatus.conflict, 'no_mac');
    await wakeSender.wake(macAddresses);
    logger.info('wake_sent', {'host': shortId(hostId), 'adapters': macAddresses.length});
    return jsonResponse(const {'ok': true});
  }

  Future<void> _requirePaired(String deviceId, String peerId) async {
    if (!await devices.arePaired(deviceId, _deviceId(peerId))) {
      throw const ApiException(HttpStatus.forbidden, 'not_paired');
    }
  }

  static const int _maxInteger = 0x1FFFFFFFFFFFFF;

  static String _deviceId(String text) =>
      isDeviceId(text) ? text : throw const ProtocolException('bad_field', 'device');

  static SyncItem _decodeItem(Object? value) {
    final item = SyncItem.fromJson(JsonReader.of(value));
    requireNoControlCharacters(item.id, 'id');
    _deviceId(item.hostId);
    if (jsonEncode(item.data).length > SyncItem.maxDataLength) {
      throw const ApiException(HttpStatus.requestEntityTooLarge, 'too_large');
    }
    return item;
  }
}
