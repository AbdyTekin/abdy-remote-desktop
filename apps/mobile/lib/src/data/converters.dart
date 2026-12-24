import 'dart:convert';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:drift/drift.dart';

/// JSON object stored as text.
class JsonMapConverter extends TypeConverter<Map<String, Object?>, String> {
  const JsonMapConverter();

  @override
  Map<String, Object?> fromSql(String fromDb) => JsonReader.parse(fromDb).raw;

  @override
  String toSql(Map<String, Object?> value) => jsonEncode(value);
}

class TelemetryConverter extends TypeConverter<Telemetry, String> {
  const TelemetryConverter();

  @override
  Telemetry fromSql(String fromDb) => Telemetry.fromJson(JsonReader.parse(fromDb));

  @override
  String toSql(Telemetry value) => value.encode();
}

class AllowedAppsConverter extends TypeConverter<List<AllowedApp>, String> {
  const AllowedAppsConverter();

  @override
  List<AllowedApp> fromSql(String fromDb) =>
      JsonReader.parse('{"apps":$fromDb}').list('apps', AllowedApp.fromJson);

  @override
  String toSql(List<AllowedApp> value) => jsonEncode([for (final app in value) app.toJson()]);
}
