import 'dart:async';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

import 'config.dart';
import 'database/database.dart';
import 'database/postgres_device_repository.dart';
import 'database/session_log_repository.dart';
import 'database/sync_repository.dart';
import 'hub/hub.dart';
import 'limits.dart';
import 'logger.dart';
import 'rest/rest_api.dart';
import 'rest/routes.dart';
import 'wake/wake_on_lan.dart';
import 'ws/socket_handler.dart';

/// Wires the parts together and owns their lifetime.
class ArdServer {
  ArdServer._(this._http, this._hub, this._database, this._logger);

  static Future<ArdServer> start(
    ServerConfig config, {
    Logger? logger,
    ServerLimits limits = const ServerLimits(),
  }) async {
    final log = logger ?? Logger(level: config.logLevel);
    final database = await Database.open(config, log);
    try {
      final devices = PostgresDeviceRepository(database.pool);
      final wakeSender = UdpWakeSender(config.wakeTargets);
      final hub = Hub(
        repository: devices,
        logger: log,
        wakeEnabled: wakeSender.isEnabled,
        limits: limits,
      );
      await hub.start();
      final sockets = SocketHandler(
        hub: hub,
        logger: log,
        trustProxy: config.trustProxy,
        limits: limits,
      );
      final routes = ApiRoutes(
        guard: ApiGuard(devices: devices, limits: limits),
        hub: hub,
        devices: devices,
        sync: SyncRepository(database.pool),
        sessionLogs: SessionLogRepository(database.pool),
        wakeSender: wakeSender,
        databaseIsUp: database.isReachable,
        logger: log,
      );
      final api = const Pipeline()
          .addMiddleware(protectApi(logger: log, trustProxy: config.trustProxy, limits: limits))
          .addHandler(routes.handler);
      final http = await HttpServer.bind(config.host, config.port);
      http.listen((request) {
        // Upgraded with dart:io directly, which can refuse a large frame by its header.
        // shelf_web_socket has no such option and would buffer it first.
        final served = request.uri.path == '/ws'
            ? sockets.handle(request)
            : shelf_io.handleRequest(request, api, poweredByHeader: null);
        unawaited(
          served.catchError((Object error, StackTrace stackTrace) {
            log.failure('connection_failed', error, stackTrace);
          }),
        );
      });
      log.info('listening', {'port': http.port, 'wake': wakeSender.isEnabled});
      return ArdServer._(http, hub, database, log);
    } on Object {
      await database.close();
      rethrow;
    }
  }

  final HttpServer _http;
  final Hub _hub;
  final Database _database;
  final Logger _logger;

  int get port => _http.port;

  /// Refuses new connections, says goodbye to the open ones and saves their state.
  Future<void> close() async {
    await _http.close();
    try {
      await _hub.close();
    } on Exception catch (error) {
      _logger.failure('offline_not_saved', error);
    }
    await _database.close();
    _logger.info('stopped');
  }
}
