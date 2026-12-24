import 'dart:convert';
import 'dart:io';

import 'package:ard_host/src/core/app_log.dart';
import 'package:ard_host/src/core/config_store.dart';
import 'package:ard_host/src/core/host_config.dart';
import 'package:ard_host/src/core/host_paths.dart';
import 'package:ard_host/src/core/identity_store.dart';
import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory folder;
  late AppLog log;
  late ConfigStore store;
  late HostConfig full;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('ard-config-');
    log = AppLog();
    store = ConfigStore(folder: folder, defaultName: 'Varsayılan', log: log);
    final phone = await DeviceIdentity.generate();
    full = HostConfig(
      deviceName: 'Dizüstü',
      server: Uri.parse('https://ard.example.ts.net'),
      devices: [
        PairedDevice(
          publicKey: phone.publicKey,
          name: 'Telefon',
          pairedAt: DateTime(2026, 12),
          server: 'https://ard.example.ts.net',
          lastSessionAt: DateTime(2026, 12, 24),
        ),
      ],
      apps: const [
        ApprovedApp(id: 'a', name: 'Not Defteri', path: r'C:\Windows\notepad.exe'),
        ApprovedApp(id: 'z', name: 'Zen', path: r'C:\zen.exe', kind: AppKind.browser),
      ],
      folders: const [SharedFolder(name: 'Belgeler', path: r'C:\Belgeler')],
      receiveFolder: r'D:\Gelen',
      clipboardSync: false,
      keepAwake: false,
      language: LanguageChoice.en,
      appearance: AppearanceChoice.dark,
      closeHintShown: true,
    );
  });

  tearDown(() => folder.deleteSync(recursive: true));

  File file(String name) => File(p.join(folder.path, name));

  test('starts with defaults that share nothing', () async {
    final config = await store.load();
    expect(config.deviceName, 'Varsayılan');
    expect(config.server, isNull);
    expect(config.apps, isEmpty);
    expect(config.folders, isEmpty);
  });

  test('an older version of the settings gives back no right that was taken away', () {
    final newer = full.copyWith(apps: [for (final app in full.apps) app.withKind(AppKind.program)]);
    final kept = full.withoutRightsMissingIn(newer).apps;
    expect(kept.map((app) => app.kind), [AppKind.program, AppKind.program]);
    expect(full.withoutRightsMissingIn(full).apps.last.kind, AppKind.browser);
  });

  test('keeps every value', () async {
    await store.save(full);
    final loaded = await store.load();
    expect(jsonEncode(loaded.toJson()), jsonEncode(full.toJson()));
  });

  test('falls back to the backup when the file is damaged', () async {
    await store.save(full);
    await store.save(full.copyWith(deviceName: 'Yeni ad'));
    file('config.json').writeAsStringSync('{"deviceName": "Yen');
    final loaded = await store.load();
    expect(loaded.deviceName, 'Dizüstü');
    expect(loaded.devices, hasLength(1));
    expect(file('config.damaged.json').existsSync(), isTrue);
    expect(log.entries.map((e) => e.code), ['damaged', 'restored_from_backup']);
  });

  test('a damaged file never replaces the backup', () async {
    await store.save(full);
    await store.save(full);
    file('config.json').writeAsStringSync('garbage');
    await store.save(full.copyWith(deviceName: 'Sonraki'));
    file('config.json').writeAsStringSync('garbage');
    expect((await store.load()).deviceName, 'Dizüstü');
  });

  test('a restored backup does not bring back rights that were taken away', () async {
    await store.save(full);
    await store.save(full.copyWith(deviceName: 'Yeni ad'));
    await store.save(full.copyWith(devices: [], apps: [], folders: []));
    // Torn by a power cut.
    file('config.json').writeAsBytesSync(List.filled(500, 0));
    final loaded = await store.load();
    expect(loaded.deviceName, 'Yeni ad');
    expect(loaded.devices, isEmpty);
    expect(loaded.apps, isEmpty);
    expect(loaded.folders, isEmpty);
  });

  test('starts fresh when everything is damaged', () async {
    file('config.json').writeAsBytesSync([0, 159, 146, 150]);
    file('config.backup.json').writeAsStringSync('[]');
    expect((await store.load()).deviceName, 'Varsayılan');
  });

  test('one bad value does not cost the others', () async {
    await store.save(full);
    final json = jsonDecode(file('config.json').readAsStringSync()) as Map<String, Object?>;
    (json['devices']! as List<Object?>).add({'publicKey': 'x', 'name': 'Bozuk', 'pairedAt': 1});
    json['keepAwake'] = 'maybe';
    // Written by hand: a public address without encryption.
    json['server'] = 'http://example.com';
    file('config.json').writeAsStringSync(jsonEncode(json));
    final loaded = await store.load();
    expect(loaded.devices.single.name, 'Telefon');
    expect(loaded.keepAwake, isTrue);
    expect(loaded.server, isNull);
    expect(loaded.folders, hasLength(1));
  });

  test('a profile has its own folders', () {
    HostPaths paths(String? profile) =>
        HostPaths.fromEnvironment({'LOCALAPPDATA': folder.path, 'ARD_PROFILE': ?profile});
    expect(paths(null).profile, isEmpty);
    expect(paths('test-1').configFolder.path, isNot(paths(null).configFolder.path));
    expect(paths('test-1').receiveFolder, isNot(paths(null).receiveFolder));
    expect(paths(r'..\..\x').profile, 'x');
  });

  group('identity', () {
    test('is created once and then kept, per profile', () async {
      final secrets = _MemorySecrets();
      final first = await loadIdentity(secrets, profile: '', log: log);
      final second = await loadIdentity(secrets, profile: '', log: log);
      final other = await loadIdentity(secrets, profile: 'dev', log: log);
      expect((first.isNew, second.isNew, other.isNew), (true, false, true));
      expect(second.identity.deviceId, first.identity.deviceId);
      expect(other.identity.deviceId, isNot(first.identity.deviceId));
    });

    test('is replaced when it is damaged or unreadable', () async {
      final secrets = _MemorySecrets()..values['ard_host_seed'] = '???';
      expect((await loadIdentity(secrets, profile: '', log: log)).isNew, isTrue);
      secrets.fails = true;
      expect((await loadIdentity(secrets, profile: '', log: log)).isNew, isTrue);
    });
  });
}

class _MemorySecrets implements SecretStore {
  final Map<String, String> values = {};
  bool fails = false;

  @override
  Future<String?> read(String key) async {
    if (fails) throw PlatformException(code: 'x');
    return values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    if (fails) throw PlatformException(code: 'x');
    values[key] = value;
  }
}
