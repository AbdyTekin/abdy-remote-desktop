import 'package:postgres/postgres.dart';

/// Schema changes in order. Never edit an entry that has been released: add a new one.
const List<String> kMigrations = [
  '''
CREATE TABLE devices (
  id            text PRIMARY KEY,
  public_key    text NOT NULL,
  kind          text NOT NULL CHECK (kind IN ('host', 'client')),
  name          text NOT NULL,
  app_version   text NOT NULL,
  mac_addresses text[] NOT NULL DEFAULT '{}',
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE pairings (
  host_id    text NOT NULL REFERENCES devices (id) ON DELETE CASCADE,
  client_id  text NOT NULL REFERENCES devices (id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (host_id, client_id)
);
CREATE INDEX pairings_client_idx ON pairings (client_id);

CREATE TABLE presence (
  device_id text PRIMARY KEY REFERENCES devices (id) ON DELETE CASCADE,
  online    boolean NOT NULL,
  last_seen timestamptz NOT NULL
);

-- The ID is chosen by the client, so it is only unique per client.
CREATE TABLE session_logs (
  client_id    text NOT NULL REFERENCES devices (id) ON DELETE CASCADE,
  id           text NOT NULL,
  host_id      text NOT NULL REFERENCES devices (id) ON DELETE CASCADE,
  started_at   bigint NOT NULL,
  duration     bigint NOT NULL,
  mode         text NOT NULL,
  connection   text NOT NULL,
  end_reason   text NOT NULL,
  rtt          bigint,
  first_frame  bigint,
  recorded_at  timestamptz NOT NULL DEFAULT now(),
  PRIMARY KEY (client_id, id)
);
CREATE INDEX session_logs_host_idx ON session_logs (host_id, started_at DESC);

-- Items hang on the host and not on a pairing, so they outlive the phone (FR-62).
CREATE SEQUENCE sync_revision;
CREATE TABLE sync_items (
  host_id    text NOT NULL REFERENCES devices (id) ON DELETE CASCADE,
  kind       text NOT NULL,
  id         text NOT NULL,
  updated_at bigint NOT NULL,
  data       text NOT NULL,
  deleted    boolean NOT NULL,
  revision   bigint NOT NULL DEFAULT nextval('sync_revision'),
  PRIMARY KEY (host_id, kind, id)
);
CREATE INDEX sync_items_revision_idx ON sync_items (revision);
''',
];

/// Keys of the advisory locks this server uses.
abstract final class AdvisoryLock {
  static const int migrations = 0x41524401;

  /// Held while sync revisions are handed out. Without it a transaction could commit a
  /// lower revision after a reader has already moved its cursor past it.
  static const int syncRevisions = 0x41524402;
}

/// Brings the schema up to date in one transaction and returns its version.
Future<int> migrate(Pool<void> pool, {List<String> migrations = kMigrations}) => pool.runTx((
  tx,
) async {
  await tx.execute('SELECT pg_advisory_xact_lock(${AdvisoryLock.migrations})');
  await tx.execute(
    'CREATE TABLE IF NOT EXISTS schema_migrations '
    '(version integer PRIMARY KEY, applied_at timestamptz NOT NULL DEFAULT now())',
  );
  final rows = await tx.execute('SELECT coalesce(max(version), 0) FROM schema_migrations');
  final current = rows.first[0]! as int;
  if (current > migrations.length) {
    // An older server could silently drop data it doesn't know about.
    throw StateError('database schema $current is newer than this server');
  }
  for (var version = current + 1; version <= migrations.length; version++) {
    await tx.execute(migrations[version - 1], queryMode: QueryMode.simple, ignoreRows: true);
    await tx.execute(r'INSERT INTO schema_migrations (version) VALUES ($1)', parameters: [version]);
  }
  return migrations.length;
});
