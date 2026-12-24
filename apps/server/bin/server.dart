import 'dart:async';
import 'dart:io';

import 'package:ard_server/ard_server.dart';

Future<void> main(List<String> arguments) async {
  // The runtime image has no shell or curl, so the program is its own health check.
  if (arguments.contains('--healthcheck')) exit(await _healthCheck() ? 0 : 1);

  final ServerConfig config;
  try {
    config = ServerConfig.fromEnvironment(Platform.environment);
  } on ConfigException catch (error) {
    stderr.writeln(error.message);
    exit(64);
  }
  final logger = Logger(level: config.logLevel);
  final ArdServer server;
  try {
    server = await ArdServer.start(config, logger: logger);
  } on Object catch (error, stackTrace) {
    logger.failure('start_failed', error, stackTrace);
    exit(1);
  }

  await _stopSignal();
  logger.info('stopping');
  // Docker kills the process after 10 seconds, so give up a little earlier.
  await server.close().timeout(const Duration(seconds: 8), onTimeout: () {});
  exit(0);
}

Future<void> _stopSignal() {
  final stop = Completer<void>();
  void onSignal(ProcessSignal _) {
    if (!stop.isCompleted) stop.complete();
  }

  ProcessSignal.sigint.watch().listen(onSignal);
  // Windows, used for development, can't watch SIGTERM.
  if (!Platform.isWindows) ProcessSignal.sigterm.watch().listen(onSignal);
  return stop.future;
}

Future<bool> _healthCheck() async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '') ?? 8080;
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
  try {
    final request = await client.getUrl(Uri.parse('http://127.0.0.1:$port/health'));
    final response = await request.close().timeout(const Duration(seconds: 4));
    return response.statusCode == HttpStatus.ok;
  } on Exception {
    return false;
  } finally {
    client.close(force: true);
  }
}
