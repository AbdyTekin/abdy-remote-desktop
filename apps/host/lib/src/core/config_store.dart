import 'dart:convert';
import 'dart:io';

import 'package:ard_protocol/ard_protocol.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import 'app_log.dart';
import 'host_config.dart';

/// Reads and writes the configuration file.
///
/// A write goes to a temporary file that then replaces the real one, so a power cut
/// leaves either the old or the new version. The version before that stays as a backup.
class ConfigStore {
  ConfigStore({required this.folder, required this.defaultName, required AppLog log}) : _log = log;

  final Directory folder;
  final String defaultName;
  final AppLog _log;
  Future<void> _queue = Future.value();

  File get _file => File(p.join(folder.path, 'config.json'));
  File get _backup => File(p.join(folder.path, 'config.backup.json'));
  File get _damaged => File(p.join(folder.path, 'config.damaged.json'));

  Future<HostConfig> load() async {
    final current = await _read(_file);
    if (current != null) return current;
    if (_file.existsSync()) {
      _log.add('config', 'damaged');
      await _ignoreErrors(() => _file.copy(_damaged.path));
    }
    final backup = await _read(_backup);
    if (backup != null) {
      _log.add('config', 'restored_from_backup');
      return backup;
    }
    return HostConfig(deviceName: defaultName);
  }

  /// Writes are queued, so two quick changes can't overtake each other.
  Future<void> save(HostConfig config) => _queue = _queue.then((_) => _write(config));

  Future<void> _write(HostConfig config) async {
    try {
      await folder.create(recursive: true);
      // Only a readable file may become the backup. It is written first and loses every
      // right that the new version takes away: a restored backup must not let a revoked
      // phone back in or share a folder again.
      final previous = await _read(_file) ?? await _read(_backup);
      if (previous != null) await _replace(_backup, previous.withoutRightsMissingIn(config));
      await _replace(_file, config);
    } on FileSystemException {
      // Nothing better can be done here: the settings stay valid for this run.
      _log.add('config', 'write_failed');
    }
  }

  Future<void> _replace(File target, HostConfig config) async {
    final temporary = File('${target.path}.tmp');
    final text = const JsonEncoder.withIndent('  ').convert(config.toJson());
    await temporary.writeAsString(text, flush: true);
    await temporary.rename(target.path);
  }

  Future<HostConfig?> _read(File file) async {
    try {
      if (!file.existsSync()) return null;
      final json = JsonReader.parse(await file.readAsString(), maxLength: 4 * 1024 * 1024);
      return HostConfig.fromJson(json, defaultName: defaultName);
    } on ProtocolException {
      return null;
    } on FileSystemException {
      return null;
    }
  }

  Future<void> _ignoreErrors(Future<Object?> Function() action) async {
    try {
      await action();
    } on FileSystemException {
      // The copy is only for later inspection.
    }
  }
}

/// The current configuration. Every change is saved right away.
class ConfigController extends ValueNotifier<HostConfig> {
  ConfigController(super.value, {Future<void> Function(HostConfig config)? save}) : _save = save;

  final Future<void> Function(HostConfig config)? _save;

  Future<void> update(HostConfig Function(HostConfig config) change) async {
    value = change(value);
    await _save?.call(value);
  }
}
