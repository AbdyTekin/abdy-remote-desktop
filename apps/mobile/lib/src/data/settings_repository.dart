import 'package:drift/drift.dart';

import 'app_settings.dart';
import 'database.dart';

/// Key-value settings, including small internal values such as the sync position.
class SettingsRepository {
  const SettingsRepository(this._db);

  final AppDatabase _db;

  Future<AppSettings> load() async {
    final rows = await _db.select(_db.settings).get();
    return AppSettings.fromMap({for (final row in rows) row.key: row.value});
  }

  Future<void> save(AppSettings settings) => _db.transaction(() async {
    for (final MapEntry(:key, :value) in settings.toMap().entries) {
      await write(key, value);
    }
  });

  Future<String?> read(String key) async =>
      (await (_db.select(_db.settings)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> write(String key, String? value) async {
    if (value == null) {
      await (_db.delete(_db.settings)..where((t) => t.key.equals(key))).go();
    } else {
      await _db
          .into(_db.settings)
          .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));
    }
  }
}
