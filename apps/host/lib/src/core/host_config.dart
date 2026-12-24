import 'package:ard_protocol/ard_protocol.dart';
import 'package:ard_rtc/ard_rtc.dart';
import 'package:flutter/foundation.dart';

enum LanguageChoice { system, tr, en }

enum AppearanceChoice { system, light, dark }

/// A phone that may control this PC. Its key was exchanged face to face (FR-01) and is
/// the only thing that identifies it; the server can't replace it.
@immutable
class PairedDevice {
  const PairedDevice({
    required this.publicKey,
    required this.name,
    required this.pairedAt,
    this.server,
    this.lastSessionAt,
  });

  factory PairedDevice.fromJson(Object? value) {
    final json = JsonReader.of(value);
    final lastSession = json.integerOrNull('lastSessionAt', min: 0, max: _maxTime);
    return PairedDevice(
      publicKey: DevicePublicKey.fromBase64(json.string('publicKey', max: 64)),
      name: json.string('name', max: 64),
      pairedAt: DateTime.fromMillisecondsSinceEpoch(
        json.integer('pairedAt', min: 0, max: _maxTime),
      ),
      server: json.stringOrNull('server', max: 512),
      lastSessionAt: lastSession == null ? null : DateTime.fromMillisecondsSinceEpoch(lastSession),
    );
  }

  static const int _maxTime = 8640000000000000;

  final DevicePublicKey publicKey;
  final String name;
  final DateTime pairedAt;

  /// Address of the server that recorded the pairing. Another server knowing nothing
  /// about this phone doesn't mean that it was revoked.
  final String? server;
  final DateTime? lastSessionAt;

  String get id => publicKey.deviceId;

  PairedDevice usedAt(DateTime time) => PairedDevice(
    publicKey: publicKey,
    name: name,
    pairedAt: pairedAt,
    server: server,
    lastSessionAt: time,
  );

  Map<String, Object?> toJson() => {
    'publicKey': publicKey.base64,
    'name': name,
    'pairedAt': pairedAt.millisecondsSinceEpoch,
    if (server != null) 'server': server,
    if (lastSessionAt != null) 'lastSessionAt': lastSessionAt!.millisecondsSinceEpoch,
  };
}

/// A program macros may open (FR-42). The phone only ever sees [id] and [name].
@immutable
class ApprovedApp {
  const ApprovedApp({
    required this.id,
    required this.name,
    required this.path,
    this.kind = AppKind.program,
  });

  factory ApprovedApp.fromJson(Object? value) {
    final json = JsonReader.of(value);
    return ApprovedApp(
      id: json.string('id', max: 64),
      name: json.string('name', max: 128),
      path: json.string('path', max: 1024),
      kind: json.has('kind') ? json.enumValue('kind', AppKind.values) : AppKind.program,
    );
  }

  final String id;
  final String name;

  /// Complete path of the program. Claude is found by its link type instead, because the
  /// folder of a Store app changes with every update.
  final String path;
  final AppKind kind;

  ApprovedApp withKind(AppKind kind) => ApprovedApp(id: id, name: name, path: path, kind: kind);

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'path': path,
    if (kind != AppKind.program) 'kind': kind.name,
  };
}

/// A folder the phone may browse (FR-52). [name] is its first path segment on the wire.
@immutable
class SharedFolder {
  const SharedFolder({required this.name, required this.path});

  factory SharedFolder.fromJson(Object? value) {
    final json = JsonReader.of(value);
    return SharedFolder(name: json.string('name', max: 128), path: json.string('path', max: 1024));
  }

  final String name;
  final String path;

  Map<String, Object?> toJson() => {'name': name, 'path': path};
}

/// Everything the host remembers between runs, except its private key.
@immutable
class HostConfig {
  const HostConfig({
    required this.deviceName,
    this.server,
    this.devices = const [],
    this.apps = const [],
    this.folders = const [],
    this.receiveFolder,
    this.clipboardSync = true,
    this.keepAwake = true,
    this.language = LanguageChoice.system,
    this.appearance = AppearanceChoice.system,
    this.closeHintShown = false,
  });

