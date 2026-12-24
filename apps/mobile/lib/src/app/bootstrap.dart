import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../data/history_repository.dart';
import '../data/settings_repository.dart';
import '../platform/secret_store.dart';
import '../platform/system_bridge.dart';
import 'app.dart';
import 'providers.dart';

/// Loads what the first frame needs and starts the app.
Future<void> bootstrap({
  AppDatabase? database,
  SystemBridge? system,
  SecretStore secrets = const KeystoreSecretStore(),
  List<Override> overrides = const [],
}) async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  _registerFontLicenses();
  final db = database ?? AppDatabase();
  final bridge = system ?? AndroidSystemBridge();
  final identity = await loadIdentity(secrets);
  final settings = await SettingsRepository(db).load();
  await HistoryRepository(db).failInterrupted();
  final deviceName = await bridge.deviceName();
  runApp(
    ProviderScope(
      // A failed provider is a bug or a missing service; repeating it blindly hides both.
      retry: (_, _) => null,
      overrides: [
        databaseProvider.overrideWithValue(db),
        systemBridgeProvider.overrideWithValue(bridge),
        identityProvider.overrideWithValue(identity),
        // The protocol limits names to 64 characters.
        deviceNameProvider.overrideWithValue(deviceName.characters.take(40).toString()),
        initialSettingsProvider.overrideWithValue(settings),
        ...overrides,
      ],
      child: const ArdApp(),
    ),
  );
}

void _registerFontLicenses() {
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in [
      ('Space Grotesk', 'OFL-SpaceGrotesk.txt'),
      ('Inter', 'OFL-Inter.txt'),
    ]) {
      final text = await rootBundle.loadString('packages/ard_ui/fonts/$file');
      yield LicenseEntryWithLineBreaks([name], text);
    }
  });
}
