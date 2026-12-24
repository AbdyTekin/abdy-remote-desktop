import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_server/ard_server.dart';
import 'package:postgres/postgres.dart';
import 'package:test/test.dart';

import '../../tool/src/device_client.dart';

export '../../tool/src/device_client.dart';

const _variable = 'ARD_TEST_DATABASE_URL';

/// Pass as `skip:` to groups that need PostgreSQL.
final String? needsDatabase = (Platform.environment[_variable] ?? '').isEmpty
    ? '$_variable is not set. Start a database with: '
          'docker compose -f infra/compose.test.yaml up -d --wait'
    : null;

/// A server with its own empty database.
class TestServer {
  TestServer._(this.config, this._databaseName, this.logs);

  static Future<TestServer> start({
    ServerLimits limits = const ServerLimits(),
    String wakeBroadcast = '',
    bool trustProxy = false,
  }) async {
    final name = 'ard_test_${Random.secure().nextInt(1 << 32)}';
    await _admin('CREATE DATABASE $name');
    final url = Uri.parse(Platform.environment[_variable]!).replace(path: '/$name');
    final config = ServerConfig.fromEnvironment({
      'DATABASE_URL': '$url',
      'BIND_ADDRESS': '127.0.0.1',
      'PORT': '0',
      'WAKE_BROADCAST': wakeBroadcast,
      'TRUST_PROXY': '$trustProxy',
    });
    final server = TestServer._(config, name, []);
    await server.restart(limits: limits);
    return server;
  }

  final ServerConfig config;
  final String _databaseName;

  /// Every log line, at debug level, so tests can check what is not in there.
  final List<String> logs;
  ArdServer? _server;

  Uri get url => Uri.parse('http://127.0.0.1:${_server!.port}');

  Future<void> restart({ServerLimits limits = const ServerLimits()}) async {
    await _server?.close();
    _server = await ArdServer.start(
      config,
      logger: Logger(level: LogLevel.debug, write: logs.add),
      limits: limits,
    );
  }

  Future<void> dispose() async {
    await _server?.close();
    await _admin('DROP DATABASE $_databaseName WITH (FORCE)');
  }

  Future<DeviceClient> phone({DeviceIdentity? identity, String name = 'Telefon'}) async {
    final client = await DeviceClient.login(
      url,
      identity ?? await DeviceIdentity.generate(),
      name: name,
    );
    addTearDown(client.close);
    return client;
  }

  Future<DeviceClient> host({
    DeviceIdentity? identity,
    String name = 'Dizüstü',
    List<String> mac = const [],
  }) async {
    final client = await DeviceClient.login(
      url,
      identity ?? await DeviceIdentity.generate(),
      kind: DeviceKind.host,
      name: name,
      mac: mac,
    );
    addTearDown(client.close);
    return client;
  }

  RestClient rest(DeviceClient device) => RestClient(url, device.identity);

  Future<Result> query(String sql) async {
    final connection = await Connection.open(
      config.database,
      settings: const ConnectionSettings(sslMode: SslMode.disable),
    );
    try {
      return await connection.execute(sql);
    } finally {
      await connection.close();
    }
  }

  static Future<void> _admin(String sql) async {
    final config = ServerConfig.fromEnvironment({'DATABASE_URL': Platform.environment[_variable]!});
    final connection = await Connection.open(
      config.database,
      settings: const ConnectionSettings(sslMode: SslMode.disable),
    );
    try {
      await connection.execute(sql);
    } finally {
      await connection.close();
    }
  }
}

/// Changes one field of an encoded envelope without signing it again.
String tamper(Envelope envelope, String field, Object? value) =>
    jsonEncode({...jsonDecode(envelope.encode()) as Map<String, Object?>, field: value});
