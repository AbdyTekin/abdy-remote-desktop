import 'package:ard_protocol/ard_protocol.dart';
import 'package:drift/drift.dart';

import 'converters.dart';

/// Paired computers. The device key pinned here is what every message is checked with; it
/// is public, so it may be in the database (the phone's own seed is not, see SecretStore).
@DataClassName('HostRow')
class Hosts extends Table {
  TextColumn get id => text()();
  TextColumn get server => text()();
  TextColumn get publicKey => text()();

  /// Name reported by the PC.
  TextColumn get name => text()();

  /// Name chosen on the phone; wins over [name].
  TextColumn get alias => text().nullable()();
  IntColumn get pairedAt => integer()();
  IntColumn get lastSeen => integer().nullable()();
  BoolColumn get canWake => boolean().withDefault(const Constant(false))();

  /// True after the PC or the server ended the pairing. The row stays, so the user learns
  /// what happened instead of finding an empty list.
  BoolColumn get revoked => boolean().withDefault(const Constant(false))();

  /// Last telemetry, shown while the PC is offline.
  TextColumn get lastInfo => text().map(const TelemetryConverter()).nullable()();
  IntColumn get lastInfoAt => integer().nullable()();

  /// Apps macros may open, kept so that the macro editor works offline.
  TextColumn get apps =>
      text().map(const AllowedAppsConverter()).withDefault(const Constant('[]'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Finished sessions (FR-63). The index was added in version 2: the history of one PC is
/// always read newest first.
@TableIndex(name: 'session_logs_by_host', columns: {#hostId, #startedAt})
@DataClassName('SessionLogRow')
class SessionLogs extends Table {
  TextColumn get id => text()();
  TextColumn get hostId => text()();
  IntColumn get startedAt => integer()();
  IntColumn get durationSeconds => integer()();
  TextColumn get mode => textEnum<SessionMode>()();
  TextColumn get connection => textEnum<ConnectionKind>()();
  TextColumn get endReason => text()();
  IntColumn get averageRttMs => integer().nullable()();
  IntColumn get firstFrameMs => integer().nullable()();

  /// False until the server has a copy.
  BoolColumn get uploaded => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// The shortcut bar of each PC (FR-23).
@DataClassName('ShortcutLayoutRow')
class ShortcutLayouts extends Table {
  TextColumn get hostId => text()();
  TextColumn get id => text()();
  TextColumn get data => text().map(const JsonMapConverter())();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {hostId, id};
}

@DataClassName('MacroRow')
class Macros extends Table {
  TextColumn get hostId => text()();
  TextColumn get id => text()();
  IntColumn get position => integer()();

  /// Name, icon, colour and steps in the form the server backs up.
  TextColumn get data => text().map(const JsonMapConverter())();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {hostId, id};
}

enum TransferDirection { send, receive }

enum TransferState { queued, running, done, failed, cancelled }

@DataClassName('TransferRow')
class Transfers extends Table {
  TextColumn get id => text()();
  TextColumn get hostId => text()();
  TextColumn get direction => textEnum<TransferDirection>()();
  TextColumn get name => text()();
  IntColumn get size => integer()();
  TextColumn get state => textEnum<TransferState>()();

  /// Stable error code when [state] is failed.
  TextColumn get code => text().nullable()();

  /// Where a received file is, so that it can be opened later. Added in version 2.
  TextColumn get savedUri => text().nullable()();
  IntColumn get createdAt => integer()();
  IntColumn get finishedAt => integer().nullable()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

/// Changes that the server hasn't confirmed yet (FR-62). One row per record: only the
/// newest version matters, because the newest one wins anyway.
@DataClassName('SyncQueueRow')
class SyncQueue extends Table {
  TextColumn get hostId => text()();
  TextColumn get kind => textEnum<SyncKind>()();
  TextColumn get itemId => text()();
  IntColumn get updatedAt => integer()();
  TextColumn get data => text().map(const JsonMapConverter())();
  BoolColumn get deleted => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {hostId, kind, itemId};
}

/// Versions of macros and layouts that this phone didn't write: from an earlier phone, from
/// another one, or made up by the server. They wait here until the user has looked at them.
/// Nothing in this table ever runs or takes effect. Added in version 3.
@DataClassName('RestoredItemRow')
class RestoredItems extends Table {
  TextColumn get hostId => text()();
  TextColumn get kind => textEnum<SyncKind>()();
  TextColumn get itemId => text()();
  IntColumn get updatedAt => integer()();
  TextColumn get data => text().map(const JsonMapConverter())();

  /// The other side deleted the record.
  BoolColumn get deleted => boolean()();

  @override
  Set<Column<Object>> get primaryKey => {hostId, kind, itemId};
}

/// Time of the newest version of each record this phone has ever written, kept even after
/// the record or its PC was removed. Without it the server could bring a deleted macro back
/// by sending an old version, whose signature is still valid. Added in version 3.
@DataClassName('SyncVersionRow')
class SyncVersions extends Table {
  TextColumn get hostId => text()();
  TextColumn get kind => textEnum<SyncKind>()();
  TextColumn get itemId => text()();
  IntColumn get updatedAt => integer()();

  @override
  Set<Column<Object>> get primaryKey => {hostId, kind, itemId};
}