  /// Reads each field on its own, so one damaged value doesn't cost the others.
  factory HostConfig.fromJson(JsonReader json, {required String defaultName}) {
    T read<T>(T Function() reader, T fallback) {
      try {
        return reader();
      } on ProtocolException {
        return fallback;
      }
    }

    List<T> readList<T>(String key, T Function(Object? item) decode) {
      final raw = json.raw[key];
      if (raw is! List<Object?>) return const [];
      return [
        for (final item in raw)
          if (read<T?>(() => decode(item), null) case final T value) value,
      ];
    }

    final server = read<Uri?>(() => parseServerUrl(json.string('server', max: 512)), null);
    return HostConfig(
      deviceName: read(() => json.string('deviceName', max: 64), defaultName),
      server: server != null && isServerUrlAllowed(server) ? server : null,
      devices: readList('devices', PairedDevice.fromJson),
      apps: readList('apps', ApprovedApp.fromJson),
      folders: readList('folders', SharedFolder.fromJson),
      receiveFolder: read(() => json.string('receiveFolder', max: 1024), null),
      clipboardSync: read(() => json.boolean('clipboardSync'), true),
      keepAwake: read(() => json.boolean('keepAwake'), true),
      language: read(
        () => json.enumValue('language', LanguageChoice.values),
        LanguageChoice.system,
      ),
      appearance: read(
        () => json.enumValue('appearance', AppearanceChoice.values),
        AppearanceChoice.system,
      ),
      closeHintShown: read(() => json.boolean('closeHintShown'), false),
    );
  }

  static const int formatVersion = 1;

  final String deviceName;
  final Uri? server;
  final List<PairedDevice> devices;
  final List<ApprovedApp> apps;
  final List<SharedFolder> folders;

  /// Null means the default folder below Downloads.
  final String? receiveFolder;
  final bool clipboardSync;
  final bool keepAwake;
  final LanguageChoice language;
  final AppearanceChoice appearance;
  final bool closeHintShown;

  PairedDevice? device(String id) => devices.where((device) => device.id == id).firstOrNull;

  HostConfig withDevice(PairedDevice device) => copyWith(
    devices: [
      for (final other in devices)
        if (other.id != device.id) other,
      device,
    ],
  );

  HostConfig withoutDevice(String id) => copyWith(
    devices: [
      for (final device in devices)
        if (device.id != id) device,
    ],
  );

  /// This version, reduced to the phones, apps and folders that [newer] still allows.
  HostConfig withoutRightsMissingIn(HostConfig newer) => copyWith(
    devices: [
      for (final device in devices)
        if (newer.device(device.id) != null) device,
    ],
    apps: [
      for (final app in apps)
        if (newer.apps.where((other) => other.path == app.path).firstOrNull case final other?)
          other.kind == app.kind ? app : app.withKind(AppKind.program),
    ],
    folders: [
      for (final folder in folders)
        if (newer.folders.any((other) => other.path == folder.path)) folder,
    ],
  );

  HostConfig copyWith({
    String? deviceName,
    Uri? server,
    List<PairedDevice>? devices,
    List<ApprovedApp>? apps,
    List<SharedFolder>? folders,
    String? receiveFolder,
    bool? clipboardSync,
    bool? keepAwake,
    LanguageChoice? language,
    AppearanceChoice? appearance,
    bool? closeHintShown,
  }) => HostConfig(
    deviceName: deviceName ?? this.deviceName,
    server: server ?? this.server,
    devices: List.unmodifiable(devices ?? this.devices),
    apps: List.unmodifiable(apps ?? this.apps),
    folders: List.unmodifiable(folders ?? this.folders),
    receiveFolder: receiveFolder ?? this.receiveFolder,
    clipboardSync: clipboardSync ?? this.clipboardSync,
    keepAwake: keepAwake ?? this.keepAwake,
    language: language ?? this.language,
    appearance: appearance ?? this.appearance,
    closeHintShown: closeHintShown ?? this.closeHintShown,
  );

  Map<String, Object?> toJson() => {
    'version': formatVersion,
    'deviceName': deviceName,
    if (server != null) 'server': server.toString(),
    'devices': [for (final device in devices) device.toJson()],
    'apps': [for (final app in apps) app.toJson()],
    'folders': [for (final folder in folders) folder.toJson()],
    if (receiveFolder != null) 'receiveFolder': receiveFolder,
    'clipboardSync': clipboardSync,
    'keepAwake': keepAwake,
    'language': language.name,
    'appearance': appearance.name,
    'closeHintShown': closeHintShown,
  };
}
