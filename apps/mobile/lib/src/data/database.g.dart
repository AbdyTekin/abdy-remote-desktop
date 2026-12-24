// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $HostsTable extends Hosts with TableInfo<$HostsTable, HostRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HostsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _serverMeta = const VerificationMeta('server');
  @override
  late final GeneratedColumn<String> server = GeneratedColumn<String>(
    'server',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _publicKeyMeta = const VerificationMeta('publicKey');
  @override
  late final GeneratedColumn<String> publicKey = GeneratedColumn<String>(
    'public_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _aliasMeta = const VerificationMeta('alias');
  @override
  late final GeneratedColumn<String> alias = GeneratedColumn<String>(
    'alias',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pairedAtMeta = const VerificationMeta('pairedAt');
  @override
  late final GeneratedColumn<int> pairedAt = GeneratedColumn<int>(
    'paired_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastSeenMeta = const VerificationMeta('lastSeen');
  @override
  late final GeneratedColumn<int> lastSeen = GeneratedColumn<int>(
    'last_seen',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _canWakeMeta = const VerificationMeta('canWake');
  @override
  late final GeneratedColumn<bool> canWake = GeneratedColumn<bool>(
    'can_wake',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("can_wake" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _revokedMeta = const VerificationMeta('revoked');
  @override
  late final GeneratedColumn<bool> revoked = GeneratedColumn<bool>(
    'revoked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("revoked" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  late final GeneratedColumnWithTypeConverter<Telemetry?, String> lastInfo =
      GeneratedColumn<String>(
        'last_info',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<Telemetry?>($HostsTable.$converterlastInfon);
  static const VerificationMeta _lastInfoAtMeta = const VerificationMeta('lastInfoAt');
  @override
  late final GeneratedColumn<int> lastInfoAt = GeneratedColumn<int>(
    'last_info_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<List<AllowedApp>, String> apps =
      GeneratedColumn<String>(
        'apps',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        defaultValue: const Constant('[]'),
      ).withConverter<List<AllowedApp>>($HostsTable.$converterapps);
  @override
  List<GeneratedColumn> get $columns => [
    id,
    server,
    publicKey,
    name,
    alias,
    pairedAt,
    lastSeen,
    canWake,
    revoked,
    lastInfo,
    lastInfoAt,
    apps,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'hosts';
  @override
  VerificationContext validateIntegrity(Insertable<HostRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('server')) {
      context.handle(_serverMeta, server.isAcceptableOrUnknown(data['server']!, _serverMeta));
    } else if (isInserting) {
      context.missing(_serverMeta);
    }
    if (data.containsKey('public_key')) {
      context.handle(
        _publicKeyMeta,
        publicKey.isAcceptableOrUnknown(data['public_key']!, _publicKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_publicKeyMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('alias')) {
      context.handle(_aliasMeta, alias.isAcceptableOrUnknown(data['alias']!, _aliasMeta));
    }
    if (data.containsKey('paired_at')) {
      context.handle(
        _pairedAtMeta,
        pairedAt.isAcceptableOrUnknown(data['paired_at']!, _pairedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_pairedAtMeta);
    }
    if (data.containsKey('last_seen')) {
      context.handle(
        _lastSeenMeta,
        lastSeen.isAcceptableOrUnknown(data['last_seen']!, _lastSeenMeta),
      );
    }
    if (data.containsKey('can_wake')) {
      context.handle(_canWakeMeta, canWake.isAcceptableOrUnknown(data['can_wake']!, _canWakeMeta));
    }
    if (data.containsKey('revoked')) {
      context.handle(_revokedMeta, revoked.isAcceptableOrUnknown(data['revoked']!, _revokedMeta));
    }
    if (data.containsKey('last_info_at')) {
      context.handle(
        _lastInfoAtMeta,
        lastInfoAt.isAcceptableOrUnknown(data['last_info_at']!, _lastInfoAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HostRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HostRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      server: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server'],
      )!,
      publicKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}public_key'],
      )!,
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      alias: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}alias'],
      ),
      pairedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paired_at'],
      )!,
      lastSeen: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen'],
      ),
      canWake: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}can_wake'],
      )!,
      revoked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}revoked'],
      )!,
      lastInfo: $HostsTable.$converterlastInfon.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}last_info']),
      ),
      lastInfoAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_info_at'],
      ),
      apps: $HostsTable.$converterapps.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}apps'])!,
      ),
    );
  }

  @override
  $HostsTable createAlias(String alias) {
    return $HostsTable(attachedDatabase, alias);
  }

  static TypeConverter<Telemetry, String> $converterlastInfo = const TelemetryConverter();
  static TypeConverter<Telemetry?, String?> $converterlastInfon = NullAwareTypeConverter.wrap(
    $converterlastInfo,
  );
  static TypeConverter<List<AllowedApp>, String> $converterapps = const AllowedAppsConverter();
}

class HostRow extends DataClass implements Insertable<HostRow> {
  final String id;
  final String server;
  final String publicKey;

  /// Name reported by the PC.
  final String name;

  /// Name chosen on the phone; wins over [name].
  final String? alias;
  final int pairedAt;
  final int? lastSeen;
  final bool canWake;

  /// True after the PC or the server ended the pairing. The row stays, so the user learns
  /// what happened instead of finding an empty list.
  final bool revoked;

  /// Last telemetry, shown while the PC is offline.
  final Telemetry? lastInfo;
  final int? lastInfoAt;

  /// Apps macros may open, kept so that the macro editor works offline.
  final List<AllowedApp> apps;
  const HostRow({
    required this.id,
    required this.server,
    required this.publicKey,
    required this.name,
    this.alias,
    required this.pairedAt,
    this.lastSeen,
    required this.canWake,
    required this.revoked,
    this.lastInfo,
    this.lastInfoAt,
    required this.apps,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['server'] = Variable<String>(server);
    map['public_key'] = Variable<String>(publicKey);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || alias != null) {
      map['alias'] = Variable<String>(alias);
    }
    map['paired_at'] = Variable<int>(pairedAt);
    if (!nullToAbsent || lastSeen != null) {
      map['last_seen'] = Variable<int>(lastSeen);
    }
    map['can_wake'] = Variable<bool>(canWake);
    map['revoked'] = Variable<bool>(revoked);
    if (!nullToAbsent || lastInfo != null) {
      map['last_info'] = Variable<String>($HostsTable.$converterlastInfon.toSql(lastInfo));
    }
    if (!nullToAbsent || lastInfoAt != null) {
      map['last_info_at'] = Variable<int>(lastInfoAt);
    }
    {
      map['apps'] = Variable<String>($HostsTable.$converterapps.toSql(apps));
    }
    return map;
  }

  HostsCompanion toCompanion(bool nullToAbsent) {
    return HostsCompanion(
      id: Value(id),
      server: Value(server),
      publicKey: Value(publicKey),
      name: Value(name),
      alias: alias == null && nullToAbsent ? const Value.absent() : Value(alias),
      pairedAt: Value(pairedAt),
      lastSeen: lastSeen == null && nullToAbsent ? const Value.absent() : Value(lastSeen),
      canWake: Value(canWake),
      revoked: Value(revoked),
      lastInfo: lastInfo == null && nullToAbsent ? const Value.absent() : Value(lastInfo),
      lastInfoAt: lastInfoAt == null && nullToAbsent ? const Value.absent() : Value(lastInfoAt),
      apps: Value(apps),
    );
  }

  factory HostRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HostRow(
      id: serializer.fromJson<String>(json['id']),
      server: serializer.fromJson<String>(json['server']),
      publicKey: serializer.fromJson<String>(json['publicKey']),
      name: serializer.fromJson<String>(json['name']),
      alias: serializer.fromJson<String?>(json['alias']),
      pairedAt: serializer.fromJson<int>(json['pairedAt']),
      lastSeen: serializer.fromJson<int?>(json['lastSeen']),
      canWake: serializer.fromJson<bool>(json['canWake']),
      revoked: serializer.fromJson<bool>(json['revoked']),
      lastInfo: serializer.fromJson<Telemetry?>(json['lastInfo']),
      lastInfoAt: serializer.fromJson<int?>(json['lastInfoAt']),
      apps: serializer.fromJson<List<AllowedApp>>(json['apps']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'server': serializer.toJson<String>(server),
      'publicKey': serializer.toJson<String>(publicKey),
      'name': serializer.toJson<String>(name),
      'alias': serializer.toJson<String?>(alias),
      'pairedAt': serializer.toJson<int>(pairedAt),
      'lastSeen': serializer.toJson<int?>(lastSeen),
      'canWake': serializer.toJson<bool>(canWake),
      'revoked': serializer.toJson<bool>(revoked),
      'lastInfo': serializer.toJson<Telemetry?>(lastInfo),
      'lastInfoAt': serializer.toJson<int?>(lastInfoAt),
      'apps': serializer.toJson<List<AllowedApp>>(apps),
    };
  }

