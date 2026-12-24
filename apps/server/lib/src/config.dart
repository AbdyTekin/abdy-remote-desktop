import 'dart:io';

import 'package:postgres/postgres.dart';

import 'logger.dart';
import 'wake/wake_on_lan.dart';

/// Thrown for a missing or malformed setting. The message names the variable but never
/// repeats its value, which may be a password.
class ConfigException implements Exception {
  const ConfigException(this.message);

  final String message;

  @override
  String toString() => 'ConfigException: $message';
}

/// Settings, read from the environment only.
class ServerConfig {
  const ServerConfig({
    required this.database,
    this.databaseSsl = SslMode.disable,
    this.host = '0.0.0.0',
    this.port = 8080,
    this.logLevel = LogLevel.info,
    this.trustProxy = false,
    this.wakeTargets = const [],
  });

  /// [readFile] is replaced in tests.
  factory ServerConfig.fromEnvironment(
    Map<String, String> env, {
    String Function(String path)? readFile,
  }) {
    final read = _Environment(env, readFile ?? (path) => File(path).readAsStringSync());
    final url = read.secret('DATABASE_URL');
    final (database, urlSsl) = url == null ? (_databaseFromParts(read), null) : _parseUrl(url);
    return ServerConfig(
      database: database,
      databaseSsl: read.choice('DATABASE_SSL', _sslModes) ?? urlSsl ?? SslMode.disable,
      host: read.text('BIND_ADDRESS') ?? '0.0.0.0',
      port: read.port('PORT') ?? 8080,
      logLevel:
          read.choice('LOG_LEVEL', {for (final level in LogLevel.values) level.name: level}) ??
          LogLevel.info,
      trustProxy: read.choice('TRUST_PROXY', const {'true': true, 'false': false}) ?? false,
      wakeTargets: _parseWakeTargets(read.text('WAKE_BROADCAST')),
    );
  }

  final Endpoint database;
  final SslMode databaseSsl;
  final String host;
  final int port;
  final LogLevel logLevel;

  /// Take the client address from `X-Forwarded-For`. Only correct behind Tailscale Serve,
  /// which overwrites that header; otherwise a client could choose its own address.
  final bool trustProxy;

  /// Where wake packets go. Empty means that waking is turned off.
  final List<WakeTarget> wakeTargets;

  static const _sslModes = {
    'disable': SslMode.disable,
    'require': SslMode.require,
    'verify-full': SslMode.verifyFull,
  };

  static Endpoint _databaseFromParts(_Environment read) => Endpoint(
    host: read.text('DATABASE_HOST') ?? 'localhost',
    port: read.port('DATABASE_PORT') ?? 5432,
    database: read.text('DATABASE_NAME') ?? 'ard',
    username: read.text('DATABASE_USER') ?? 'ard',
    password: read.secret('DATABASE_PASSWORD'),
  );

  static (Endpoint, SslMode?) _parseUrl(String text) {
    final uri = Uri.tryParse(text);
    if (uri == null ||
        !(uri.isScheme('postgres') || uri.isScheme('postgresql')) ||
        uri.host.isEmpty ||
        uri.pathSegments.length != 1) {
      throw const ConfigException('DATABASE_URL must be postgres://user:password@host:port/name');
    }
    final separator = uri.userInfo.indexOf(':');
    final user = separator < 0 ? uri.userInfo : uri.userInfo.substring(0, separator);
    final password = separator < 0 ? null : uri.userInfo.substring(separator + 1);
    final ssl = uri.queryParameters['sslmode'];
    if (ssl != null && !_sslModes.containsKey(ssl)) {
      throw const ConfigException('DATABASE_URL has an unknown sslmode');
    }
    return (
      Endpoint(
        host: uri.host,
        port: uri.hasPort ? uri.port : 5432,
        database: uri.pathSegments.single,
        username: user.isEmpty ? null : Uri.decodeComponent(user),
        password: password == null ? null : Uri.decodeComponent(password),
      ),
      _sslModes[ssl],
    );
  }

  static List<WakeTarget> _parseWakeTargets(String? text) => [
    for (final part in (text ?? '').split(','))
      if (part.trim().isNotEmpty)
        WakeTarget.tryParse(part.trim()) ??
            (throw const ConfigException('WAKE_BROADCAST must be IPv4 addresses, like 10.0.0.255')),
  ];
}

class _Environment {
  const _Environment(this._values, this._readFile);

  final Map<String, String> _values;
  final String Function(String path) _readFile;

  /// Compose passes unset variables as empty strings, so empty counts as absent.
  String? text(String name) {
    final value = _values[name]?.trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// Also accepts `<NAME>_FILE`, the convention for Docker secrets.
  String? secret(String name) {
    final path = text('${name}_FILE');
    if (path == null) return text(name);
    try {
      return _readFile(path).trim();
    } on FileSystemException {
      throw ConfigException('${name}_FILE cannot be read');
    }
  }

  int? port(String name) {
    final value = text(name);
    if (value == null) return null;
    final port = int.tryParse(value);
    if (port == null || port < 0 || port > 65535) {
      throw ConfigException('$name must be a port number');
    }
    return port;
  }

  T? choice<T extends Object>(String name, Map<String, T> choices) {
    final value = text(name)?.toLowerCase();
    if (value == null) return null;
    return choices[value] ??
        (throw ConfigException('$name must be one of ${choices.keys.join(', ')}'));
  }
}
