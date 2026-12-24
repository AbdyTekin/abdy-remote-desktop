import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:shelf/shelf.dart';

import '../database/device_repository.dart';
import '../limits.dart';
import '../logger.dart';
import '../rate_limit.dart';
import '../ws/client_address.dart';

/// An authenticated request with its body.
class ApiCall {
  const ApiCall({required this.deviceId, required this.query, required this.body});

  final String deviceId;
  final Map<String, String> query;
  final Uint8List body;

  JsonReader get json {
    final String text;
    try {
      text = utf8.decode(body);
    } on FormatException {
      throw const ProtocolException('bad_json');
    }
    return JsonReader.parse(text, maxLength: body.length);
  }

  int integer(String name, {required int fallback, required int min, required int max}) {
    final text = query[name];
    if (text == null) return fallback;
    final value = int.tryParse(text);
    if (value == null || value < min || value > max) throw ProtocolException('bad_field', name);
    return value;
  }
}

/// An error with its own HTTP status.
class ApiException implements Exception {
  const ApiException(this.status, this.code);

  final int status;
  final String code;
}

Response jsonResponse(Map<String, Object?> body, {int status = HttpStatus.ok}) => Response(
  status,
  body: jsonEncode(body),
  headers: const {'content-type': 'application/json; charset=utf-8', 'cache-control': 'no-store'},
);

Response errorResponse(int status, String code) => jsonResponse({'error': code}, status: status);

/// Authentication and limits around the route handlers.
class ApiGuard {
  ApiGuard({required this.devices, this.limits = const ServerLimits()});

  final DeviceRepository devices;
  final ServerLimits limits;

  // A server restart forgets the nonces. That is acceptable: replaying needs a request
  // captured inside TLS, and every endpoint gives the same result when repeated.
  final ReplayGuard _replayGuard = ReplayGuard();

  Future<Response> call(Request request, Future<Response> Function(ApiCall call) handler) async {
    final claimed = request.headers[RestAuth.deviceHeader] ?? '';
    // Checked before the body is read, so strangers can't make the server buffer data.
    final key = isDeviceId(claimed) ? await devices.publicKeyOf(claimed) : null;
    if (key == null) throw const ApiException(HttpStatus.unauthorized, 'unknown_sender');
    final body = await _readBody(request);
    final String deviceId;
    try {
      deviceId = await RestAuth.verify(
        method: request.method,
        url: request.requestedUri,
        headers: request.headers,
        body: body,
        keyFor: (id) => id == claimed ? key : null,
        replayGuard: _replayGuard,
      );
    } on ProtocolException catch (error) {
      throw ApiException(HttpStatus.unauthorized, error.code);
    }
    return handler(
      ApiCall(deviceId: deviceId, query: request.requestedUri.queryParameters, body: body),
    );
  }

  Future<Uint8List> _readBody(Request request) async {
    const tooLarge = ApiException(HttpStatus.requestEntityTooLarge, 'too_large');
    if ((request.contentLength ?? 0) > limits.maxBodyBytes) throw tooLarge;
    final bytes = BytesBuilder(copy: false);
    await for (final chunk in request.read()) {
      bytes.add(chunk);
      if (bytes.length > limits.maxBodyBytes) throw tooLarge;
    }
    return bytes.takeBytes();
  }
}

/// Limits requests per source address and turns every error into `{"error": code}`.
Middleware protectApi({
  required Logger logger,
  required bool trustProxy,
  ServerLimits limits = const ServerLimits(),
}) {
  final requests = KeyedRateLimiter(
    capacity: limits.requestBurst,
    refillPerSecond: limits.requestsPerSecond,
  );
  return (inner) => (request) async {
    final info = request.context['shelf.io.connection_info'];
    final address = clientAddress(
      remote: info is HttpConnectionInfo ? info.remoteAddress : null,
      forwardedFor: request.headers['x-forwarded-for'],
      trustProxy: trustProxy,
    );
    if (!requests.tryTake(address)) {
      return errorResponse(HttpStatus.tooManyRequests, 'rate_limited');
    }
    try {
      return await inner(request);
    } on ApiException catch (error) {
      return errorResponse(error.status, error.code);
    } on ProtocolException catch (error) {
      return errorResponse(HttpStatus.badRequest, error.code);
    } on StackOverflowError {
      return errorResponse(HttpStatus.badRequest, 'bad_json');
    } on Exception catch (error, stackTrace) {
      // The database is the only thing behind this API that can fail.
      logger.failure('request_failed', error, stackTrace);
      return errorResponse(HttpStatus.serviceUnavailable, 'unavailable');
    } on Object catch (error, stackTrace) {
      logger.failure('request_crashed', error, stackTrace);
      return errorResponse(HttpStatus.internalServerError, 'internal');
    }
  };
}