  HostRow copyWith({
    String? id,
    String? server,
    String? publicKey,
    String? name,
    Value<String?> alias = const Value.absent(),
    int? pairedAt,
    Value<int?> lastSeen = const Value.absent(),
    bool? canWake,
    bool? revoked,
    Value<Telemetry?> lastInfo = const Value.absent(),
    Value<int?> lastInfoAt = const Value.absent(),
    List<AllowedApp>? apps,
  }) => HostRow(
    id: id ?? this.id,
    server: server ?? this.server,
    publicKey: publicKey ?? this.publicKey,
    name: name ?? this.name,
    alias: alias.present ? alias.value : this.alias,
    pairedAt: pairedAt ?? this.pairedAt,
    lastSeen: lastSeen.present ? lastSeen.value : this.lastSeen,
    canWake: canWake ?? this.canWake,
    revoked: revoked ?? this.revoked,
    lastInfo: lastInfo.present ? lastInfo.value : this.lastInfo,
    lastInfoAt: lastInfoAt.present ? lastInfoAt.value : this.lastInfoAt,
    apps: apps ?? this.apps,
  );
  HostRow copyWithCompanion(HostsCompanion data) {
    return HostRow(
      id: data.id.present ? data.id.value : this.id,
      server: data.server.present ? data.server.value : this.server,
      publicKey: data.publicKey.present ? data.publicKey.value : this.publicKey,
      name: data.name.present ? data.name.value : this.name,
      alias: data.alias.present ? data.alias.value : this.alias,
      pairedAt: data.pairedAt.present ? data.pairedAt.value : this.pairedAt,
      lastSeen: data.lastSeen.present ? data.lastSeen.value : this.lastSeen,
      canWake: data.canWake.present ? data.canWake.value : this.canWake,
      revoked: data.revoked.present ? data.revoked.value : this.revoked,
      lastInfo: data.lastInfo.present ? data.lastInfo.value : this.lastInfo,
      lastInfoAt: data.lastInfoAt.present ? data.lastInfoAt.value : this.lastInfoAt,
      apps: data.apps.present ? data.apps.value : this.apps,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HostRow(')
          ..write('id: $id, ')
          ..write('server: $server, ')
          ..write('publicKey: $publicKey, ')
          ..write('name: $name, ')
          ..write('alias: $alias, ')
          ..write('pairedAt: $pairedAt, ')
          ..write('lastSeen: $lastSeen, ')
          ..write('canWake: $canWake, ')
          ..write('revoked: $revoked, ')
          ..write('lastInfo: $lastInfo, ')
          ..write('lastInfoAt: $lastInfoAt, ')
          ..write('apps: $apps')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    server,
    publicKey,
    name,
    alias,
    pairedAt,
    lastSeen,
    canWake,
    revoked,
    lastInfo,
    lastInfoAt,
    apps,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HostRow &&
          other.id == this.id &&
          other.server == this.server &&
          other.publicKey == this.publicKey &&
          other.name == this.name &&
          other.alias == this.alias &&
          other.pairedAt == this.pairedAt &&
          other.lastSeen == this.lastSeen &&
          other.canWake == this.canWake &&
          other.revoked == this.revoked &&
          other.lastInfo == this.lastInfo &&
          other.lastInfoAt == this.lastInfoAt &&
          other.apps == this.apps);
}

class HostsCompanion extends UpdateCompanion<HostRow> {
  final Value<String> id;
  final Value<String> server;
  final Value<String> publicKey;
  final Value<String> name;
  final Value<String?> alias;
  final Value<int> pairedAt;
  final Value<int?> lastSeen;
  final Value<bool> canWake;
  final Value<bool> revoked;
  final Value<Telemetry?> lastInfo;
  final Value<int?> lastInfoAt;
  final Value<List<AllowedApp>> apps;
  final Value<int> rowid;
  const HostsCompanion({
    this.id = const Value.absent(),
    this.server = const Value.absent(),
    this.publicKey = const Value.absent(),
    this.name = const Value.absent(),
    this.alias = const Value.absent(),
    this.pairedAt = const Value.absent(),
    this.lastSeen = const Value.absent(),
    this.canWake = const Value.absent(),
    this.revoked = const Value.absent(),
    this.lastInfo = const Value.absent(),
    this.lastInfoAt = const Value.absent(),
    this.apps = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  HostsCompanion.insert({
    required String id,
    required String server,
    required String publicKey,
    required String name,
    this.alias = const Value.absent(),
    required int pairedAt,
    this.lastSeen = const Value.absent(),
    this.canWake = const Value.absent(),
    this.revoked = const Value.absent(),
    this.lastInfo = const Value.absent(),
    this.lastInfoAt = const Value.absent(),
    this.apps = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       server = Value(server),
       publicKey = Value(publicKey),
       name = Value(name),
       pairedAt = Value(pairedAt);
  static Insertable<HostRow> custom({
    Expression<String>? id,
    Expression<String>? server,
    Expression<String>? publicKey,
    Expression<String>? name,
    Expression<String>? alias,
    Expression<int>? pairedAt,
    Expression<int>? lastSeen,
    Expression<bool>? canWake,
    Expression<bool>? revoked,
    Expression<String>? lastInfo,
    Expression<int>? lastInfoAt,
    Expression<String>? apps,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (server != null) 'server': server,
      if (publicKey != null) 'public_key': publicKey,
      if (name != null) 'name': name,
      if (alias != null) 'alias': alias,
      if (pairedAt != null) 'paired_at': pairedAt,
      if (lastSeen != null) 'last_seen': lastSeen,
      if (canWake != null) 'can_wake': canWake,
      if (revoked != null) 'revoked': revoked,
      if (lastInfo != null) 'last_info': lastInfo,
      if (lastInfoAt != null) 'last_info_at': lastInfoAt,
      if (apps != null) 'apps': apps,
      if (rowid != null) 'rowid': rowid,
    });
  }

  HostsCompanion copyWith({
    Value<String>? id,
    Value<String>? server,
    Value<String>? publicKey,
    Value<String>? name,
    Value<String?>? alias,
    Value<int>? pairedAt,
    Value<int?>? lastSeen,
    Value<bool>? canWake,
    Value<bool>? revoked,
    Value<Telemetry?>? lastInfo,
    Value<int?>? lastInfoAt,
    Value<List<AllowedApp>>? apps,
    Value<int>? rowid,
  }) {
    return HostsCompanion(
      id: id ?? this.id,
      server: server ?? this.server,
      publicKey: publicKey ?? this.publicKey,
      name: name ?? this.name,
      alias: alias ?? this.alias,
      pairedAt: pairedAt ?? this.pairedAt,
      lastSeen: lastSeen ?? this.lastSeen,
      canWake: canWake ?? this.canWake,
      revoked: revoked ?? this.revoked,
      lastInfo: lastInfo ?? this.lastInfo,
      lastInfoAt: lastInfoAt ?? this.lastInfoAt,
      apps: apps ?? this.apps,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (server.present) {
      map['server'] = Variable<String>(server.value);
    }
    if (publicKey.present) {
      map['public_key'] = Variable<String>(publicKey.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (alias.present) {
      map['alias'] = Variable<String>(alias.value);
    }
    if (pairedAt.present) {
      map['paired_at'] = Variable<int>(pairedAt.value);
    }
    if (lastSeen.present) {
      map['last_seen'] = Variable<int>(lastSeen.value);
    }
    if (canWake.present) {
      map['can_wake'] = Variable<bool>(canWake.value);
    }
    if (revoked.present) {
      map['revoked'] = Variable<bool>(revoked.value);
    }
    if (lastInfo.present) {
      map['last_info'] = Variable<String>($HostsTable.$converterlastInfon.toSql(lastInfo.value));
    }
    if (lastInfoAt.present) {
      map['last_info_at'] = Variable<int>(lastInfoAt.value);
    }
    if (apps.present) {
      map['apps'] = Variable<String>($HostsTable.$converterapps.toSql(apps.value));
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HostsCompanion(')
          ..write('id: $id, ')
          ..write('server: $server, ')
          ..write('publicKey: $publicKey, ')
          ..write('name: $name, ')
          ..write('alias: $alias, ')
          ..write('pairedAt: $pairedAt, ')
          ..write('lastSeen: $lastSeen, ')
          ..write('canWake: $canWake, ')
          ..write('revoked: $revoked, ')
          ..write('lastInfo: $lastInfo, ')
          ..write('lastInfoAt: $lastInfoAt, ')
          ..write('apps: $apps, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SessionLogsTable extends SessionLogs with TableInfo<$SessionLogsTable, SessionLogRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionLogsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta('startedAt');
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _durationSecondsMeta = const VerificationMeta('durationSeconds');
  @override
  late final GeneratedColumn<int> durationSeconds = GeneratedColumn<int>(
    'duration_seconds',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SessionMode, String> mode = GeneratedColumn<String>(
    'mode',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SessionMode>($SessionLogsTable.$convertermode);
  @override
  late final GeneratedColumnWithTypeConverter<ConnectionKind, String> connection =
      GeneratedColumn<String>(
        'connection',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ConnectionKind>($SessionLogsTable.$converterconnection);
  static const VerificationMeta _endReasonMeta = const VerificationMeta('endReason');
  @override
  late final GeneratedColumn<String> endReason = GeneratedColumn<String>(
    'end_reason',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _averageRttMsMeta = const VerificationMeta('averageRttMs');
  @override
  late final GeneratedColumn<int> averageRttMs = GeneratedColumn<int>(
    'average_rtt_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _firstFrameMsMeta = const VerificationMeta('firstFrameMs');
  @override
  late final GeneratedColumn<int> firstFrameMs = GeneratedColumn<int>(
    'first_frame_ms',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _uploadedMeta = const VerificationMeta('uploaded');
  @override
  late final GeneratedColumn<bool> uploaded = GeneratedColumn<bool>(
    'uploaded',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("uploaded" IN (0, 1))'),
    defaultValue: const Constant(false),
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hostId,
    startedAt,
    durationSeconds,
    mode,
    connection,
    endReason,
    averageRttMs,
    firstFrameMs,
    uploaded,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_logs';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionLogRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(_hostIdMeta, hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta));
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    if (data.containsKey('duration_seconds')) {
      context.handle(
        _durationSecondsMeta,
        durationSeconds.isAcceptableOrUnknown(data['duration_seconds']!, _durationSecondsMeta),
      );
    } else if (isInserting) {
      context.missing(_durationSecondsMeta);
    }
    if (data.containsKey('end_reason')) {
      context.handle(
        _endReasonMeta,
        endReason.isAcceptableOrUnknown(data['end_reason']!, _endReasonMeta),
      );
    } else if (isInserting) {
      context.missing(_endReasonMeta);
    }
    if (data.containsKey('average_rtt_ms')) {
      context.handle(
        _averageRttMsMeta,
        averageRttMs.isAcceptableOrUnknown(data['average_rtt_ms']!, _averageRttMsMeta),
      );
    }
    if (data.containsKey('first_frame_ms')) {
      context.handle(
        _firstFrameMsMeta,
        firstFrameMs.isAcceptableOrUnknown(data['first_frame_ms']!, _firstFrameMsMeta),
      );
    }
    if (data.containsKey('uploaded')) {
      context.handle(
        _uploadedMeta,
        uploaded.isAcceptableOrUnknown(data['uploaded']!, _uploadedMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionLogRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionLogRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at'],
      )!,
      durationSeconds: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}duration_seconds'],
      )!,
      mode: $SessionLogsTable.$convertermode.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}mode'])!,
      ),
      connection: $SessionLogsTable.$converterconnection.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}connection'],
        )!,
      ),
      endReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}end_reason'],
      )!,
      averageRttMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}average_rtt_ms'],
      ),
      firstFrameMs: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}first_frame_ms'],
      ),
      uploaded: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}uploaded'],
      )!,
    );
  }

  @override
  $SessionLogsTable createAlias(String alias) {
    return $SessionLogsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SessionMode, String, String> $convertermode =
      const EnumNameConverter<SessionMode>(SessionMode.values);
  static JsonTypeConverter2<ConnectionKind, String, String> $converterconnection =
      const EnumNameConverter<ConnectionKind>(ConnectionKind.values);
}

class SessionLogRow extends DataClass implements Insertable<SessionLogRow> {
  final String id;
  final String hostId;
  final int startedAt;
  final int durationSeconds;
  final SessionMode mode;
  final ConnectionKind connection;
  final String endReason;
  final int? averageRttMs;
  final int? firstFrameMs;

  /// False until the server has a copy.
  final bool uploaded;
  const SessionLogRow({
    required this.id,
    required this.hostId,
    required this.startedAt,
    required this.durationSeconds,
    required this.mode,
    required this.connection,
    required this.endReason,
    this.averageRttMs,
    this.firstFrameMs,
    required this.uploaded,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['host_id'] = Variable<String>(hostId);
    map['started_at'] = Variable<int>(startedAt);
    map['duration_seconds'] = Variable<int>(durationSeconds);
    {
      map['mode'] = Variable<String>($SessionLogsTable.$convertermode.toSql(mode));
    }
    {
      map['connection'] = Variable<String>(
        $SessionLogsTable.$converterconnection.toSql(connection),
      );
    }
    map['end_reason'] = Variable<String>(endReason);
    if (!nullToAbsent || averageRttMs != null) {
      map['average_rtt_ms'] = Variable<int>(averageRttMs);
    }
    if (!nullToAbsent || firstFrameMs != null) {
      map['first_frame_ms'] = Variable<int>(firstFrameMs);
    }
    map['uploaded'] = Variable<bool>(uploaded);
    return map;
  }

  SessionLogsCompanion toCompanion(bool nullToAbsent) {
    return SessionLogsCompanion(
      id: Value(id),
      hostId: Value(hostId),
      startedAt: Value(startedAt),
      durationSeconds: Value(durationSeconds),
      mode: Value(mode),
      connection: Value(connection),
      endReason: Value(endReason),
      averageRttMs: averageRttMs == null && nullToAbsent
          ? const Value.absent()
          : Value(averageRttMs),
      firstFrameMs: firstFrameMs == null && nullToAbsent
          ? const Value.absent()
          : Value(firstFrameMs),
      uploaded: Value(uploaded),
    );
  }

  factory SessionLogRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionLogRow(
      id: serializer.fromJson<String>(json['id']),
      hostId: serializer.fromJson<String>(json['hostId']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
      durationSeconds: serializer.fromJson<int>(json['durationSeconds']),
      mode: $SessionLogsTable.$convertermode.fromJson(serializer.fromJson<String>(json['mode'])),
      connection: $SessionLogsTable.$converterconnection.fromJson(
        serializer.fromJson<String>(json['connection']),
      ),
      endReason: serializer.fromJson<String>(json['endReason']),
      averageRttMs: serializer.fromJson<int?>(json['averageRttMs']),
      firstFrameMs: serializer.fromJson<int?>(json['firstFrameMs']),
      uploaded: serializer.fromJson<bool>(json['uploaded']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hostId': serializer.toJson<String>(hostId),
      'startedAt': serializer.toJson<int>(startedAt),
      'durationSeconds': serializer.toJson<int>(durationSeconds),
      'mode': serializer.toJson<String>($SessionLogsTable.$convertermode.toJson(mode)),
      'connection': serializer.toJson<String>(
        $SessionLogsTable.$converterconnection.toJson(connection),
      ),
      'endReason': serializer.toJson<String>(endReason),
      'averageRttMs': serializer.toJson<int?>(averageRttMs),
      'firstFrameMs': serializer.toJson<int?>(firstFrameMs),
      'uploaded': serializer.toJson<bool>(uploaded),
    };
  }

  SessionLogRow copyWith({
    String? id,
    String? hostId,
    int? startedAt,
    int? durationSeconds,
    SessionMode? mode,
    ConnectionKind? connection,
    String? endReason,
    Value<int?> averageRttMs = const Value.absent(),
    Value<int?> firstFrameMs = const Value.absent(),
    bool? uploaded,
  }) => SessionLogRow(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    startedAt: startedAt ?? this.startedAt,
    durationSeconds: durationSeconds ?? this.durationSeconds,
    mode: mode ?? this.mode,
    connection: connection ?? this.connection,
    endReason: endReason ?? this.endReason,
    averageRttMs: averageRttMs.present ? averageRttMs.value : this.averageRttMs,
    firstFrameMs: firstFrameMs.present ? firstFrameMs.value : this.firstFrameMs,
    uploaded: uploaded ?? this.uploaded,
  );
  SessionLogRow copyWithCompanion(SessionLogsCompanion data) {
    return SessionLogRow(
      id: data.id.present ? data.id.value : this.id,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
      durationSeconds: data.durationSeconds.present
          ? data.durationSeconds.value
          : this.durationSeconds,
      mode: data.mode.present ? data.mode.value : this.mode,
      connection: data.connection.present ? data.connection.value : this.connection,
      endReason: data.endReason.present ? data.endReason.value : this.endReason,
      averageRttMs: data.averageRttMs.present ? data.averageRttMs.value : this.averageRttMs,
      firstFrameMs: data.firstFrameMs.present ? data.firstFrameMs.value : this.firstFrameMs,
      uploaded: data.uploaded.present ? data.uploaded.value : this.uploaded,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionLogRow(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('startedAt: $startedAt, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('mode: $mode, ')
          ..write('connection: $connection, ')
          ..write('endReason: $endReason, ')
          ..write('averageRttMs: $averageRttMs, ')
          ..write('firstFrameMs: $firstFrameMs, ')
          ..write('uploaded: $uploaded')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    hostId,
    startedAt,
    durationSeconds,
    mode,
    connection,
    endReason,
    averageRttMs,
    firstFrameMs,
    uploaded,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionLogRow &&
          other.id == this.id &&
          other.hostId == this.hostId &&
          other.startedAt == this.startedAt &&
          other.durationSeconds == this.durationSeconds &&
          other.mode == this.mode &&
          other.connection == this.connection &&
          other.endReason == this.endReason &&
          other.averageRttMs == this.averageRttMs &&
          other.firstFrameMs == this.firstFrameMs &&
          other.uploaded == this.uploaded);
}

class SessionLogsCompanion extends UpdateCompanion<SessionLogRow> {
  final Value<String> id;
  final Value<String> hostId;
  final Value<int> startedAt;
  final Value<int> durationSeconds;
  final Value<SessionMode> mode;
  final Value<ConnectionKind> connection;
  final Value<String> endReason;
  final Value<int?> averageRttMs;
  final Value<int?> firstFrameMs;
  final Value<bool> uploaded;
  final Value<int> rowid;
  const SessionLogsCompanion({
    this.id = const Value.absent(),
    this.hostId = const Value.absent(),
    this.startedAt = const Value.absent(),
    this.durationSeconds = const Value.absent(),
    this.mode = const Value.absent(),
    this.connection = const Value.absent(),
    this.endReason = const Value.absent(),
    this.averageRttMs = const Value.absent(),
    this.firstFrameMs = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SessionLogsCompanion.insert({
    required String id,
    required String hostId,
    required int startedAt,
    required int durationSeconds,
    required SessionMode mode,
    required ConnectionKind connection,
    required String endReason,
    this.averageRttMs = const Value.absent(),
    this.firstFrameMs = const Value.absent(),
    this.uploaded = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hostId = Value(hostId),
       startedAt = Value(startedAt),
       durationSeconds = Value(durationSeconds),
       mode = Value(mode),
       connection = Value(connection),
       endReason = Value(endReason);
  static Insertable<SessionLogRow> custom({
    Expression<String>? id,
    Expression<String>? hostId,
    Expression<int>? startedAt,
    Expression<int>? durationSeconds,
    Expression<String>? mode,
    Expression<String>? connection,
    Expression<String>? endReason,
    Expression<int>? averageRttMs,
    Expression<int>? firstFrameMs,
    Expression<bool>? uploaded,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hostId != null) 'host_id': hostId,
      if (startedAt != null) 'started_at': startedAt,
      if (durationSeconds != null) 'duration_seconds': durationSeconds,
      if (mode != null) 'mode': mode,
      if (connection != null) 'connection': connection,
      if (endReason != null) 'end_reason': endReason,
      if (averageRttMs != null) 'average_rtt_ms': averageRttMs,
      if (firstFrameMs != null) 'first_frame_ms': firstFrameMs,
      if (uploaded != null) 'uploaded': uploaded,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SessionLogsCompanion copyWith({
    Value<String>? id,
    Value<String>? hostId,
    Value<int>? startedAt,
    Value<int>? durationSeconds,
    Value<SessionMode>? mode,
    Value<ConnectionKind>? connection,
    Value<String>? endReason,
    Value<int?>? averageRttMs,
    Value<int?>? firstFrameMs,
    Value<bool>? uploaded,
    Value<int>? rowid,
  }) {
    return SessionLogsCompanion(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      startedAt: startedAt ?? this.startedAt,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      mode: mode ?? this.mode,
      connection: connection ?? this.connection,
      endReason: endReason ?? this.endReason,
      averageRttMs: averageRttMs ?? this.averageRttMs,
      firstFrameMs: firstFrameMs ?? this.firstFrameMs,
      uploaded: uploaded ?? this.uploaded,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    if (durationSeconds.present) {
      map['duration_seconds'] = Variable<int>(durationSeconds.value);
    }
    if (mode.present) {
      map['mode'] = Variable<String>($SessionLogsTable.$convertermode.toSql(mode.value));
    }
    if (connection.present) {
      map['connection'] = Variable<String>(
        $SessionLogsTable.$converterconnection.toSql(connection.value),
      );
    }
    if (endReason.present) {
      map['end_reason'] = Variable<String>(endReason.value);
    }
    if (averageRttMs.present) {
      map['average_rtt_ms'] = Variable<int>(averageRttMs.value);
    }
    if (firstFrameMs.present) {
      map['first_frame_ms'] = Variable<int>(firstFrameMs.value);
    }
    if (uploaded.present) {
      map['uploaded'] = Variable<bool>(uploaded.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionLogsCompanion(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('startedAt: $startedAt, ')
          ..write('durationSeconds: $durationSeconds, ')
          ..write('mode: $mode, ')
          ..write('connection: $connection, ')
          ..write('endReason: $endReason, ')
          ..write('averageRttMs: $averageRttMs, ')
          ..write('firstFrameMs: $firstFrameMs, ')
          ..write('uploaded: $uploaded, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShortcutLayoutsTable extends ShortcutLayouts
    with TableInfo<$ShortcutLayoutsTable, ShortcutLayoutRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShortcutLayoutsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String> data =
      GeneratedColumn<String>(
        'data',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Map<String, Object?>>($ShortcutLayoutsTable.$converterdata);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, id, data, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shortcut_layouts';
  @override
  VerificationContext validateIntegrity(
    Insertable<ShortcutLayoutRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(_hostIdMeta, hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta));
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId, id};
  @override
  ShortcutLayoutRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShortcutLayoutRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      data: $ShortcutLayoutsTable.$converterdata.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}data'])!,
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ShortcutLayoutsTable createAlias(String alias) {
    return $ShortcutLayoutsTable(attachedDatabase, alias);
  }

  static TypeConverter<Map<String, Object?>, String> $converterdata = const JsonMapConverter();
}

class ShortcutLayoutRow extends DataClass implements Insertable<ShortcutLayoutRow> {
  final String hostId;
  final String id;
  final Map<String, Object?> data;
  final int updatedAt;
  const ShortcutLayoutRow({
    required this.hostId,
    required this.id,
    required this.data,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['id'] = Variable<String>(id);
    {
      map['data'] = Variable<String>($ShortcutLayoutsTable.$converterdata.toSql(data));
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  ShortcutLayoutsCompanion toCompanion(bool nullToAbsent) {
    return ShortcutLayoutsCompanion(
      hostId: Value(hostId),
      id: Value(id),
      data: Value(data),
      updatedAt: Value(updatedAt),
    );
  }

  factory ShortcutLayoutRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShortcutLayoutRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      id: serializer.fromJson<String>(json['id']),
      data: serializer.fromJson<Map<String, Object?>>(json['data']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'id': serializer.toJson<String>(id),
      'data': serializer.toJson<Map<String, Object?>>(data),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ShortcutLayoutRow copyWith({
    String? hostId,
    String? id,
    Map<String, Object?>? data,
    int? updatedAt,
  }) => ShortcutLayoutRow(
    hostId: hostId ?? this.hostId,
    id: id ?? this.id,
    data: data ?? this.data,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ShortcutLayoutRow copyWithCompanion(ShortcutLayoutsCompanion data) {
    return ShortcutLayoutRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      id: data.id.present ? data.id.value : this.id,
      data: data.data.present ? data.data.value : this.data,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShortcutLayoutRow(')
          ..write('hostId: $hostId, ')
          ..write('id: $id, ')
          ..write('data: $data, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, id, data, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShortcutLayoutRow &&
          other.hostId == this.hostId &&
          other.id == this.id &&
          other.data == this.data &&
          other.updatedAt == this.updatedAt);
}

class ShortcutLayoutsCompanion extends UpdateCompanion<ShortcutLayoutRow> {
  final Value<String> hostId;
  final Value<String> id;
  final Value<Map<String, Object?>> data;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const ShortcutLayoutsCompanion({
    this.hostId = const Value.absent(),
    this.id = const Value.absent(),
    this.data = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShortcutLayoutsCompanion.insert({
    required String hostId,
    required String id,
    required Map<String, Object?> data,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       id = Value(id),
       data = Value(data),
       updatedAt = Value(updatedAt);
  static Insertable<ShortcutLayoutRow> custom({
    Expression<String>? hostId,
    Expression<String>? id,
    Expression<String>? data,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (id != null) 'id': id,
      if (data != null) 'data': data,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShortcutLayoutsCompanion copyWith({
    Value<String>? hostId,
    Value<String>? id,
    Value<Map<String, Object?>>? data,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return ShortcutLayoutsCompanion(
      hostId: hostId ?? this.hostId,
      id: id ?? this.id,
      data: data ?? this.data,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (data.present) {
      map['data'] = Variable<String>($ShortcutLayoutsTable.$converterdata.toSql(data.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShortcutLayoutsCompanion(')
          ..write('hostId: $hostId, ')
          ..write('id: $id, ')
          ..write('data: $data, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $MacrosTable extends Macros with TableInfo<$MacrosTable, MacroRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $MacrosTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _positionMeta = const VerificationMeta('position');
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String> data =
      GeneratedColumn<String>(
        'data',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Map<String, Object?>>($MacrosTable.$converterdata);
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, id, position, data, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'macros';
  @override
  VerificationContext validateIntegrity(Insertable<MacroRow> instance, {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(_hostIdMeta, hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta));
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId, id};
  @override
  MacroRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return MacroRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      data: $MacrosTable.$converterdata.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}data'])!,
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $MacrosTable createAlias(String alias) {
    return $MacrosTable(attachedDatabase, alias);
  }

  static TypeConverter<Map<String, Object?>, String> $converterdata = const JsonMapConverter();
}

class MacroRow extends DataClass implements Insertable<MacroRow> {
  final String hostId;
  final String id;
  final int position;

  /// Name, icon, colour and steps in the form the server backs up.
  final Map<String, Object?> data;
  final int updatedAt;
  const MacroRow({
    required this.hostId,
    required this.id,
    required this.position,
    required this.data,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    map['id'] = Variable<String>(id);
    map['position'] = Variable<int>(position);
    {
      map['data'] = Variable<String>($MacrosTable.$converterdata.toSql(data));
    }
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  MacrosCompanion toCompanion(bool nullToAbsent) {
    return MacrosCompanion(
      hostId: Value(hostId),
      id: Value(id),
      position: Value(position),
      data: Value(data),
      updatedAt: Value(updatedAt),
    );
  }

  factory MacroRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return MacroRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      id: serializer.fromJson<String>(json['id']),
      position: serializer.fromJson<int>(json['position']),
      data: serializer.fromJson<Map<String, Object?>>(json['data']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'id': serializer.toJson<String>(id),
      'position': serializer.toJson<int>(position),
      'data': serializer.toJson<Map<String, Object?>>(data),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  MacroRow copyWith({
    String? hostId,
    String? id,
    int? position,
    Map<String, Object?>? data,
    int? updatedAt,
  }) => MacroRow(
    hostId: hostId ?? this.hostId,
    id: id ?? this.id,
    position: position ?? this.position,
    data: data ?? this.data,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  MacroRow copyWithCompanion(MacrosCompanion data) {
    return MacroRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      id: data.id.present ? data.id.value : this.id,
      position: data.position.present ? data.position.value : this.position,
      data: data.data.present ? data.data.value : this.data,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('MacroRow(')
          ..write('hostId: $hostId, ')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('data: $data, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, id, position, data, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is MacroRow &&
          other.hostId == this.hostId &&
          other.id == this.id &&
          other.position == this.position &&
          other.data == this.data &&
          other.updatedAt == this.updatedAt);
}

class MacrosCompanion extends UpdateCompanion<MacroRow> {
  final Value<String> hostId;
  final Value<String> id;
  final Value<int> position;
  final Value<Map<String, Object?>> data;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const MacrosCompanion({
    this.hostId = const Value.absent(),
    this.id = const Value.absent(),
    this.position = const Value.absent(),
    this.data = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  MacrosCompanion.insert({
    required String hostId,
    required String id,
    required int position,
    required Map<String, Object?> data,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       id = Value(id),
       position = Value(position),
       data = Value(data),
       updatedAt = Value(updatedAt);
  static Insertable<MacroRow> custom({
    Expression<String>? hostId,
    Expression<String>? id,
    Expression<int>? position,
    Expression<String>? data,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (id != null) 'id': id,
      if (position != null) 'position': position,
      if (data != null) 'data': data,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  MacrosCompanion copyWith({
    Value<String>? hostId,
    Value<String>? id,
    Value<int>? position,
    Value<Map<String, Object?>>? data,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return MacrosCompanion(
      hostId: hostId ?? this.hostId,
      id: id ?? this.id,
      position: position ?? this.position,
      data: data ?? this.data,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (data.present) {
      map['data'] = Variable<String>($MacrosTable.$converterdata.toSql(data.value));
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('MacrosCompanion(')
          ..write('hostId: $hostId, ')
          ..write('id: $id, ')
          ..write('position: $position, ')
          ..write('data: $data, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $TransfersTable extends Transfers with TableInfo<$TransfersTable, TransferRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $TransfersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TransferDirection, String> direction =
      GeneratedColumn<String>(
        'direction',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TransferDirection>($TransfersTable.$converterdirection);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sizeMeta = const VerificationMeta('size');
  @override
  late final GeneratedColumn<int> size = GeneratedColumn<int>(
    'size',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TransferState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TransferState>($TransfersTable.$converterstate);
  static const VerificationMeta _codeMeta = const VerificationMeta('code');
  @override
  late final GeneratedColumn<String> code = GeneratedColumn<String>(
    'code',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _savedUriMeta = const VerificationMeta('savedUri');
  @override
  late final GeneratedColumn<String> savedUri = GeneratedColumn<String>(
    'saved_uri',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _finishedAtMeta = const VerificationMeta('finishedAt');
  @override
  late final GeneratedColumn<int> finishedAt = GeneratedColumn<int>(
    'finished_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    hostId,
    direction,
    name,
    size,
    state,
    code,
    savedUri,
    createdAt,
    finishedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'transfers';
  @override
  VerificationContext validateIntegrity(
    Insertable<TransferRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('host_id')) {
      context.handle(_hostIdMeta, hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta));
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(_nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('size')) {
      context.handle(_sizeMeta, size.isAcceptableOrUnknown(data['size']!, _sizeMeta));
    } else if (isInserting) {
      context.missing(_sizeMeta);
    }
    if (data.containsKey('code')) {
      context.handle(_codeMeta, code.isAcceptableOrUnknown(data['code']!, _codeMeta));
    }
    if (data.containsKey('saved_uri')) {
      context.handle(
        _savedUriMeta,
        savedUri.isAcceptableOrUnknown(data['saved_uri']!, _savedUriMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('finished_at')) {
      context.handle(
        _finishedAtMeta,
        finishedAt.isAcceptableOrUnknown(data['finished_at']!, _finishedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TransferRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TransferRow(
      id: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      direction: $TransfersTable.$converterdirection.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}direction'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      size: attachedDatabase.typeMapping.read(DriftSqlType.int, data['${effectivePrefix}size'])!,
      state: $TransfersTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}state'])!,
      ),
      code: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}code']),
      savedUri: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}saved_uri'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      finishedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}finished_at'],
      ),
    );
  }

  @override
  $TransfersTable createAlias(String alias) {
    return $TransfersTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TransferDirection, String, String> $converterdirection =
      const EnumNameConverter<TransferDirection>(TransferDirection.values);
  static JsonTypeConverter2<TransferState, String, String> $converterstate =
      const EnumNameConverter<TransferState>(TransferState.values);
}

class TransferRow extends DataClass implements Insertable<TransferRow> {
  final String id;
  final String hostId;
  final TransferDirection direction;
  final String name;
  final int size;
  final TransferState state;

  /// Stable error code when [state] is failed.
  final String? code;

  /// Where a received file is, so that it can be opened later. Added in version 2.
  final String? savedUri;
  final int createdAt;
  final int? finishedAt;
  const TransferRow({
    required this.id,
    required this.hostId,
    required this.direction,
    required this.name,
    required this.size,
    required this.state,
    this.code,
    this.savedUri,
    required this.createdAt,
    this.finishedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['host_id'] = Variable<String>(hostId);
    {
      map['direction'] = Variable<String>($TransfersTable.$converterdirection.toSql(direction));
    }
    map['name'] = Variable<String>(name);
    map['size'] = Variable<int>(size);
    {
      map['state'] = Variable<String>($TransfersTable.$converterstate.toSql(state));
    }
    if (!nullToAbsent || code != null) {
      map['code'] = Variable<String>(code);
    }
    if (!nullToAbsent || savedUri != null) {
      map['saved_uri'] = Variable<String>(savedUri);
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || finishedAt != null) {
      map['finished_at'] = Variable<int>(finishedAt);
    }
    return map;
  }

  TransfersCompanion toCompanion(bool nullToAbsent) {
    return TransfersCompanion(
      id: Value(id),
      hostId: Value(hostId),
      direction: Value(direction),
      name: Value(name),
      size: Value(size),
      state: Value(state),
      code: code == null && nullToAbsent ? const Value.absent() : Value(code),
      savedUri: savedUri == null && nullToAbsent ? const Value.absent() : Value(savedUri),
      createdAt: Value(createdAt),
      finishedAt: finishedAt == null && nullToAbsent ? const Value.absent() : Value(finishedAt),
    );
  }

  factory TransferRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TransferRow(
      id: serializer.fromJson<String>(json['id']),
      hostId: serializer.fromJson<String>(json['hostId']),
      direction: $TransfersTable.$converterdirection.fromJson(
        serializer.fromJson<String>(json['direction']),
      ),
      name: serializer.fromJson<String>(json['name']),
      size: serializer.fromJson<int>(json['size']),
      state: $TransfersTable.$converterstate.fromJson(serializer.fromJson<String>(json['state'])),
      code: serializer.fromJson<String?>(json['code']),
      savedUri: serializer.fromJson<String?>(json['savedUri']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      finishedAt: serializer.fromJson<int?>(json['finishedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'hostId': serializer.toJson<String>(hostId),
      'direction': serializer.toJson<String>($TransfersTable.$converterdirection.toJson(direction)),
      'name': serializer.toJson<String>(name),
      'size': serializer.toJson<int>(size),
      'state': serializer.toJson<String>($TransfersTable.$converterstate.toJson(state)),
      'code': serializer.toJson<String?>(code),
      'savedUri': serializer.toJson<String?>(savedUri),
      'createdAt': serializer.toJson<int>(createdAt),
      'finishedAt': serializer.toJson<int?>(finishedAt),
    };
  }

  TransferRow copyWith({
    String? id,
    String? hostId,
    TransferDirection? direction,
    String? name,
    int? size,
    TransferState? state,
    Value<String?> code = const Value.absent(),
    Value<String?> savedUri = const Value.absent(),
    int? createdAt,
    Value<int?> finishedAt = const Value.absent(),
  }) => TransferRow(
    id: id ?? this.id,
    hostId: hostId ?? this.hostId,
    direction: direction ?? this.direction,
    name: name ?? this.name,
    size: size ?? this.size,
    state: state ?? this.state,
    code: code.present ? code.value : this.code,
    savedUri: savedUri.present ? savedUri.value : this.savedUri,
    createdAt: createdAt ?? this.createdAt,
    finishedAt: finishedAt.present ? finishedAt.value : this.finishedAt,
  );
  TransferRow copyWithCompanion(TransfersCompanion data) {
    return TransferRow(
      id: data.id.present ? data.id.value : this.id,
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      direction: data.direction.present ? data.direction.value : this.direction,
      name: data.name.present ? data.name.value : this.name,
      size: data.size.present ? data.size.value : this.size,
      state: data.state.present ? data.state.value : this.state,
      code: data.code.present ? data.code.value : this.code,
      savedUri: data.savedUri.present ? data.savedUri.value : this.savedUri,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      finishedAt: data.finishedAt.present ? data.finishedAt.value : this.finishedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TransferRow(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('direction: $direction, ')
          ..write('name: $name, ')
          ..write('size: $size, ')
          ..write('state: $state, ')
          ..write('code: $code, ')
          ..write('savedUri: $savedUri, ')
          ..write('createdAt: $createdAt, ')
          ..write('finishedAt: $finishedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, hostId, direction, name, size, state, code, savedUri, createdAt, finishedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TransferRow &&
          other.id == this.id &&
          other.hostId == this.hostId &&
          other.direction == this.direction &&
          other.name == this.name &&
          other.size == this.size &&
          other.state == this.state &&
          other.code == this.code &&
          other.savedUri == this.savedUri &&
          other.createdAt == this.createdAt &&
          other.finishedAt == this.finishedAt);
}

class TransfersCompanion extends UpdateCompanion<TransferRow> {
  final Value<String> id;
  final Value<String> hostId;
  final Value<TransferDirection> direction;
  final Value<String> name;
  final Value<int> size;
  final Value<TransferState> state;
  final Value<String?> code;
  final Value<String?> savedUri;
  final Value<int> createdAt;
  final Value<int?> finishedAt;
  final Value<int> rowid;
  const TransfersCompanion({
    this.id = const Value.absent(),
    this.hostId = const Value.absent(),
    this.direction = const Value.absent(),
    this.name = const Value.absent(),
    this.size = const Value.absent(),
    this.state = const Value.absent(),
    this.code = const Value.absent(),
    this.savedUri = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  TransfersCompanion.insert({
    required String id,
    required String hostId,
    required TransferDirection direction,
    required String name,
    required int size,
    required TransferState state,
    this.code = const Value.absent(),
    this.savedUri = const Value.absent(),
    required int createdAt,
    this.finishedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       hostId = Value(hostId),
       direction = Value(direction),
       name = Value(name),
       size = Value(size),
       state = Value(state),
       createdAt = Value(createdAt);
  static Insertable<TransferRow> custom({
    Expression<String>? id,
    Expression<String>? hostId,
    Expression<String>? direction,
    Expression<String>? name,
    Expression<int>? size,
    Expression<String>? state,
    Expression<String>? code,
    Expression<String>? savedUri,
    Expression<int>? createdAt,
    Expression<int>? finishedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (hostId != null) 'host_id': hostId,
      if (direction != null) 'direction': direction,
      if (name != null) 'name': name,
      if (size != null) 'size': size,
      if (state != null) 'state': state,
      if (code != null) 'code': code,
      if (savedUri != null) 'saved_uri': savedUri,
      if (createdAt != null) 'created_at': createdAt,
      if (finishedAt != null) 'finished_at': finishedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  TransfersCompanion copyWith({
    Value<String>? id,
    Value<String>? hostId,
    Value<TransferDirection>? direction,
    Value<String>? name,
    Value<int>? size,
    Value<TransferState>? state,
    Value<String?>? code,
    Value<String?>? savedUri,
    Value<int>? createdAt,
    Value<int?>? finishedAt,
    Value<int>? rowid,
  }) {
    return TransfersCompanion(
      id: id ?? this.id,
      hostId: hostId ?? this.hostId,
      direction: direction ?? this.direction,
      name: name ?? this.name,
      size: size ?? this.size,
      state: state ?? this.state,
      code: code ?? this.code,
      savedUri: savedUri ?? this.savedUri,
      createdAt: createdAt ?? this.createdAt,
      finishedAt: finishedAt ?? this.finishedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (direction.present) {
      map['direction'] = Variable<String>(
        $TransfersTable.$converterdirection.toSql(direction.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (size.present) {
      map['size'] = Variable<int>(size.value);
    }
    if (state.present) {
      map['state'] = Variable<String>($TransfersTable.$converterstate.toSql(state.value));
    }
    if (code.present) {
      map['code'] = Variable<String>(code.value);
    }
    if (savedUri.present) {
      map['saved_uri'] = Variable<String>(savedUri.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (finishedAt.present) {
      map['finished_at'] = Variable<int>(finishedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('TransfersCompanion(')
          ..write('id: $id, ')
          ..write('hostId: $hostId, ')
          ..write('direction: $direction, ')
          ..write('name: $name, ')
          ..write('size: $size, ')
          ..write('state: $state, ')
          ..write('code: $code, ')
          ..write('savedUri: $savedUri, ')
          ..write('createdAt: $createdAt, ')
          ..write('finishedAt: $finishedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
    'key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
    'value',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(
    Insertable<SettingRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(_keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(_valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value'],
      )!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(key: Value(key), value: Value(value));
  }

  factory SettingRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) =>
      SettingRow(key: key ?? this.key, value: value ?? this.value);
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow && other.key == this.key && other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  }) : key = Value(key),
       value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith({Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncQueueTable extends SyncQueue with TableInfo<$SyncQueueTable, SyncQueueRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncQueueTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SyncKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SyncKind>($SyncQueueTable.$converterkind);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String> data =
      GeneratedColumn<String>(
        'data',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Map<String, Object?>>($SyncQueueTable.$converterdata);
  static const VerificationMeta _deletedMeta = const VerificationMeta('deleted');
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("deleted" IN (0, 1))'),
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, kind, itemId, updatedAt, data, deleted];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_queue';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncQueueRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(_hostIdMeta, hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta));
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(_deletedMeta, deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta));
    } else if (isInserting) {
      context.missing(_deletedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId, kind, itemId};
  @override
  SyncQueueRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncQueueRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      kind: $SyncQueueTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      data: $SyncQueueTable.$converterdata.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}data'])!,
      ),
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $SyncQueueTable createAlias(String alias) {
    return $SyncQueueTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SyncKind, String, String> $converterkind =
      const EnumNameConverter<SyncKind>(SyncKind.values);
  static TypeConverter<Map<String, Object?>, String> $converterdata = const JsonMapConverter();
}

class SyncQueueRow extends DataClass implements Insertable<SyncQueueRow> {
  final String hostId;
  final SyncKind kind;
  final String itemId;
  final int updatedAt;
  final Map<String, Object?> data;
  final bool deleted;
  const SyncQueueRow({
    required this.hostId,
    required this.kind,
    required this.itemId,
    required this.updatedAt,
    required this.data,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    {
      map['kind'] = Variable<String>($SyncQueueTable.$converterkind.toSql(kind));
    }
    map['item_id'] = Variable<String>(itemId);
    map['updated_at'] = Variable<int>(updatedAt);
    {
      map['data'] = Variable<String>($SyncQueueTable.$converterdata.toSql(data));
    }
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  SyncQueueCompanion toCompanion(bool nullToAbsent) {
    return SyncQueueCompanion(
      hostId: Value(hostId),
      kind: Value(kind),
      itemId: Value(itemId),
      updatedAt: Value(updatedAt),
      data: Value(data),
      deleted: Value(deleted),
    );
  }

  factory SyncQueueRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncQueueRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      kind: $SyncQueueTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
      itemId: serializer.fromJson<String>(json['itemId']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      data: serializer.fromJson<Map<String, Object?>>(json['data']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'kind': serializer.toJson<String>($SyncQueueTable.$converterkind.toJson(kind)),
      'itemId': serializer.toJson<String>(itemId),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'data': serializer.toJson<Map<String, Object?>>(data),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  SyncQueueRow copyWith({
    String? hostId,
    SyncKind? kind,
    String? itemId,
    int? updatedAt,
    Map<String, Object?>? data,
    bool? deleted,
  }) => SyncQueueRow(
    hostId: hostId ?? this.hostId,
    kind: kind ?? this.kind,
    itemId: itemId ?? this.itemId,
    updatedAt: updatedAt ?? this.updatedAt,
    data: data ?? this.data,
    deleted: deleted ?? this.deleted,
  );
  SyncQueueRow copyWithCompanion(SyncQueueCompanion data) {
    return SyncQueueRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      kind: data.kind.present ? data.kind.value : this.kind,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      data: data.data.present ? data.data.value : this.data,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueRow(')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('itemId: $itemId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('data: $data, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, kind, itemId, updatedAt, data, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncQueueRow &&
          other.hostId == this.hostId &&
          other.kind == this.kind &&
          other.itemId == this.itemId &&
          other.updatedAt == this.updatedAt &&
          other.data == this.data &&
          other.deleted == this.deleted);
}

class SyncQueueCompanion extends UpdateCompanion<SyncQueueRow> {
  final Value<String> hostId;
  final Value<SyncKind> kind;
  final Value<String> itemId;
  final Value<int> updatedAt;
  final Value<Map<String, Object?>> data;
  final Value<bool> deleted;
  final Value<int> rowid;
  const SyncQueueCompanion({
    this.hostId = const Value.absent(),
    this.kind = const Value.absent(),
    this.itemId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.data = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncQueueCompanion.insert({
    required String hostId,
    required SyncKind kind,
    required String itemId,
    required int updatedAt,
    required Map<String, Object?> data,
    required bool deleted,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       kind = Value(kind),
       itemId = Value(itemId),
       updatedAt = Value(updatedAt),
       data = Value(data),
       deleted = Value(deleted);
  static Insertable<SyncQueueRow> custom({
    Expression<String>? hostId,
    Expression<String>? kind,
    Expression<String>? itemId,
    Expression<int>? updatedAt,
    Expression<String>? data,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (kind != null) 'kind': kind,
      if (itemId != null) 'item_id': itemId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (data != null) 'data': data,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncQueueCompanion copyWith({
    Value<String>? hostId,
    Value<SyncKind>? kind,
    Value<String>? itemId,
    Value<int>? updatedAt,
    Value<Map<String, Object?>>? data,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return SyncQueueCompanion(
      hostId: hostId ?? this.hostId,
      kind: kind ?? this.kind,
      itemId: itemId ?? this.itemId,
      updatedAt: updatedAt ?? this.updatedAt,
      data: data ?? this.data,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($SyncQueueTable.$converterkind.toSql(kind.value));
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (data.present) {
      map['data'] = Variable<String>($SyncQueueTable.$converterdata.toSql(data.value));
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncQueueCompanion(')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('itemId: $itemId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('data: $data, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $RestoredItemsTable extends RestoredItems
    with TableInfo<$RestoredItemsTable, RestoredItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $RestoredItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SyncKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SyncKind>($RestoredItemsTable.$converterkind);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Map<String, Object?>, String> data =
      GeneratedColumn<String>(
        'data',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Map<String, Object?>>($RestoredItemsTable.$converterdata);
  static const VerificationMeta _deletedMeta = const VerificationMeta('deleted');
  @override
  late final GeneratedColumn<bool> deleted = GeneratedColumn<bool>(
    'deleted',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways('CHECK ("deleted" IN (0, 1))'),
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, kind, itemId, updatedAt, data, deleted];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'restored_items';
  @override
  VerificationContext validateIntegrity(
    Insertable<RestoredItemRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(_hostIdMeta, hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta));
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('deleted')) {
      context.handle(_deletedMeta, deleted.isAcceptableOrUnknown(data['deleted']!, _deletedMeta));
    } else if (isInserting) {
      context.missing(_deletedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId, kind, itemId};
  @override
  RestoredItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return RestoredItemRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      kind: $RestoredItemsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      data: $RestoredItemsTable.$converterdata.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}data'])!,
      ),
      deleted: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}deleted'],
      )!,
    );
  }

  @override
  $RestoredItemsTable createAlias(String alias) {
    return $RestoredItemsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SyncKind, String, String> $converterkind =
      const EnumNameConverter<SyncKind>(SyncKind.values);
  static TypeConverter<Map<String, Object?>, String> $converterdata = const JsonMapConverter();
}

class RestoredItemRow extends DataClass implements Insertable<RestoredItemRow> {
  final String hostId;
  final SyncKind kind;
  final String itemId;
  final int updatedAt;
  final Map<String, Object?> data;

  /// The other side deleted the record.
  final bool deleted;
  const RestoredItemRow({
    required this.hostId,
    required this.kind,
    required this.itemId,
    required this.updatedAt,
    required this.data,
    required this.deleted,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    {
      map['kind'] = Variable<String>($RestoredItemsTable.$converterkind.toSql(kind));
    }
    map['item_id'] = Variable<String>(itemId);
    map['updated_at'] = Variable<int>(updatedAt);
    {
      map['data'] = Variable<String>($RestoredItemsTable.$converterdata.toSql(data));
    }
    map['deleted'] = Variable<bool>(deleted);
    return map;
  }

  RestoredItemsCompanion toCompanion(bool nullToAbsent) {
    return RestoredItemsCompanion(
      hostId: Value(hostId),
      kind: Value(kind),
      itemId: Value(itemId),
      updatedAt: Value(updatedAt),
      data: Value(data),
      deleted: Value(deleted),
    );
  }

  factory RestoredItemRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return RestoredItemRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      kind: $RestoredItemsTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
      itemId: serializer.fromJson<String>(json['itemId']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
      data: serializer.fromJson<Map<String, Object?>>(json['data']),
      deleted: serializer.fromJson<bool>(json['deleted']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'kind': serializer.toJson<String>($RestoredItemsTable.$converterkind.toJson(kind)),
      'itemId': serializer.toJson<String>(itemId),
      'updatedAt': serializer.toJson<int>(updatedAt),
      'data': serializer.toJson<Map<String, Object?>>(data),
      'deleted': serializer.toJson<bool>(deleted),
    };
  }

  RestoredItemRow copyWith({
    String? hostId,
    SyncKind? kind,
    String? itemId,
    int? updatedAt,
    Map<String, Object?>? data,
    bool? deleted,
  }) => RestoredItemRow(
    hostId: hostId ?? this.hostId,
    kind: kind ?? this.kind,
    itemId: itemId ?? this.itemId,
    updatedAt: updatedAt ?? this.updatedAt,
    data: data ?? this.data,
    deleted: deleted ?? this.deleted,
  );
  RestoredItemRow copyWithCompanion(RestoredItemsCompanion data) {
    return RestoredItemRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      kind: data.kind.present ? data.kind.value : this.kind,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      data: data.data.present ? data.data.value : this.data,
      deleted: data.deleted.present ? data.deleted.value : this.deleted,
    );
  }

  @override
  String toString() {
    return (StringBuffer('RestoredItemRow(')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('itemId: $itemId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('data: $data, ')
          ..write('deleted: $deleted')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, kind, itemId, updatedAt, data, deleted);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is RestoredItemRow &&
          other.hostId == this.hostId &&
          other.kind == this.kind &&
          other.itemId == this.itemId &&
          other.updatedAt == this.updatedAt &&
          other.data == this.data &&
          other.deleted == this.deleted);
}

class RestoredItemsCompanion extends UpdateCompanion<RestoredItemRow> {
  final Value<String> hostId;
  final Value<SyncKind> kind;
  final Value<String> itemId;
  final Value<int> updatedAt;
  final Value<Map<String, Object?>> data;
  final Value<bool> deleted;
  final Value<int> rowid;
  const RestoredItemsCompanion({
    this.hostId = const Value.absent(),
    this.kind = const Value.absent(),
    this.itemId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.data = const Value.absent(),
    this.deleted = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  RestoredItemsCompanion.insert({
    required String hostId,
    required SyncKind kind,
    required String itemId,
    required int updatedAt,
    required Map<String, Object?> data,
    required bool deleted,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       kind = Value(kind),
       itemId = Value(itemId),
       updatedAt = Value(updatedAt),
       data = Value(data),
       deleted = Value(deleted);
  static Insertable<RestoredItemRow> custom({
    Expression<String>? hostId,
    Expression<String>? kind,
    Expression<String>? itemId,
    Expression<int>? updatedAt,
    Expression<String>? data,
    Expression<bool>? deleted,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (kind != null) 'kind': kind,
      if (itemId != null) 'item_id': itemId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (data != null) 'data': data,
      if (deleted != null) 'deleted': deleted,
      if (rowid != null) 'rowid': rowid,
    });
  }

  RestoredItemsCompanion copyWith({
    Value<String>? hostId,
    Value<SyncKind>? kind,
    Value<String>? itemId,
    Value<int>? updatedAt,
    Value<Map<String, Object?>>? data,
    Value<bool>? deleted,
    Value<int>? rowid,
  }) {
    return RestoredItemsCompanion(
      hostId: hostId ?? this.hostId,
      kind: kind ?? this.kind,
      itemId: itemId ?? this.itemId,
      updatedAt: updatedAt ?? this.updatedAt,
      data: data ?? this.data,
      deleted: deleted ?? this.deleted,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($RestoredItemsTable.$converterkind.toSql(kind.value));
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (data.present) {
      map['data'] = Variable<String>($RestoredItemsTable.$converterdata.toSql(data.value));
    }
    if (deleted.present) {
      map['deleted'] = Variable<bool>(deleted.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('RestoredItemsCompanion(')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('itemId: $itemId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('data: $data, ')
          ..write('deleted: $deleted, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncVersionsTable extends SyncVersions with TableInfo<$SyncVersionsTable, SyncVersionRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncVersionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _hostIdMeta = const VerificationMeta('hostId');
  @override
  late final GeneratedColumn<String> hostId = GeneratedColumn<String>(
    'host_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SyncKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SyncKind>($SyncVersionsTable.$converterkind);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<String> itemId = GeneratedColumn<String>(
    'item_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [hostId, kind, itemId, updatedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_versions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SyncVersionRow> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('host_id')) {
      context.handle(_hostIdMeta, hostId.isAcceptableOrUnknown(data['host_id']!, _hostIdMeta));
    } else if (isInserting) {
      context.missing(_hostIdMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta, itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {hostId, kind, itemId};
  @override
  SyncVersionRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncVersionRow(
      hostId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}host_id'],
      )!,
      kind: $SyncVersionsTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      ),
      itemId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}item_id'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SyncVersionsTable createAlias(String alias) {
    return $SyncVersionsTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SyncKind, String, String> $converterkind =
      const EnumNameConverter<SyncKind>(SyncKind.values);
}

class SyncVersionRow extends DataClass implements Insertable<SyncVersionRow> {
  final String hostId;
  final SyncKind kind;
  final String itemId;
  final int updatedAt;
  const SyncVersionRow({
    required this.hostId,
    required this.kind,
    required this.itemId,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['host_id'] = Variable<String>(hostId);
    {
      map['kind'] = Variable<String>($SyncVersionsTable.$converterkind.toSql(kind));
    }
    map['item_id'] = Variable<String>(itemId);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }

  SyncVersionsCompanion toCompanion(bool nullToAbsent) {
    return SyncVersionsCompanion(
      hostId: Value(hostId),
      kind: Value(kind),
      itemId: Value(itemId),
      updatedAt: Value(updatedAt),
    );
  }

  factory SyncVersionRow.fromJson(Map<String, dynamic> json, {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncVersionRow(
      hostId: serializer.fromJson<String>(json['hostId']),
      kind: $SyncVersionsTable.$converterkind.fromJson(serializer.fromJson<String>(json['kind'])),
      itemId: serializer.fromJson<String>(json['itemId']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'hostId': serializer.toJson<String>(hostId),
      'kind': serializer.toJson<String>($SyncVersionsTable.$converterkind.toJson(kind)),
      'itemId': serializer.toJson<String>(itemId),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  SyncVersionRow copyWith({String? hostId, SyncKind? kind, String? itemId, int? updatedAt}) =>
      SyncVersionRow(
        hostId: hostId ?? this.hostId,
        kind: kind ?? this.kind,
        itemId: itemId ?? this.itemId,
        updatedAt: updatedAt ?? this.updatedAt,
      );
  SyncVersionRow copyWithCompanion(SyncVersionsCompanion data) {
    return SyncVersionRow(
      hostId: data.hostId.present ? data.hostId.value : this.hostId,
      kind: data.kind.present ? data.kind.value : this.kind,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncVersionRow(')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('itemId: $itemId, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(hostId, kind, itemId, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncVersionRow &&
          other.hostId == this.hostId &&
          other.kind == this.kind &&
          other.itemId == this.itemId &&
          other.updatedAt == this.updatedAt);
}

class SyncVersionsCompanion extends UpdateCompanion<SyncVersionRow> {
  final Value<String> hostId;
  final Value<SyncKind> kind;
  final Value<String> itemId;
  final Value<int> updatedAt;
  final Value<int> rowid;
  const SyncVersionsCompanion({
    this.hostId = const Value.absent(),
    this.kind = const Value.absent(),
    this.itemId = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncVersionsCompanion.insert({
    required String hostId,
    required SyncKind kind,
    required String itemId,
    required int updatedAt,
    this.rowid = const Value.absent(),
  }) : hostId = Value(hostId),
       kind = Value(kind),
       itemId = Value(itemId),
       updatedAt = Value(updatedAt);
  static Insertable<SyncVersionRow> custom({
    Expression<String>? hostId,
    Expression<String>? kind,
    Expression<String>? itemId,
    Expression<int>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (hostId != null) 'host_id': hostId,
      if (kind != null) 'kind': kind,
      if (itemId != null) 'item_id': itemId,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncVersionsCompanion copyWith({
    Value<String>? hostId,
    Value<SyncKind>? kind,
    Value<String>? itemId,
    Value<int>? updatedAt,
    Value<int>? rowid,
  }) {
    return SyncVersionsCompanion(
      hostId: hostId ?? this.hostId,
      kind: kind ?? this.kind,
      itemId: itemId ?? this.itemId,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (hostId.present) {
      map['host_id'] = Variable<String>(hostId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>($SyncVersionsTable.$converterkind.toSql(kind.value));
    }
    if (itemId.present) {
      map['item_id'] = Variable<String>(itemId.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncVersionsCompanion(')
          ..write('hostId: $hostId, ')
          ..write('kind: $kind, ')
          ..write('itemId: $itemId, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $HostsTable hosts = $HostsTable(this);
  late final $SessionLogsTable sessionLogs = $SessionLogsTable(this);
  late final $ShortcutLayoutsTable shortcutLayouts = $ShortcutLayoutsTable(this);
  late final $MacrosTable macros = $MacrosTable(this);
  late final $TransfersTable transfers = $TransfersTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  late final $SyncQueueTable syncQueue = $SyncQueueTable(this);
  late final $RestoredItemsTable restoredItems = $RestoredItemsTable(this);
  late final $SyncVersionsTable syncVersions = $SyncVersionsTable(this);
  late final Index sessionLogsByHost = Index(
    'session_logs_by_host',
    'CREATE INDEX session_logs_by_host ON session_logs (host_id, started_at)',
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    hosts,
    sessionLogs,
    shortcutLayouts,
    macros,
    transfers,
    settings,
    syncQueue,
    restoredItems,
    syncVersions,
    sessionLogsByHost,
  ];
}

typedef $$HostsTableCreateCompanionBuilder = HostsCompanion Function({
  required String id,
  required String server,
  required String publicKey,
  required String name,
  Value<String?> alias,
  required int pairedAt,
  Value<int?> lastSeen,
  Value<bool> canWake,
  Value<bool> revoked,
  Value<Telemetry?> lastInfo,
  Value<int?> lastInfoAt,
  Value<List<AllowedApp>> apps,
  Value<int> rowid,
});
typedef $$HostsTableUpdateCompanionBuilder = HostsCompanion Function({
  Value<String> id,
  Value<String> server,
  Value<String> publicKey,
  Value<String> name,
  Value<String?> alias,
  Value<int> pairedAt,
  Value<int?> lastSeen,
  Value<bool> canWake,
  Value<bool> revoked,
  Value<Telemetry?> lastInfo,
  Value<int?> lastInfoAt,
  Value<List<AllowedApp>> apps,
  Value<int> rowid,
});

class $$HostsTableFilterComposer extends Composer<_$AppDatabase, $HostsTable> {
  $$HostsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get server =>
      $composableBuilder(column: $table.server, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get publicKey =>
      $composableBuilder(column: $table.publicKey, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get pairedAt =>
      $composableBuilder(column: $table.pairedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get lastSeen =>
      $composableBuilder(column: $table.lastSeen, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get canWake =>
      $composableBuilder(column: $table.canWake, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get revoked =>
      $composableBuilder(column: $table.revoked, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Telemetry?, Telemetry, String> get lastInfo => $composableBuilder(
    column: $table.lastInfo,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get lastInfoAt =>
      $composableBuilder(column: $table.lastInfoAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<List<AllowedApp>, List<AllowedApp>, String> get apps =>
      $composableBuilder(
        column: $table.apps,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );
}

class $$HostsTableOrderingComposer extends Composer<_$AppDatabase, $HostsTable> {
  $$HostsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get server =>
      $composableBuilder(column: $table.server, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get publicKey =>
      $composableBuilder(column: $table.publicKey, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get pairedAt =>
      $composableBuilder(column: $table.pairedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastSeen =>
      $composableBuilder(column: $table.lastSeen, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get canWake =>
      $composableBuilder(column: $table.canWake, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get revoked =>
      $composableBuilder(column: $table.revoked, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastInfo =>
      $composableBuilder(column: $table.lastInfo, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get lastInfoAt =>
      $composableBuilder(column: $table.lastInfoAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get apps =>
      $composableBuilder(column: $table.apps, builder: (column) => ColumnOrderings(column));
}

class $$HostsTableAnnotationComposer extends Composer<_$AppDatabase, $HostsTable> {
  $$HostsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get server =>
      $composableBuilder(column: $table.server, builder: (column) => column);

  GeneratedColumn<String> get publicKey =>
      $composableBuilder(column: $table.publicKey, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get alias =>
      $composableBuilder(column: $table.alias, builder: (column) => column);

  GeneratedColumn<int> get pairedAt =>
      $composableBuilder(column: $table.pairedAt, builder: (column) => column);

  GeneratedColumn<int> get lastSeen =>
      $composableBuilder(column: $table.lastSeen, builder: (column) => column);

  GeneratedColumn<bool> get canWake =>
      $composableBuilder(column: $table.canWake, builder: (column) => column);

  GeneratedColumn<bool> get revoked =>
      $composableBuilder(column: $table.revoked, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Telemetry?, String> get lastInfo =>
      $composableBuilder(column: $table.lastInfo, builder: (column) => column);

  GeneratedColumn<int> get lastInfoAt =>
      $composableBuilder(column: $table.lastInfoAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<List<AllowedApp>, String> get apps =>
      $composableBuilder(column: $table.apps, builder: (column) => column);
}

class $$HostsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HostsTable,
          HostRow,
          $$HostsTableFilterComposer,
          $$HostsTableOrderingComposer,
          $$HostsTableAnnotationComposer,
          $$HostsTableCreateCompanionBuilder,
          $$HostsTableUpdateCompanionBuilder,
          (HostRow, BaseReferences<_$AppDatabase, $HostsTable, HostRow>),
          HostRow,
          PrefetchHooks Function()
        > {
  $$HostsTableTableManager(_$AppDatabase db, $HostsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$HostsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$HostsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$HostsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> server = const Value.absent(),
                Value<String> publicKey = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> alias = const Value.absent(),
                Value<int> pairedAt = const Value.absent(),
                Value<int?> lastSeen = const Value.absent(),
                Value<bool> canWake = const Value.absent(),
                Value<bool> revoked = const Value.absent(),
                Value<Telemetry?> lastInfo = const Value.absent(),
                Value<int?> lastInfoAt = const Value.absent(),
                Value<List<AllowedApp>> apps = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HostsCompanion(
                id: id,
                server: server,
                publicKey: publicKey,
                name: name,
                alias: alias,
                pairedAt: pairedAt,
                lastSeen: lastSeen,
                canWake: canWake,
                revoked: revoked,
                lastInfo: lastInfo,
                lastInfoAt: lastInfoAt,
                apps: apps,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String server,
                required String publicKey,
                required String name,
                Value<String?> alias = const Value.absent(),
                required int pairedAt,
                Value<int?> lastSeen = const Value.absent(),
                Value<bool> canWake = const Value.absent(),
                Value<bool> revoked = const Value.absent(),
                Value<Telemetry?> lastInfo = const Value.absent(),
                Value<int?> lastInfoAt = const Value.absent(),
                Value<List<AllowedApp>> apps = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => HostsCompanion.insert(
                id: id,
                server: server,
                publicKey: publicKey,
                name: name,
                alias: alias,
                pairedAt: pairedAt,
                lastSeen: lastSeen,
                canWake: canWake,
                revoked: revoked,
                lastInfo: lastInfo,
                lastInfoAt: lastInfoAt,
                apps: apps,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HostsTable, HostRow>(table),
                  BaseReferences<_$AppDatabase, $HostsTable, HostRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$HostsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HostsTable,
      HostRow,
      $$HostsTableFilterComposer,
      $$HostsTableOrderingComposer,
      $$HostsTableAnnotationComposer,
      $$HostsTableCreateCompanionBuilder,
      $$HostsTableUpdateCompanionBuilder,
      (HostRow, BaseReferences<_$AppDatabase, $HostsTable, HostRow>),
      HostRow,
      PrefetchHooks Function()
    >;
typedef $$SessionLogsTableCreateCompanionBuilder = SessionLogsCompanion Function({
  required String id,
  required String hostId,
  required int startedAt,
  required int durationSeconds,
  required SessionMode mode,
  required ConnectionKind connection,
  required String endReason,
  Value<int?> averageRttMs,
  Value<int?> firstFrameMs,
  Value<bool> uploaded,
  Value<int> rowid,
});
typedef $$SessionLogsTableUpdateCompanionBuilder = SessionLogsCompanion Function({
  Value<String> id,
  Value<String> hostId,
  Value<int> startedAt,
  Value<int> durationSeconds,
  Value<SessionMode> mode,
  Value<ConnectionKind> connection,
  Value<String> endReason,
  Value<int?> averageRttMs,
  Value<int?> firstFrameMs,
  Value<bool> uploaded,
  Value<int> rowid,
});

class $$SessionLogsTableFilterComposer extends Composer<_$AppDatabase, $SessionLogsTable> {
  $$SessionLogsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SessionMode, SessionMode, String> get mode => $composableBuilder(
    column: $table.mode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<ConnectionKind, ConnectionKind, String> get connection =>
      $composableBuilder(
        column: $table.connection,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get endReason =>
      $composableBuilder(column: $table.endReason, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get averageRttMs =>
      $composableBuilder(column: $table.averageRttMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get firstFrameMs =>
      $composableBuilder(column: $table.firstFrameMs, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => ColumnFilters(column));
}

class $$SessionLogsTableOrderingComposer extends Composer<_$AppDatabase, $SessionLogsTable> {
  $$SessionLogsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get durationSeconds => $composableBuilder(
    column: $table.durationSeconds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get connection =>
      $composableBuilder(column: $table.connection, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get endReason =>
      $composableBuilder(column: $table.endReason, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get averageRttMs =>
      $composableBuilder(column: $table.averageRttMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get firstFrameMs =>
      $composableBuilder(column: $table.firstFrameMs, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => ColumnOrderings(column));
}

class $$SessionLogsTableAnnotationComposer extends Composer<_$AppDatabase, $SessionLogsTable> {
  $$SessionLogsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<int> get startedAt =>
      $composableBuilder(column: $table.startedAt, builder: (column) => column);

  GeneratedColumn<int> get durationSeconds =>
      $composableBuilder(column: $table.durationSeconds, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SessionMode, String> get mode =>
      $composableBuilder(column: $table.mode, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ConnectionKind, String> get connection =>
      $composableBuilder(column: $table.connection, builder: (column) => column);

  GeneratedColumn<String> get endReason =>
      $composableBuilder(column: $table.endReason, builder: (column) => column);

  GeneratedColumn<int> get averageRttMs =>
      $composableBuilder(column: $table.averageRttMs, builder: (column) => column);

  GeneratedColumn<int> get firstFrameMs =>
      $composableBuilder(column: $table.firstFrameMs, builder: (column) => column);

  GeneratedColumn<bool> get uploaded =>
      $composableBuilder(column: $table.uploaded, builder: (column) => column);
}

class $$SessionLogsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionLogsTable,
          SessionLogRow,
          $$SessionLogsTableFilterComposer,
          $$SessionLogsTableOrderingComposer,
          $$SessionLogsTableAnnotationComposer,
          $$SessionLogsTableCreateCompanionBuilder,
          $$SessionLogsTableUpdateCompanionBuilder,
          (SessionLogRow, BaseReferences<_$AppDatabase, $SessionLogsTable, SessionLogRow>),
          SessionLogRow,
          PrefetchHooks Function()
        > {
  $$SessionLogsTableTableManager(_$AppDatabase db, $SessionLogsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionLogsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SessionLogsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SessionLogsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hostId = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
                Value<int> durationSeconds = const Value.absent(),
                Value<SessionMode> mode = const Value.absent(),
                Value<ConnectionKind> connection = const Value.absent(),
                Value<String> endReason = const Value.absent(),
                Value<int?> averageRttMs = const Value.absent(),
                Value<int?> firstFrameMs = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionLogsCompanion(
                id: id,
                hostId: hostId,
                startedAt: startedAt,
                durationSeconds: durationSeconds,
                mode: mode,
                connection: connection,
                endReason: endReason,
                averageRttMs: averageRttMs,
                firstFrameMs: firstFrameMs,
                uploaded: uploaded,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hostId,
                required int startedAt,
                required int durationSeconds,
                required SessionMode mode,
                required ConnectionKind connection,
                required String endReason,
                Value<int?> averageRttMs = const Value.absent(),
                Value<int?> firstFrameMs = const Value.absent(),
                Value<bool> uploaded = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SessionLogsCompanion.insert(
                id: id,
                hostId: hostId,
                startedAt: startedAt,
                durationSeconds: durationSeconds,
                mode: mode,
                connection: connection,
                endReason: endReason,
                averageRttMs: averageRttMs,
                firstFrameMs: firstFrameMs,
                uploaded: uploaded,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionLogsTable, SessionLogRow>(table),
                  BaseReferences<_$AppDatabase, $SessionLogsTable, SessionLogRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SessionLogsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionLogsTable,
      SessionLogRow,
      $$SessionLogsTableFilterComposer,
      $$SessionLogsTableOrderingComposer,
      $$SessionLogsTableAnnotationComposer,
      $$SessionLogsTableCreateCompanionBuilder,
      $$SessionLogsTableUpdateCompanionBuilder,
      (SessionLogRow, BaseReferences<_$AppDatabase, $SessionLogsTable, SessionLogRow>),
      SessionLogRow,
      PrefetchHooks Function()
    >;
typedef $$ShortcutLayoutsTableCreateCompanionBuilder = ShortcutLayoutsCompanion Function({
  required String hostId,
  required String id,
  required Map<String, Object?> data,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$ShortcutLayoutsTableUpdateCompanionBuilder = ShortcutLayoutsCompanion Function({
  Value<String> hostId,
  Value<String> id,
  Value<Map<String, Object?>> data,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$ShortcutLayoutsTableFilterComposer extends Composer<_$AppDatabase, $ShortcutLayoutsTable> {
  $$ShortcutLayoutsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Map<String, Object?>, Map<String, Object>, String> get data =>
      $composableBuilder(
        column: $table.data,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$ShortcutLayoutsTableOrderingComposer
    extends Composer<_$AppDatabase, $ShortcutLayoutsTable> {
  $$ShortcutLayoutsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$ShortcutLayoutsTableAnnotationComposer
    extends Composer<_$AppDatabase, $ShortcutLayoutsTable> {
  $$ShortcutLayoutsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$ShortcutLayoutsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ShortcutLayoutsTable,
          ShortcutLayoutRow,
          $$ShortcutLayoutsTableFilterComposer,
          $$ShortcutLayoutsTableOrderingComposer,
          $$ShortcutLayoutsTableAnnotationComposer,
          $$ShortcutLayoutsTableCreateCompanionBuilder,
          $$ShortcutLayoutsTableUpdateCompanionBuilder,
          (
            ShortcutLayoutRow,
            BaseReferences<_$AppDatabase, $ShortcutLayoutsTable, ShortcutLayoutRow>,
          ),
          ShortcutLayoutRow,
          PrefetchHooks Function()
        > {
  $$ShortcutLayoutsTableTableManager(_$AppDatabase db, $ShortcutLayoutsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShortcutLayoutsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShortcutLayoutsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShortcutLayoutsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<Map<String, Object?>> data = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => ShortcutLayoutsCompanion(
                hostId: hostId,
                id: id,
                data: data,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required String id,
                required Map<String, Object?> data,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => ShortcutLayoutsCompanion.insert(
                hostId: hostId,
                id: id,
                data: data,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ShortcutLayoutsTable, ShortcutLayoutRow>(table),
                  BaseReferences<_$AppDatabase, $ShortcutLayoutsTable, ShortcutLayoutRow>(
                    db,
                    table,
                    e,
                  ),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$ShortcutLayoutsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ShortcutLayoutsTable,
      ShortcutLayoutRow,
      $$ShortcutLayoutsTableFilterComposer,
      $$ShortcutLayoutsTableOrderingComposer,
      $$ShortcutLayoutsTableAnnotationComposer,
      $$ShortcutLayoutsTableCreateCompanionBuilder,
      $$ShortcutLayoutsTableUpdateCompanionBuilder,
      (ShortcutLayoutRow, BaseReferences<_$AppDatabase, $ShortcutLayoutsTable, ShortcutLayoutRow>),
      ShortcutLayoutRow,
      PrefetchHooks Function()
    >;
typedef $$MacrosTableCreateCompanionBuilder = MacrosCompanion Function({
  required String hostId,
  required String id,
  required int position,
  required Map<String, Object?> data,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$MacrosTableUpdateCompanionBuilder = MacrosCompanion Function({
  Value<String> hostId,
  Value<String> id,
  Value<int> position,
  Value<Map<String, Object?>> data,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$MacrosTableFilterComposer extends Composer<_$AppDatabase, $MacrosTable> {
  $$MacrosTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Map<String, Object?>, Map<String, Object>, String> get data =>
      $composableBuilder(
        column: $table.data,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$MacrosTableOrderingComposer extends Composer<_$AppDatabase, $MacrosTable> {
  $$MacrosTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$MacrosTableAnnotationComposer extends Composer<_$AppDatabase, $MacrosTable> {
  $$MacrosTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$MacrosTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $MacrosTable,
          MacroRow,
          $$MacrosTableFilterComposer,
          $$MacrosTableOrderingComposer,
          $$MacrosTableAnnotationComposer,
          $$MacrosTableCreateCompanionBuilder,
          $$MacrosTableUpdateCompanionBuilder,
          (MacroRow, BaseReferences<_$AppDatabase, $MacrosTable, MacroRow>),
          MacroRow,
          PrefetchHooks Function()
        > {
  $$MacrosTableTableManager(_$AppDatabase db, $MacrosTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$MacrosTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$MacrosTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$MacrosTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<String> id = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<Map<String, Object?>> data = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => MacrosCompanion(
                hostId: hostId,
                id: id,
                position: position,
                data: data,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required String id,
                required int position,
                required Map<String, Object?> data,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => MacrosCompanion.insert(
                hostId: hostId,
                id: id,
                position: position,
                data: data,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$MacrosTable, MacroRow>(table),
                  BaseReferences<_$AppDatabase, $MacrosTable, MacroRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$MacrosTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $MacrosTable,
      MacroRow,
      $$MacrosTableFilterComposer,
      $$MacrosTableOrderingComposer,
      $$MacrosTableAnnotationComposer,
      $$MacrosTableCreateCompanionBuilder,
      $$MacrosTableUpdateCompanionBuilder,
      (MacroRow, BaseReferences<_$AppDatabase, $MacrosTable, MacroRow>),
      MacroRow,
      PrefetchHooks Function()
    >;
typedef $$TransfersTableCreateCompanionBuilder = TransfersCompanion Function({
  required String id,
  required String hostId,
  required TransferDirection direction,
  required String name,
  required int size,
  required TransferState state,
  Value<String?> code,
  Value<String?> savedUri,
  required int createdAt,
  Value<int?> finishedAt,
  Value<int> rowid,
});
typedef $$TransfersTableUpdateCompanionBuilder = TransfersCompanion Function({
  Value<String> id,
  Value<String> hostId,
  Value<TransferDirection> direction,
  Value<String> name,
  Value<int> size,
  Value<TransferState> state,
  Value<String?> code,
  Value<String?> savedUri,
  Value<int> createdAt,
  Value<int?> finishedAt,
  Value<int> rowid,
});

class $$TransfersTableFilterComposer extends Composer<_$AppDatabase, $TransfersTable> {
  $$TransfersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<TransferDirection, TransferDirection, String> get direction =>
      $composableBuilder(
        column: $table.direction,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<TransferState, TransferState, String> get state =>
      $composableBuilder(
        column: $table.state,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get savedUri =>
      $composableBuilder(column: $table.savedUri, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnFilters(column));
}

class $$TransfersTableOrderingComposer extends Composer<_$AppDatabase, $TransfersTable> {
  $$TransfersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get savedUri =>
      $composableBuilder(column: $table.savedUri, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => ColumnOrderings(column));
}

class $$TransfersTableAnnotationComposer extends Composer<_$AppDatabase, $TransfersTable> {
  $$TransfersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TransferDirection, String> get direction =>
      $composableBuilder(column: $table.direction, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get size =>
      $composableBuilder(column: $table.size, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TransferState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumn<String> get code =>
      $composableBuilder(column: $table.code, builder: (column) => column);

  GeneratedColumn<String> get savedUri =>
      $composableBuilder(column: $table.savedUri, builder: (column) => column);

  GeneratedColumn<int> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get finishedAt =>
      $composableBuilder(column: $table.finishedAt, builder: (column) => column);
}

class $$TransfersTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $TransfersTable,
          TransferRow,
          $$TransfersTableFilterComposer,
          $$TransfersTableOrderingComposer,
          $$TransfersTableAnnotationComposer,
          $$TransfersTableCreateCompanionBuilder,
          $$TransfersTableUpdateCompanionBuilder,
          (TransferRow, BaseReferences<_$AppDatabase, $TransfersTable, TransferRow>),
          TransferRow,
          PrefetchHooks Function()
        > {
  $$TransfersTableTableManager(_$AppDatabase db, $TransfersTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$TransfersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$TransfersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$TransfersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> hostId = const Value.absent(),
                Value<TransferDirection> direction = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<int> size = const Value.absent(),
                Value<TransferState> state = const Value.absent(),
                Value<String?> code = const Value.absent(),
                Value<String?> savedUri = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> finishedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransfersCompanion(
                id: id,
                hostId: hostId,
                direction: direction,
                name: name,
                size: size,
                state: state,
                code: code,
                savedUri: savedUri,
                createdAt: createdAt,
                finishedAt: finishedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String hostId,
                required TransferDirection direction,
                required String name,
                required int size,
                required TransferState state,
                Value<String?> code = const Value.absent(),
                Value<String?> savedUri = const Value.absent(),
                required int createdAt,
                Value<int?> finishedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => TransfersCompanion.insert(
                id: id,
                hostId: hostId,
                direction: direction,
                name: name,
                size: size,
                state: state,
                code: code,
                savedUri: savedUri,
                createdAt: createdAt,
                finishedAt: finishedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$TransfersTable, TransferRow>(table),
                  BaseReferences<_$AppDatabase, $TransfersTable, TransferRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$TransfersTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $TransfersTable,
      TransferRow,
      $$TransfersTableFilterComposer,
      $$TransfersTableOrderingComposer,
      $$TransfersTableAnnotationComposer,
      $$TransfersTableCreateCompanionBuilder,
      $$TransfersTableUpdateCompanionBuilder,
      (TransferRow, BaseReferences<_$AppDatabase, $TransfersTable, TransferRow>),
      TransferRow,
      PrefetchHooks Function()
    >;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SettingsTableOrderingComposer extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SettingsTableAnnotationComposer extends Composer<_$AppDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SettingsTable,
          SettingRow,
          $$SettingsTableFilterComposer,
          $$SettingsTableOrderingComposer,
          $$SettingsTableAnnotationComposer,
          $$SettingsTableCreateCompanionBuilder,
          $$SettingsTableUpdateCompanionBuilder,
          (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
          SettingRow,
          PrefetchHooks Function()
        > {
  $$SettingsTableTableManager(_$AppDatabase db, $SettingsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion(key: key, value: value, rowid: rowid),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) => SettingsCompanion.insert(key: key, value: value, rowid: rowid),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SettingsTable, SettingRow>(table),
                  BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SettingsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SettingsTable,
      SettingRow,
      $$SettingsTableFilterComposer,
      $$SettingsTableOrderingComposer,
      $$SettingsTableAnnotationComposer,
      $$SettingsTableCreateCompanionBuilder,
      $$SettingsTableUpdateCompanionBuilder,
      (SettingRow, BaseReferences<_$AppDatabase, $SettingsTable, SettingRow>),
      SettingRow,
      PrefetchHooks Function()
    >;
typedef $$SyncQueueTableCreateCompanionBuilder = SyncQueueCompanion Function({
  required String hostId,
  required SyncKind kind,
  required String itemId,
  required int updatedAt,
  required Map<String, Object?> data,
  required bool deleted,
  Value<int> rowid,
});
typedef $$SyncQueueTableUpdateCompanionBuilder = SyncQueueCompanion Function({
  Value<String> hostId,
  Value<SyncKind> kind,
  Value<String> itemId,
  Value<int> updatedAt,
  Value<Map<String, Object?>> data,
  Value<bool> deleted,
  Value<int> rowid,
});

class $$SyncQueueTableFilterComposer extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncKind, SyncKind, String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Map<String, Object?>, Map<String, Object>, String> get data =>
      $composableBuilder(
        column: $table.data,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => ColumnFilters(column));
}

class $$SyncQueueTableOrderingComposer extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => ColumnOrderings(column));
}

class $$SyncQueueTableAnnotationComposer extends Composer<_$AppDatabase, $SyncQueueTable> {
  $$SyncQueueTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$SyncQueueTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncQueueTable,
          SyncQueueRow,
          $$SyncQueueTableFilterComposer,
          $$SyncQueueTableOrderingComposer,
          $$SyncQueueTableAnnotationComposer,
          $$SyncQueueTableCreateCompanionBuilder,
          $$SyncQueueTableUpdateCompanionBuilder,
          (SyncQueueRow, BaseReferences<_$AppDatabase, $SyncQueueTable, SyncQueueRow>),
          SyncQueueRow,
          PrefetchHooks Function()
        > {
  $$SyncQueueTableTableManager(_$AppDatabase db, $SyncQueueTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SyncQueueTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SyncQueueTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncQueueTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<SyncKind> kind = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<Map<String, Object?>> data = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncQueueCompanion(
                hostId: hostId,
                kind: kind,
                itemId: itemId,
                updatedAt: updatedAt,
                data: data,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required SyncKind kind,
                required String itemId,
                required int updatedAt,
                required Map<String, Object?> data,
                required bool deleted,
                Value<int> rowid = const Value.absent(),
              }) => SyncQueueCompanion.insert(
                hostId: hostId,
                kind: kind,
                itemId: itemId,
                updatedAt: updatedAt,
                data: data,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncQueueTable, SyncQueueRow>(table),
                  BaseReferences<_$AppDatabase, $SyncQueueTable, SyncQueueRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncQueueTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncQueueTable,
      SyncQueueRow,
      $$SyncQueueTableFilterComposer,
      $$SyncQueueTableOrderingComposer,
      $$SyncQueueTableAnnotationComposer,
      $$SyncQueueTableCreateCompanionBuilder,
      $$SyncQueueTableUpdateCompanionBuilder,
      (SyncQueueRow, BaseReferences<_$AppDatabase, $SyncQueueTable, SyncQueueRow>),
      SyncQueueRow,
      PrefetchHooks Function()
    >;
typedef $$RestoredItemsTableCreateCompanionBuilder = RestoredItemsCompanion Function({
  required String hostId,
  required SyncKind kind,
  required String itemId,
  required int updatedAt,
  required Map<String, Object?> data,
  required bool deleted,
  Value<int> rowid,
});
typedef $$RestoredItemsTableUpdateCompanionBuilder = RestoredItemsCompanion Function({
  Value<String> hostId,
  Value<SyncKind> kind,
  Value<String> itemId,
  Value<int> updatedAt,
  Value<Map<String, Object?>> data,
  Value<bool> deleted,
  Value<int> rowid,
});

class $$RestoredItemsTableFilterComposer extends Composer<_$AppDatabase, $RestoredItemsTable> {
  $$RestoredItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncKind, SyncKind, String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Map<String, Object?>, Map<String, Object>, String> get data =>
      $composableBuilder(
        column: $table.data,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => ColumnFilters(column));
}

class $$RestoredItemsTableOrderingComposer extends Composer<_$AppDatabase, $RestoredItemsTable> {
  $$RestoredItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => ColumnOrderings(column));
}

class $$RestoredItemsTableAnnotationComposer extends Composer<_$AppDatabase, $RestoredItemsTable> {
  $$RestoredItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Map<String, Object?>, String> get data =>
      $composableBuilder(column: $table.data, builder: (column) => column);

  GeneratedColumn<bool> get deleted =>
      $composableBuilder(column: $table.deleted, builder: (column) => column);
}

class $$RestoredItemsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $RestoredItemsTable,
          RestoredItemRow,
          $$RestoredItemsTableFilterComposer,
          $$RestoredItemsTableOrderingComposer,
          $$RestoredItemsTableAnnotationComposer,
          $$RestoredItemsTableCreateCompanionBuilder,
          $$RestoredItemsTableUpdateCompanionBuilder,
          (RestoredItemRow, BaseReferences<_$AppDatabase, $RestoredItemsTable, RestoredItemRow>),
          RestoredItemRow,
          PrefetchHooks Function()
        > {
  $$RestoredItemsTableTableManager(_$AppDatabase db, $RestoredItemsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$RestoredItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$RestoredItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$RestoredItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<SyncKind> kind = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<Map<String, Object?>> data = const Value.absent(),
                Value<bool> deleted = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => RestoredItemsCompanion(
                hostId: hostId,
                kind: kind,
                itemId: itemId,
                updatedAt: updatedAt,
                data: data,
                deleted: deleted,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required SyncKind kind,
                required String itemId,
                required int updatedAt,
                required Map<String, Object?> data,
                required bool deleted,
                Value<int> rowid = const Value.absent(),
              }) => RestoredItemsCompanion.insert(
                hostId: hostId,
                kind: kind,
                itemId: itemId,
                updatedAt: updatedAt,
                data: data,
                deleted: deleted,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$RestoredItemsTable, RestoredItemRow>(table),
                  BaseReferences<_$AppDatabase, $RestoredItemsTable, RestoredItemRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$RestoredItemsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $RestoredItemsTable,
      RestoredItemRow,
      $$RestoredItemsTableFilterComposer,
      $$RestoredItemsTableOrderingComposer,
      $$RestoredItemsTableAnnotationComposer,
      $$RestoredItemsTableCreateCompanionBuilder,
      $$RestoredItemsTableUpdateCompanionBuilder,
      (RestoredItemRow, BaseReferences<_$AppDatabase, $RestoredItemsTable, RestoredItemRow>),
      RestoredItemRow,
      PrefetchHooks Function()
    >;
typedef $$SyncVersionsTableCreateCompanionBuilder = SyncVersionsCompanion Function({
  required String hostId,
  required SyncKind kind,
  required String itemId,
  required int updatedAt,
  Value<int> rowid,
});
typedef $$SyncVersionsTableUpdateCompanionBuilder = SyncVersionsCompanion Function({
  Value<String> hostId,
  Value<SyncKind> kind,
  Value<String> itemId,
  Value<int> updatedAt,
  Value<int> rowid,
});

class $$SyncVersionsTableFilterComposer extends Composer<_$AppDatabase, $SyncVersionsTable> {
  $$SyncVersionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<SyncKind, SyncKind, String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnFilters(column));
}

class $$SyncVersionsTableOrderingComposer extends Composer<_$AppDatabase, $SyncVersionsTable> {
  $$SyncVersionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => ColumnOrderings(column));
}

class $$SyncVersionsTableAnnotationComposer extends Composer<_$AppDatabase, $SyncVersionsTable> {
  $$SyncVersionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get hostId =>
      $composableBuilder(column: $table.hostId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SyncKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<int> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SyncVersionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SyncVersionsTable,
          SyncVersionRow,
          $$SyncVersionsTableFilterComposer,
          $$SyncVersionsTableOrderingComposer,
          $$SyncVersionsTableAnnotationComposer,
          $$SyncVersionsTableCreateCompanionBuilder,
          $$SyncVersionsTableUpdateCompanionBuilder,
          (SyncVersionRow, BaseReferences<_$AppDatabase, $SyncVersionsTable, SyncVersionRow>),
          SyncVersionRow,
          PrefetchHooks Function()
        > {
  $$SyncVersionsTableTableManager(_$AppDatabase db, $SyncVersionsTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SyncVersionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SyncVersionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncVersionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> hostId = const Value.absent(),
                Value<SyncKind> kind = const Value.absent(),
                Value<String> itemId = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => SyncVersionsCompanion(
                hostId: hostId,
                kind: kind,
                itemId: itemId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String hostId,
                required SyncKind kind,
                required String itemId,
                required int updatedAt,
                Value<int> rowid = const Value.absent(),
              }) => SyncVersionsCompanion.insert(
                hostId: hostId,
                kind: kind,
                itemId: itemId,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SyncVersionsTable, SyncVersionRow>(table),
                  BaseReferences<_$AppDatabase, $SyncVersionsTable, SyncVersionRow>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SyncVersionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SyncVersionsTable,
      SyncVersionRow,
      $$SyncVersionsTableFilterComposer,
      $$SyncVersionsTableOrderingComposer,
      $$SyncVersionsTableAnnotationComposer,
      $$SyncVersionsTableCreateCompanionBuilder,
      $$SyncVersionsTableUpdateCompanionBuilder,
      (SyncVersionRow, BaseReferences<_$AppDatabase, $SyncVersionsTable, SyncVersionRow>),
      SyncVersionRow,
      PrefetchHooks Function()
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$HostsTableTableManager get hosts => $$HostsTableTableManager(_db, _db.hosts);
  $$SessionLogsTableTableManager get sessionLogs =>
      $$SessionLogsTableTableManager(_db, _db.sessionLogs);
  $$ShortcutLayoutsTableTableManager get shortcutLayouts =>
      $$ShortcutLayoutsTableTableManager(_db, _db.shortcutLayouts);
  $$MacrosTableTableManager get macros => $$MacrosTableTableManager(_db, _db.macros);
  $$TransfersTableTableManager get transfers => $$TransfersTableTableManager(_db, _db.transfers);
  $$SettingsTableTableManager get settings => $$SettingsTableTableManager(_db, _db.settings);
  $$SyncQueueTableTableManager get syncQueue => $$SyncQueueTableTableManager(_db, _db.syncQueue);
  $$RestoredItemsTableTableManager get restoredItems =>
      $$RestoredItemsTableTableManager(_db, _db.restoredItems);
  $$SyncVersionsTableTableManager get syncVersions =>
      $$SyncVersionsTableTableManager(_db, _db.syncVersions);
}
