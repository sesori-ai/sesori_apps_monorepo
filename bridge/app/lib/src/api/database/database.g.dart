// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
mixin $ProjectsTableTableToColumns implements Insertable<ProjectDto> {
  String get projectId;

  /// The project's live directory on disk. This may differ from [projectId]
  /// after a folder move; the id remains the stable bridge/client handle.
  String get path;
  bool get hidden;
  String? get baseBranch;

  /// Bridge-owned display-name override for a renamed aggregate project. Null
  /// means fall back to the directory basename.
  String? get displayName;

  /// Wall-clock ms when this project row was first recorded — the folder was
  /// opened or the project was first discovered. Stamped at insert time and
  /// never advanced by later opens; it is the authoritative project creation
  /// time for REST responses.
  int get createdAt;

  /// Wall-clock ms of the last recorded activity for this project. Advanced by
  /// the project-activity service from plugin activity, session evidence, and
  /// user-facing events. The repository writes exact values supplied by the
  /// service and performs no min/max itself.
  int get updatedAt;
  int get projectionUpdatedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['project_id'] = Variable<String>(projectId);
    map['path'] = Variable<String>(path);
    map['hidden'] = Variable<bool>(hidden);
    if (!nullToAbsent || baseBranch != null) {
      map['base_branch'] = Variable<String>(baseBranch);
    }
    if (!nullToAbsent || displayName != null) {
      map['display_name'] = Variable<String>(displayName);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    map['projection_updated_at'] = Variable<int>(projectionUpdatedAt);
    return map;
  }
}

class $ProjectsTableTable extends ProjectsTable with TableInfo<$ProjectsTableTable, ProjectDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ProjectsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
    'hidden',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("hidden" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _baseBranchMeta = const VerificationMeta(
    'baseBranch',
  );
  @override
  late final GeneratedColumn<String> baseBranch = GeneratedColumn<String>(
    'base_branch',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _displayNameMeta = const VerificationMeta(
    'displayName',
  );
  @override
  late final GeneratedColumn<String> displayName = GeneratedColumn<String>(
    'display_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now().millisecondsSinceEpoch,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    clientDefault: () => DateTime.now().millisecondsSinceEpoch,
  );
  static const VerificationMeta _projectionUpdatedAtMeta = const VerificationMeta('projectionUpdatedAt');
  @override
  late final GeneratedColumn<int> projectionUpdatedAt = GeneratedColumn<int>(
    'projection_updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    projectId,
    path,
    hidden,
    baseBranch,
    displayName,
    createdAt,
    updatedAt,
    projectionUpdatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'projects_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<ProjectDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('hidden')) {
      context.handle(
        _hiddenMeta,
        hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta),
      );
    }
    if (data.containsKey('base_branch')) {
      context.handle(
        _baseBranchMeta,
        baseBranch.isAcceptableOrUnknown(data['base_branch']!, _baseBranchMeta),
      );
    }
    if (data.containsKey('display_name')) {
      context.handle(
        _displayNameMeta,
        displayName.isAcceptableOrUnknown(
          data['display_name']!,
          _displayNameMeta,
        ),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('projection_updated_at')) {
      context.handle(
        _projectionUpdatedAtMeta,
        projectionUpdatedAt.isAcceptableOrUnknown(
          data['projection_updated_at']!,
          _projectionUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_projectionUpdatedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {projectId};
  @override
  ProjectDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ProjectDto(
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      hidden: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}hidden'],
      )!,
      baseBranch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_branch'],
      ),
      displayName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}display_name'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      projectionUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}projection_updated_at'],
      )!,
    );
  }

  @override
  $ProjectsTableTable createAlias(String alias) {
    return $ProjectsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class ProjectsTableCompanion extends UpdateCompanion<ProjectDto> {
  final Value<String> projectId;
  final Value<String> path;
  final Value<bool> hidden;
  final Value<String?> baseBranch;
  final Value<String?> displayName;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> projectionUpdatedAt;
  const ProjectsTableCompanion({
    this.projectId = const Value.absent(),
    this.path = const Value.absent(),
    this.hidden = const Value.absent(),
    this.baseBranch = const Value.absent(),
    this.displayName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.projectionUpdatedAt = const Value.absent(),
  });
  ProjectsTableCompanion.insert({
    required String projectId,
    required String path,
    this.hidden = const Value.absent(),
    this.baseBranch = const Value.absent(),
    this.displayName = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    required int projectionUpdatedAt,
  }) : projectId = Value(projectId),
       path = Value(path),
       projectionUpdatedAt = Value(projectionUpdatedAt);
  static Insertable<ProjectDto> custom({
    Expression<String>? projectId,
    Expression<String>? path,
    Expression<bool>? hidden,
    Expression<String>? baseBranch,
    Expression<String>? displayName,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? projectionUpdatedAt,
  }) {
    return RawValuesInsertable({
      if (projectId != null) 'project_id': projectId,
      if (path != null) 'path': path,
      if (hidden != null) 'hidden': hidden,
      if (baseBranch != null) 'base_branch': baseBranch,
      if (displayName != null) 'display_name': displayName,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (projectionUpdatedAt != null) 'projection_updated_at': projectionUpdatedAt,
    });
  }

  ProjectsTableCompanion copyWith({
    Value<String>? projectId,
    Value<String>? path,
    Value<bool>? hidden,
    Value<String?>? baseBranch,
    Value<String?>? displayName,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? projectionUpdatedAt,
  }) {
    return ProjectsTableCompanion(
      projectId: projectId ?? this.projectId,
      path: path ?? this.path,
      hidden: hidden ?? this.hidden,
      baseBranch: baseBranch ?? this.baseBranch,
      displayName: displayName ?? this.displayName,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      projectionUpdatedAt: projectionUpdatedAt ?? this.projectionUpdatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (baseBranch.present) {
      map['base_branch'] = Variable<String>(baseBranch.value);
    }
    if (displayName.present) {
      map['display_name'] = Variable<String>(displayName.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (projectionUpdatedAt.present) {
      map['projection_updated_at'] = Variable<int>(projectionUpdatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ProjectsTableCompanion(')
          ..write('projectId: $projectId, ')
          ..write('path: $path, ')
          ..write('hidden: $hidden, ')
          ..write('baseBranch: $baseBranch, ')
          ..write('displayName: $displayName, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('projectionUpdatedAt: $projectionUpdatedAt')
          ..write(')'))
        .toString();
  }
}

mixin $HarnessAccountsTableTableToColumns implements Insertable<HarnessAccountDto> {
  String get id;
  String get pluginId;
  String get label;

  /// UTC milliseconds.
  int get createdAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['plugin_id'] = Variable<String>(pluginId);
    map['label'] = Variable<String>(label);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }
}

class $HarnessAccountsTableTable extends HarnessAccountsTable
    with TableInfo<$HarnessAccountsTableTable, HarnessAccountDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $HarnessAccountsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pluginIdMeta = const VerificationMeta(
    'pluginId',
  );
  @override
  late final GeneratedColumn<String> pluginId = GeneratedColumn<String>(
    'plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [id, pluginId, label, createdAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'harness_accounts';
  @override
  VerificationContext validateIntegrity(
    Insertable<HarnessAccountDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('plugin_id')) {
      context.handle(
        _pluginIdMeta,
        pluginId.isAcceptableOrUnknown(data['plugin_id']!, _pluginIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pluginIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  HarnessAccountDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return HarnessAccountDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      pluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plugin_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $HarnessAccountsTableTable createAlias(String alias) {
    return $HarnessAccountsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class HarnessAccountDto extends DataClass with $HarnessAccountsTableTableToColumns {
  @override
  final String id;
  @override
  final String pluginId;
  @override
  final String label;

  /// UTC milliseconds.
  @override
  final int createdAt;
  const HarnessAccountDto({
    required this.id,
    required this.pluginId,
    required this.label,
    required this.createdAt,
  });
  HarnessAccountsTableCompanion toCompanion(bool nullToAbsent) {
    return HarnessAccountsTableCompanion(
      id: Value(id),
      pluginId: Value(pluginId),
      label: Value(label),
      createdAt: Value(createdAt),
    );
  }

  factory HarnessAccountDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return HarnessAccountDto(
      id: serializer.fromJson<String>(json['id']),
      pluginId: serializer.fromJson<String>(json['pluginId']),
      label: serializer.fromJson<String>(json['label']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'pluginId': serializer.toJson<String>(pluginId),
      'label': serializer.toJson<String>(label),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  HarnessAccountDto copyWith({
    String? id,
    String? pluginId,
    String? label,
    int? createdAt,
  }) => HarnessAccountDto(
    id: id ?? this.id,
    pluginId: pluginId ?? this.pluginId,
    label: label ?? this.label,
    createdAt: createdAt ?? this.createdAt,
  );
  HarnessAccountDto copyWithCompanion(HarnessAccountsTableCompanion data) {
    return HarnessAccountDto(
      id: data.id.present ? data.id.value : this.id,
      pluginId: data.pluginId.present ? data.pluginId.value : this.pluginId,
      label: data.label.present ? data.label.value : this.label,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('HarnessAccountDto(')
          ..write('id: $id, ')
          ..write('pluginId: $pluginId, ')
          ..write('label: $label, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, pluginId, label, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is HarnessAccountDto &&
          other.id == this.id &&
          other.pluginId == this.pluginId &&
          other.label == this.label &&
          other.createdAt == this.createdAt);
}

class HarnessAccountsTableCompanion extends UpdateCompanion<HarnessAccountDto> {
  final Value<String> id;
  final Value<String> pluginId;
  final Value<String> label;
  final Value<int> createdAt;
  const HarnessAccountsTableCompanion({
    this.id = const Value.absent(),
    this.pluginId = const Value.absent(),
    this.label = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  HarnessAccountsTableCompanion.insert({
    required String id,
    required String pluginId,
    required String label,
    required int createdAt,
  }) : id = Value(id),
       pluginId = Value(pluginId),
       label = Value(label),
       createdAt = Value(createdAt);
  static Insertable<HarnessAccountDto> custom({
    Expression<String>? id,
    Expression<String>? pluginId,
    Expression<String>? label,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (pluginId != null) 'plugin_id': pluginId,
      if (label != null) 'label': label,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  HarnessAccountsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? pluginId,
    Value<String>? label,
    Value<int>? createdAt,
  }) {
    return HarnessAccountsTableCompanion(
      id: id ?? this.id,
      pluginId: pluginId ?? this.pluginId,
      label: label ?? this.label,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (pluginId.present) {
      map['plugin_id'] = Variable<String>(pluginId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('HarnessAccountsTableCompanion(')
          ..write('id: $id, ')
          ..write('pluginId: $pluginId, ')
          ..write('label: $label, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

mixin $ScheduledTasksTableTableToColumns implements Insertable<ScheduledTaskDto> {
  String get id;
  String get name;
  String get promptJson;
  String get projectId;
  String get pluginId;
  String? get agent;
  String? get modelJson;
  String? get variant;
  bool get fastMode;
  bool get dedicatedWorktree;
  String get scheduleJson;
  String get timeZone;
  TaskMissedRunPolicy get missedRunPolicy;
  ScheduledTaskRunModeKind get runMode;
  bool get autoCompact;
  TaskApprovalMode get approvalMode;
  bool get enabled;

  /// The shell command each run runs before its prompt, set only through an
  /// agent request the user allowed. Null for a task that runs none.
  String? get command;

  /// UTC milliseconds of the next run. Null while paused or done.
  int? get nextDueAt;

  /// The session a same-session task continues. Null until its first run, and
  /// again once that session is deleted or an edit moves the task elsewhere.
  String? get targetSessionId;

  /// When a one-off task ran. A done task leaves the list but keeps its row,
  /// so its session keeps the task's mark.
  int? get completedAt;
  int get createdAt;
  int get updatedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['prompt_json'] = Variable<String>(promptJson);
    map['project_id'] = Variable<String>(projectId);
    map['plugin_id'] = Variable<String>(pluginId);
    if (!nullToAbsent || agent != null) {
      map['agent'] = Variable<String>(agent);
    }
    if (!nullToAbsent || modelJson != null) {
      map['model_json'] = Variable<String>(modelJson);
    }
    if (!nullToAbsent || variant != null) {
      map['variant'] = Variable<String>(variant);
    }
    map['fast_mode'] = Variable<bool>(fastMode);
    map['dedicated_worktree'] = Variable<bool>(dedicatedWorktree);
    map['schedule_json'] = Variable<String>(scheduleJson);
    map['time_zone'] = Variable<String>(timeZone);
    {
      map['missed_run_policy'] = Variable<String>(
        $ScheduledTasksTableTable.$convertermissedRunPolicy.toSql(
          missedRunPolicy,
        ),
      );
    }
    {
      map['run_mode'] = Variable<String>(
        $ScheduledTasksTableTable.$converterrunMode.toSql(runMode),
      );
    }
    map['auto_compact'] = Variable<bool>(autoCompact);
    {
      map['approval_mode'] = Variable<String>(
        $ScheduledTasksTableTable.$converterapprovalMode.toSql(approvalMode),
      );
    }
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || command != null) {
      map['command'] = Variable<String>(command);
    }
    if (!nullToAbsent || nextDueAt != null) {
      map['next_due_at'] = Variable<int>(nextDueAt);
    }
    if (!nullToAbsent || targetSessionId != null) {
      map['target_session_id'] = Variable<String>(targetSessionId);
    }
    if (!nullToAbsent || completedAt != null) {
      map['completed_at'] = Variable<int>(completedAt);
    }
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }
}

class $ScheduledTasksTableTable extends ScheduledTasksTable
    with TableInfo<$ScheduledTasksTableTable, ScheduledTaskDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledTasksTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  static const VerificationMeta _promptJsonMeta = const VerificationMeta(
    'promptJson',
  );
  @override
  late final GeneratedColumn<String> promptJson = GeneratedColumn<String>(
    'prompt_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pluginIdMeta = const VerificationMeta(
    'pluginId',
  );
  @override
  late final GeneratedColumn<String> pluginId = GeneratedColumn<String>(
    'plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _agentMeta = const VerificationMeta('agent');
  @override
  late final GeneratedColumn<String> agent = GeneratedColumn<String>(
    'agent',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _modelJsonMeta = const VerificationMeta(
    'modelJson',
  );
  @override
  late final GeneratedColumn<String> modelJson = GeneratedColumn<String>(
    'model_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _variantMeta = const VerificationMeta(
    'variant',
  );
  @override
  late final GeneratedColumn<String> variant = GeneratedColumn<String>(
    'variant',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _fastModeMeta = const VerificationMeta(
    'fastMode',
  );
  @override
  late final GeneratedColumn<bool> fastMode = GeneratedColumn<bool>(
    'fast_mode',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("fast_mode" IN (0, 1))',
    ),
  );
  static const VerificationMeta _dedicatedWorktreeMeta = const VerificationMeta(
    'dedicatedWorktree',
  );
  @override
  late final GeneratedColumn<bool> dedicatedWorktree = GeneratedColumn<bool>(
    'dedicated_worktree',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("dedicated_worktree" IN (0, 1))',
    ),
  );
  static const VerificationMeta _scheduleJsonMeta = const VerificationMeta(
    'scheduleJson',
  );
  @override
  late final GeneratedColumn<String> scheduleJson = GeneratedColumn<String>(
    'schedule_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _timeZoneMeta = const VerificationMeta(
    'timeZone',
  );
  @override
  late final GeneratedColumn<String> timeZone = GeneratedColumn<String>(
    'time_zone',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<TaskMissedRunPolicy, String> missedRunPolicy =
      GeneratedColumn<String>(
        'missed_run_policy',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TaskMissedRunPolicy>(
        $ScheduledTasksTableTable.$convertermissedRunPolicy,
      );
  @override
  late final GeneratedColumnWithTypeConverter<ScheduledTaskRunModeKind, String> runMode =
      GeneratedColumn<String>(
        'run_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ScheduledTaskRunModeKind>(
        $ScheduledTasksTableTable.$converterrunMode,
      );
  static const VerificationMeta _autoCompactMeta = const VerificationMeta(
    'autoCompact',
  );
  @override
  late final GeneratedColumn<bool> autoCompact = GeneratedColumn<bool>(
    'auto_compact',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("auto_compact" IN (0, 1))',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<TaskApprovalMode, String> approvalMode =
      GeneratedColumn<String>(
        'approval_mode',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<TaskApprovalMode>(
        $ScheduledTasksTableTable.$converterapprovalMode,
      );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
  );
  static const VerificationMeta _commandMeta = const VerificationMeta(
    'command',
  );
  @override
  late final GeneratedColumn<String> command = GeneratedColumn<String>(
    'command',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nextDueAtMeta = const VerificationMeta(
    'nextDueAt',
  );
  @override
  late final GeneratedColumn<int> nextDueAt = GeneratedColumn<int>(
    'next_due_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _targetSessionIdMeta = const VerificationMeta(
    'targetSessionId',
  );
  @override
  late final GeneratedColumn<String> targetSessionId = GeneratedColumn<String>(
    'target_session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
    'completed_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    promptJson,
    projectId,
    pluginId,
    agent,
    modelJson,
    variant,
    fastMode,
    dedicatedWorktree,
    scheduleJson,
    timeZone,
    missedRunPolicy,
    runMode,
    autoCompact,
    approvalMode,
    enabled,
    command,
    nextDueAt,
    targetSessionId,
    completedAt,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_tasks';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledTaskDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('prompt_json')) {
      context.handle(
        _promptJsonMeta,
        promptJson.isAcceptableOrUnknown(data['prompt_json']!, _promptJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_promptJsonMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('plugin_id')) {
      context.handle(
        _pluginIdMeta,
        pluginId.isAcceptableOrUnknown(data['plugin_id']!, _pluginIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pluginIdMeta);
    }
    if (data.containsKey('agent')) {
      context.handle(
        _agentMeta,
        agent.isAcceptableOrUnknown(data['agent']!, _agentMeta),
      );
    }
    if (data.containsKey('model_json')) {
      context.handle(
        _modelJsonMeta,
        modelJson.isAcceptableOrUnknown(data['model_json']!, _modelJsonMeta),
      );
    }
    if (data.containsKey('variant')) {
      context.handle(
        _variantMeta,
        variant.isAcceptableOrUnknown(data['variant']!, _variantMeta),
      );
    }
    if (data.containsKey('fast_mode')) {
      context.handle(
        _fastModeMeta,
        fastMode.isAcceptableOrUnknown(data['fast_mode']!, _fastModeMeta),
      );
    } else if (isInserting) {
      context.missing(_fastModeMeta);
    }
    if (data.containsKey('dedicated_worktree')) {
      context.handle(
        _dedicatedWorktreeMeta,
        dedicatedWorktree.isAcceptableOrUnknown(
          data['dedicated_worktree']!,
          _dedicatedWorktreeMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_dedicatedWorktreeMeta);
    }
    if (data.containsKey('schedule_json')) {
      context.handle(
        _scheduleJsonMeta,
        scheduleJson.isAcceptableOrUnknown(
          data['schedule_json']!,
          _scheduleJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduleJsonMeta);
    }
    if (data.containsKey('time_zone')) {
      context.handle(
        _timeZoneMeta,
        timeZone.isAcceptableOrUnknown(data['time_zone']!, _timeZoneMeta),
      );
    } else if (isInserting) {
      context.missing(_timeZoneMeta);
    }
    if (data.containsKey('auto_compact')) {
      context.handle(
        _autoCompactMeta,
        autoCompact.isAcceptableOrUnknown(
          data['auto_compact']!,
          _autoCompactMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_autoCompactMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    } else if (isInserting) {
      context.missing(_enabledMeta);
    }
    if (data.containsKey('command')) {
      context.handle(
        _commandMeta,
        command.isAcceptableOrUnknown(data['command']!, _commandMeta),
      );
    }
    if (data.containsKey('next_due_at')) {
      context.handle(
        _nextDueAtMeta,
        nextDueAt.isAcceptableOrUnknown(data['next_due_at']!, _nextDueAtMeta),
      );
    }
    if (data.containsKey('target_session_id')) {
      context.handle(
        _targetSessionIdMeta,
        targetSessionId.isAcceptableOrUnknown(
          data['target_session_id']!,
          _targetSessionIdMeta,
        ),
      );
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduledTaskDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledTaskDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      promptJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt_json'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      )!,
      pluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plugin_id'],
      )!,
      agent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}agent'],
      ),
      modelJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}model_json'],
      ),
      variant: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}variant'],
      ),
      fastMode: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}fast_mode'],
      )!,
      dedicatedWorktree: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}dedicated_worktree'],
      )!,
      scheduleJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_json'],
      )!,
      timeZone: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}time_zone'],
      )!,
      missedRunPolicy: $ScheduledTasksTableTable.$convertermissedRunPolicy.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}missed_run_policy'],
        )!,
      ),
      runMode: $ScheduledTasksTableTable.$converterrunMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}run_mode'],
        )!,
      ),
      autoCompact: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}auto_compact'],
      )!,
      approvalMode: $ScheduledTasksTableTable.$converterapprovalMode.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}approval_mode'],
        )!,
      ),
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      command: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command'],
      ),
      nextDueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_due_at'],
      ),
      targetSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}target_session_id'],
      ),
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_at'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $ScheduledTasksTableTable createAlias(String alias) {
    return $ScheduledTasksTableTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<TaskMissedRunPolicy, String, String> $convertermissedRunPolicy =
      const EnumNameConverter<TaskMissedRunPolicy>(
        TaskMissedRunPolicy.values,
      );
  static JsonTypeConverter2<ScheduledTaskRunModeKind, String, String> $converterrunMode =
      const EnumNameConverter<ScheduledTaskRunModeKind>(
        ScheduledTaskRunModeKind.values,
      );
  static JsonTypeConverter2<TaskApprovalMode, String, String> $converterapprovalMode =
      const EnumNameConverter<TaskApprovalMode>(
        TaskApprovalMode.values,
      );
  @override
  bool get withoutRowId => true;
}

class ScheduledTaskDto extends DataClass with $ScheduledTasksTableTableToColumns {
  @override
  final String id;
  @override
  final String name;
  @override
  final String promptJson;
  @override
  final String projectId;
  @override
  final String pluginId;
  @override
  final String? agent;
  @override
  final String? modelJson;
  @override
  final String? variant;
  @override
  final bool fastMode;
  @override
  final bool dedicatedWorktree;
  @override
  final String scheduleJson;
  @override
  final String timeZone;
  @override
  final TaskMissedRunPolicy missedRunPolicy;
  @override
  final ScheduledTaskRunModeKind runMode;
  @override
  final bool autoCompact;
  @override
  final TaskApprovalMode approvalMode;
  @override
  final bool enabled;

  /// The shell command each run runs before its prompt, set only through an
  /// agent request the user allowed. Null for a task that runs none.
  @override
  final String? command;

  /// UTC milliseconds of the next run. Null while paused or done.
  @override
  final int? nextDueAt;

  /// The session a same-session task continues. Null until its first run, and
  /// again once that session is deleted or an edit moves the task elsewhere.
  @override
  final String? targetSessionId;

  /// When a one-off task ran. A done task leaves the list but keeps its row,
  /// so its session keeps the task's mark.
  @override
  final int? completedAt;
  @override
  final int createdAt;
  @override
  final int updatedAt;
  const ScheduledTaskDto({
    required this.id,
    required this.name,
    required this.promptJson,
    required this.projectId,
    required this.pluginId,
    this.agent,
    this.modelJson,
    this.variant,
    required this.fastMode,
    required this.dedicatedWorktree,
    required this.scheduleJson,
    required this.timeZone,
    required this.missedRunPolicy,
    required this.runMode,
    required this.autoCompact,
    required this.approvalMode,
    required this.enabled,
    this.command,
    this.nextDueAt,
    this.targetSessionId,
    this.completedAt,
    required this.createdAt,
    required this.updatedAt,
  });
  ScheduledTasksTableCompanion toCompanion(bool nullToAbsent) {
    return ScheduledTasksTableCompanion(
      id: Value(id),
      name: Value(name),
      promptJson: Value(promptJson),
      projectId: Value(projectId),
      pluginId: Value(pluginId),
      agent: agent == null && nullToAbsent ? const Value.absent() : Value(agent),
      modelJson: modelJson == null && nullToAbsent ? const Value.absent() : Value(modelJson),
      variant: variant == null && nullToAbsent ? const Value.absent() : Value(variant),
      fastMode: Value(fastMode),
      dedicatedWorktree: Value(dedicatedWorktree),
      scheduleJson: Value(scheduleJson),
      timeZone: Value(timeZone),
      missedRunPolicy: Value(missedRunPolicy),
      runMode: Value(runMode),
      autoCompact: Value(autoCompact),
      approvalMode: Value(approvalMode),
      enabled: Value(enabled),
      command: command == null && nullToAbsent ? const Value.absent() : Value(command),
      nextDueAt: nextDueAt == null && nullToAbsent ? const Value.absent() : Value(nextDueAt),
      targetSessionId: targetSessionId == null && nullToAbsent ? const Value.absent() : Value(targetSessionId),
      completedAt: completedAt == null && nullToAbsent ? const Value.absent() : Value(completedAt),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory ScheduledTaskDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledTaskDto(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      promptJson: serializer.fromJson<String>(json['promptJson']),
      projectId: serializer.fromJson<String>(json['projectId']),
      pluginId: serializer.fromJson<String>(json['pluginId']),
      agent: serializer.fromJson<String?>(json['agent']),
      modelJson: serializer.fromJson<String?>(json['modelJson']),
      variant: serializer.fromJson<String?>(json['variant']),
      fastMode: serializer.fromJson<bool>(json['fastMode']),
      dedicatedWorktree: serializer.fromJson<bool>(json['dedicatedWorktree']),
      scheduleJson: serializer.fromJson<String>(json['scheduleJson']),
      timeZone: serializer.fromJson<String>(json['timeZone']),
      missedRunPolicy: $ScheduledTasksTableTable.$convertermissedRunPolicy.fromJson(
        serializer.fromJson<String>(json['missedRunPolicy']),
      ),
      runMode: $ScheduledTasksTableTable.$converterrunMode.fromJson(
        serializer.fromJson<String>(json['runMode']),
      ),
      autoCompact: serializer.fromJson<bool>(json['autoCompact']),
      approvalMode: $ScheduledTasksTableTable.$converterapprovalMode.fromJson(
        serializer.fromJson<String>(json['approvalMode']),
      ),
      enabled: serializer.fromJson<bool>(json['enabled']),
      command: serializer.fromJson<String?>(json['command']),
      nextDueAt: serializer.fromJson<int?>(json['nextDueAt']),
      targetSessionId: serializer.fromJson<String?>(json['targetSessionId']),
      completedAt: serializer.fromJson<int?>(json['completedAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'promptJson': serializer.toJson<String>(promptJson),
      'projectId': serializer.toJson<String>(projectId),
      'pluginId': serializer.toJson<String>(pluginId),
      'agent': serializer.toJson<String?>(agent),
      'modelJson': serializer.toJson<String?>(modelJson),
      'variant': serializer.toJson<String?>(variant),
      'fastMode': serializer.toJson<bool>(fastMode),
      'dedicatedWorktree': serializer.toJson<bool>(dedicatedWorktree),
      'scheduleJson': serializer.toJson<String>(scheduleJson),
      'timeZone': serializer.toJson<String>(timeZone),
      'missedRunPolicy': serializer.toJson<String>(
        $ScheduledTasksTableTable.$convertermissedRunPolicy.toJson(
          missedRunPolicy,
        ),
      ),
      'runMode': serializer.toJson<String>(
        $ScheduledTasksTableTable.$converterrunMode.toJson(runMode),
      ),
      'autoCompact': serializer.toJson<bool>(autoCompact),
      'approvalMode': serializer.toJson<String>(
        $ScheduledTasksTableTable.$converterapprovalMode.toJson(approvalMode),
      ),
      'enabled': serializer.toJson<bool>(enabled),
      'command': serializer.toJson<String?>(command),
      'nextDueAt': serializer.toJson<int?>(nextDueAt),
      'targetSessionId': serializer.toJson<String?>(targetSessionId),
      'completedAt': serializer.toJson<int?>(completedAt),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  ScheduledTaskDto copyWith({
    String? id,
    String? name,
    String? promptJson,
    String? projectId,
    String? pluginId,
    Value<String?> agent = const Value.absent(),
    Value<String?> modelJson = const Value.absent(),
    Value<String?> variant = const Value.absent(),
    bool? fastMode,
    bool? dedicatedWorktree,
    String? scheduleJson,
    String? timeZone,
    TaskMissedRunPolicy? missedRunPolicy,
    ScheduledTaskRunModeKind? runMode,
    bool? autoCompact,
    TaskApprovalMode? approvalMode,
    bool? enabled,
    Value<String?> command = const Value.absent(),
    Value<int?> nextDueAt = const Value.absent(),
    Value<String?> targetSessionId = const Value.absent(),
    Value<int?> completedAt = const Value.absent(),
    int? createdAt,
    int? updatedAt,
  }) => ScheduledTaskDto(
    id: id ?? this.id,
    name: name ?? this.name,
    promptJson: promptJson ?? this.promptJson,
    projectId: projectId ?? this.projectId,
    pluginId: pluginId ?? this.pluginId,
    agent: agent.present ? agent.value : this.agent,
    modelJson: modelJson.present ? modelJson.value : this.modelJson,
    variant: variant.present ? variant.value : this.variant,
    fastMode: fastMode ?? this.fastMode,
    dedicatedWorktree: dedicatedWorktree ?? this.dedicatedWorktree,
    scheduleJson: scheduleJson ?? this.scheduleJson,
    timeZone: timeZone ?? this.timeZone,
    missedRunPolicy: missedRunPolicy ?? this.missedRunPolicy,
    runMode: runMode ?? this.runMode,
    autoCompact: autoCompact ?? this.autoCompact,
    approvalMode: approvalMode ?? this.approvalMode,
    enabled: enabled ?? this.enabled,
    command: command.present ? command.value : this.command,
    nextDueAt: nextDueAt.present ? nextDueAt.value : this.nextDueAt,
    targetSessionId: targetSessionId.present ? targetSessionId.value : this.targetSessionId,
    completedAt: completedAt.present ? completedAt.value : this.completedAt,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  ScheduledTaskDto copyWithCompanion(ScheduledTasksTableCompanion data) {
    return ScheduledTaskDto(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      promptJson: data.promptJson.present ? data.promptJson.value : this.promptJson,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      pluginId: data.pluginId.present ? data.pluginId.value : this.pluginId,
      agent: data.agent.present ? data.agent.value : this.agent,
      modelJson: data.modelJson.present ? data.modelJson.value : this.modelJson,
      variant: data.variant.present ? data.variant.value : this.variant,
      fastMode: data.fastMode.present ? data.fastMode.value : this.fastMode,
      dedicatedWorktree: data.dedicatedWorktree.present ? data.dedicatedWorktree.value : this.dedicatedWorktree,
      scheduleJson: data.scheduleJson.present ? data.scheduleJson.value : this.scheduleJson,
      timeZone: data.timeZone.present ? data.timeZone.value : this.timeZone,
      missedRunPolicy: data.missedRunPolicy.present ? data.missedRunPolicy.value : this.missedRunPolicy,
      runMode: data.runMode.present ? data.runMode.value : this.runMode,
      autoCompact: data.autoCompact.present ? data.autoCompact.value : this.autoCompact,
      approvalMode: data.approvalMode.present ? data.approvalMode.value : this.approvalMode,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      command: data.command.present ? data.command.value : this.command,
      nextDueAt: data.nextDueAt.present ? data.nextDueAt.value : this.nextDueAt,
      targetSessionId: data.targetSessionId.present ? data.targetSessionId.value : this.targetSessionId,
      completedAt: data.completedAt.present ? data.completedAt.value : this.completedAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledTaskDto(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('promptJson: $promptJson, ')
          ..write('projectId: $projectId, ')
          ..write('pluginId: $pluginId, ')
          ..write('agent: $agent, ')
          ..write('modelJson: $modelJson, ')
          ..write('variant: $variant, ')
          ..write('fastMode: $fastMode, ')
          ..write('dedicatedWorktree: $dedicatedWorktree, ')
          ..write('scheduleJson: $scheduleJson, ')
          ..write('timeZone: $timeZone, ')
          ..write('missedRunPolicy: $missedRunPolicy, ')
          ..write('runMode: $runMode, ')
          ..write('autoCompact: $autoCompact, ')
          ..write('approvalMode: $approvalMode, ')
          ..write('enabled: $enabled, ')
          ..write('command: $command, ')
          ..write('nextDueAt: $nextDueAt, ')
          ..write('targetSessionId: $targetSessionId, ')
          ..write('completedAt: $completedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    name,
    promptJson,
    projectId,
    pluginId,
    agent,
    modelJson,
    variant,
    fastMode,
    dedicatedWorktree,
    scheduleJson,
    timeZone,
    missedRunPolicy,
    runMode,
    autoCompact,
    approvalMode,
    enabled,
    command,
    nextDueAt,
    targetSessionId,
    completedAt,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledTaskDto &&
          other.id == this.id &&
          other.name == this.name &&
          other.promptJson == this.promptJson &&
          other.projectId == this.projectId &&
          other.pluginId == this.pluginId &&
          other.agent == this.agent &&
          other.modelJson == this.modelJson &&
          other.variant == this.variant &&
          other.fastMode == this.fastMode &&
          other.dedicatedWorktree == this.dedicatedWorktree &&
          other.scheduleJson == this.scheduleJson &&
          other.timeZone == this.timeZone &&
          other.missedRunPolicy == this.missedRunPolicy &&
          other.runMode == this.runMode &&
          other.autoCompact == this.autoCompact &&
          other.approvalMode == this.approvalMode &&
          other.enabled == this.enabled &&
          other.command == this.command &&
          other.nextDueAt == this.nextDueAt &&
          other.targetSessionId == this.targetSessionId &&
          other.completedAt == this.completedAt &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class ScheduledTasksTableCompanion extends UpdateCompanion<ScheduledTaskDto> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> promptJson;
  final Value<String> projectId;
  final Value<String> pluginId;
  final Value<String?> agent;
  final Value<String?> modelJson;
  final Value<String?> variant;
  final Value<bool> fastMode;
  final Value<bool> dedicatedWorktree;
  final Value<String> scheduleJson;
  final Value<String> timeZone;
  final Value<TaskMissedRunPolicy> missedRunPolicy;
  final Value<ScheduledTaskRunModeKind> runMode;
  final Value<bool> autoCompact;
  final Value<TaskApprovalMode> approvalMode;
  final Value<bool> enabled;
  final Value<String?> command;
  final Value<int?> nextDueAt;
  final Value<String?> targetSessionId;
  final Value<int?> completedAt;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  const ScheduledTasksTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.promptJson = const Value.absent(),
    this.projectId = const Value.absent(),
    this.pluginId = const Value.absent(),
    this.agent = const Value.absent(),
    this.modelJson = const Value.absent(),
    this.variant = const Value.absent(),
    this.fastMode = const Value.absent(),
    this.dedicatedWorktree = const Value.absent(),
    this.scheduleJson = const Value.absent(),
    this.timeZone = const Value.absent(),
    this.missedRunPolicy = const Value.absent(),
    this.runMode = const Value.absent(),
    this.autoCompact = const Value.absent(),
    this.approvalMode = const Value.absent(),
    this.enabled = const Value.absent(),
    this.command = const Value.absent(),
    this.nextDueAt = const Value.absent(),
    this.targetSessionId = const Value.absent(),
    this.completedAt = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  ScheduledTasksTableCompanion.insert({
    required String id,
    required String name,
    required String promptJson,
    required String projectId,
    required String pluginId,
    this.agent = const Value.absent(),
    this.modelJson = const Value.absent(),
    this.variant = const Value.absent(),
    required bool fastMode,
    required bool dedicatedWorktree,
    required String scheduleJson,
    required String timeZone,
    required TaskMissedRunPolicy missedRunPolicy,
    required ScheduledTaskRunModeKind runMode,
    required bool autoCompact,
    required TaskApprovalMode approvalMode,
    required bool enabled,
    this.command = const Value.absent(),
    this.nextDueAt = const Value.absent(),
    this.targetSessionId = const Value.absent(),
    this.completedAt = const Value.absent(),
    required int createdAt,
    required int updatedAt,
  }) : id = Value(id),
       name = Value(name),
       promptJson = Value(promptJson),
       projectId = Value(projectId),
       pluginId = Value(pluginId),
       fastMode = Value(fastMode),
       dedicatedWorktree = Value(dedicatedWorktree),
       scheduleJson = Value(scheduleJson),
       timeZone = Value(timeZone),
       missedRunPolicy = Value(missedRunPolicy),
       runMode = Value(runMode),
       autoCompact = Value(autoCompact),
       approvalMode = Value(approvalMode),
       enabled = Value(enabled),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<ScheduledTaskDto> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? promptJson,
    Expression<String>? projectId,
    Expression<String>? pluginId,
    Expression<String>? agent,
    Expression<String>? modelJson,
    Expression<String>? variant,
    Expression<bool>? fastMode,
    Expression<bool>? dedicatedWorktree,
    Expression<String>? scheduleJson,
    Expression<String>? timeZone,
    Expression<String>? missedRunPolicy,
    Expression<String>? runMode,
    Expression<bool>? autoCompact,
    Expression<String>? approvalMode,
    Expression<bool>? enabled,
    Expression<String>? command,
    Expression<int>? nextDueAt,
    Expression<String>? targetSessionId,
    Expression<int>? completedAt,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (promptJson != null) 'prompt_json': promptJson,
      if (projectId != null) 'project_id': projectId,
      if (pluginId != null) 'plugin_id': pluginId,
      if (agent != null) 'agent': agent,
      if (modelJson != null) 'model_json': modelJson,
      if (variant != null) 'variant': variant,
      if (fastMode != null) 'fast_mode': fastMode,
      if (dedicatedWorktree != null) 'dedicated_worktree': dedicatedWorktree,
      if (scheduleJson != null) 'schedule_json': scheduleJson,
      if (timeZone != null) 'time_zone': timeZone,
      if (missedRunPolicy != null) 'missed_run_policy': missedRunPolicy,
      if (runMode != null) 'run_mode': runMode,
      if (autoCompact != null) 'auto_compact': autoCompact,
      if (approvalMode != null) 'approval_mode': approvalMode,
      if (enabled != null) 'enabled': enabled,
      if (command != null) 'command': command,
      if (nextDueAt != null) 'next_due_at': nextDueAt,
      if (targetSessionId != null) 'target_session_id': targetSessionId,
      if (completedAt != null) 'completed_at': completedAt,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  ScheduledTasksTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? promptJson,
    Value<String>? projectId,
    Value<String>? pluginId,
    Value<String?>? agent,
    Value<String?>? modelJson,
    Value<String?>? variant,
    Value<bool>? fastMode,
    Value<bool>? dedicatedWorktree,
    Value<String>? scheduleJson,
    Value<String>? timeZone,
    Value<TaskMissedRunPolicy>? missedRunPolicy,
    Value<ScheduledTaskRunModeKind>? runMode,
    Value<bool>? autoCompact,
    Value<TaskApprovalMode>? approvalMode,
    Value<bool>? enabled,
    Value<String?>? command,
    Value<int?>? nextDueAt,
    Value<String?>? targetSessionId,
    Value<int?>? completedAt,
    Value<int>? createdAt,
    Value<int>? updatedAt,
  }) {
    return ScheduledTasksTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      promptJson: promptJson ?? this.promptJson,
      projectId: projectId ?? this.projectId,
      pluginId: pluginId ?? this.pluginId,
      agent: agent ?? this.agent,
      modelJson: modelJson ?? this.modelJson,
      variant: variant ?? this.variant,
      fastMode: fastMode ?? this.fastMode,
      dedicatedWorktree: dedicatedWorktree ?? this.dedicatedWorktree,
      scheduleJson: scheduleJson ?? this.scheduleJson,
      timeZone: timeZone ?? this.timeZone,
      missedRunPolicy: missedRunPolicy ?? this.missedRunPolicy,
      runMode: runMode ?? this.runMode,
      autoCompact: autoCompact ?? this.autoCompact,
      approvalMode: approvalMode ?? this.approvalMode,
      enabled: enabled ?? this.enabled,
      command: command ?? this.command,
      nextDueAt: nextDueAt ?? this.nextDueAt,
      targetSessionId: targetSessionId ?? this.targetSessionId,
      completedAt: completedAt ?? this.completedAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (promptJson.present) {
      map['prompt_json'] = Variable<String>(promptJson.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (pluginId.present) {
      map['plugin_id'] = Variable<String>(pluginId.value);
    }
    if (agent.present) {
      map['agent'] = Variable<String>(agent.value);
    }
    if (modelJson.present) {
      map['model_json'] = Variable<String>(modelJson.value);
    }
    if (variant.present) {
      map['variant'] = Variable<String>(variant.value);
    }
    if (fastMode.present) {
      map['fast_mode'] = Variable<bool>(fastMode.value);
    }
    if (dedicatedWorktree.present) {
      map['dedicated_worktree'] = Variable<bool>(dedicatedWorktree.value);
    }
    if (scheduleJson.present) {
      map['schedule_json'] = Variable<String>(scheduleJson.value);
    }
    if (timeZone.present) {
      map['time_zone'] = Variable<String>(timeZone.value);
    }
    if (missedRunPolicy.present) {
      map['missed_run_policy'] = Variable<String>(
        $ScheduledTasksTableTable.$convertermissedRunPolicy.toSql(
          missedRunPolicy.value,
        ),
      );
    }
    if (runMode.present) {
      map['run_mode'] = Variable<String>(
        $ScheduledTasksTableTable.$converterrunMode.toSql(runMode.value),
      );
    }
    if (autoCompact.present) {
      map['auto_compact'] = Variable<bool>(autoCompact.value);
    }
    if (approvalMode.present) {
      map['approval_mode'] = Variable<String>(
        $ScheduledTasksTableTable.$converterapprovalMode.toSql(
          approvalMode.value,
        ),
      );
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (command.present) {
      map['command'] = Variable<String>(command.value);
    }
    if (nextDueAt.present) {
      map['next_due_at'] = Variable<int>(nextDueAt.value);
    }
    if (targetSessionId.present) {
      map['target_session_id'] = Variable<String>(targetSessionId.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledTasksTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('promptJson: $promptJson, ')
          ..write('projectId: $projectId, ')
          ..write('pluginId: $pluginId, ')
          ..write('agent: $agent, ')
          ..write('modelJson: $modelJson, ')
          ..write('variant: $variant, ')
          ..write('fastMode: $fastMode, ')
          ..write('dedicatedWorktree: $dedicatedWorktree, ')
          ..write('scheduleJson: $scheduleJson, ')
          ..write('timeZone: $timeZone, ')
          ..write('missedRunPolicy: $missedRunPolicy, ')
          ..write('runMode: $runMode, ')
          ..write('autoCompact: $autoCompact, ')
          ..write('approvalMode: $approvalMode, ')
          ..write('enabled: $enabled, ')
          ..write('command: $command, ')
          ..write('nextDueAt: $nextDueAt, ')
          ..write('targetSessionId: $targetSessionId, ')
          ..write('completedAt: $completedAt, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SessionTableTableToColumns implements Insertable<SessionDto> {
  String get sessionId;
  String get backendSessionId;
  String get projectId;
  String? get parentSessionId;
  String get directory;
  String? get worktreePath;
  String? get branchName;
  bool get isDedicated;
  int? get archivedAt;
  String? get baseBranch;
  String? get baseCommit;
  String? get lastAgent;
  AgentModel? get lastAgentModel;

  /// Whether the session's turns run in the backend's fast mode. The bridge
  /// owns this choice: only client create/prompt/command requests write it;
  /// backend-reported prompt defaults never do.
  bool get fastMode;
  int get createdAt;
  int get updatedAt;
  int get projectionUpdatedAt;
  int? get lastActivityAt;
  int? get lastSeenAt;
  int? get lastUserMessageAt;

  /// The id of the plugin that owns this session (e.g. "opencode", "codex").
  /// No default — every insert stamps the active plugin's id explicitly; the
  /// v7→v8 migration backfills pre-existing rows itself.
  String get pluginId;

  /// The bridge-owned title override from an explicit rename or a
  /// title-bearing `session.updated` event. This wins over the latest observed
  /// catalog title for every plugin. Null means the catalog title is rendered.
  String? get title;
  String? get catalogTitle;

  /// How this session answers permission requests when it differs from the
  /// bridge-wide YOLO setting. Null follows that setting.
  SessionApprovalMode? get approvalOverride;

  /// Where the user placed this pinned root session in the pinned group,
  /// which lists above the time-ordered rest, highest first; null when it is
  /// not pinned. A new pin takes a value above every other. Only an
  /// unarchived root is pinned; archiving drops the pin.
  int? get pinOrder;

  /// The session this root session was forked from. Deleting the origin
  /// nulls it, and [forkedFromTitle] keeps naming the origin.
  String? get forkedFromSessionId;

  /// The origin's displayed title when the fork was made, or null for a
  /// session that is not a fork or whose origin was untitled.
  String? get forkedFromTitle;

  /// The task whose run started this session. Null for every other session,
  /// and once that task is deleted, leaving an ordinary session.
  String? get scheduledTaskId;

  /// The added harness account this session runs on. Null for the computer's
  /// own login, which is also where removing the account returns it.
  String? get accountId;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['backend_session_id'] = Variable<String>(backendSessionId);
    map['project_id'] = Variable<String>(projectId);
    if (!nullToAbsent || parentSessionId != null) {
      map['parent_session_id'] = Variable<String>(parentSessionId);
    }
    map['directory'] = Variable<String>(directory);
    if (!nullToAbsent || worktreePath != null) {
      map['worktree_path'] = Variable<String>(worktreePath);
    }
    if (!nullToAbsent || branchName != null) {
      map['branch_name'] = Variable<String>(branchName);
    }
    map['is_dedicated'] = Variable<bool>(isDedicated);
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<int>(archivedAt);
    }
    if (!nullToAbsent || baseBranch != null) {
      map['base_branch'] = Variable<String>(baseBranch);
    }
    if (!nullToAbsent || baseCommit != null) {
      map['base_commit'] = Variable<String>(baseCommit);
    }
    if (!nullToAbsent || lastAgent != null) {
      map['last_agent'] = Variable<String>(lastAgent);
    }
    if (!nullToAbsent || lastAgentModel != null) {
      map['last_agent_model'] = Variable<String>(
        $SessionTableTable.$converterlastAgentModeln.toSql(lastAgentModel),
      );
    }
    map['fast_mode'] = Variable<bool>(fastMode);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    map['projection_updated_at'] = Variable<int>(projectionUpdatedAt);
    if (!nullToAbsent || lastActivityAt != null) {
      map['last_activity_at'] = Variable<int>(lastActivityAt);
    }
    if (!nullToAbsent || lastSeenAt != null) {
      map['last_seen_at'] = Variable<int>(lastSeenAt);
    }
    if (!nullToAbsent || lastUserMessageAt != null) {
      map['last_user_message_at'] = Variable<int>(lastUserMessageAt);
    }
    map['plugin_id'] = Variable<String>(pluginId);
    if (!nullToAbsent || title != null) {
      map['title'] = Variable<String>(title);
    }
    if (!nullToAbsent || catalogTitle != null) {
      map['catalog_title'] = Variable<String>(catalogTitle);
    }
    if (!nullToAbsent || approvalOverride != null) {
      map['approval_override'] = Variable<String>(
        $SessionTableTable.$converterapprovalOverriden.toSql(approvalOverride),
      );
    }
    if (!nullToAbsent || pinOrder != null) {
      map['pin_order'] = Variable<int>(pinOrder);
    }
    if (!nullToAbsent || forkedFromSessionId != null) {
      map['forked_from_session_id'] = Variable<String>(forkedFromSessionId);
    }
    if (!nullToAbsent || forkedFromTitle != null) {
      map['forked_from_title'] = Variable<String>(forkedFromTitle);
    }
    if (!nullToAbsent || scheduledTaskId != null) {
      map['scheduled_task_id'] = Variable<String>(scheduledTaskId);
    }
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    return map;
  }
}

class $SessionTableTable extends SessionTable with TableInfo<$SessionTableTable, SessionDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _backendSessionIdMeta = const VerificationMeta(
    'backendSessionId',
  );
  @override
  late final GeneratedColumn<String> backendSessionId = GeneratedColumn<String>(
    'backend_session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES projects_table (project_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _parentSessionIdMeta = const VerificationMeta(
    'parentSessionId',
  );
  @override
  late final GeneratedColumn<String> parentSessionId = GeneratedColumn<String>(
    'parent_session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _directoryMeta = const VerificationMeta(
    'directory',
  );
  @override
  late final GeneratedColumn<String> directory = GeneratedColumn<String>(
    'directory',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _worktreePathMeta = const VerificationMeta(
    'worktreePath',
  );
  @override
  late final GeneratedColumn<String> worktreePath = GeneratedColumn<String>(
    'worktree_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _branchNameMeta = const VerificationMeta(
    'branchName',
  );
  @override
  late final GeneratedColumn<String> branchName = GeneratedColumn<String>(
    'branch_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _isDedicatedMeta = const VerificationMeta(
    'isDedicated',
  );
  @override
  late final GeneratedColumn<bool> isDedicated = GeneratedColumn<bool>(
    'is_dedicated',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_dedicated" IN (0, 1))',
    ),
  );
  static const VerificationMeta _archivedAtMeta = const VerificationMeta(
    'archivedAt',
  );
  @override
  late final GeneratedColumn<int> archivedAt = GeneratedColumn<int>(
    'archived_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseBranchMeta = const VerificationMeta(
    'baseBranch',
  );
  @override
  late final GeneratedColumn<String> baseBranch = GeneratedColumn<String>(
    'base_branch',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _baseCommitMeta = const VerificationMeta(
    'baseCommit',
  );
  @override
  late final GeneratedColumn<String> baseCommit = GeneratedColumn<String>(
    'base_commit',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastAgentMeta = const VerificationMeta(
    'lastAgent',
  );
  @override
  late final GeneratedColumn<String> lastAgent = GeneratedColumn<String>(
    'last_agent',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AgentModel?, String> lastAgentModel = GeneratedColumn<String>(
    'last_agent_model',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  ).withConverter<AgentModel?>($SessionTableTable.$converterlastAgentModeln);
  static const VerificationMeta _fastModeMeta = const VerificationMeta(
    'fastMode',
  );
  @override
  late final GeneratedColumn<bool> fastMode = GeneratedColumn<bool>(
    'fast_mode',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("fast_mode" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectionUpdatedAtMeta = const VerificationMeta('projectionUpdatedAt');
  @override
  late final GeneratedColumn<int> projectionUpdatedAt = GeneratedColumn<int>(
    'projection_updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lastActivityAtMeta = const VerificationMeta(
    'lastActivityAt',
  );
  @override
  late final GeneratedColumn<int> lastActivityAt = GeneratedColumn<int>(
    'last_activity_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastSeenAtMeta = const VerificationMeta(
    'lastSeenAt',
  );
  @override
  late final GeneratedColumn<int> lastSeenAt = GeneratedColumn<int>(
    'last_seen_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastUserMessageAtMeta = const VerificationMeta(
    'lastUserMessageAt',
  );
  @override
  late final GeneratedColumn<int> lastUserMessageAt = GeneratedColumn<int>(
    'last_user_message_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pluginIdMeta = const VerificationMeta(
    'pluginId',
  );
  @override
  late final GeneratedColumn<String> pluginId = GeneratedColumn<String>(
    'plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _catalogTitleMeta = const VerificationMeta(
    'catalogTitle',
  );
  @override
  late final GeneratedColumn<String> catalogTitle = GeneratedColumn<String>(
    'catalog_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SessionApprovalMode?, String> approvalOverride =
      GeneratedColumn<String>(
        'approval_override',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<SessionApprovalMode?>(
        $SessionTableTable.$converterapprovalOverriden,
      );
  static const VerificationMeta _pinOrderMeta = const VerificationMeta(
    'pinOrder',
  );
  @override
  late final GeneratedColumn<int> pinOrder = GeneratedColumn<int>(
    'pin_order',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _forkedFromSessionIdMeta = const VerificationMeta('forkedFromSessionId');
  @override
  late final GeneratedColumn<String> forkedFromSessionId = GeneratedColumn<String>(
    'forked_from_session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _forkedFromTitleMeta = const VerificationMeta(
    'forkedFromTitle',
  );
  @override
  late final GeneratedColumn<String> forkedFromTitle = GeneratedColumn<String>(
    'forked_from_title',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _scheduledTaskIdMeta = const VerificationMeta(
    'scheduledTaskId',
  );
  @override
  late final GeneratedColumn<String> scheduledTaskId = GeneratedColumn<String>(
    'scheduled_task_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES scheduled_tasks (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES harness_accounts (id) ON DELETE SET NULL',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    backendSessionId,
    projectId,
    parentSessionId,
    directory,
    worktreePath,
    branchName,
    isDedicated,
    archivedAt,
    baseBranch,
    baseCommit,
    lastAgent,
    lastAgentModel,
    fastMode,
    createdAt,
    updatedAt,
    projectionUpdatedAt,
    lastActivityAt,
    lastSeenAt,
    lastUserMessageAt,
    pluginId,
    title,
    catalogTitle,
    approvalOverride,
    pinOrder,
    forkedFromSessionId,
    forkedFromTitle,
    scheduledTaskId,
    accountId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sessions_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('backend_session_id')) {
      context.handle(
        _backendSessionIdMeta,
        backendSessionId.isAcceptableOrUnknown(
          data['backend_session_id']!,
          _backendSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_backendSessionIdMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('parent_session_id')) {
      context.handle(
        _parentSessionIdMeta,
        parentSessionId.isAcceptableOrUnknown(
          data['parent_session_id']!,
          _parentSessionIdMeta,
        ),
      );
    }
    if (data.containsKey('directory')) {
      context.handle(
        _directoryMeta,
        directory.isAcceptableOrUnknown(data['directory']!, _directoryMeta),
      );
    } else if (isInserting) {
      context.missing(_directoryMeta);
    }
    if (data.containsKey('worktree_path')) {
      context.handle(
        _worktreePathMeta,
        worktreePath.isAcceptableOrUnknown(
          data['worktree_path']!,
          _worktreePathMeta,
        ),
      );
    }
    if (data.containsKey('branch_name')) {
      context.handle(
        _branchNameMeta,
        branchName.isAcceptableOrUnknown(data['branch_name']!, _branchNameMeta),
      );
    }
    if (data.containsKey('is_dedicated')) {
      context.handle(
        _isDedicatedMeta,
        isDedicated.isAcceptableOrUnknown(
          data['is_dedicated']!,
          _isDedicatedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_isDedicatedMeta);
    }
    if (data.containsKey('archived_at')) {
      context.handle(
        _archivedAtMeta,
        archivedAt.isAcceptableOrUnknown(data['archived_at']!, _archivedAtMeta),
      );
    }
    if (data.containsKey('base_branch')) {
      context.handle(
        _baseBranchMeta,
        baseBranch.isAcceptableOrUnknown(data['base_branch']!, _baseBranchMeta),
      );
    }
    if (data.containsKey('base_commit')) {
      context.handle(
        _baseCommitMeta,
        baseCommit.isAcceptableOrUnknown(data['base_commit']!, _baseCommitMeta),
      );
    }
    if (data.containsKey('last_agent')) {
      context.handle(
        _lastAgentMeta,
        lastAgent.isAcceptableOrUnknown(data['last_agent']!, _lastAgentMeta),
      );
    }
    if (data.containsKey('fast_mode')) {
      context.handle(
        _fastModeMeta,
        fastMode.isAcceptableOrUnknown(data['fast_mode']!, _fastModeMeta),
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
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_updatedAtMeta);
    }
    if (data.containsKey('projection_updated_at')) {
      context.handle(
        _projectionUpdatedAtMeta,
        projectionUpdatedAt.isAcceptableOrUnknown(
          data['projection_updated_at']!,
          _projectionUpdatedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_projectionUpdatedAtMeta);
    }
    if (data.containsKey('last_activity_at')) {
      context.handle(
        _lastActivityAtMeta,
        lastActivityAt.isAcceptableOrUnknown(
          data['last_activity_at']!,
          _lastActivityAtMeta,
        ),
      );
    }
    if (data.containsKey('last_seen_at')) {
      context.handle(
        _lastSeenAtMeta,
        lastSeenAt.isAcceptableOrUnknown(
          data['last_seen_at']!,
          _lastSeenAtMeta,
        ),
      );
    }
    if (data.containsKey('last_user_message_at')) {
      context.handle(
        _lastUserMessageAtMeta,
        lastUserMessageAt.isAcceptableOrUnknown(
          data['last_user_message_at']!,
          _lastUserMessageAtMeta,
        ),
      );
    }
    if (data.containsKey('plugin_id')) {
      context.handle(
        _pluginIdMeta,
        pluginId.isAcceptableOrUnknown(data['plugin_id']!, _pluginIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pluginIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    }
    if (data.containsKey('catalog_title')) {
      context.handle(
        _catalogTitleMeta,
        catalogTitle.isAcceptableOrUnknown(
          data['catalog_title']!,
          _catalogTitleMeta,
        ),
      );
    }
    if (data.containsKey('pin_order')) {
      context.handle(
        _pinOrderMeta,
        pinOrder.isAcceptableOrUnknown(data['pin_order']!, _pinOrderMeta),
      );
    }
    if (data.containsKey('forked_from_session_id')) {
      context.handle(
        _forkedFromSessionIdMeta,
        forkedFromSessionId.isAcceptableOrUnknown(
          data['forked_from_session_id']!,
          _forkedFromSessionIdMeta,
        ),
      );
    }
    if (data.containsKey('forked_from_title')) {
      context.handle(
        _forkedFromTitleMeta,
        forkedFromTitle.isAcceptableOrUnknown(
          data['forked_from_title']!,
          _forkedFromTitleMeta,
        ),
      );
    }
    if (data.containsKey('scheduled_task_id')) {
      context.handle(
        _scheduledTaskIdMeta,
        scheduledTaskId.isAcceptableOrUnknown(
          data['scheduled_task_id']!,
          _scheduledTaskIdMeta,
        ),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  SessionDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionDto(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      backendSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backend_session_id'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      )!,
      parentSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}parent_session_id'],
      ),
      directory: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}directory'],
      )!,
      worktreePath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}worktree_path'],
      ),
      branchName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}branch_name'],
      ),
      isDedicated: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_dedicated'],
      )!,
      archivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}archived_at'],
      ),
      baseBranch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_branch'],
      ),
      baseCommit: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}base_commit'],
      ),
      lastAgent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_agent'],
      ),
      lastAgentModel: $SessionTableTable.$converterlastAgentModeln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}last_agent_model'],
        ),
      ),
      fastMode: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}fast_mode'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
      projectionUpdatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}projection_updated_at'],
      )!,
      lastActivityAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_activity_at'],
      ),
      lastSeenAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_seen_at'],
      ),
      lastUserMessageAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_user_message_at'],
      ),
      pluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plugin_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      ),
      catalogTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}catalog_title'],
      ),
      approvalOverride: $SessionTableTable.$converterapprovalOverriden.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}approval_override'],
        ),
      ),
      pinOrder: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}pin_order'],
      ),
      forkedFromSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}forked_from_session_id'],
      ),
      forkedFromTitle: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}forked_from_title'],
      ),
      scheduledTaskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}scheduled_task_id'],
      ),
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
    );
  }

  @override
  $SessionTableTable createAlias(String alias) {
    return $SessionTableTable(attachedDatabase, alias);
  }

  static TypeConverter<AgentModel, String> $converterlastAgentModel = const AgentModelConverter();
  static TypeConverter<AgentModel?, String?> $converterlastAgentModeln = NullAwareTypeConverter.wrap(
    $converterlastAgentModel,
  );
  static JsonTypeConverter2<SessionApprovalMode, String, String> $converterapprovalOverride =
      const EnumNameConverter<SessionApprovalMode>(
        SessionApprovalMode.values,
      );
  static JsonTypeConverter2<SessionApprovalMode?, String?, String?> $converterapprovalOverriden =
      JsonTypeConverter2.asNullable(
        $converterapprovalOverride,
      );
  @override
  bool get withoutRowId => true;
}

class SessionTableCompanion extends UpdateCompanion<SessionDto> {
  final Value<String> sessionId;
  final Value<String> backendSessionId;
  final Value<String> projectId;
  final Value<String?> parentSessionId;
  final Value<String> directory;
  final Value<String?> worktreePath;
  final Value<String?> branchName;
  final Value<bool> isDedicated;
  final Value<int?> archivedAt;
  final Value<String?> baseBranch;
  final Value<String?> baseCommit;
  final Value<String?> lastAgent;
  final Value<AgentModel?> lastAgentModel;
  final Value<bool> fastMode;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  final Value<int> projectionUpdatedAt;
  final Value<int?> lastActivityAt;
  final Value<int?> lastSeenAt;
  final Value<int?> lastUserMessageAt;
  final Value<String> pluginId;
  final Value<String?> title;
  final Value<String?> catalogTitle;
  final Value<SessionApprovalMode?> approvalOverride;
  final Value<int?> pinOrder;
  final Value<String?> forkedFromSessionId;
  final Value<String?> forkedFromTitle;
  final Value<String?> scheduledTaskId;
  final Value<String?> accountId;
  const SessionTableCompanion({
    this.sessionId = const Value.absent(),
    this.backendSessionId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.parentSessionId = const Value.absent(),
    this.directory = const Value.absent(),
    this.worktreePath = const Value.absent(),
    this.branchName = const Value.absent(),
    this.isDedicated = const Value.absent(),
    this.archivedAt = const Value.absent(),
    this.baseBranch = const Value.absent(),
    this.baseCommit = const Value.absent(),
    this.lastAgent = const Value.absent(),
    this.lastAgentModel = const Value.absent(),
    this.fastMode = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.projectionUpdatedAt = const Value.absent(),
    this.lastActivityAt = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.lastUserMessageAt = const Value.absent(),
    this.pluginId = const Value.absent(),
    this.title = const Value.absent(),
    this.catalogTitle = const Value.absent(),
    this.approvalOverride = const Value.absent(),
    this.pinOrder = const Value.absent(),
    this.forkedFromSessionId = const Value.absent(),
    this.forkedFromTitle = const Value.absent(),
    this.scheduledTaskId = const Value.absent(),
    this.accountId = const Value.absent(),
  });
  SessionTableCompanion.insert({
    required String sessionId,
    required String backendSessionId,
    required String projectId,
    this.parentSessionId = const Value.absent(),
    required String directory,
    this.worktreePath = const Value.absent(),
    this.branchName = const Value.absent(),
    required bool isDedicated,
    this.archivedAt = const Value.absent(),
    this.baseBranch = const Value.absent(),
    this.baseCommit = const Value.absent(),
    this.lastAgent = const Value.absent(),
    this.lastAgentModel = const Value.absent(),
    this.fastMode = const Value.absent(),
    required int createdAt,
    required int updatedAt,
    required int projectionUpdatedAt,
    this.lastActivityAt = const Value.absent(),
    this.lastSeenAt = const Value.absent(),
    this.lastUserMessageAt = const Value.absent(),
    required String pluginId,
    this.title = const Value.absent(),
    this.catalogTitle = const Value.absent(),
    this.approvalOverride = const Value.absent(),
    this.pinOrder = const Value.absent(),
    this.forkedFromSessionId = const Value.absent(),
    this.forkedFromTitle = const Value.absent(),
    this.scheduledTaskId = const Value.absent(),
    this.accountId = const Value.absent(),
  }) : sessionId = Value(sessionId),
       backendSessionId = Value(backendSessionId),
       projectId = Value(projectId),
       directory = Value(directory),
       isDedicated = Value(isDedicated),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt),
       projectionUpdatedAt = Value(projectionUpdatedAt),
       pluginId = Value(pluginId);
  static Insertable<SessionDto> custom({
    Expression<String>? sessionId,
    Expression<String>? backendSessionId,
    Expression<String>? projectId,
    Expression<String>? parentSessionId,
    Expression<String>? directory,
    Expression<String>? worktreePath,
    Expression<String>? branchName,
    Expression<bool>? isDedicated,
    Expression<int>? archivedAt,
    Expression<String>? baseBranch,
    Expression<String>? baseCommit,
    Expression<String>? lastAgent,
    Expression<String>? lastAgentModel,
    Expression<bool>? fastMode,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
    Expression<int>? projectionUpdatedAt,
    Expression<int>? lastActivityAt,
    Expression<int>? lastSeenAt,
    Expression<int>? lastUserMessageAt,
    Expression<String>? pluginId,
    Expression<String>? title,
    Expression<String>? catalogTitle,
    Expression<String>? approvalOverride,
    Expression<int>? pinOrder,
    Expression<String>? forkedFromSessionId,
    Expression<String>? forkedFromTitle,
    Expression<String>? scheduledTaskId,
    Expression<String>? accountId,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (backendSessionId != null) 'backend_session_id': backendSessionId,
      if (projectId != null) 'project_id': projectId,
      if (parentSessionId != null) 'parent_session_id': parentSessionId,
      if (directory != null) 'directory': directory,
      if (worktreePath != null) 'worktree_path': worktreePath,
      if (branchName != null) 'branch_name': branchName,
      if (isDedicated != null) 'is_dedicated': isDedicated,
      if (archivedAt != null) 'archived_at': archivedAt,
      if (baseBranch != null) 'base_branch': baseBranch,
      if (baseCommit != null) 'base_commit': baseCommit,
      if (lastAgent != null) 'last_agent': lastAgent,
      if (lastAgentModel != null) 'last_agent_model': lastAgentModel,
      if (fastMode != null) 'fast_mode': fastMode,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (projectionUpdatedAt != null) 'projection_updated_at': projectionUpdatedAt,
      if (lastActivityAt != null) 'last_activity_at': lastActivityAt,
      if (lastSeenAt != null) 'last_seen_at': lastSeenAt,
      if (lastUserMessageAt != null) 'last_user_message_at': lastUserMessageAt,
      if (pluginId != null) 'plugin_id': pluginId,
      if (title != null) 'title': title,
      if (catalogTitle != null) 'catalog_title': catalogTitle,
      if (approvalOverride != null) 'approval_override': approvalOverride,
      if (pinOrder != null) 'pin_order': pinOrder,
      if (forkedFromSessionId != null) 'forked_from_session_id': forkedFromSessionId,
      if (forkedFromTitle != null) 'forked_from_title': forkedFromTitle,
      if (scheduledTaskId != null) 'scheduled_task_id': scheduledTaskId,
      if (accountId != null) 'account_id': accountId,
    });
  }

  SessionTableCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? backendSessionId,
    Value<String>? projectId,
    Value<String?>? parentSessionId,
    Value<String>? directory,
    Value<String?>? worktreePath,
    Value<String?>? branchName,
    Value<bool>? isDedicated,
    Value<int?>? archivedAt,
    Value<String?>? baseBranch,
    Value<String?>? baseCommit,
    Value<String?>? lastAgent,
    Value<AgentModel?>? lastAgentModel,
    Value<bool>? fastMode,
    Value<int>? createdAt,
    Value<int>? updatedAt,
    Value<int>? projectionUpdatedAt,
    Value<int?>? lastActivityAt,
    Value<int?>? lastSeenAt,
    Value<int?>? lastUserMessageAt,
    Value<String>? pluginId,
    Value<String?>? title,
    Value<String?>? catalogTitle,
    Value<SessionApprovalMode?>? approvalOverride,
    Value<int?>? pinOrder,
    Value<String?>? forkedFromSessionId,
    Value<String?>? forkedFromTitle,
    Value<String?>? scheduledTaskId,
    Value<String?>? accountId,
  }) {
    return SessionTableCompanion(
      sessionId: sessionId ?? this.sessionId,
      backendSessionId: backendSessionId ?? this.backendSessionId,
      projectId: projectId ?? this.projectId,
      parentSessionId: parentSessionId ?? this.parentSessionId,
      directory: directory ?? this.directory,
      worktreePath: worktreePath ?? this.worktreePath,
      branchName: branchName ?? this.branchName,
      isDedicated: isDedicated ?? this.isDedicated,
      archivedAt: archivedAt ?? this.archivedAt,
      baseBranch: baseBranch ?? this.baseBranch,
      baseCommit: baseCommit ?? this.baseCommit,
      lastAgent: lastAgent ?? this.lastAgent,
      lastAgentModel: lastAgentModel ?? this.lastAgentModel,
      fastMode: fastMode ?? this.fastMode,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      projectionUpdatedAt: projectionUpdatedAt ?? this.projectionUpdatedAt,
      lastActivityAt: lastActivityAt ?? this.lastActivityAt,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      lastUserMessageAt: lastUserMessageAt ?? this.lastUserMessageAt,
      pluginId: pluginId ?? this.pluginId,
      title: title ?? this.title,
      catalogTitle: catalogTitle ?? this.catalogTitle,
      approvalOverride: approvalOverride ?? this.approvalOverride,
      pinOrder: pinOrder ?? this.pinOrder,
      forkedFromSessionId: forkedFromSessionId ?? this.forkedFromSessionId,
      forkedFromTitle: forkedFromTitle ?? this.forkedFromTitle,
      scheduledTaskId: scheduledTaskId ?? this.scheduledTaskId,
      accountId: accountId ?? this.accountId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (backendSessionId.present) {
      map['backend_session_id'] = Variable<String>(backendSessionId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (parentSessionId.present) {
      map['parent_session_id'] = Variable<String>(parentSessionId.value);
    }
    if (directory.present) {
      map['directory'] = Variable<String>(directory.value);
    }
    if (worktreePath.present) {
      map['worktree_path'] = Variable<String>(worktreePath.value);
    }
    if (branchName.present) {
      map['branch_name'] = Variable<String>(branchName.value);
    }
    if (isDedicated.present) {
      map['is_dedicated'] = Variable<bool>(isDedicated.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<int>(archivedAt.value);
    }
    if (baseBranch.present) {
      map['base_branch'] = Variable<String>(baseBranch.value);
    }
    if (baseCommit.present) {
      map['base_commit'] = Variable<String>(baseCommit.value);
    }
    if (lastAgent.present) {
      map['last_agent'] = Variable<String>(lastAgent.value);
    }
    if (lastAgentModel.present) {
      map['last_agent_model'] = Variable<String>(
        $SessionTableTable.$converterlastAgentModeln.toSql(
          lastAgentModel.value,
        ),
      );
    }
    if (fastMode.present) {
      map['fast_mode'] = Variable<bool>(fastMode.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (projectionUpdatedAt.present) {
      map['projection_updated_at'] = Variable<int>(projectionUpdatedAt.value);
    }
    if (lastActivityAt.present) {
      map['last_activity_at'] = Variable<int>(lastActivityAt.value);
    }
    if (lastSeenAt.present) {
      map['last_seen_at'] = Variable<int>(lastSeenAt.value);
    }
    if (lastUserMessageAt.present) {
      map['last_user_message_at'] = Variable<int>(lastUserMessageAt.value);
    }
    if (pluginId.present) {
      map['plugin_id'] = Variable<String>(pluginId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (catalogTitle.present) {
      map['catalog_title'] = Variable<String>(catalogTitle.value);
    }
    if (approvalOverride.present) {
      map['approval_override'] = Variable<String>(
        $SessionTableTable.$converterapprovalOverriden.toSql(
          approvalOverride.value,
        ),
      );
    }
    if (pinOrder.present) {
      map['pin_order'] = Variable<int>(pinOrder.value);
    }
    if (forkedFromSessionId.present) {
      map['forked_from_session_id'] = Variable<String>(
        forkedFromSessionId.value,
      );
    }
    if (forkedFromTitle.present) {
      map['forked_from_title'] = Variable<String>(forkedFromTitle.value);
    }
    if (scheduledTaskId.present) {
      map['scheduled_task_id'] = Variable<String>(scheduledTaskId.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionTableCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('backendSessionId: $backendSessionId, ')
          ..write('projectId: $projectId, ')
          ..write('parentSessionId: $parentSessionId, ')
          ..write('directory: $directory, ')
          ..write('worktreePath: $worktreePath, ')
          ..write('branchName: $branchName, ')
          ..write('isDedicated: $isDedicated, ')
          ..write('archivedAt: $archivedAt, ')
          ..write('baseBranch: $baseBranch, ')
          ..write('baseCommit: $baseCommit, ')
          ..write('lastAgent: $lastAgent, ')
          ..write('lastAgentModel: $lastAgentModel, ')
          ..write('fastMode: $fastMode, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('projectionUpdatedAt: $projectionUpdatedAt, ')
          ..write('lastActivityAt: $lastActivityAt, ')
          ..write('lastSeenAt: $lastSeenAt, ')
          ..write('lastUserMessageAt: $lastUserMessageAt, ')
          ..write('pluginId: $pluginId, ')
          ..write('title: $title, ')
          ..write('catalogTitle: $catalogTitle, ')
          ..write('approvalOverride: $approvalOverride, ')
          ..write('pinOrder: $pinOrder, ')
          ..write('forkedFromSessionId: $forkedFromSessionId, ')
          ..write('forkedFromTitle: $forkedFromTitle, ')
          ..write('scheduledTaskId: $scheduledTaskId, ')
          ..write('accountId: $accountId')
          ..write(')'))
        .toString();
  }
}

mixin $DeletedSessionsTableTableToColumns implements Insertable<DeletedSessionDto> {
  /// Current owner of this durable local entity. Local mode has one owner;
  /// carrying it in the key keeps future identity scoping possible.
  String get ownerIdentity;
  String get backendSessionId;

  /// The id of the plugin that owned the session. Scoping keeps one plugin's
  /// tombstones from ever touching another plugin's sessions.
  String get pluginId;
  int get deletedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['owner_identity'] = Variable<String>(ownerIdentity);
    map['backend_session_id'] = Variable<String>(backendSessionId);
    map['plugin_id'] = Variable<String>(pluginId);
    map['deleted_at'] = Variable<int>(deletedAt);
    return map;
  }
}

class $DeletedSessionsTableTable extends DeletedSessionsTable
    with TableInfo<$DeletedSessionsTableTable, DeletedSessionDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $DeletedSessionsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _ownerIdentityMeta = const VerificationMeta(
    'ownerIdentity',
  );
  @override
  late final GeneratedColumn<String> ownerIdentity = GeneratedColumn<String>(
    'owner_identity',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant("local"),
  );
  static const VerificationMeta _backendSessionIdMeta = const VerificationMeta(
    'backendSessionId',
  );
  @override
  late final GeneratedColumn<String> backendSessionId = GeneratedColumn<String>(
    'backend_session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pluginIdMeta = const VerificationMeta(
    'pluginId',
  );
  @override
  late final GeneratedColumn<String> pluginId = GeneratedColumn<String>(
    'plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _deletedAtMeta = const VerificationMeta(
    'deletedAt',
  );
  @override
  late final GeneratedColumn<int> deletedAt = GeneratedColumn<int>(
    'deleted_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    ownerIdentity,
    backendSessionId,
    pluginId,
    deletedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'deleted_sessions_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<DeletedSessionDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('owner_identity')) {
      context.handle(
        _ownerIdentityMeta,
        ownerIdentity.isAcceptableOrUnknown(
          data['owner_identity']!,
          _ownerIdentityMeta,
        ),
      );
    }
    if (data.containsKey('backend_session_id')) {
      context.handle(
        _backendSessionIdMeta,
        backendSessionId.isAcceptableOrUnknown(
          data['backend_session_id']!,
          _backendSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_backendSessionIdMeta);
    }
    if (data.containsKey('plugin_id')) {
      context.handle(
        _pluginIdMeta,
        pluginId.isAcceptableOrUnknown(data['plugin_id']!, _pluginIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pluginIdMeta);
    }
    if (data.containsKey('deleted_at')) {
      context.handle(
        _deletedAtMeta,
        deletedAt.isAcceptableOrUnknown(data['deleted_at']!, _deletedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_deletedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {
    ownerIdentity,
    pluginId,
    backendSessionId,
  };
  @override
  DeletedSessionDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return DeletedSessionDto(
      ownerIdentity: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_identity'],
      )!,
      backendSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}backend_session_id'],
      )!,
      pluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plugin_id'],
      )!,
      deletedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}deleted_at'],
      )!,
    );
  }

  @override
  $DeletedSessionsTableTable createAlias(String alias) {
    return $DeletedSessionsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class DeletedSessionsTableCompanion extends UpdateCompanion<DeletedSessionDto> {
  final Value<String> ownerIdentity;
  final Value<String> backendSessionId;
  final Value<String> pluginId;
  final Value<int> deletedAt;
  const DeletedSessionsTableCompanion({
    this.ownerIdentity = const Value.absent(),
    this.backendSessionId = const Value.absent(),
    this.pluginId = const Value.absent(),
    this.deletedAt = const Value.absent(),
  });
  DeletedSessionsTableCompanion.insert({
    this.ownerIdentity = const Value.absent(),
    required String backendSessionId,
    required String pluginId,
    required int deletedAt,
  }) : backendSessionId = Value(backendSessionId),
       pluginId = Value(pluginId),
       deletedAt = Value(deletedAt);
  static Insertable<DeletedSessionDto> custom({
    Expression<String>? ownerIdentity,
    Expression<String>? backendSessionId,
    Expression<String>? pluginId,
    Expression<int>? deletedAt,
  }) {
    return RawValuesInsertable({
      if (ownerIdentity != null) 'owner_identity': ownerIdentity,
      if (backendSessionId != null) 'backend_session_id': backendSessionId,
      if (pluginId != null) 'plugin_id': pluginId,
      if (deletedAt != null) 'deleted_at': deletedAt,
    });
  }

  DeletedSessionsTableCompanion copyWith({
    Value<String>? ownerIdentity,
    Value<String>? backendSessionId,
    Value<String>? pluginId,
    Value<int>? deletedAt,
  }) {
    return DeletedSessionsTableCompanion(
      ownerIdentity: ownerIdentity ?? this.ownerIdentity,
      backendSessionId: backendSessionId ?? this.backendSessionId,
      pluginId: pluginId ?? this.pluginId,
      deletedAt: deletedAt ?? this.deletedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (ownerIdentity.present) {
      map['owner_identity'] = Variable<String>(ownerIdentity.value);
    }
    if (backendSessionId.present) {
      map['backend_session_id'] = Variable<String>(backendSessionId.value);
    }
    if (pluginId.present) {
      map['plugin_id'] = Variable<String>(pluginId.value);
    }
    if (deletedAt.present) {
      map['deleted_at'] = Variable<int>(deletedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('DeletedSessionsTableCompanion(')
          ..write('ownerIdentity: $ownerIdentity, ')
          ..write('backendSessionId: $backendSessionId, ')
          ..write('pluginId: $pluginId, ')
          ..write('deletedAt: $deletedAt')
          ..write(')'))
        .toString();
  }
}

mixin $CatalogHydrationsTableTableToColumns implements Insertable<CatalogHydrationDto> {
  String get pluginId;
  int get projectionVersion;
  int get completedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['plugin_id'] = Variable<String>(pluginId);
    map['projection_version'] = Variable<int>(projectionVersion);
    map['completed_at'] = Variable<int>(completedAt);
    return map;
  }
}

class $CatalogHydrationsTableTable extends CatalogHydrationsTable
    with TableInfo<$CatalogHydrationsTableTable, CatalogHydrationDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CatalogHydrationsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pluginIdMeta = const VerificationMeta(
    'pluginId',
  );
  @override
  late final GeneratedColumn<String> pluginId = GeneratedColumn<String>(
    'plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectionVersionMeta = const VerificationMeta(
    'projectionVersion',
  );
  @override
  late final GeneratedColumn<int> projectionVersion = GeneratedColumn<int>(
    'projection_version',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _completedAtMeta = const VerificationMeta(
    'completedAt',
  );
  @override
  late final GeneratedColumn<int> completedAt = GeneratedColumn<int>(
    'completed_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    pluginId,
    projectionVersion,
    completedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'catalog_hydrations_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<CatalogHydrationDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('plugin_id')) {
      context.handle(
        _pluginIdMeta,
        pluginId.isAcceptableOrUnknown(data['plugin_id']!, _pluginIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pluginIdMeta);
    }
    if (data.containsKey('projection_version')) {
      context.handle(
        _projectionVersionMeta,
        projectionVersion.isAcceptableOrUnknown(
          data['projection_version']!,
          _projectionVersionMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_projectionVersionMeta);
    }
    if (data.containsKey('completed_at')) {
      context.handle(
        _completedAtMeta,
        completedAt.isAcceptableOrUnknown(
          data['completed_at']!,
          _completedAtMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_completedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pluginId, projectionVersion};
  @override
  CatalogHydrationDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CatalogHydrationDto(
      pluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plugin_id'],
      )!,
      projectionVersion: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}projection_version'],
      )!,
      completedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}completed_at'],
      )!,
    );
  }

  @override
  $CatalogHydrationsTableTable createAlias(String alias) {
    return $CatalogHydrationsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class CatalogHydrationsTableCompanion extends UpdateCompanion<CatalogHydrationDto> {
  final Value<String> pluginId;
  final Value<int> projectionVersion;
  final Value<int> completedAt;
  const CatalogHydrationsTableCompanion({
    this.pluginId = const Value.absent(),
    this.projectionVersion = const Value.absent(),
    this.completedAt = const Value.absent(),
  });
  CatalogHydrationsTableCompanion.insert({
    required String pluginId,
    required int projectionVersion,
    required int completedAt,
  }) : pluginId = Value(pluginId),
       projectionVersion = Value(projectionVersion),
       completedAt = Value(completedAt);
  static Insertable<CatalogHydrationDto> custom({
    Expression<String>? pluginId,
    Expression<int>? projectionVersion,
    Expression<int>? completedAt,
  }) {
    return RawValuesInsertable({
      if (pluginId != null) 'plugin_id': pluginId,
      if (projectionVersion != null) 'projection_version': projectionVersion,
      if (completedAt != null) 'completed_at': completedAt,
    });
  }

  CatalogHydrationsTableCompanion copyWith({
    Value<String>? pluginId,
    Value<int>? projectionVersion,
    Value<int>? completedAt,
  }) {
    return CatalogHydrationsTableCompanion(
      pluginId: pluginId ?? this.pluginId,
      projectionVersion: projectionVersion ?? this.projectionVersion,
      completedAt: completedAt ?? this.completedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pluginId.present) {
      map['plugin_id'] = Variable<String>(pluginId.value);
    }
    if (projectionVersion.present) {
      map['projection_version'] = Variable<int>(projectionVersion.value);
    }
    if (completedAt.present) {
      map['completed_at'] = Variable<int>(completedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CatalogHydrationsTableCompanion(')
          ..write('pluginId: $pluginId, ')
          ..write('projectionVersion: $projectionVersion, ')
          ..write('completedAt: $completedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SessionOptionsCacheTableTableToColumns implements Insertable<SessionOptionsCacheTableData> {
  String get pluginId;
  PluginSessionOptionsScope get scope;
  String get ownerId;
  String? get projectId;
  String? get capturedProjectPath;
  int get revision;
  int get capturedAt;
  String get agentsJson;
  String get providersJson;
  String get commandsJson;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['plugin_id'] = Variable<String>(pluginId);
    {
      map['scope'] = Variable<String>(
        $SessionOptionsCacheTableTable.$converterscope.toSql(scope),
      );
    }
    map['owner_id'] = Variable<String>(ownerId);
    if (!nullToAbsent || projectId != null) {
      map['project_id'] = Variable<String>(projectId);
    }
    if (!nullToAbsent || capturedProjectPath != null) {
      map['captured_project_path'] = Variable<String>(capturedProjectPath);
    }
    map['revision'] = Variable<int>(revision);
    map['captured_at'] = Variable<int>(capturedAt);
    map['agents_json'] = Variable<String>(agentsJson);
    map['providers_json'] = Variable<String>(providersJson);
    map['commands_json'] = Variable<String>(commandsJson);
    return map;
  }
}

class $SessionOptionsCacheTableTable extends SessionOptionsCacheTable
    with TableInfo<$SessionOptionsCacheTableTable, SessionOptionsCacheTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionOptionsCacheTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pluginIdMeta = const VerificationMeta(
    'pluginId',
  );
  @override
  late final GeneratedColumn<String> pluginId = GeneratedColumn<String>(
    'plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PluginSessionOptionsScope, String> scope =
      GeneratedColumn<String>(
        'scope',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PluginSessionOptionsScope>(
        $SessionOptionsCacheTableTable.$converterscope,
      );
  static const VerificationMeta _ownerIdMeta = const VerificationMeta(
    'ownerId',
  );
  @override
  late final GeneratedColumn<String> ownerId = GeneratedColumn<String>(
    'owner_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    $customConstraints: 'NULL REFERENCES projects_table (project_id) ON DELETE CASCADE',
  );
  static const VerificationMeta _capturedProjectPathMeta = const VerificationMeta('capturedProjectPath');
  @override
  late final GeneratedColumn<String> capturedProjectPath = GeneratedColumn<String>(
    'captured_project_path',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<int> capturedAt = GeneratedColumn<int>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _agentsJsonMeta = const VerificationMeta(
    'agentsJson',
  );
  @override
  late final GeneratedColumn<String> agentsJson = GeneratedColumn<String>(
    'agents_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _providersJsonMeta = const VerificationMeta(
    'providersJson',
  );
  @override
  late final GeneratedColumn<String> providersJson = GeneratedColumn<String>(
    'providers_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandsJsonMeta = const VerificationMeta(
    'commandsJson',
  );
  @override
  late final GeneratedColumn<String> commandsJson = GeneratedColumn<String>(
    'commands_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    pluginId,
    scope,
    ownerId,
    projectId,
    capturedProjectPath,
    revision,
    capturedAt,
    agentsJson,
    providersJson,
    commandsJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_options_cache_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionOptionsCacheTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('plugin_id')) {
      context.handle(
        _pluginIdMeta,
        pluginId.isAcceptableOrUnknown(data['plugin_id']!, _pluginIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pluginIdMeta);
    }
    if (data.containsKey('owner_id')) {
      context.handle(
        _ownerIdMeta,
        ownerId.isAcceptableOrUnknown(data['owner_id']!, _ownerIdMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerIdMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    }
    if (data.containsKey('captured_project_path')) {
      context.handle(
        _capturedProjectPathMeta,
        capturedProjectPath.isAcceptableOrUnknown(
          data['captured_project_path']!,
          _capturedProjectPathMeta,
        ),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    } else if (isInserting) {
      context.missing(_revisionMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    if (data.containsKey('agents_json')) {
      context.handle(
        _agentsJsonMeta,
        agentsJson.isAcceptableOrUnknown(data['agents_json']!, _agentsJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_agentsJsonMeta);
    }
    if (data.containsKey('providers_json')) {
      context.handle(
        _providersJsonMeta,
        providersJson.isAcceptableOrUnknown(
          data['providers_json']!,
          _providersJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_providersJsonMeta);
    }
    if (data.containsKey('commands_json')) {
      context.handle(
        _commandsJsonMeta,
        commandsJson.isAcceptableOrUnknown(
          data['commands_json']!,
          _commandsJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_commandsJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pluginId, scope, ownerId};
  @override
  SessionOptionsCacheTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionOptionsCacheTableData(
      pluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plugin_id'],
      )!,
      scope: $SessionOptionsCacheTableTable.$converterscope.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}scope'],
        )!,
      ),
      ownerId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_id'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      ),
      capturedProjectPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}captured_project_path'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}captured_at'],
      )!,
      agentsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}agents_json'],
      )!,
      providersJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}providers_json'],
      )!,
      commandsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}commands_json'],
      )!,
    );
  }

  @override
  $SessionOptionsCacheTableTable createAlias(String alias) {
    return $SessionOptionsCacheTableTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<PluginSessionOptionsScope, String, String> $converterscope =
      const EnumNameConverter<PluginSessionOptionsScope>(
        PluginSessionOptionsScope.values,
      );
  @override
  bool get withoutRowId => true;
}

class SessionOptionsCacheTableData extends DataClass with $SessionOptionsCacheTableTableToColumns {
  @override
  final String pluginId;
  @override
  final PluginSessionOptionsScope scope;
  @override
  final String ownerId;
  @override
  final String? projectId;
  @override
  final String? capturedProjectPath;
  @override
  final int revision;
  @override
  final int capturedAt;
  @override
  final String agentsJson;
  @override
  final String providersJson;
  @override
  final String commandsJson;
  const SessionOptionsCacheTableData({
    required this.pluginId,
    required this.scope,
    required this.ownerId,
    this.projectId,
    this.capturedProjectPath,
    required this.revision,
    required this.capturedAt,
    required this.agentsJson,
    required this.providersJson,
    required this.commandsJson,
  });
  SessionOptionsCacheTableCompanion toCompanion(bool nullToAbsent) {
    return SessionOptionsCacheTableCompanion(
      pluginId: Value(pluginId),
      scope: Value(scope),
      ownerId: Value(ownerId),
      projectId: projectId == null && nullToAbsent ? const Value.absent() : Value(projectId),
      capturedProjectPath: capturedProjectPath == null && nullToAbsent
          ? const Value.absent()
          : Value(capturedProjectPath),
      revision: Value(revision),
      capturedAt: Value(capturedAt),
      agentsJson: Value(agentsJson),
      providersJson: Value(providersJson),
      commandsJson: Value(commandsJson),
    );
  }

  factory SessionOptionsCacheTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionOptionsCacheTableData(
      pluginId: serializer.fromJson<String>(json['pluginId']),
      scope: $SessionOptionsCacheTableTable.$converterscope.fromJson(
        serializer.fromJson<String>(json['scope']),
      ),
      ownerId: serializer.fromJson<String>(json['ownerId']),
      projectId: serializer.fromJson<String?>(json['projectId']),
      capturedProjectPath: serializer.fromJson<String?>(
        json['capturedProjectPath'],
      ),
      revision: serializer.fromJson<int>(json['revision']),
      capturedAt: serializer.fromJson<int>(json['capturedAt']),
      agentsJson: serializer.fromJson<String>(json['agentsJson']),
      providersJson: serializer.fromJson<String>(json['providersJson']),
      commandsJson: serializer.fromJson<String>(json['commandsJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pluginId': serializer.toJson<String>(pluginId),
      'scope': serializer.toJson<String>(
        $SessionOptionsCacheTableTable.$converterscope.toJson(scope),
      ),
      'ownerId': serializer.toJson<String>(ownerId),
      'projectId': serializer.toJson<String?>(projectId),
      'capturedProjectPath': serializer.toJson<String?>(capturedProjectPath),
      'revision': serializer.toJson<int>(revision),
      'capturedAt': serializer.toJson<int>(capturedAt),
      'agentsJson': serializer.toJson<String>(agentsJson),
      'providersJson': serializer.toJson<String>(providersJson),
      'commandsJson': serializer.toJson<String>(commandsJson),
    };
  }

  SessionOptionsCacheTableData copyWith({
    String? pluginId,
    PluginSessionOptionsScope? scope,
    String? ownerId,
    Value<String?> projectId = const Value.absent(),
    Value<String?> capturedProjectPath = const Value.absent(),
    int? revision,
    int? capturedAt,
    String? agentsJson,
    String? providersJson,
    String? commandsJson,
  }) => SessionOptionsCacheTableData(
    pluginId: pluginId ?? this.pluginId,
    scope: scope ?? this.scope,
    ownerId: ownerId ?? this.ownerId,
    projectId: projectId.present ? projectId.value : this.projectId,
    capturedProjectPath: capturedProjectPath.present ? capturedProjectPath.value : this.capturedProjectPath,
    revision: revision ?? this.revision,
    capturedAt: capturedAt ?? this.capturedAt,
    agentsJson: agentsJson ?? this.agentsJson,
    providersJson: providersJson ?? this.providersJson,
    commandsJson: commandsJson ?? this.commandsJson,
  );
  SessionOptionsCacheTableData copyWithCompanion(
    SessionOptionsCacheTableCompanion data,
  ) {
    return SessionOptionsCacheTableData(
      pluginId: data.pluginId.present ? data.pluginId.value : this.pluginId,
      scope: data.scope.present ? data.scope.value : this.scope,
      ownerId: data.ownerId.present ? data.ownerId.value : this.ownerId,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      capturedProjectPath: data.capturedProjectPath.present ? data.capturedProjectPath.value : this.capturedProjectPath,
      revision: data.revision.present ? data.revision.value : this.revision,
      capturedAt: data.capturedAt.present ? data.capturedAt.value : this.capturedAt,
      agentsJson: data.agentsJson.present ? data.agentsJson.value : this.agentsJson,
      providersJson: data.providersJson.present ? data.providersJson.value : this.providersJson,
      commandsJson: data.commandsJson.present ? data.commandsJson.value : this.commandsJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionOptionsCacheTableData(')
          ..write('pluginId: $pluginId, ')
          ..write('scope: $scope, ')
          ..write('ownerId: $ownerId, ')
          ..write('projectId: $projectId, ')
          ..write('capturedProjectPath: $capturedProjectPath, ')
          ..write('revision: $revision, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('agentsJson: $agentsJson, ')
          ..write('providersJson: $providersJson, ')
          ..write('commandsJson: $commandsJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    pluginId,
    scope,
    ownerId,
    projectId,
    capturedProjectPath,
    revision,
    capturedAt,
    agentsJson,
    providersJson,
    commandsJson,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionOptionsCacheTableData &&
          other.pluginId == this.pluginId &&
          other.scope == this.scope &&
          other.ownerId == this.ownerId &&
          other.projectId == this.projectId &&
          other.capturedProjectPath == this.capturedProjectPath &&
          other.revision == this.revision &&
          other.capturedAt == this.capturedAt &&
          other.agentsJson == this.agentsJson &&
          other.providersJson == this.providersJson &&
          other.commandsJson == this.commandsJson);
}

class SessionOptionsCacheTableCompanion extends UpdateCompanion<SessionOptionsCacheTableData> {
  final Value<String> pluginId;
  final Value<PluginSessionOptionsScope> scope;
  final Value<String> ownerId;
  final Value<String?> projectId;
  final Value<String?> capturedProjectPath;
  final Value<int> revision;
  final Value<int> capturedAt;
  final Value<String> agentsJson;
  final Value<String> providersJson;
  final Value<String> commandsJson;
  const SessionOptionsCacheTableCompanion({
    this.pluginId = const Value.absent(),
    this.scope = const Value.absent(),
    this.ownerId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.capturedProjectPath = const Value.absent(),
    this.revision = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.agentsJson = const Value.absent(),
    this.providersJson = const Value.absent(),
    this.commandsJson = const Value.absent(),
  });
  SessionOptionsCacheTableCompanion.insert({
    required String pluginId,
    required PluginSessionOptionsScope scope,
    required String ownerId,
    this.projectId = const Value.absent(),
    this.capturedProjectPath = const Value.absent(),
    required int revision,
    required int capturedAt,
    required String agentsJson,
    required String providersJson,
    required String commandsJson,
  }) : pluginId = Value(pluginId),
       scope = Value(scope),
       ownerId = Value(ownerId),
       revision = Value(revision),
       capturedAt = Value(capturedAt),
       agentsJson = Value(agentsJson),
       providersJson = Value(providersJson),
       commandsJson = Value(commandsJson);
  static Insertable<SessionOptionsCacheTableData> custom({
    Expression<String>? pluginId,
    Expression<String>? scope,
    Expression<String>? ownerId,
    Expression<String>? projectId,
    Expression<String>? capturedProjectPath,
    Expression<int>? revision,
    Expression<int>? capturedAt,
    Expression<String>? agentsJson,
    Expression<String>? providersJson,
    Expression<String>? commandsJson,
  }) {
    return RawValuesInsertable({
      if (pluginId != null) 'plugin_id': pluginId,
      if (scope != null) 'scope': scope,
      if (ownerId != null) 'owner_id': ownerId,
      if (projectId != null) 'project_id': projectId,
      if (capturedProjectPath != null) 'captured_project_path': capturedProjectPath,
      if (revision != null) 'revision': revision,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (agentsJson != null) 'agents_json': agentsJson,
      if (providersJson != null) 'providers_json': providersJson,
      if (commandsJson != null) 'commands_json': commandsJson,
    });
  }

  SessionOptionsCacheTableCompanion copyWith({
    Value<String>? pluginId,
    Value<PluginSessionOptionsScope>? scope,
    Value<String>? ownerId,
    Value<String?>? projectId,
    Value<String?>? capturedProjectPath,
    Value<int>? revision,
    Value<int>? capturedAt,
    Value<String>? agentsJson,
    Value<String>? providersJson,
    Value<String>? commandsJson,
  }) {
    return SessionOptionsCacheTableCompanion(
      pluginId: pluginId ?? this.pluginId,
      scope: scope ?? this.scope,
      ownerId: ownerId ?? this.ownerId,
      projectId: projectId ?? this.projectId,
      capturedProjectPath: capturedProjectPath ?? this.capturedProjectPath,
      revision: revision ?? this.revision,
      capturedAt: capturedAt ?? this.capturedAt,
      agentsJson: agentsJson ?? this.agentsJson,
      providersJson: providersJson ?? this.providersJson,
      commandsJson: commandsJson ?? this.commandsJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pluginId.present) {
      map['plugin_id'] = Variable<String>(pluginId.value);
    }
    if (scope.present) {
      map['scope'] = Variable<String>(
        $SessionOptionsCacheTableTable.$converterscope.toSql(scope.value),
      );
    }
    if (ownerId.present) {
      map['owner_id'] = Variable<String>(ownerId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (capturedProjectPath.present) {
      map['captured_project_path'] = Variable<String>(
        capturedProjectPath.value,
      );
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<int>(capturedAt.value);
    }
    if (agentsJson.present) {
      map['agents_json'] = Variable<String>(agentsJson.value);
    }
    if (providersJson.present) {
      map['providers_json'] = Variable<String>(providersJson.value);
    }
    if (commandsJson.present) {
      map['commands_json'] = Variable<String>(commandsJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionOptionsCacheTableCompanion(')
          ..write('pluginId: $pluginId, ')
          ..write('scope: $scope, ')
          ..write('ownerId: $ownerId, ')
          ..write('projectId: $projectId, ')
          ..write('capturedProjectPath: $capturedProjectPath, ')
          ..write('revision: $revision, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('agentsJson: $agentsJson, ')
          ..write('providersJson: $providersJson, ')
          ..write('commandsJson: $commandsJson')
          ..write(')'))
        .toString();
  }
}

mixin $NewSessionDefaultsTableTableToColumns implements Insertable<NewSessionDefaultsTableData> {
  String get pluginId;
  String? get agent;
  AgentModel? get agentModel;
  bool get fastMode;

  /// The account last picked for a session started from the app. Null for the
  /// computer's own login, which is also where removing the account returns it.
  String? get accountId;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['plugin_id'] = Variable<String>(pluginId);
    if (!nullToAbsent || agent != null) {
      map['agent'] = Variable<String>(agent);
    }
    if (!nullToAbsent || agentModel != null) {
      map['agent_model'] = Variable<String>(
        $NewSessionDefaultsTableTable.$converteragentModeln.toSql(agentModel),
      );
    }
    map['fast_mode'] = Variable<bool>(fastMode);
    if (!nullToAbsent || accountId != null) {
      map['account_id'] = Variable<String>(accountId);
    }
    return map;
  }
}

class $NewSessionDefaultsTableTable extends NewSessionDefaultsTable
    with TableInfo<$NewSessionDefaultsTableTable, NewSessionDefaultsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $NewSessionDefaultsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _pluginIdMeta = const VerificationMeta(
    'pluginId',
  );
  @override
  late final GeneratedColumn<String> pluginId = GeneratedColumn<String>(
    'plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _agentMeta = const VerificationMeta('agent');
  @override
  late final GeneratedColumn<String> agent = GeneratedColumn<String>(
    'agent',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<AgentModel?, String> agentModel =
      GeneratedColumn<String>(
        'agent_model',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<AgentModel?>(
        $NewSessionDefaultsTableTable.$converteragentModeln,
      );
  static const VerificationMeta _fastModeMeta = const VerificationMeta(
    'fastMode',
  );
  @override
  late final GeneratedColumn<bool> fastMode = GeneratedColumn<bool>(
    'fast_mode',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("fast_mode" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _accountIdMeta = const VerificationMeta(
    'accountId',
  );
  @override
  late final GeneratedColumn<String> accountId = GeneratedColumn<String>(
    'account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES harness_accounts (id) ON DELETE SET NULL',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    pluginId,
    agent,
    agentModel,
    fastMode,
    accountId,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'new_session_defaults_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<NewSessionDefaultsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('plugin_id')) {
      context.handle(
        _pluginIdMeta,
        pluginId.isAcceptableOrUnknown(data['plugin_id']!, _pluginIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pluginIdMeta);
    }
    if (data.containsKey('agent')) {
      context.handle(
        _agentMeta,
        agent.isAcceptableOrUnknown(data['agent']!, _agentMeta),
      );
    }
    if (data.containsKey('fast_mode')) {
      context.handle(
        _fastModeMeta,
        fastMode.isAcceptableOrUnknown(data['fast_mode']!, _fastModeMeta),
      );
    }
    if (data.containsKey('account_id')) {
      context.handle(
        _accountIdMeta,
        accountId.isAcceptableOrUnknown(data['account_id']!, _accountIdMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {pluginId};
  @override
  NewSessionDefaultsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return NewSessionDefaultsTableData(
      pluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plugin_id'],
      )!,
      agent: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}agent'],
      ),
      agentModel: $NewSessionDefaultsTableTable.$converteragentModeln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}agent_model'],
        ),
      ),
      fastMode: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}fast_mode'],
      )!,
      accountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}account_id'],
      ),
    );
  }

  @override
  $NewSessionDefaultsTableTable createAlias(String alias) {
    return $NewSessionDefaultsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<AgentModel, String> $converteragentModel = const AgentModelConverter();
  static TypeConverter<AgentModel?, String?> $converteragentModeln = NullAwareTypeConverter.wrap($converteragentModel);
  @override
  bool get withoutRowId => true;
}

class NewSessionDefaultsTableData extends DataClass with $NewSessionDefaultsTableTableToColumns {
  @override
  final String pluginId;
  @override
  final String? agent;
  @override
  final AgentModel? agentModel;
  @override
  final bool fastMode;

  /// The account last picked for a session started from the app. Null for the
  /// computer's own login, which is also where removing the account returns it.
  @override
  final String? accountId;
  const NewSessionDefaultsTableData({
    required this.pluginId,
    this.agent,
    this.agentModel,
    required this.fastMode,
    this.accountId,
  });
  NewSessionDefaultsTableCompanion toCompanion(bool nullToAbsent) {
    return NewSessionDefaultsTableCompanion(
      pluginId: Value(pluginId),
      agent: agent == null && nullToAbsent ? const Value.absent() : Value(agent),
      agentModel: agentModel == null && nullToAbsent ? const Value.absent() : Value(agentModel),
      fastMode: Value(fastMode),
      accountId: accountId == null && nullToAbsent ? const Value.absent() : Value(accountId),
    );
  }

  factory NewSessionDefaultsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return NewSessionDefaultsTableData(
      pluginId: serializer.fromJson<String>(json['pluginId']),
      agent: serializer.fromJson<String?>(json['agent']),
      agentModel: serializer.fromJson<AgentModel?>(json['agentModel']),
      fastMode: serializer.fromJson<bool>(json['fastMode']),
      accountId: serializer.fromJson<String?>(json['accountId']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'pluginId': serializer.toJson<String>(pluginId),
      'agent': serializer.toJson<String?>(agent),
      'agentModel': serializer.toJson<AgentModel?>(agentModel),
      'fastMode': serializer.toJson<bool>(fastMode),
      'accountId': serializer.toJson<String?>(accountId),
    };
  }

  NewSessionDefaultsTableData copyWith({
    String? pluginId,
    Value<String?> agent = const Value.absent(),
    Value<AgentModel?> agentModel = const Value.absent(),
    bool? fastMode,
    Value<String?> accountId = const Value.absent(),
  }) => NewSessionDefaultsTableData(
    pluginId: pluginId ?? this.pluginId,
    agent: agent.present ? agent.value : this.agent,
    agentModel: agentModel.present ? agentModel.value : this.agentModel,
    fastMode: fastMode ?? this.fastMode,
    accountId: accountId.present ? accountId.value : this.accountId,
  );
  NewSessionDefaultsTableData copyWithCompanion(
    NewSessionDefaultsTableCompanion data,
  ) {
    return NewSessionDefaultsTableData(
      pluginId: data.pluginId.present ? data.pluginId.value : this.pluginId,
      agent: data.agent.present ? data.agent.value : this.agent,
      agentModel: data.agentModel.present ? data.agentModel.value : this.agentModel,
      fastMode: data.fastMode.present ? data.fastMode.value : this.fastMode,
      accountId: data.accountId.present ? data.accountId.value : this.accountId,
    );
  }

  @override
  String toString() {
    return (StringBuffer('NewSessionDefaultsTableData(')
          ..write('pluginId: $pluginId, ')
          ..write('agent: $agent, ')
          ..write('agentModel: $agentModel, ')
          ..write('fastMode: $fastMode, ')
          ..write('accountId: $accountId')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(pluginId, agent, agentModel, fastMode, accountId);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is NewSessionDefaultsTableData &&
          other.pluginId == this.pluginId &&
          other.agent == this.agent &&
          other.agentModel == this.agentModel &&
          other.fastMode == this.fastMode &&
          other.accountId == this.accountId);
}

class NewSessionDefaultsTableCompanion extends UpdateCompanion<NewSessionDefaultsTableData> {
  final Value<String> pluginId;
  final Value<String?> agent;
  final Value<AgentModel?> agentModel;
  final Value<bool> fastMode;
  final Value<String?> accountId;
  const NewSessionDefaultsTableCompanion({
    this.pluginId = const Value.absent(),
    this.agent = const Value.absent(),
    this.agentModel = const Value.absent(),
    this.fastMode = const Value.absent(),
    this.accountId = const Value.absent(),
  });
  NewSessionDefaultsTableCompanion.insert({
    required String pluginId,
    this.agent = const Value.absent(),
    this.agentModel = const Value.absent(),
    this.fastMode = const Value.absent(),
    this.accountId = const Value.absent(),
  }) : pluginId = Value(pluginId);
  static Insertable<NewSessionDefaultsTableData> custom({
    Expression<String>? pluginId,
    Expression<String>? agent,
    Expression<String>? agentModel,
    Expression<bool>? fastMode,
    Expression<String>? accountId,
  }) {
    return RawValuesInsertable({
      if (pluginId != null) 'plugin_id': pluginId,
      if (agent != null) 'agent': agent,
      if (agentModel != null) 'agent_model': agentModel,
      if (fastMode != null) 'fast_mode': fastMode,
      if (accountId != null) 'account_id': accountId,
    });
  }

  NewSessionDefaultsTableCompanion copyWith({
    Value<String>? pluginId,
    Value<String?>? agent,
    Value<AgentModel?>? agentModel,
    Value<bool>? fastMode,
    Value<String?>? accountId,
  }) {
    return NewSessionDefaultsTableCompanion(
      pluginId: pluginId ?? this.pluginId,
      agent: agent ?? this.agent,
      agentModel: agentModel ?? this.agentModel,
      fastMode: fastMode ?? this.fastMode,
      accountId: accountId ?? this.accountId,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (pluginId.present) {
      map['plugin_id'] = Variable<String>(pluginId.value);
    }
    if (agent.present) {
      map['agent'] = Variable<String>(agent.value);
    }
    if (agentModel.present) {
      map['agent_model'] = Variable<String>(
        $NewSessionDefaultsTableTable.$converteragentModeln.toSql(
          agentModel.value,
        ),
      );
    }
    if (fastMode.present) {
      map['fast_mode'] = Variable<bool>(fastMode.value);
    }
    if (accountId.present) {
      map['account_id'] = Variable<String>(accountId.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('NewSessionDefaultsTableCompanion(')
          ..write('pluginId: $pluginId, ')
          ..write('agent: $agent, ')
          ..write('agentModel: $agentModel, ')
          ..write('fastMode: $fastMode, ')
          ..write('accountId: $accountId')
          ..write(')'))
        .toString();
  }
}

mixin $AcceptedPromptsTableTableToColumns implements Insertable<AcceptedPromptsTableData> {
  String get sessionId;
  String get promptId;
  int get acceptedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['prompt_id'] = Variable<String>(promptId);
    map['accepted_at'] = Variable<int>(acceptedAt);
    return map;
  }
}

class $AcceptedPromptsTableTable extends AcceptedPromptsTable
    with TableInfo<$AcceptedPromptsTableTable, AcceptedPromptsTableData> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AcceptedPromptsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promptIdMeta = const VerificationMeta(
    'promptId',
  );
  @override
  late final GeneratedColumn<String> promptId = GeneratedColumn<String>(
    'prompt_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _acceptedAtMeta = const VerificationMeta(
    'acceptedAt',
  );
  @override
  late final GeneratedColumn<int> acceptedAt = GeneratedColumn<int>(
    'accepted_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, promptId, acceptedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'accepted_prompts_table';
  @override
  VerificationContext validateIntegrity(
    Insertable<AcceptedPromptsTableData> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('prompt_id')) {
      context.handle(
        _promptIdMeta,
        promptId.isAcceptableOrUnknown(data['prompt_id']!, _promptIdMeta),
      );
    } else if (isInserting) {
      context.missing(_promptIdMeta);
    }
    if (data.containsKey('accepted_at')) {
      context.handle(
        _acceptedAtMeta,
        acceptedAt.isAcceptableOrUnknown(data['accepted_at']!, _acceptedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_acceptedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId, promptId};
  @override
  AcceptedPromptsTableData map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AcceptedPromptsTableData(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      promptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt_id'],
      )!,
      acceptedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}accepted_at'],
      )!,
    );
  }

  @override
  $AcceptedPromptsTableTable createAlias(String alias) {
    return $AcceptedPromptsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class AcceptedPromptsTableData extends DataClass with $AcceptedPromptsTableTableToColumns {
  @override
  final String sessionId;
  @override
  final String promptId;
  @override
  final int acceptedAt;
  const AcceptedPromptsTableData({
    required this.sessionId,
    required this.promptId,
    required this.acceptedAt,
  });
  AcceptedPromptsTableCompanion toCompanion(bool nullToAbsent) {
    return AcceptedPromptsTableCompanion(
      sessionId: Value(sessionId),
      promptId: Value(promptId),
      acceptedAt: Value(acceptedAt),
    );
  }

  factory AcceptedPromptsTableData.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AcceptedPromptsTableData(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      promptId: serializer.fromJson<String>(json['promptId']),
      acceptedAt: serializer.fromJson<int>(json['acceptedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'promptId': serializer.toJson<String>(promptId),
      'acceptedAt': serializer.toJson<int>(acceptedAt),
    };
  }

  AcceptedPromptsTableData copyWith({
    String? sessionId,
    String? promptId,
    int? acceptedAt,
  }) => AcceptedPromptsTableData(
    sessionId: sessionId ?? this.sessionId,
    promptId: promptId ?? this.promptId,
    acceptedAt: acceptedAt ?? this.acceptedAt,
  );
  AcceptedPromptsTableData copyWithCompanion(
    AcceptedPromptsTableCompanion data,
  ) {
    return AcceptedPromptsTableData(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      promptId: data.promptId.present ? data.promptId.value : this.promptId,
      acceptedAt: data.acceptedAt.present ? data.acceptedAt.value : this.acceptedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AcceptedPromptsTableData(')
          ..write('sessionId: $sessionId, ')
          ..write('promptId: $promptId, ')
          ..write('acceptedAt: $acceptedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, promptId, acceptedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AcceptedPromptsTableData &&
          other.sessionId == this.sessionId &&
          other.promptId == this.promptId &&
          other.acceptedAt == this.acceptedAt);
}

class AcceptedPromptsTableCompanion extends UpdateCompanion<AcceptedPromptsTableData> {
  final Value<String> sessionId;
  final Value<String> promptId;
  final Value<int> acceptedAt;
  const AcceptedPromptsTableCompanion({
    this.sessionId = const Value.absent(),
    this.promptId = const Value.absent(),
    this.acceptedAt = const Value.absent(),
  });
  AcceptedPromptsTableCompanion.insert({
    required String sessionId,
    required String promptId,
    required int acceptedAt,
  }) : sessionId = Value(sessionId),
       promptId = Value(promptId),
       acceptedAt = Value(acceptedAt);
  static Insertable<AcceptedPromptsTableData> custom({
    Expression<String>? sessionId,
    Expression<String>? promptId,
    Expression<int>? acceptedAt,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (promptId != null) 'prompt_id': promptId,
      if (acceptedAt != null) 'accepted_at': acceptedAt,
    });
  }

  AcceptedPromptsTableCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? promptId,
    Value<int>? acceptedAt,
  }) {
    return AcceptedPromptsTableCompanion(
      sessionId: sessionId ?? this.sessionId,
      promptId: promptId ?? this.promptId,
      acceptedAt: acceptedAt ?? this.acceptedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (promptId.present) {
      map['prompt_id'] = Variable<String>(promptId.value);
    }
    if (acceptedAt.present) {
      map['accepted_at'] = Variable<int>(acceptedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AcceptedPromptsTableCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('promptId: $promptId, ')
          ..write('acceptedAt: $acceptedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SessionContinuationTableTableToColumns implements Insertable<SessionContinuationDto> {
  String get sessionId;
  bool get enabled;
  String get outcomeJson;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['enabled'] = Variable<bool>(enabled);
    map['outcome_json'] = Variable<String>(outcomeJson);
    return map;
  }
}

class $SessionContinuationTableTable extends SessionContinuationTable
    with TableInfo<$SessionContinuationTableTable, SessionContinuationDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionContinuationTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
  );
  static const VerificationMeta _outcomeJsonMeta = const VerificationMeta(
    'outcomeJson',
  );
  @override
  late final GeneratedColumn<String> outcomeJson = GeneratedColumn<String>(
    'outcome_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, enabled, outcomeJson];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_continuations';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionContinuationDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    } else if (isInserting) {
      context.missing(_enabledMeta);
    }
    if (data.containsKey('outcome_json')) {
      context.handle(
        _outcomeJsonMeta,
        outcomeJson.isAcceptableOrUnknown(
          data['outcome_json']!,
          _outcomeJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_outcomeJsonMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  SessionContinuationDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionContinuationDto(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      outcomeJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome_json'],
      )!,
    );
  }

  @override
  $SessionContinuationTableTable createAlias(String alias) {
    return $SessionContinuationTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SessionContinuationDto extends DataClass with $SessionContinuationTableTableToColumns {
  @override
  final String sessionId;
  @override
  final bool enabled;
  @override
  final String outcomeJson;
  const SessionContinuationDto({
    required this.sessionId,
    required this.enabled,
    required this.outcomeJson,
  });
  SessionContinuationTableCompanion toCompanion(bool nullToAbsent) {
    return SessionContinuationTableCompanion(
      sessionId: Value(sessionId),
      enabled: Value(enabled),
      outcomeJson: Value(outcomeJson),
    );
  }

  factory SessionContinuationDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionContinuationDto(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      outcomeJson: serializer.fromJson<String>(json['outcomeJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'enabled': serializer.toJson<bool>(enabled),
      'outcomeJson': serializer.toJson<String>(outcomeJson),
    };
  }

  SessionContinuationDto copyWith({
    String? sessionId,
    bool? enabled,
    String? outcomeJson,
  }) => SessionContinuationDto(
    sessionId: sessionId ?? this.sessionId,
    enabled: enabled ?? this.enabled,
    outcomeJson: outcomeJson ?? this.outcomeJson,
  );
  SessionContinuationDto copyWithCompanion(
    SessionContinuationTableCompanion data,
  ) {
    return SessionContinuationDto(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      outcomeJson: data.outcomeJson.present ? data.outcomeJson.value : this.outcomeJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionContinuationDto(')
          ..write('sessionId: $sessionId, ')
          ..write('enabled: $enabled, ')
          ..write('outcomeJson: $outcomeJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, enabled, outcomeJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionContinuationDto &&
          other.sessionId == this.sessionId &&
          other.enabled == this.enabled &&
          other.outcomeJson == this.outcomeJson);
}

class SessionContinuationTableCompanion extends UpdateCompanion<SessionContinuationDto> {
  final Value<String> sessionId;
  final Value<bool> enabled;
  final Value<String> outcomeJson;
  const SessionContinuationTableCompanion({
    this.sessionId = const Value.absent(),
    this.enabled = const Value.absent(),
    this.outcomeJson = const Value.absent(),
  });
  SessionContinuationTableCompanion.insert({
    required String sessionId,
    required bool enabled,
    required String outcomeJson,
  }) : sessionId = Value(sessionId),
       enabled = Value(enabled),
       outcomeJson = Value(outcomeJson);
  static Insertable<SessionContinuationDto> custom({
    Expression<String>? sessionId,
    Expression<bool>? enabled,
    Expression<String>? outcomeJson,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (enabled != null) 'enabled': enabled,
      if (outcomeJson != null) 'outcome_json': outcomeJson,
    });
  }

  SessionContinuationTableCompanion copyWith({
    Value<String>? sessionId,
    Value<bool>? enabled,
    Value<String>? outcomeJson,
  }) {
    return SessionContinuationTableCompanion(
      sessionId: sessionId ?? this.sessionId,
      enabled: enabled ?? this.enabled,
      outcomeJson: outcomeJson ?? this.outcomeJson,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (outcomeJson.present) {
      map['outcome_json'] = Variable<String>(outcomeJson.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionContinuationTableCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('enabled: $enabled, ')
          ..write('outcomeJson: $outcomeJson')
          ..write(')'))
        .toString();
  }
}

mixin $SideChatExchangesTableTableToColumns implements Insertable<SideChatExchangeDto> {
  String get id;
  String get sessionId;
  String get sideChatId;
  String get question;
  String get answer;
  String? get answerNotice;
  int get askedAt;
  int get answeredAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['side_chat_id'] = Variable<String>(sideChatId);
    map['question'] = Variable<String>(question);
    map['answer'] = Variable<String>(answer);
    if (!nullToAbsent || answerNotice != null) {
      map['answer_notice'] = Variable<String>(answerNotice);
    }
    map['asked_at'] = Variable<int>(askedAt);
    map['answered_at'] = Variable<int>(answeredAt);
    return map;
  }
}

class $SideChatExchangesTableTable extends SideChatExchangesTable
    with TableInfo<$SideChatExchangesTableTable, SideChatExchangeDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SideChatExchangesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sideChatIdMeta = const VerificationMeta(
    'sideChatId',
  );
  @override
  late final GeneratedColumn<String> sideChatId = GeneratedColumn<String>(
    'side_chat_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  @override
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answerMeta = const VerificationMeta('answer');
  @override
  late final GeneratedColumn<String> answer = GeneratedColumn<String>(
    'answer',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answerNoticeMeta = const VerificationMeta(
    'answerNotice',
  );
  @override
  late final GeneratedColumn<String> answerNotice = GeneratedColumn<String>(
    'answer_notice',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _askedAtMeta = const VerificationMeta(
    'askedAt',
  );
  @override
  late final GeneratedColumn<int> askedAt = GeneratedColumn<int>(
    'asked_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _answeredAtMeta = const VerificationMeta(
    'answeredAt',
  );
  @override
  late final GeneratedColumn<int> answeredAt = GeneratedColumn<int>(
    'answered_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    sideChatId,
    question,
    answer,
    answerNotice,
    askedAt,
    answeredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'side_chat_exchanges';
  @override
  VerificationContext validateIntegrity(
    Insertable<SideChatExchangeDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('side_chat_id')) {
      context.handle(
        _sideChatIdMeta,
        sideChatId.isAcceptableOrUnknown(
          data['side_chat_id']!,
          _sideChatIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_sideChatIdMeta);
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    } else if (isInserting) {
      context.missing(_questionMeta);
    }
    if (data.containsKey('answer')) {
      context.handle(
        _answerMeta,
        answer.isAcceptableOrUnknown(data['answer']!, _answerMeta),
      );
    } else if (isInserting) {
      context.missing(_answerMeta);
    }
    if (data.containsKey('answer_notice')) {
      context.handle(
        _answerNoticeMeta,
        answerNotice.isAcceptableOrUnknown(
          data['answer_notice']!,
          _answerNoticeMeta,
        ),
      );
    }
    if (data.containsKey('asked_at')) {
      context.handle(
        _askedAtMeta,
        askedAt.isAcceptableOrUnknown(data['asked_at']!, _askedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_askedAtMeta);
    }
    if (data.containsKey('answered_at')) {
      context.handle(
        _answeredAtMeta,
        answeredAt.isAcceptableOrUnknown(data['answered_at']!, _answeredAtMeta),
      );
    } else if (isInserting) {
      context.missing(_answeredAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SideChatExchangeDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SideChatExchangeDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      sideChatId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}side_chat_id'],
      )!,
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      )!,
      answer: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer'],
      )!,
      answerNotice: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}answer_notice'],
      ),
      askedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}asked_at'],
      )!,
      answeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}answered_at'],
      )!,
    );
  }

  @override
  $SideChatExchangesTableTable createAlias(String alias) {
    return $SideChatExchangesTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SideChatExchangeDto extends DataClass with $SideChatExchangesTableTableToColumns {
  @override
  final String id;
  @override
  final String sessionId;
  @override
  final String sideChatId;
  @override
  final String question;
  @override
  final String answer;
  @override
  final String? answerNotice;
  @override
  final int askedAt;
  @override
  final int answeredAt;
  const SideChatExchangeDto({
    required this.id,
    required this.sessionId,
    required this.sideChatId,
    required this.question,
    required this.answer,
    this.answerNotice,
    required this.askedAt,
    required this.answeredAt,
  });
  SideChatExchangesTableCompanion toCompanion(bool nullToAbsent) {
    return SideChatExchangesTableCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      sideChatId: Value(sideChatId),
      question: Value(question),
      answer: Value(answer),
      answerNotice: answerNotice == null && nullToAbsent ? const Value.absent() : Value(answerNotice),
      askedAt: Value(askedAt),
      answeredAt: Value(answeredAt),
    );
  }

  factory SideChatExchangeDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SideChatExchangeDto(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      sideChatId: serializer.fromJson<String>(json['sideChatId']),
      question: serializer.fromJson<String>(json['question']),
      answer: serializer.fromJson<String>(json['answer']),
      answerNotice: serializer.fromJson<String?>(json['answerNotice']),
      askedAt: serializer.fromJson<int>(json['askedAt']),
      answeredAt: serializer.fromJson<int>(json['answeredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'sideChatId': serializer.toJson<String>(sideChatId),
      'question': serializer.toJson<String>(question),
      'answer': serializer.toJson<String>(answer),
      'answerNotice': serializer.toJson<String?>(answerNotice),
      'askedAt': serializer.toJson<int>(askedAt),
      'answeredAt': serializer.toJson<int>(answeredAt),
    };
  }

  SideChatExchangeDto copyWith({
    String? id,
    String? sessionId,
    String? sideChatId,
    String? question,
    String? answer,
    Value<String?> answerNotice = const Value.absent(),
    int? askedAt,
    int? answeredAt,
  }) => SideChatExchangeDto(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    sideChatId: sideChatId ?? this.sideChatId,
    question: question ?? this.question,
    answer: answer ?? this.answer,
    answerNotice: answerNotice.present ? answerNotice.value : this.answerNotice,
    askedAt: askedAt ?? this.askedAt,
    answeredAt: answeredAt ?? this.answeredAt,
  );
  SideChatExchangeDto copyWithCompanion(SideChatExchangesTableCompanion data) {
    return SideChatExchangeDto(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      sideChatId: data.sideChatId.present ? data.sideChatId.value : this.sideChatId,
      question: data.question.present ? data.question.value : this.question,
      answer: data.answer.present ? data.answer.value : this.answer,
      answerNotice: data.answerNotice.present ? data.answerNotice.value : this.answerNotice,
      askedAt: data.askedAt.present ? data.askedAt.value : this.askedAt,
      answeredAt: data.answeredAt.present ? data.answeredAt.value : this.answeredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SideChatExchangeDto(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('sideChatId: $sideChatId, ')
          ..write('question: $question, ')
          ..write('answer: $answer, ')
          ..write('answerNotice: $answerNotice, ')
          ..write('askedAt: $askedAt, ')
          ..write('answeredAt: $answeredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    sideChatId,
    question,
    answer,
    answerNotice,
    askedAt,
    answeredAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SideChatExchangeDto &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.sideChatId == this.sideChatId &&
          other.question == this.question &&
          other.answer == this.answer &&
          other.answerNotice == this.answerNotice &&
          other.askedAt == this.askedAt &&
          other.answeredAt == this.answeredAt);
}

class SideChatExchangesTableCompanion extends UpdateCompanion<SideChatExchangeDto> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> sideChatId;
  final Value<String> question;
  final Value<String> answer;
  final Value<String?> answerNotice;
  final Value<int> askedAt;
  final Value<int> answeredAt;
  const SideChatExchangesTableCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.sideChatId = const Value.absent(),
    this.question = const Value.absent(),
    this.answer = const Value.absent(),
    this.answerNotice = const Value.absent(),
    this.askedAt = const Value.absent(),
    this.answeredAt = const Value.absent(),
  });
  SideChatExchangesTableCompanion.insert({
    required String id,
    required String sessionId,
    required String sideChatId,
    required String question,
    required String answer,
    this.answerNotice = const Value.absent(),
    required int askedAt,
    required int answeredAt,
  }) : id = Value(id),
       sessionId = Value(sessionId),
       sideChatId = Value(sideChatId),
       question = Value(question),
       answer = Value(answer),
       askedAt = Value(askedAt),
       answeredAt = Value(answeredAt);
  static Insertable<SideChatExchangeDto> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? sideChatId,
    Expression<String>? question,
    Expression<String>? answer,
    Expression<String>? answerNotice,
    Expression<int>? askedAt,
    Expression<int>? answeredAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (sideChatId != null) 'side_chat_id': sideChatId,
      if (question != null) 'question': question,
      if (answer != null) 'answer': answer,
      if (answerNotice != null) 'answer_notice': answerNotice,
      if (askedAt != null) 'asked_at': askedAt,
      if (answeredAt != null) 'answered_at': answeredAt,
    });
  }

  SideChatExchangesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? sideChatId,
    Value<String>? question,
    Value<String>? answer,
    Value<String?>? answerNotice,
    Value<int>? askedAt,
    Value<int>? answeredAt,
  }) {
    return SideChatExchangesTableCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      sideChatId: sideChatId ?? this.sideChatId,
      question: question ?? this.question,
      answer: answer ?? this.answer,
      answerNotice: answerNotice ?? this.answerNotice,
      askedAt: askedAt ?? this.askedAt,
      answeredAt: answeredAt ?? this.answeredAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (sideChatId.present) {
      map['side_chat_id'] = Variable<String>(sideChatId.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (answer.present) {
      map['answer'] = Variable<String>(answer.value);
    }
    if (answerNotice.present) {
      map['answer_notice'] = Variable<String>(answerNotice.value);
    }
    if (askedAt.present) {
      map['asked_at'] = Variable<int>(askedAt.value);
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<int>(answeredAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SideChatExchangesTableCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('sideChatId: $sideChatId, ')
          ..write('question: $question, ')
          ..write('answer: $answer, ')
          ..write('answerNotice: $answerNotice, ')
          ..write('askedAt: $askedAt, ')
          ..write('answeredAt: $answeredAt')
          ..write(')'))
        .toString();
  }
}

mixin $ScheduledTaskRunsTableTableToColumns implements Insertable<ScheduledTaskRunDto> {
  String get id;
  String get taskId;

  /// The session a started run sent its prompt to. Null for other outcomes,
  /// and once that session is deleted.
  String? get sessionId;

  /// UTC milliseconds of the occurrence, or of the Run now tap.
  int get scheduledFor;

  /// The task zone's offset at [scheduledFor], frozen when written so a later
  /// zone edit keeps past rows.
  int get scheduledForOffsetMinutes;
  int get firedAt;
  ScheduledTaskRunOutcomeKind get outcome;

  /// Set only for a failed run.
  TaskRunFailureReason? get reason;

  /// What a failed run tried to use, as JSON. Null for other outcomes and for
  /// failed runs recorded before the bridge kept it.
  String? get attemptJson;

  /// Set only for a started run.
  bool get late;

  /// When the user first sent their own prompt into the run's session.
  int? get userPromptedAt;

  /// When the bridge asked the run's session to compact.
  int? get compactRequestedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['task_id'] = Variable<String>(taskId);
    if (!nullToAbsent || sessionId != null) {
      map['session_id'] = Variable<String>(sessionId);
    }
    map['scheduled_for'] = Variable<int>(scheduledFor);
    map['scheduled_for_offset_minutes'] = Variable<int>(
      scheduledForOffsetMinutes,
    );
    map['fired_at'] = Variable<int>(firedAt);
    {
      map['outcome'] = Variable<String>(
        $ScheduledTaskRunsTableTable.$converteroutcome.toSql(outcome),
      );
    }
    if (!nullToAbsent || reason != null) {
      map['reason'] = Variable<String>(
        $ScheduledTaskRunsTableTable.$converterreasonn.toSql(reason),
      );
    }
    if (!nullToAbsent || attemptJson != null) {
      map['attempt_json'] = Variable<String>(attemptJson);
    }
    map['late'] = Variable<bool>(late);
    if (!nullToAbsent || userPromptedAt != null) {
      map['user_prompted_at'] = Variable<int>(userPromptedAt);
    }
    if (!nullToAbsent || compactRequestedAt != null) {
      map['compact_requested_at'] = Variable<int>(compactRequestedAt);
    }
    return map;
  }
}

class $ScheduledTaskRunsTableTable extends ScheduledTaskRunsTable
    with TableInfo<$ScheduledTaskRunsTableTable, ScheduledTaskRunDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ScheduledTaskRunsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _taskIdMeta = const VerificationMeta('taskId');
  @override
  late final GeneratedColumn<String> taskId = GeneratedColumn<String>(
    'task_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES scheduled_tasks (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _scheduledForMeta = const VerificationMeta(
    'scheduledFor',
  );
  @override
  late final GeneratedColumn<int> scheduledFor = GeneratedColumn<int>(
    'scheduled_for',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _scheduledForOffsetMinutesMeta = const VerificationMeta('scheduledForOffsetMinutes');
  @override
  late final GeneratedColumn<int> scheduledForOffsetMinutes = GeneratedColumn<int>(
    'scheduled_for_offset_minutes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _firedAtMeta = const VerificationMeta(
    'firedAt',
  );
  @override
  late final GeneratedColumn<int> firedAt = GeneratedColumn<int>(
    'fired_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<ScheduledTaskRunOutcomeKind, String> outcome =
      GeneratedColumn<String>(
        'outcome',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<ScheduledTaskRunOutcomeKind>(
        $ScheduledTaskRunsTableTable.$converteroutcome,
      );
  @override
  late final GeneratedColumnWithTypeConverter<TaskRunFailureReason?, String> reason =
      GeneratedColumn<String>(
        'reason',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<TaskRunFailureReason?>(
        $ScheduledTaskRunsTableTable.$converterreasonn,
      );
  static const VerificationMeta _attemptJsonMeta = const VerificationMeta(
    'attemptJson',
  );
  @override
  late final GeneratedColumn<String> attemptJson = GeneratedColumn<String>(
    'attempt_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lateMeta = const VerificationMeta('late');
  @override
  late final GeneratedColumn<bool> late = GeneratedColumn<bool>(
    'late',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("late" IN (0, 1))',
    ),
  );
  static const VerificationMeta _userPromptedAtMeta = const VerificationMeta(
    'userPromptedAt',
  );
  @override
  late final GeneratedColumn<int> userPromptedAt = GeneratedColumn<int>(
    'user_prompted_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _compactRequestedAtMeta = const VerificationMeta('compactRequestedAt');
  @override
  late final GeneratedColumn<int> compactRequestedAt = GeneratedColumn<int>(
    'compact_requested_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    taskId,
    sessionId,
    scheduledFor,
    scheduledForOffsetMinutes,
    firedAt,
    outcome,
    reason,
    attemptJson,
    late,
    userPromptedAt,
    compactRequestedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'scheduled_task_runs';
  @override
  VerificationContext validateIntegrity(
    Insertable<ScheduledTaskRunDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('task_id')) {
      context.handle(
        _taskIdMeta,
        taskId.isAcceptableOrUnknown(data['task_id']!, _taskIdMeta),
      );
    } else if (isInserting) {
      context.missing(_taskIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    }
    if (data.containsKey('scheduled_for')) {
      context.handle(
        _scheduledForMeta,
        scheduledFor.isAcceptableOrUnknown(
          data['scheduled_for']!,
          _scheduledForMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledForMeta);
    }
    if (data.containsKey('scheduled_for_offset_minutes')) {
      context.handle(
        _scheduledForOffsetMinutesMeta,
        scheduledForOffsetMinutes.isAcceptableOrUnknown(
          data['scheduled_for_offset_minutes']!,
          _scheduledForOffsetMinutesMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduledForOffsetMinutesMeta);
    }
    if (data.containsKey('fired_at')) {
      context.handle(
        _firedAtMeta,
        firedAt.isAcceptableOrUnknown(data['fired_at']!, _firedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_firedAtMeta);
    }
    if (data.containsKey('attempt_json')) {
      context.handle(
        _attemptJsonMeta,
        attemptJson.isAcceptableOrUnknown(
          data['attempt_json']!,
          _attemptJsonMeta,
        ),
      );
    }
    if (data.containsKey('late')) {
      context.handle(
        _lateMeta,
        late.isAcceptableOrUnknown(data['late']!, _lateMeta),
      );
    } else if (isInserting) {
      context.missing(_lateMeta);
    }
    if (data.containsKey('user_prompted_at')) {
      context.handle(
        _userPromptedAtMeta,
        userPromptedAt.isAcceptableOrUnknown(
          data['user_prompted_at']!,
          _userPromptedAtMeta,
        ),
      );
    }
    if (data.containsKey('compact_requested_at')) {
      context.handle(
        _compactRequestedAtMeta,
        compactRequestedAt.isAcceptableOrUnknown(
          data['compact_requested_at']!,
          _compactRequestedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ScheduledTaskRunDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ScheduledTaskRunDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      taskId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}task_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      ),
      scheduledFor: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scheduled_for'],
      )!,
      scheduledForOffsetMinutes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}scheduled_for_offset_minutes'],
      )!,
      firedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}fired_at'],
      )!,
      outcome: $ScheduledTaskRunsTableTable.$converteroutcome.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}outcome'],
        )!,
      ),
      reason: $ScheduledTaskRunsTableTable.$converterreasonn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}reason'],
        ),
      ),
      attemptJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}attempt_json'],
      ),
      late: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}late'],
      )!,
      userPromptedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}user_prompted_at'],
      ),
      compactRequestedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}compact_requested_at'],
      ),
    );
  }

  @override
  $ScheduledTaskRunsTableTable createAlias(String alias) {
    return $ScheduledTaskRunsTableTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<ScheduledTaskRunOutcomeKind, String, String> $converteroutcome =
      const EnumNameConverter<ScheduledTaskRunOutcomeKind>(
        ScheduledTaskRunOutcomeKind.values,
      );
  static JsonTypeConverter2<TaskRunFailureReason, String, String> $converterreason =
      const EnumNameConverter<TaskRunFailureReason>(
        TaskRunFailureReason.values,
      );
  static JsonTypeConverter2<TaskRunFailureReason?, String?, String?> $converterreasonn = JsonTypeConverter2.asNullable(
    $converterreason,
  );
  @override
  bool get withoutRowId => true;
}

class ScheduledTaskRunDto extends DataClass with $ScheduledTaskRunsTableTableToColumns {
  @override
  final String id;
  @override
  final String taskId;

  /// The session a started run sent its prompt to. Null for other outcomes,
  /// and once that session is deleted.
  @override
  final String? sessionId;

  /// UTC milliseconds of the occurrence, or of the Run now tap.
  @override
  final int scheduledFor;

  /// The task zone's offset at [scheduledFor], frozen when written so a later
  /// zone edit keeps past rows.
  @override
  final int scheduledForOffsetMinutes;
  @override
  final int firedAt;
  @override
  final ScheduledTaskRunOutcomeKind outcome;

  /// Set only for a failed run.
  @override
  final TaskRunFailureReason? reason;

  /// What a failed run tried to use, as JSON. Null for other outcomes and for
  /// failed runs recorded before the bridge kept it.
  @override
  final String? attemptJson;

  /// Set only for a started run.
  @override
  final bool late;

  /// When the user first sent their own prompt into the run's session.
  @override
  final int? userPromptedAt;

  /// When the bridge asked the run's session to compact.
  @override
  final int? compactRequestedAt;
  const ScheduledTaskRunDto({
    required this.id,
    required this.taskId,
    this.sessionId,
    required this.scheduledFor,
    required this.scheduledForOffsetMinutes,
    required this.firedAt,
    required this.outcome,
    this.reason,
    this.attemptJson,
    required this.late,
    this.userPromptedAt,
    this.compactRequestedAt,
  });
  ScheduledTaskRunsTableCompanion toCompanion(bool nullToAbsent) {
    return ScheduledTaskRunsTableCompanion(
      id: Value(id),
      taskId: Value(taskId),
      sessionId: sessionId == null && nullToAbsent ? const Value.absent() : Value(sessionId),
      scheduledFor: Value(scheduledFor),
      scheduledForOffsetMinutes: Value(scheduledForOffsetMinutes),
      firedAt: Value(firedAt),
      outcome: Value(outcome),
      reason: reason == null && nullToAbsent ? const Value.absent() : Value(reason),
      attemptJson: attemptJson == null && nullToAbsent ? const Value.absent() : Value(attemptJson),
      late: Value(late),
      userPromptedAt: userPromptedAt == null && nullToAbsent ? const Value.absent() : Value(userPromptedAt),
      compactRequestedAt: compactRequestedAt == null && nullToAbsent ? const Value.absent() : Value(compactRequestedAt),
    );
  }

  factory ScheduledTaskRunDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ScheduledTaskRunDto(
      id: serializer.fromJson<String>(json['id']),
      taskId: serializer.fromJson<String>(json['taskId']),
      sessionId: serializer.fromJson<String?>(json['sessionId']),
      scheduledFor: serializer.fromJson<int>(json['scheduledFor']),
      scheduledForOffsetMinutes: serializer.fromJson<int>(
        json['scheduledForOffsetMinutes'],
      ),
      firedAt: serializer.fromJson<int>(json['firedAt']),
      outcome: $ScheduledTaskRunsTableTable.$converteroutcome.fromJson(
        serializer.fromJson<String>(json['outcome']),
      ),
      reason: $ScheduledTaskRunsTableTable.$converterreasonn.fromJson(
        serializer.fromJson<String?>(json['reason']),
      ),
      attemptJson: serializer.fromJson<String?>(json['attemptJson']),
      late: serializer.fromJson<bool>(json['late']),
      userPromptedAt: serializer.fromJson<int?>(json['userPromptedAt']),
      compactRequestedAt: serializer.fromJson<int?>(json['compactRequestedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'taskId': serializer.toJson<String>(taskId),
      'sessionId': serializer.toJson<String?>(sessionId),
      'scheduledFor': serializer.toJson<int>(scheduledFor),
      'scheduledForOffsetMinutes': serializer.toJson<int>(
        scheduledForOffsetMinutes,
      ),
      'firedAt': serializer.toJson<int>(firedAt),
      'outcome': serializer.toJson<String>(
        $ScheduledTaskRunsTableTable.$converteroutcome.toJson(outcome),
      ),
      'reason': serializer.toJson<String?>(
        $ScheduledTaskRunsTableTable.$converterreasonn.toJson(reason),
      ),
      'attemptJson': serializer.toJson<String?>(attemptJson),
      'late': serializer.toJson<bool>(late),
      'userPromptedAt': serializer.toJson<int?>(userPromptedAt),
      'compactRequestedAt': serializer.toJson<int?>(compactRequestedAt),
    };
  }

  ScheduledTaskRunDto copyWith({
    String? id,
    String? taskId,
    Value<String?> sessionId = const Value.absent(),
    int? scheduledFor,
    int? scheduledForOffsetMinutes,
    int? firedAt,
    ScheduledTaskRunOutcomeKind? outcome,
    Value<TaskRunFailureReason?> reason = const Value.absent(),
    Value<String?> attemptJson = const Value.absent(),
    bool? late,
    Value<int?> userPromptedAt = const Value.absent(),
    Value<int?> compactRequestedAt = const Value.absent(),
  }) => ScheduledTaskRunDto(
    id: id ?? this.id,
    taskId: taskId ?? this.taskId,
    sessionId: sessionId.present ? sessionId.value : this.sessionId,
    scheduledFor: scheduledFor ?? this.scheduledFor,
    scheduledForOffsetMinutes: scheduledForOffsetMinutes ?? this.scheduledForOffsetMinutes,
    firedAt: firedAt ?? this.firedAt,
    outcome: outcome ?? this.outcome,
    reason: reason.present ? reason.value : this.reason,
    attemptJson: attemptJson.present ? attemptJson.value : this.attemptJson,
    late: late ?? this.late,
    userPromptedAt: userPromptedAt.present ? userPromptedAt.value : this.userPromptedAt,
    compactRequestedAt: compactRequestedAt.present ? compactRequestedAt.value : this.compactRequestedAt,
  );
  ScheduledTaskRunDto copyWithCompanion(ScheduledTaskRunsTableCompanion data) {
    return ScheduledTaskRunDto(
      id: data.id.present ? data.id.value : this.id,
      taskId: data.taskId.present ? data.taskId.value : this.taskId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      scheduledFor: data.scheduledFor.present ? data.scheduledFor.value : this.scheduledFor,
      scheduledForOffsetMinutes: data.scheduledForOffsetMinutes.present
          ? data.scheduledForOffsetMinutes.value
          : this.scheduledForOffsetMinutes,
      firedAt: data.firedAt.present ? data.firedAt.value : this.firedAt,
      outcome: data.outcome.present ? data.outcome.value : this.outcome,
      reason: data.reason.present ? data.reason.value : this.reason,
      attemptJson: data.attemptJson.present ? data.attemptJson.value : this.attemptJson,
      late: data.late.present ? data.late.value : this.late,
      userPromptedAt: data.userPromptedAt.present ? data.userPromptedAt.value : this.userPromptedAt,
      compactRequestedAt: data.compactRequestedAt.present ? data.compactRequestedAt.value : this.compactRequestedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledTaskRunDto(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('sessionId: $sessionId, ')
          ..write('scheduledFor: $scheduledFor, ')
          ..write('scheduledForOffsetMinutes: $scheduledForOffsetMinutes, ')
          ..write('firedAt: $firedAt, ')
          ..write('outcome: $outcome, ')
          ..write('reason: $reason, ')
          ..write('attemptJson: $attemptJson, ')
          ..write('late: $late, ')
          ..write('userPromptedAt: $userPromptedAt, ')
          ..write('compactRequestedAt: $compactRequestedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    taskId,
    sessionId,
    scheduledFor,
    scheduledForOffsetMinutes,
    firedAt,
    outcome,
    reason,
    attemptJson,
    late,
    userPromptedAt,
    compactRequestedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ScheduledTaskRunDto &&
          other.id == this.id &&
          other.taskId == this.taskId &&
          other.sessionId == this.sessionId &&
          other.scheduledFor == this.scheduledFor &&
          other.scheduledForOffsetMinutes == this.scheduledForOffsetMinutes &&
          other.firedAt == this.firedAt &&
          other.outcome == this.outcome &&
          other.reason == this.reason &&
          other.attemptJson == this.attemptJson &&
          other.late == this.late &&
          other.userPromptedAt == this.userPromptedAt &&
          other.compactRequestedAt == this.compactRequestedAt);
}

class ScheduledTaskRunsTableCompanion extends UpdateCompanion<ScheduledTaskRunDto> {
  final Value<String> id;
  final Value<String> taskId;
  final Value<String?> sessionId;
  final Value<int> scheduledFor;
  final Value<int> scheduledForOffsetMinutes;
  final Value<int> firedAt;
  final Value<ScheduledTaskRunOutcomeKind> outcome;
  final Value<TaskRunFailureReason?> reason;
  final Value<String?> attemptJson;
  final Value<bool> late;
  final Value<int?> userPromptedAt;
  final Value<int?> compactRequestedAt;
  const ScheduledTaskRunsTableCompanion({
    this.id = const Value.absent(),
    this.taskId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.scheduledFor = const Value.absent(),
    this.scheduledForOffsetMinutes = const Value.absent(),
    this.firedAt = const Value.absent(),
    this.outcome = const Value.absent(),
    this.reason = const Value.absent(),
    this.attemptJson = const Value.absent(),
    this.late = const Value.absent(),
    this.userPromptedAt = const Value.absent(),
    this.compactRequestedAt = const Value.absent(),
  });
  ScheduledTaskRunsTableCompanion.insert({
    required String id,
    required String taskId,
    this.sessionId = const Value.absent(),
    required int scheduledFor,
    required int scheduledForOffsetMinutes,
    required int firedAt,
    required ScheduledTaskRunOutcomeKind outcome,
    this.reason = const Value.absent(),
    this.attemptJson = const Value.absent(),
    required bool late,
    this.userPromptedAt = const Value.absent(),
    this.compactRequestedAt = const Value.absent(),
  }) : id = Value(id),
       taskId = Value(taskId),
       scheduledFor = Value(scheduledFor),
       scheduledForOffsetMinutes = Value(scheduledForOffsetMinutes),
       firedAt = Value(firedAt),
       outcome = Value(outcome),
       late = Value(late);
  static Insertable<ScheduledTaskRunDto> custom({
    Expression<String>? id,
    Expression<String>? taskId,
    Expression<String>? sessionId,
    Expression<int>? scheduledFor,
    Expression<int>? scheduledForOffsetMinutes,
    Expression<int>? firedAt,
    Expression<String>? outcome,
    Expression<String>? reason,
    Expression<String>? attemptJson,
    Expression<bool>? late,
    Expression<int>? userPromptedAt,
    Expression<int>? compactRequestedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (taskId != null) 'task_id': taskId,
      if (sessionId != null) 'session_id': sessionId,
      if (scheduledFor != null) 'scheduled_for': scheduledFor,
      if (scheduledForOffsetMinutes != null) 'scheduled_for_offset_minutes': scheduledForOffsetMinutes,
      if (firedAt != null) 'fired_at': firedAt,
      if (outcome != null) 'outcome': outcome,
      if (reason != null) 'reason': reason,
      if (attemptJson != null) 'attempt_json': attemptJson,
      if (late != null) 'late': late,
      if (userPromptedAt != null) 'user_prompted_at': userPromptedAt,
      if (compactRequestedAt != null) 'compact_requested_at': compactRequestedAt,
    });
  }

  ScheduledTaskRunsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? taskId,
    Value<String?>? sessionId,
    Value<int>? scheduledFor,
    Value<int>? scheduledForOffsetMinutes,
    Value<int>? firedAt,
    Value<ScheduledTaskRunOutcomeKind>? outcome,
    Value<TaskRunFailureReason?>? reason,
    Value<String?>? attemptJson,
    Value<bool>? late,
    Value<int?>? userPromptedAt,
    Value<int?>? compactRequestedAt,
  }) {
    return ScheduledTaskRunsTableCompanion(
      id: id ?? this.id,
      taskId: taskId ?? this.taskId,
      sessionId: sessionId ?? this.sessionId,
      scheduledFor: scheduledFor ?? this.scheduledFor,
      scheduledForOffsetMinutes: scheduledForOffsetMinutes ?? this.scheduledForOffsetMinutes,
      firedAt: firedAt ?? this.firedAt,
      outcome: outcome ?? this.outcome,
      reason: reason ?? this.reason,
      attemptJson: attemptJson ?? this.attemptJson,
      late: late ?? this.late,
      userPromptedAt: userPromptedAt ?? this.userPromptedAt,
      compactRequestedAt: compactRequestedAt ?? this.compactRequestedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (taskId.present) {
      map['task_id'] = Variable<String>(taskId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (scheduledFor.present) {
      map['scheduled_for'] = Variable<int>(scheduledFor.value);
    }
    if (scheduledForOffsetMinutes.present) {
      map['scheduled_for_offset_minutes'] = Variable<int>(
        scheduledForOffsetMinutes.value,
      );
    }
    if (firedAt.present) {
      map['fired_at'] = Variable<int>(firedAt.value);
    }
    if (outcome.present) {
      map['outcome'] = Variable<String>(
        $ScheduledTaskRunsTableTable.$converteroutcome.toSql(outcome.value),
      );
    }
    if (reason.present) {
      map['reason'] = Variable<String>(
        $ScheduledTaskRunsTableTable.$converterreasonn.toSql(reason.value),
      );
    }
    if (attemptJson.present) {
      map['attempt_json'] = Variable<String>(attemptJson.value);
    }
    if (late.present) {
      map['late'] = Variable<bool>(late.value);
    }
    if (userPromptedAt.present) {
      map['user_prompted_at'] = Variable<int>(userPromptedAt.value);
    }
    if (compactRequestedAt.present) {
      map['compact_requested_at'] = Variable<int>(compactRequestedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ScheduledTaskRunsTableCompanion(')
          ..write('id: $id, ')
          ..write('taskId: $taskId, ')
          ..write('sessionId: $sessionId, ')
          ..write('scheduledFor: $scheduledFor, ')
          ..write('scheduledForOffsetMinutes: $scheduledForOffsetMinutes, ')
          ..write('firedAt: $firedAt, ')
          ..write('outcome: $outcome, ')
          ..write('reason: $reason, ')
          ..write('attemptJson: $attemptJson, ')
          ..write('late: $late, ')
          ..write('userPromptedAt: $userPromptedAt, ')
          ..write('compactRequestedAt: $compactRequestedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SessionRunningTurnsTableTableToColumns implements Insertable<SessionRunningTurnDto> {
  String get sessionId;

  /// UTC milliseconds of when this bridge run last saw the turn running, or
  /// adopted it from an earlier run. Every busy status re-stamps it.
  int get startedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['started_at'] = Variable<int>(startedAt);
    return map;
  }
}

class $SessionRunningTurnsTableTable extends SessionRunningTurnsTable
    with TableInfo<$SessionRunningTurnsTableTable, SessionRunningTurnDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionRunningTurnsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _startedAtMeta = const VerificationMeta(
    'startedAt',
  );
  @override
  late final GeneratedColumn<int> startedAt = GeneratedColumn<int>(
    'started_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [sessionId, startedAt];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_running_turns';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionRunningTurnDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('started_at')) {
      context.handle(
        _startedAtMeta,
        startedAt.isAcceptableOrUnknown(data['started_at']!, _startedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_startedAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  SessionRunningTurnDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionRunningTurnDto(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      startedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}started_at'],
      )!,
    );
  }

  @override
  $SessionRunningTurnsTableTable createAlias(String alias) {
    return $SessionRunningTurnsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SessionRunningTurnDto extends DataClass with $SessionRunningTurnsTableTableToColumns {
  @override
  final String sessionId;

  /// UTC milliseconds of when this bridge run last saw the turn running, or
  /// adopted it from an earlier run. Every busy status re-stamps it.
  @override
  final int startedAt;
  const SessionRunningTurnDto({
    required this.sessionId,
    required this.startedAt,
  });
  SessionRunningTurnsTableCompanion toCompanion(bool nullToAbsent) {
    return SessionRunningTurnsTableCompanion(
      sessionId: Value(sessionId),
      startedAt: Value(startedAt),
    );
  }

  factory SessionRunningTurnDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionRunningTurnDto(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      startedAt: serializer.fromJson<int>(json['startedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'startedAt': serializer.toJson<int>(startedAt),
    };
  }

  SessionRunningTurnDto copyWith({String? sessionId, int? startedAt}) => SessionRunningTurnDto(
    sessionId: sessionId ?? this.sessionId,
    startedAt: startedAt ?? this.startedAt,
  );
  SessionRunningTurnDto copyWithCompanion(
    SessionRunningTurnsTableCompanion data,
  ) {
    return SessionRunningTurnDto(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      startedAt: data.startedAt.present ? data.startedAt.value : this.startedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionRunningTurnDto(')
          ..write('sessionId: $sessionId, ')
          ..write('startedAt: $startedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, startedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionRunningTurnDto && other.sessionId == this.sessionId && other.startedAt == this.startedAt);
}

class SessionRunningTurnsTableCompanion extends UpdateCompanion<SessionRunningTurnDto> {
  final Value<String> sessionId;
  final Value<int> startedAt;
  const SessionRunningTurnsTableCompanion({
    this.sessionId = const Value.absent(),
    this.startedAt = const Value.absent(),
  });
  SessionRunningTurnsTableCompanion.insert({
    required String sessionId,
    required int startedAt,
  }) : sessionId = Value(sessionId),
       startedAt = Value(startedAt);
  static Insertable<SessionRunningTurnDto> custom({
    Expression<String>? sessionId,
    Expression<int>? startedAt,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (startedAt != null) 'started_at': startedAt,
    });
  }

  SessionRunningTurnsTableCompanion copyWith({
    Value<String>? sessionId,
    Value<int>? startedAt,
  }) {
    return SessionRunningTurnsTableCompanion(
      sessionId: sessionId ?? this.sessionId,
      startedAt: startedAt ?? this.startedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (startedAt.present) {
      map['started_at'] = Variable<int>(startedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionRunningTurnsTableCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('startedAt: $startedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SessionInterruptionsTableTableToColumns implements Insertable<SessionInterruptionDto> {
  String get sessionId;

  /// The newest stored history message when the interruption was recorded.
  String get afterMessageId;

  /// Whether the user opened the session or sent to it since.
  bool get acknowledged;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['after_message_id'] = Variable<String>(afterMessageId);
    map['acknowledged'] = Variable<bool>(acknowledged);
    return map;
  }
}

class $SessionInterruptionsTableTable extends SessionInterruptionsTable
    with TableInfo<$SessionInterruptionsTableTable, SessionInterruptionDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionInterruptionsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _afterMessageIdMeta = const VerificationMeta(
    'afterMessageId',
  );
  @override
  late final GeneratedColumn<String> afterMessageId = GeneratedColumn<String>(
    'after_message_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _acknowledgedMeta = const VerificationMeta(
    'acknowledged',
  );
  @override
  late final GeneratedColumn<bool> acknowledged = GeneratedColumn<bool>(
    'acknowledged',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("acknowledged" IN (0, 1))',
    ),
  );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    afterMessageId,
    acknowledged,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_interruptions';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionInterruptionDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('after_message_id')) {
      context.handle(
        _afterMessageIdMeta,
        afterMessageId.isAcceptableOrUnknown(
          data['after_message_id']!,
          _afterMessageIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_afterMessageIdMeta);
    }
    if (data.containsKey('acknowledged')) {
      context.handle(
        _acknowledgedMeta,
        acknowledged.isAcceptableOrUnknown(
          data['acknowledged']!,
          _acknowledgedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_acknowledgedMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId};
  @override
  SessionInterruptionDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionInterruptionDto(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      afterMessageId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}after_message_id'],
      )!,
      acknowledged: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}acknowledged'],
      )!,
    );
  }

  @override
  $SessionInterruptionsTableTable createAlias(String alias) {
    return $SessionInterruptionsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SessionInterruptionDto extends DataClass with $SessionInterruptionsTableTableToColumns {
  @override
  final String sessionId;

  /// The newest stored history message when the interruption was recorded.
  @override
  final String afterMessageId;

  /// Whether the user opened the session or sent to it since.
  @override
  final bool acknowledged;
  const SessionInterruptionDto({
    required this.sessionId,
    required this.afterMessageId,
    required this.acknowledged,
  });
  SessionInterruptionsTableCompanion toCompanion(bool nullToAbsent) {
    return SessionInterruptionsTableCompanion(
      sessionId: Value(sessionId),
      afterMessageId: Value(afterMessageId),
      acknowledged: Value(acknowledged),
    );
  }

  factory SessionInterruptionDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionInterruptionDto(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      afterMessageId: serializer.fromJson<String>(json['afterMessageId']),
      acknowledged: serializer.fromJson<bool>(json['acknowledged']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'afterMessageId': serializer.toJson<String>(afterMessageId),
      'acknowledged': serializer.toJson<bool>(acknowledged),
    };
  }

  SessionInterruptionDto copyWith({
    String? sessionId,
    String? afterMessageId,
    bool? acknowledged,
  }) => SessionInterruptionDto(
    sessionId: sessionId ?? this.sessionId,
    afterMessageId: afterMessageId ?? this.afterMessageId,
    acknowledged: acknowledged ?? this.acknowledged,
  );
  SessionInterruptionDto copyWithCompanion(
    SessionInterruptionsTableCompanion data,
  ) {
    return SessionInterruptionDto(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      afterMessageId: data.afterMessageId.present ? data.afterMessageId.value : this.afterMessageId,
      acknowledged: data.acknowledged.present ? data.acknowledged.value : this.acknowledged,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionInterruptionDto(')
          ..write('sessionId: $sessionId, ')
          ..write('afterMessageId: $afterMessageId, ')
          ..write('acknowledged: $acknowledged')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, afterMessageId, acknowledged);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionInterruptionDto &&
          other.sessionId == this.sessionId &&
          other.afterMessageId == this.afterMessageId &&
          other.acknowledged == this.acknowledged);
}

class SessionInterruptionsTableCompanion extends UpdateCompanion<SessionInterruptionDto> {
  final Value<String> sessionId;
  final Value<String> afterMessageId;
  final Value<bool> acknowledged;
  const SessionInterruptionsTableCompanion({
    this.sessionId = const Value.absent(),
    this.afterMessageId = const Value.absent(),
    this.acknowledged = const Value.absent(),
  });
  SessionInterruptionsTableCompanion.insert({
    required String sessionId,
    required String afterMessageId,
    required bool acknowledged,
  }) : sessionId = Value(sessionId),
       afterMessageId = Value(afterMessageId),
       acknowledged = Value(acknowledged);
  static Insertable<SessionInterruptionDto> custom({
    Expression<String>? sessionId,
    Expression<String>? afterMessageId,
    Expression<bool>? acknowledged,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (afterMessageId != null) 'after_message_id': afterMessageId,
      if (acknowledged != null) 'acknowledged': acknowledged,
    });
  }

  SessionInterruptionsTableCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? afterMessageId,
    Value<bool>? acknowledged,
  }) {
    return SessionInterruptionsTableCompanion(
      sessionId: sessionId ?? this.sessionId,
      afterMessageId: afterMessageId ?? this.afterMessageId,
      acknowledged: acknowledged ?? this.acknowledged,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (afterMessageId.present) {
      map['after_message_id'] = Variable<String>(afterMessageId.value);
    }
    if (acknowledged.present) {
      map['acknowledged'] = Variable<bool>(acknowledged.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionInterruptionsTableCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('afterMessageId: $afterMessageId, ')
          ..write('acknowledged: $acknowledged')
          ..write(')'))
        .toString();
  }
}

mixin $AgentPagesTableTableToColumns implements Insertable<AgentPageDto> {
  String get id;

  /// The session that sent the page.
  String get sessionId;

  /// The root of [sessionId]'s family, where the page is surfaced. Equal to
  /// [sessionId] when that session is a root.
  String get rootSessionId;
  PendingPage get pageJson;
  AgentPageStatus get status;

  /// How the user settled the page, as JSON. Null while it is pending.
  String? get outcomeJson;
  int get createdAt;
  int? get settledAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['root_session_id'] = Variable<String>(rootSessionId);
    {
      map['page_json'] = Variable<String>(
        $AgentPagesTableTable.$converterpageJson.toSql(pageJson),
      );
    }
    {
      map['status'] = Variable<String>(
        $AgentPagesTableTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || outcomeJson != null) {
      map['outcome_json'] = Variable<String>(outcomeJson);
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || settledAt != null) {
      map['settled_at'] = Variable<int>(settledAt);
    }
    return map;
  }
}

class $AgentPagesTableTable extends AgentPagesTable with TableInfo<$AgentPagesTableTable, AgentPageDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $AgentPagesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _rootSessionIdMeta = const VerificationMeta(
    'rootSessionId',
  );
  @override
  late final GeneratedColumn<String> rootSessionId = GeneratedColumn<String>(
    'root_session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<PendingPage, String> pageJson = GeneratedColumn<String>(
    'page_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<PendingPage>($AgentPagesTableTable.$converterpageJson);
  @override
  late final GeneratedColumnWithTypeConverter<AgentPageStatus, String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<AgentPageStatus>($AgentPagesTableTable.$converterstatus);
  static const VerificationMeta _outcomeJsonMeta = const VerificationMeta(
    'outcomeJson',
  );
  @override
  late final GeneratedColumn<String> outcomeJson = GeneratedColumn<String>(
    'outcome_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settledAtMeta = const VerificationMeta(
    'settledAt',
  );
  @override
  late final GeneratedColumn<int> settledAt = GeneratedColumn<int>(
    'settled_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    rootSessionId,
    pageJson,
    status,
    outcomeJson,
    createdAt,
    settledAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'agent_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<AgentPageDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('root_session_id')) {
      context.handle(
        _rootSessionIdMeta,
        rootSessionId.isAcceptableOrUnknown(
          data['root_session_id']!,
          _rootSessionIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_rootSessionIdMeta);
    }
    if (data.containsKey('outcome_json')) {
      context.handle(
        _outcomeJsonMeta,
        outcomeJson.isAcceptableOrUnknown(
          data['outcome_json']!,
          _outcomeJsonMeta,
        ),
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
    if (data.containsKey('settled_at')) {
      context.handle(
        _settledAtMeta,
        settledAt.isAcceptableOrUnknown(data['settled_at']!, _settledAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  AgentPageDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return AgentPageDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      rootSessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}root_session_id'],
      )!,
      pageJson: $AgentPagesTableTable.$converterpageJson.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}page_json'],
        )!,
      ),
      status: $AgentPagesTableTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      outcomeJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      settledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}settled_at'],
      ),
    );
  }

  @override
  $AgentPagesTableTable createAlias(String alias) {
    return $AgentPagesTableTable(attachedDatabase, alias);
  }

  static TypeConverter<PendingPage, String> $converterpageJson = const PendingPageConverter();
  static JsonTypeConverter2<AgentPageStatus, String, String> $converterstatus =
      const EnumNameConverter<AgentPageStatus>(AgentPageStatus.values);
  @override
  bool get withoutRowId => true;
}

class AgentPageDto extends DataClass with $AgentPagesTableTableToColumns {
  @override
  final String id;

  /// The session that sent the page.
  @override
  final String sessionId;

  /// The root of [sessionId]'s family, where the page is surfaced. Equal to
  /// [sessionId] when that session is a root.
  @override
  final String rootSessionId;
  @override
  final PendingPage pageJson;
  @override
  final AgentPageStatus status;

  /// How the user settled the page, as JSON. Null while it is pending.
  @override
  final String? outcomeJson;
  @override
  final int createdAt;
  @override
  final int? settledAt;
  const AgentPageDto({
    required this.id,
    required this.sessionId,
    required this.rootSessionId,
    required this.pageJson,
    required this.status,
    this.outcomeJson,
    required this.createdAt,
    this.settledAt,
  });
  AgentPagesTableCompanion toCompanion(bool nullToAbsent) {
    return AgentPagesTableCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      rootSessionId: Value(rootSessionId),
      pageJson: Value(pageJson),
      status: Value(status),
      outcomeJson: outcomeJson == null && nullToAbsent ? const Value.absent() : Value(outcomeJson),
      createdAt: Value(createdAt),
      settledAt: settledAt == null && nullToAbsent ? const Value.absent() : Value(settledAt),
    );
  }

  factory AgentPageDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return AgentPageDto(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      rootSessionId: serializer.fromJson<String>(json['rootSessionId']),
      pageJson: serializer.fromJson<PendingPage>(json['pageJson']),
      status: $AgentPagesTableTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      outcomeJson: serializer.fromJson<String?>(json['outcomeJson']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      settledAt: serializer.fromJson<int?>(json['settledAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'rootSessionId': serializer.toJson<String>(rootSessionId),
      'pageJson': serializer.toJson<PendingPage>(pageJson),
      'status': serializer.toJson<String>(
        $AgentPagesTableTable.$converterstatus.toJson(status),
      ),
      'outcomeJson': serializer.toJson<String?>(outcomeJson),
      'createdAt': serializer.toJson<int>(createdAt),
      'settledAt': serializer.toJson<int?>(settledAt),
    };
  }

  AgentPageDto copyWith({
    String? id,
    String? sessionId,
    String? rootSessionId,
    PendingPage? pageJson,
    AgentPageStatus? status,
    Value<String?> outcomeJson = const Value.absent(),
    int? createdAt,
    Value<int?> settledAt = const Value.absent(),
  }) => AgentPageDto(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    rootSessionId: rootSessionId ?? this.rootSessionId,
    pageJson: pageJson ?? this.pageJson,
    status: status ?? this.status,
    outcomeJson: outcomeJson.present ? outcomeJson.value : this.outcomeJson,
    createdAt: createdAt ?? this.createdAt,
    settledAt: settledAt.present ? settledAt.value : this.settledAt,
  );
  AgentPageDto copyWithCompanion(AgentPagesTableCompanion data) {
    return AgentPageDto(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      rootSessionId: data.rootSessionId.present ? data.rootSessionId.value : this.rootSessionId,
      pageJson: data.pageJson.present ? data.pageJson.value : this.pageJson,
      status: data.status.present ? data.status.value : this.status,
      outcomeJson: data.outcomeJson.present ? data.outcomeJson.value : this.outcomeJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      settledAt: data.settledAt.present ? data.settledAt.value : this.settledAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('AgentPageDto(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('rootSessionId: $rootSessionId, ')
          ..write('pageJson: $pageJson, ')
          ..write('status: $status, ')
          ..write('outcomeJson: $outcomeJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('settledAt: $settledAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    rootSessionId,
    pageJson,
    status,
    outcomeJson,
    createdAt,
    settledAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is AgentPageDto &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.rootSessionId == this.rootSessionId &&
          other.pageJson == this.pageJson &&
          other.status == this.status &&
          other.outcomeJson == this.outcomeJson &&
          other.createdAt == this.createdAt &&
          other.settledAt == this.settledAt);
}

class AgentPagesTableCompanion extends UpdateCompanion<AgentPageDto> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> rootSessionId;
  final Value<PendingPage> pageJson;
  final Value<AgentPageStatus> status;
  final Value<String?> outcomeJson;
  final Value<int> createdAt;
  final Value<int?> settledAt;
  const AgentPagesTableCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.rootSessionId = const Value.absent(),
    this.pageJson = const Value.absent(),
    this.status = const Value.absent(),
    this.outcomeJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.settledAt = const Value.absent(),
  });
  AgentPagesTableCompanion.insert({
    required String id,
    required String sessionId,
    required String rootSessionId,
    required PendingPage pageJson,
    required AgentPageStatus status,
    this.outcomeJson = const Value.absent(),
    required int createdAt,
    this.settledAt = const Value.absent(),
  }) : id = Value(id),
       sessionId = Value(sessionId),
       rootSessionId = Value(rootSessionId),
       pageJson = Value(pageJson),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<AgentPageDto> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? rootSessionId,
    Expression<String>? pageJson,
    Expression<String>? status,
    Expression<String>? outcomeJson,
    Expression<int>? createdAt,
    Expression<int>? settledAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (rootSessionId != null) 'root_session_id': rootSessionId,
      if (pageJson != null) 'page_json': pageJson,
      if (status != null) 'status': status,
      if (outcomeJson != null) 'outcome_json': outcomeJson,
      if (createdAt != null) 'created_at': createdAt,
      if (settledAt != null) 'settled_at': settledAt,
    });
  }

  AgentPagesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? rootSessionId,
    Value<PendingPage>? pageJson,
    Value<AgentPageStatus>? status,
    Value<String?>? outcomeJson,
    Value<int>? createdAt,
    Value<int?>? settledAt,
  }) {
    return AgentPagesTableCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      rootSessionId: rootSessionId ?? this.rootSessionId,
      pageJson: pageJson ?? this.pageJson,
      status: status ?? this.status,
      outcomeJson: outcomeJson ?? this.outcomeJson,
      createdAt: createdAt ?? this.createdAt,
      settledAt: settledAt ?? this.settledAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (rootSessionId.present) {
      map['root_session_id'] = Variable<String>(rootSessionId.value);
    }
    if (pageJson.present) {
      map['page_json'] = Variable<String>(
        $AgentPagesTableTable.$converterpageJson.toSql(pageJson.value),
      );
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $AgentPagesTableTable.$converterstatus.toSql(status.value),
      );
    }
    if (outcomeJson.present) {
      map['outcome_json'] = Variable<String>(outcomeJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (settledAt.present) {
      map['settled_at'] = Variable<int>(settledAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('AgentPagesTableCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('rootSessionId: $rootSessionId, ')
          ..write('pageJson: $pageJson, ')
          ..write('status: $status, ')
          ..write('outcomeJson: $outcomeJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('settledAt: $settledAt')
          ..write(')'))
        .toString();
  }
}

mixin $SessionWakeUpsTableTableToColumns implements Insertable<SessionWakeUpDto> {
  String get id;

  /// The root session the wake-up is sent to.
  String get sessionId;
  String get label;
  String get prompt;

  /// The shell command run before the prompt is sent, if any.
  String? get command;

  /// Null exactly when [command] is.
  SessionWakeUpCommandApproval? get commandApproval;
  String get scheduleJson;

  /// UTC milliseconds.
  int get nextDueAt;

  /// UTC milliseconds.
  int get createdAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['session_id'] = Variable<String>(sessionId);
    map['label'] = Variable<String>(label);
    map['prompt'] = Variable<String>(prompt);
    if (!nullToAbsent || command != null) {
      map['command'] = Variable<String>(command);
    }
    if (!nullToAbsent || commandApproval != null) {
      map['command_approval'] = Variable<String>(
        $SessionWakeUpsTableTable.$convertercommandApprovaln.toSql(
          commandApproval,
        ),
      );
    }
    map['schedule_json'] = Variable<String>(scheduleJson);
    map['next_due_at'] = Variable<int>(nextDueAt);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }
}

class $SessionWakeUpsTableTable extends SessionWakeUpsTable
    with TableInfo<$SessionWakeUpsTableTable, SessionWakeUpDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SessionWakeUpsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _promptMeta = const VerificationMeta('prompt');
  @override
  late final GeneratedColumn<String> prompt = GeneratedColumn<String>(
    'prompt',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _commandMeta = const VerificationMeta(
    'command',
  );
  @override
  late final GeneratedColumn<String> command = GeneratedColumn<String>(
    'command',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SessionWakeUpCommandApproval?, String> commandApproval =
      GeneratedColumn<String>(
        'command_approval',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<SessionWakeUpCommandApproval?>(
        $SessionWakeUpsTableTable.$convertercommandApprovaln,
      );
  static const VerificationMeta _scheduleJsonMeta = const VerificationMeta(
    'scheduleJson',
  );
  @override
  late final GeneratedColumn<String> scheduleJson = GeneratedColumn<String>(
    'schedule_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _nextDueAtMeta = const VerificationMeta(
    'nextDueAt',
  );
  @override
  late final GeneratedColumn<int> nextDueAt = GeneratedColumn<int>(
    'next_due_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    sessionId,
    label,
    prompt,
    command,
    commandApproval,
    scheduleJson,
    nextDueAt,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'session_wake_ups';
  @override
  VerificationContext validateIntegrity(
    Insertable<SessionWakeUpDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    } else if (isInserting) {
      context.missing(_labelMeta);
    }
    if (data.containsKey('prompt')) {
      context.handle(
        _promptMeta,
        prompt.isAcceptableOrUnknown(data['prompt']!, _promptMeta),
      );
    } else if (isInserting) {
      context.missing(_promptMeta);
    }
    if (data.containsKey('command')) {
      context.handle(
        _commandMeta,
        command.isAcceptableOrUnknown(data['command']!, _commandMeta),
      );
    }
    if (data.containsKey('schedule_json')) {
      context.handle(
        _scheduleJsonMeta,
        scheduleJson.isAcceptableOrUnknown(
          data['schedule_json']!,
          _scheduleJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_scheduleJsonMeta);
    }
    if (data.containsKey('next_due_at')) {
      context.handle(
        _nextDueAtMeta,
        nextDueAt.isAcceptableOrUnknown(data['next_due_at']!, _nextDueAtMeta),
      );
    } else if (isInserting) {
      context.missing(_nextDueAtMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SessionWakeUpDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SessionWakeUpDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      )!,
      prompt: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt'],
      )!,
      command: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}command'],
      ),
      commandApproval: $SessionWakeUpsTableTable.$convertercommandApprovaln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}command_approval'],
        ),
      ),
      scheduleJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}schedule_json'],
      )!,
      nextDueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_due_at'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SessionWakeUpsTableTable createAlias(String alias) {
    return $SessionWakeUpsTableTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SessionWakeUpCommandApproval, String, String> $convertercommandApproval =
      const EnumNameConverter<SessionWakeUpCommandApproval>(
        SessionWakeUpCommandApproval.values,
      );
  static JsonTypeConverter2<SessionWakeUpCommandApproval?, String?, String?> $convertercommandApprovaln =
      JsonTypeConverter2.asNullable(
        $convertercommandApproval,
      );
  @override
  bool get withoutRowId => true;
}

class SessionWakeUpDto extends DataClass with $SessionWakeUpsTableTableToColumns {
  @override
  final String id;

  /// The root session the wake-up is sent to.
  @override
  final String sessionId;
  @override
  final String label;
  @override
  final String prompt;

  /// The shell command run before the prompt is sent, if any.
  @override
  final String? command;

  /// Null exactly when [command] is.
  @override
  final SessionWakeUpCommandApproval? commandApproval;
  @override
  final String scheduleJson;

  /// UTC milliseconds.
  @override
  final int nextDueAt;

  /// UTC milliseconds.
  @override
  final int createdAt;
  const SessionWakeUpDto({
    required this.id,
    required this.sessionId,
    required this.label,
    required this.prompt,
    this.command,
    this.commandApproval,
    required this.scheduleJson,
    required this.nextDueAt,
    required this.createdAt,
  });
  SessionWakeUpsTableCompanion toCompanion(bool nullToAbsent) {
    return SessionWakeUpsTableCompanion(
      id: Value(id),
      sessionId: Value(sessionId),
      label: Value(label),
      prompt: Value(prompt),
      command: command == null && nullToAbsent ? const Value.absent() : Value(command),
      commandApproval: commandApproval == null && nullToAbsent ? const Value.absent() : Value(commandApproval),
      scheduleJson: Value(scheduleJson),
      nextDueAt: Value(nextDueAt),
      createdAt: Value(createdAt),
    );
  }

  factory SessionWakeUpDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SessionWakeUpDto(
      id: serializer.fromJson<String>(json['id']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      label: serializer.fromJson<String>(json['label']),
      prompt: serializer.fromJson<String>(json['prompt']),
      command: serializer.fromJson<String?>(json['command']),
      commandApproval: $SessionWakeUpsTableTable.$convertercommandApprovaln.fromJson(
        serializer.fromJson<String?>(json['commandApproval']),
      ),
      scheduleJson: serializer.fromJson<String>(json['scheduleJson']),
      nextDueAt: serializer.fromJson<int>(json['nextDueAt']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'sessionId': serializer.toJson<String>(sessionId),
      'label': serializer.toJson<String>(label),
      'prompt': serializer.toJson<String>(prompt),
      'command': serializer.toJson<String?>(command),
      'commandApproval': serializer.toJson<String?>(
        $SessionWakeUpsTableTable.$convertercommandApprovaln.toJson(
          commandApproval,
        ),
      ),
      'scheduleJson': serializer.toJson<String>(scheduleJson),
      'nextDueAt': serializer.toJson<int>(nextDueAt),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  SessionWakeUpDto copyWith({
    String? id,
    String? sessionId,
    String? label,
    String? prompt,
    Value<String?> command = const Value.absent(),
    Value<SessionWakeUpCommandApproval?> commandApproval = const Value.absent(),
    String? scheduleJson,
    int? nextDueAt,
    int? createdAt,
  }) => SessionWakeUpDto(
    id: id ?? this.id,
    sessionId: sessionId ?? this.sessionId,
    label: label ?? this.label,
    prompt: prompt ?? this.prompt,
    command: command.present ? command.value : this.command,
    commandApproval: commandApproval.present ? commandApproval.value : this.commandApproval,
    scheduleJson: scheduleJson ?? this.scheduleJson,
    nextDueAt: nextDueAt ?? this.nextDueAt,
    createdAt: createdAt ?? this.createdAt,
  );
  SessionWakeUpDto copyWithCompanion(SessionWakeUpsTableCompanion data) {
    return SessionWakeUpDto(
      id: data.id.present ? data.id.value : this.id,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      label: data.label.present ? data.label.value : this.label,
      prompt: data.prompt.present ? data.prompt.value : this.prompt,
      command: data.command.present ? data.command.value : this.command,
      commandApproval: data.commandApproval.present ? data.commandApproval.value : this.commandApproval,
      scheduleJson: data.scheduleJson.present ? data.scheduleJson.value : this.scheduleJson,
      nextDueAt: data.nextDueAt.present ? data.nextDueAt.value : this.nextDueAt,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SessionWakeUpDto(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('label: $label, ')
          ..write('prompt: $prompt, ')
          ..write('command: $command, ')
          ..write('commandApproval: $commandApproval, ')
          ..write('scheduleJson: $scheduleJson, ')
          ..write('nextDueAt: $nextDueAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    sessionId,
    label,
    prompt,
    command,
    commandApproval,
    scheduleJson,
    nextDueAt,
    createdAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SessionWakeUpDto &&
          other.id == this.id &&
          other.sessionId == this.sessionId &&
          other.label == this.label &&
          other.prompt == this.prompt &&
          other.command == this.command &&
          other.commandApproval == this.commandApproval &&
          other.scheduleJson == this.scheduleJson &&
          other.nextDueAt == this.nextDueAt &&
          other.createdAt == this.createdAt);
}

class SessionWakeUpsTableCompanion extends UpdateCompanion<SessionWakeUpDto> {
  final Value<String> id;
  final Value<String> sessionId;
  final Value<String> label;
  final Value<String> prompt;
  final Value<String?> command;
  final Value<SessionWakeUpCommandApproval?> commandApproval;
  final Value<String> scheduleJson;
  final Value<int> nextDueAt;
  final Value<int> createdAt;
  const SessionWakeUpsTableCompanion({
    this.id = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.label = const Value.absent(),
    this.prompt = const Value.absent(),
    this.command = const Value.absent(),
    this.commandApproval = const Value.absent(),
    this.scheduleJson = const Value.absent(),
    this.nextDueAt = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SessionWakeUpsTableCompanion.insert({
    required String id,
    required String sessionId,
    required String label,
    required String prompt,
    this.command = const Value.absent(),
    this.commandApproval = const Value.absent(),
    required String scheduleJson,
    required int nextDueAt,
    required int createdAt,
  }) : id = Value(id),
       sessionId = Value(sessionId),
       label = Value(label),
       prompt = Value(prompt),
       scheduleJson = Value(scheduleJson),
       nextDueAt = Value(nextDueAt),
       createdAt = Value(createdAt);
  static Insertable<SessionWakeUpDto> custom({
    Expression<String>? id,
    Expression<String>? sessionId,
    Expression<String>? label,
    Expression<String>? prompt,
    Expression<String>? command,
    Expression<String>? commandApproval,
    Expression<String>? scheduleJson,
    Expression<int>? nextDueAt,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (sessionId != null) 'session_id': sessionId,
      if (label != null) 'label': label,
      if (prompt != null) 'prompt': prompt,
      if (command != null) 'command': command,
      if (commandApproval != null) 'command_approval': commandApproval,
      if (scheduleJson != null) 'schedule_json': scheduleJson,
      if (nextDueAt != null) 'next_due_at': nextDueAt,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SessionWakeUpsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? sessionId,
    Value<String>? label,
    Value<String>? prompt,
    Value<String?>? command,
    Value<SessionWakeUpCommandApproval?>? commandApproval,
    Value<String>? scheduleJson,
    Value<int>? nextDueAt,
    Value<int>? createdAt,
  }) {
    return SessionWakeUpsTableCompanion(
      id: id ?? this.id,
      sessionId: sessionId ?? this.sessionId,
      label: label ?? this.label,
      prompt: prompt ?? this.prompt,
      command: command ?? this.command,
      commandApproval: commandApproval ?? this.commandApproval,
      scheduleJson: scheduleJson ?? this.scheduleJson,
      nextDueAt: nextDueAt ?? this.nextDueAt,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (prompt.present) {
      map['prompt'] = Variable<String>(prompt.value);
    }
    if (command.present) {
      map['command'] = Variable<String>(command.value);
    }
    if (commandApproval.present) {
      map['command_approval'] = Variable<String>(
        $SessionWakeUpsTableTable.$convertercommandApprovaln.toSql(
          commandApproval.value,
        ),
      );
    }
    if (scheduleJson.present) {
      map['schedule_json'] = Variable<String>(scheduleJson.value);
    }
    if (nextDueAt.present) {
      map['next_due_at'] = Variable<int>(nextDueAt.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SessionWakeUpsTableCompanion(')
          ..write('id: $id, ')
          ..write('sessionId: $sessionId, ')
          ..write('label: $label, ')
          ..write('prompt: $prompt, ')
          ..write('command: $command, ')
          ..write('commandApproval: $commandApproval, ')
          ..write('scheduleJson: $scheduleJson, ')
          ..write('nextDueAt: $nextDueAt, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

mixin $SesoriToolSessionRecordsTableTableToColumns implements Insertable<SesoriToolSessionRecordDto> {
  String get groupId;
  String get sessionId;
  String get recordKey;

  /// A JSON object in the group's own format.
  String get valueJson;

  /// UTC milliseconds.
  int get updatedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['group_id'] = Variable<String>(groupId);
    map['session_id'] = Variable<String>(sessionId);
    map['record_key'] = Variable<String>(recordKey);
    map['value_json'] = Variable<String>(valueJson);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }
}

class $SesoriToolSessionRecordsTableTable extends SesoriToolSessionRecordsTable
    with TableInfo<$SesoriToolSessionRecordsTableTable, SesoriToolSessionRecordDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesoriToolSessionRecordsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _recordKeyMeta = const VerificationMeta(
    'recordKey',
  );
  @override
  late final GeneratedColumn<String> recordKey = GeneratedColumn<String>(
    'record_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueJsonMeta = const VerificationMeta(
    'valueJson',
  );
  @override
  late final GeneratedColumn<String> valueJson = GeneratedColumn<String>(
    'value_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    groupId,
    sessionId,
    recordKey,
    valueJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesori_tool_session_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesoriToolSessionRecordDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('record_key')) {
      context.handle(
        _recordKeyMeta,
        recordKey.isAcceptableOrUnknown(data['record_key']!, _recordKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_recordKeyMeta);
    }
    if (data.containsKey('value_json')) {
      context.handle(
        _valueJsonMeta,
        valueJson.isAcceptableOrUnknown(data['value_json']!, _valueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_valueJsonMeta);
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
  Set<GeneratedColumn> get $primaryKey => {groupId, sessionId, recordKey};
  @override
  SesoriToolSessionRecordDto map(
    Map<String, dynamic> data, {
    String? tablePrefix,
  }) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesoriToolSessionRecordDto(
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      recordKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_key'],
      )!,
      valueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SesoriToolSessionRecordsTableTable createAlias(String alias) {
    return $SesoriToolSessionRecordsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SesoriToolSessionRecordDto extends DataClass with $SesoriToolSessionRecordsTableTableToColumns {
  @override
  final String groupId;
  @override
  final String sessionId;
  @override
  final String recordKey;

  /// A JSON object in the group's own format.
  @override
  final String valueJson;

  /// UTC milliseconds.
  @override
  final int updatedAt;
  const SesoriToolSessionRecordDto({
    required this.groupId,
    required this.sessionId,
    required this.recordKey,
    required this.valueJson,
    required this.updatedAt,
  });
  SesoriToolSessionRecordsTableCompanion toCompanion(bool nullToAbsent) {
    return SesoriToolSessionRecordsTableCompanion(
      groupId: Value(groupId),
      sessionId: Value(sessionId),
      recordKey: Value(recordKey),
      valueJson: Value(valueJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory SesoriToolSessionRecordDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesoriToolSessionRecordDto(
      groupId: serializer.fromJson<String>(json['groupId']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      recordKey: serializer.fromJson<String>(json['recordKey']),
      valueJson: serializer.fromJson<String>(json['valueJson']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'groupId': serializer.toJson<String>(groupId),
      'sessionId': serializer.toJson<String>(sessionId),
      'recordKey': serializer.toJson<String>(recordKey),
      'valueJson': serializer.toJson<String>(valueJson),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  SesoriToolSessionRecordDto copyWith({
    String? groupId,
    String? sessionId,
    String? recordKey,
    String? valueJson,
    int? updatedAt,
  }) => SesoriToolSessionRecordDto(
    groupId: groupId ?? this.groupId,
    sessionId: sessionId ?? this.sessionId,
    recordKey: recordKey ?? this.recordKey,
    valueJson: valueJson ?? this.valueJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SesoriToolSessionRecordDto copyWithCompanion(
    SesoriToolSessionRecordsTableCompanion data,
  ) {
    return SesoriToolSessionRecordDto(
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      recordKey: data.recordKey.present ? data.recordKey.value : this.recordKey,
      valueJson: data.valueJson.present ? data.valueJson.value : this.valueJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesoriToolSessionRecordDto(')
          ..write('groupId: $groupId, ')
          ..write('sessionId: $sessionId, ')
          ..write('recordKey: $recordKey, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(groupId, sessionId, recordKey, valueJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesoriToolSessionRecordDto &&
          other.groupId == this.groupId &&
          other.sessionId == this.sessionId &&
          other.recordKey == this.recordKey &&
          other.valueJson == this.valueJson &&
          other.updatedAt == this.updatedAt);
}

class SesoriToolSessionRecordsTableCompanion extends UpdateCompanion<SesoriToolSessionRecordDto> {
  final Value<String> groupId;
  final Value<String> sessionId;
  final Value<String> recordKey;
  final Value<String> valueJson;
  final Value<int> updatedAt;
  const SesoriToolSessionRecordsTableCompanion({
    this.groupId = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.recordKey = const Value.absent(),
    this.valueJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  SesoriToolSessionRecordsTableCompanion.insert({
    required String groupId,
    required String sessionId,
    required String recordKey,
    required String valueJson,
    required int updatedAt,
  }) : groupId = Value(groupId),
       sessionId = Value(sessionId),
       recordKey = Value(recordKey),
       valueJson = Value(valueJson),
       updatedAt = Value(updatedAt);
  static Insertable<SesoriToolSessionRecordDto> custom({
    Expression<String>? groupId,
    Expression<String>? sessionId,
    Expression<String>? recordKey,
    Expression<String>? valueJson,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (groupId != null) 'group_id': groupId,
      if (sessionId != null) 'session_id': sessionId,
      if (recordKey != null) 'record_key': recordKey,
      if (valueJson != null) 'value_json': valueJson,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  SesoriToolSessionRecordsTableCompanion copyWith({
    Value<String>? groupId,
    Value<String>? sessionId,
    Value<String>? recordKey,
    Value<String>? valueJson,
    Value<int>? updatedAt,
  }) {
    return SesoriToolSessionRecordsTableCompanion(
      groupId: groupId ?? this.groupId,
      sessionId: sessionId ?? this.sessionId,
      recordKey: recordKey ?? this.recordKey,
      valueJson: valueJson ?? this.valueJson,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (recordKey.present) {
      map['record_key'] = Variable<String>(recordKey.value);
    }
    if (valueJson.present) {
      map['value_json'] = Variable<String>(valueJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesoriToolSessionRecordsTableCompanion(')
          ..write('groupId: $groupId, ')
          ..write('sessionId: $sessionId, ')
          ..write('recordKey: $recordKey, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SesoriToolRecordsTableTableToColumns implements Insertable<SesoriToolRecordDto> {
  String get groupId;
  String get recordKey;

  /// A JSON object in the group's own format.
  String get valueJson;

  /// UTC milliseconds.
  int get updatedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['group_id'] = Variable<String>(groupId);
    map['record_key'] = Variable<String>(recordKey);
    map['value_json'] = Variable<String>(valueJson);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }
}

class $SesoriToolRecordsTableTable extends SesoriToolRecordsTable
    with TableInfo<$SesoriToolRecordsTableTable, SesoriToolRecordDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesoriToolRecordsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _groupIdMeta = const VerificationMeta(
    'groupId',
  );
  @override
  late final GeneratedColumn<String> groupId = GeneratedColumn<String>(
    'group_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _recordKeyMeta = const VerificationMeta(
    'recordKey',
  );
  @override
  late final GeneratedColumn<String> recordKey = GeneratedColumn<String>(
    'record_key',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _valueJsonMeta = const VerificationMeta(
    'valueJson',
  );
  @override
  late final GeneratedColumn<String> valueJson = GeneratedColumn<String>(
    'value_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    groupId,
    recordKey,
    valueJson,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesori_tool_records';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesoriToolRecordDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('group_id')) {
      context.handle(
        _groupIdMeta,
        groupId.isAcceptableOrUnknown(data['group_id']!, _groupIdMeta),
      );
    } else if (isInserting) {
      context.missing(_groupIdMeta);
    }
    if (data.containsKey('record_key')) {
      context.handle(
        _recordKeyMeta,
        recordKey.isAcceptableOrUnknown(data['record_key']!, _recordKeyMeta),
      );
    } else if (isInserting) {
      context.missing(_recordKeyMeta);
    }
    if (data.containsKey('value_json')) {
      context.handle(
        _valueJsonMeta,
        valueJson.isAcceptableOrUnknown(data['value_json']!, _valueJsonMeta),
      );
    } else if (isInserting) {
      context.missing(_valueJsonMeta);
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
  Set<GeneratedColumn> get $primaryKey => {groupId, recordKey};
  @override
  SesoriToolRecordDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesoriToolRecordDto(
      groupId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}group_id'],
      )!,
      recordKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}record_key'],
      )!,
      valueJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}value_json'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SesoriToolRecordsTableTable createAlias(String alias) {
    return $SesoriToolRecordsTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SesoriToolRecordDto extends DataClass with $SesoriToolRecordsTableTableToColumns {
  @override
  final String groupId;
  @override
  final String recordKey;

  /// A JSON object in the group's own format.
  @override
  final String valueJson;

  /// UTC milliseconds.
  @override
  final int updatedAt;
  const SesoriToolRecordDto({
    required this.groupId,
    required this.recordKey,
    required this.valueJson,
    required this.updatedAt,
  });
  SesoriToolRecordsTableCompanion toCompanion(bool nullToAbsent) {
    return SesoriToolRecordsTableCompanion(
      groupId: Value(groupId),
      recordKey: Value(recordKey),
      valueJson: Value(valueJson),
      updatedAt: Value(updatedAt),
    );
  }

  factory SesoriToolRecordDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesoriToolRecordDto(
      groupId: serializer.fromJson<String>(json['groupId']),
      recordKey: serializer.fromJson<String>(json['recordKey']),
      valueJson: serializer.fromJson<String>(json['valueJson']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'groupId': serializer.toJson<String>(groupId),
      'recordKey': serializer.toJson<String>(recordKey),
      'valueJson': serializer.toJson<String>(valueJson),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  SesoriToolRecordDto copyWith({
    String? groupId,
    String? recordKey,
    String? valueJson,
    int? updatedAt,
  }) => SesoriToolRecordDto(
    groupId: groupId ?? this.groupId,
    recordKey: recordKey ?? this.recordKey,
    valueJson: valueJson ?? this.valueJson,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SesoriToolRecordDto copyWithCompanion(SesoriToolRecordsTableCompanion data) {
    return SesoriToolRecordDto(
      groupId: data.groupId.present ? data.groupId.value : this.groupId,
      recordKey: data.recordKey.present ? data.recordKey.value : this.recordKey,
      valueJson: data.valueJson.present ? data.valueJson.value : this.valueJson,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesoriToolRecordDto(')
          ..write('groupId: $groupId, ')
          ..write('recordKey: $recordKey, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(groupId, recordKey, valueJson, updatedAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesoriToolRecordDto &&
          other.groupId == this.groupId &&
          other.recordKey == this.recordKey &&
          other.valueJson == this.valueJson &&
          other.updatedAt == this.updatedAt);
}

class SesoriToolRecordsTableCompanion extends UpdateCompanion<SesoriToolRecordDto> {
  final Value<String> groupId;
  final Value<String> recordKey;
  final Value<String> valueJson;
  final Value<int> updatedAt;
  const SesoriToolRecordsTableCompanion({
    this.groupId = const Value.absent(),
    this.recordKey = const Value.absent(),
    this.valueJson = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  SesoriToolRecordsTableCompanion.insert({
    required String groupId,
    required String recordKey,
    required String valueJson,
    required int updatedAt,
  }) : groupId = Value(groupId),
       recordKey = Value(recordKey),
       valueJson = Value(valueJson),
       updatedAt = Value(updatedAt);
  static Insertable<SesoriToolRecordDto> custom({
    Expression<String>? groupId,
    Expression<String>? recordKey,
    Expression<String>? valueJson,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (groupId != null) 'group_id': groupId,
      if (recordKey != null) 'record_key': recordKey,
      if (valueJson != null) 'value_json': valueJson,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  SesoriToolRecordsTableCompanion copyWith({
    Value<String>? groupId,
    Value<String>? recordKey,
    Value<String>? valueJson,
    Value<int>? updatedAt,
  }) {
    return SesoriToolRecordsTableCompanion(
      groupId: groupId ?? this.groupId,
      recordKey: recordKey ?? this.recordKey,
      valueJson: valueJson ?? this.valueJson,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (groupId.present) {
      map['group_id'] = Variable<String>(groupId.value);
    }
    if (recordKey.present) {
      map['record_key'] = Variable<String>(recordKey.value);
    }
    if (valueJson.present) {
      map['value_json'] = Variable<String>(valueJson.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesoriToolRecordsTableCompanion(')
          ..write('groupId: $groupId, ')
          ..write('recordKey: $recordKey, ')
          ..write('valueJson: $valueJson, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SesoriProfilesTableTableToColumns implements Insertable<SesoriProfileDto> {
  String get id;
  String get name;

  /// The harness the profile's orchestrator runs on, so a lost orchestrator
  /// can be recreated on the same one.
  String get orchestratorPluginId;

  /// The account of that harness the orchestrator runs on, so a recreated
  /// one stays on it; null for the computer's own login, as after that
  /// account is removed.
  String? get orchestratorAccountId;

  /// UTC milliseconds.
  int get createdAt;

  /// UTC milliseconds; null while the profile is in use.
  int? get archivedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['name'] = Variable<String>(name);
    map['orchestrator_plugin_id'] = Variable<String>(orchestratorPluginId);
    if (!nullToAbsent || orchestratorAccountId != null) {
      map['orchestrator_account_id'] = Variable<String>(orchestratorAccountId);
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || archivedAt != null) {
      map['archived_at'] = Variable<int>(archivedAt);
    }
    return map;
  }
}

class $SesoriProfilesTableTable extends SesoriProfilesTable
    with TableInfo<$SesoriProfilesTableTable, SesoriProfileDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesoriProfilesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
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
  static const VerificationMeta _orchestratorPluginIdMeta = const VerificationMeta('orchestratorPluginId');
  @override
  late final GeneratedColumn<String> orchestratorPluginId = GeneratedColumn<String>(
    'orchestrator_plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _orchestratorAccountIdMeta = const VerificationMeta('orchestratorAccountId');
  @override
  late final GeneratedColumn<String> orchestratorAccountId = GeneratedColumn<String>(
    'orchestrator_account_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES harness_accounts (id) ON DELETE SET NULL',
    ),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _archivedAtMeta = const VerificationMeta(
    'archivedAt',
  );
  @override
  late final GeneratedColumn<int> archivedAt = GeneratedColumn<int>(
    'archived_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    name,
    orchestratorPluginId,
    orchestratorAccountId,
    createdAt,
    archivedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesori_profiles';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesoriProfileDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('orchestrator_plugin_id')) {
      context.handle(
        _orchestratorPluginIdMeta,
        orchestratorPluginId.isAcceptableOrUnknown(
          data['orchestrator_plugin_id']!,
          _orchestratorPluginIdMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_orchestratorPluginIdMeta);
    }
    if (data.containsKey('orchestrator_account_id')) {
      context.handle(
        _orchestratorAccountIdMeta,
        orchestratorAccountId.isAcceptableOrUnknown(
          data['orchestrator_account_id']!,
          _orchestratorAccountIdMeta,
        ),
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
    if (data.containsKey('archived_at')) {
      context.handle(
        _archivedAtMeta,
        archivedAt.isAcceptableOrUnknown(data['archived_at']!, _archivedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SesoriProfileDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesoriProfileDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      orchestratorPluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}orchestrator_plugin_id'],
      )!,
      orchestratorAccountId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}orchestrator_account_id'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      archivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}archived_at'],
      ),
    );
  }

  @override
  $SesoriProfilesTableTable createAlias(String alias) {
    return $SesoriProfilesTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SesoriProfileDto extends DataClass with $SesoriProfilesTableTableToColumns {
  @override
  final String id;
  @override
  final String name;

  /// The harness the profile's orchestrator runs on, so a lost orchestrator
  /// can be recreated on the same one.
  @override
  final String orchestratorPluginId;

  /// The account of that harness the orchestrator runs on, so a recreated
  /// one stays on it; null for the computer's own login, as after that
  /// account is removed.
  @override
  final String? orchestratorAccountId;

  /// UTC milliseconds.
  @override
  final int createdAt;

  /// UTC milliseconds; null while the profile is in use.
  @override
  final int? archivedAt;
  const SesoriProfileDto({
    required this.id,
    required this.name,
    required this.orchestratorPluginId,
    this.orchestratorAccountId,
    required this.createdAt,
    this.archivedAt,
  });
  SesoriProfilesTableCompanion toCompanion(bool nullToAbsent) {
    return SesoriProfilesTableCompanion(
      id: Value(id),
      name: Value(name),
      orchestratorPluginId: Value(orchestratorPluginId),
      orchestratorAccountId: orchestratorAccountId == null && nullToAbsent
          ? const Value.absent()
          : Value(orchestratorAccountId),
      createdAt: Value(createdAt),
      archivedAt: archivedAt == null && nullToAbsent ? const Value.absent() : Value(archivedAt),
    );
  }

  factory SesoriProfileDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesoriProfileDto(
      id: serializer.fromJson<String>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      orchestratorPluginId: serializer.fromJson<String>(
        json['orchestratorPluginId'],
      ),
      orchestratorAccountId: serializer.fromJson<String?>(
        json['orchestratorAccountId'],
      ),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      archivedAt: serializer.fromJson<int?>(json['archivedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'name': serializer.toJson<String>(name),
      'orchestratorPluginId': serializer.toJson<String>(orchestratorPluginId),
      'orchestratorAccountId': serializer.toJson<String?>(
        orchestratorAccountId,
      ),
      'createdAt': serializer.toJson<int>(createdAt),
      'archivedAt': serializer.toJson<int?>(archivedAt),
    };
  }

  SesoriProfileDto copyWith({
    String? id,
    String? name,
    String? orchestratorPluginId,
    Value<String?> orchestratorAccountId = const Value.absent(),
    int? createdAt,
    Value<int?> archivedAt = const Value.absent(),
  }) => SesoriProfileDto(
    id: id ?? this.id,
    name: name ?? this.name,
    orchestratorPluginId: orchestratorPluginId ?? this.orchestratorPluginId,
    orchestratorAccountId: orchestratorAccountId.present ? orchestratorAccountId.value : this.orchestratorAccountId,
    createdAt: createdAt ?? this.createdAt,
    archivedAt: archivedAt.present ? archivedAt.value : this.archivedAt,
  );
  SesoriProfileDto copyWithCompanion(SesoriProfilesTableCompanion data) {
    return SesoriProfileDto(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      orchestratorPluginId: data.orchestratorPluginId.present
          ? data.orchestratorPluginId.value
          : this.orchestratorPluginId,
      orchestratorAccountId: data.orchestratorAccountId.present
          ? data.orchestratorAccountId.value
          : this.orchestratorAccountId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      archivedAt: data.archivedAt.present ? data.archivedAt.value : this.archivedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesoriProfileDto(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('orchestratorPluginId: $orchestratorPluginId, ')
          ..write('orchestratorAccountId: $orchestratorAccountId, ')
          ..write('createdAt: $createdAt, ')
          ..write('archivedAt: $archivedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    name,
    orchestratorPluginId,
    orchestratorAccountId,
    createdAt,
    archivedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesoriProfileDto &&
          other.id == this.id &&
          other.name == this.name &&
          other.orchestratorPluginId == this.orchestratorPluginId &&
          other.orchestratorAccountId == this.orchestratorAccountId &&
          other.createdAt == this.createdAt &&
          other.archivedAt == this.archivedAt);
}

class SesoriProfilesTableCompanion extends UpdateCompanion<SesoriProfileDto> {
  final Value<String> id;
  final Value<String> name;
  final Value<String> orchestratorPluginId;
  final Value<String?> orchestratorAccountId;
  final Value<int> createdAt;
  final Value<int?> archivedAt;
  const SesoriProfilesTableCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.orchestratorPluginId = const Value.absent(),
    this.orchestratorAccountId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.archivedAt = const Value.absent(),
  });
  SesoriProfilesTableCompanion.insert({
    required String id,
    required String name,
    required String orchestratorPluginId,
    this.orchestratorAccountId = const Value.absent(),
    required int createdAt,
    this.archivedAt = const Value.absent(),
  }) : id = Value(id),
       name = Value(name),
       orchestratorPluginId = Value(orchestratorPluginId),
       createdAt = Value(createdAt);
  static Insertable<SesoriProfileDto> custom({
    Expression<String>? id,
    Expression<String>? name,
    Expression<String>? orchestratorPluginId,
    Expression<String>? orchestratorAccountId,
    Expression<int>? createdAt,
    Expression<int>? archivedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (orchestratorPluginId != null) 'orchestrator_plugin_id': orchestratorPluginId,
      if (orchestratorAccountId != null) 'orchestrator_account_id': orchestratorAccountId,
      if (createdAt != null) 'created_at': createdAt,
      if (archivedAt != null) 'archived_at': archivedAt,
    });
  }

  SesoriProfilesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? name,
    Value<String>? orchestratorPluginId,
    Value<String?>? orchestratorAccountId,
    Value<int>? createdAt,
    Value<int?>? archivedAt,
  }) {
    return SesoriProfilesTableCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      orchestratorPluginId: orchestratorPluginId ?? this.orchestratorPluginId,
      orchestratorAccountId: orchestratorAccountId ?? this.orchestratorAccountId,
      createdAt: createdAt ?? this.createdAt,
      archivedAt: archivedAt ?? this.archivedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (orchestratorPluginId.present) {
      map['orchestrator_plugin_id'] = Variable<String>(
        orchestratorPluginId.value,
      );
    }
    if (orchestratorAccountId.present) {
      map['orchestrator_account_id'] = Variable<String>(
        orchestratorAccountId.value,
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (archivedAt.present) {
      map['archived_at'] = Variable<int>(archivedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesoriProfilesTableCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('orchestratorPluginId: $orchestratorPluginId, ')
          ..write('orchestratorAccountId: $orchestratorAccountId, ')
          ..write('createdAt: $createdAt, ')
          ..write('archivedAt: $archivedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SesoriAgentsTableTableToColumns implements Insertable<SesoriAgentDto> {
  String get id;
  String get profileId;
  SesoriAgentKind get kind;
  String get name;

  /// A short tag the orchestrator gives the agent, if any.
  String? get label;
  String get sessionId;

  /// The harness the session runs on.
  String get pluginId;

  /// Which of the agent's sessions [sessionId] is: 1 for its first, one more
  /// on each move, so a newer session always has the higher number.
  int get sessionNumber;

  /// UTC milliseconds; set exactly when [pauseReason] is.
  int? get pausedAt;
  String? get pauseReason;

  /// Who paused the agent; set with every pause. A column check, since a
  /// migration can add one with the column: it can only keep the column empty
  /// while the agent runs, because rows paused before it existed get theirs
  /// right after it is added.
  SesoriAgentPauserKind? get pausedBy;

  /// UTC milliseconds.
  int get createdAt;

  /// The opening notice the agent has not been sent yet; null once it was
  /// sent, and always for an orchestrator. A column check, since a migration
  /// can add one with the column.
  SesoriOpeningNoticeKind? get pendingOpeningNotice;

  /// UTC milliseconds when Sesori was told that the agent can't be reached;
  /// null until then, and again once a notice reached the agent or it moved to
  /// another session.
  int? get unreachableToldAt;

  /// UTC milliseconds of the agent's retirement; null while it is on the
  /// roster, and always for an orchestrator. A column check, as above.
  int? get retiredAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['profile_id'] = Variable<String>(profileId);
    {
      map['kind'] = Variable<String>(
        $SesoriAgentsTableTable.$converterkind.toSql(kind),
      );
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || label != null) {
      map['label'] = Variable<String>(label);
    }
    map['session_id'] = Variable<String>(sessionId);
    map['plugin_id'] = Variable<String>(pluginId);
    map['session_number'] = Variable<int>(sessionNumber);
    if (!nullToAbsent || pausedAt != null) {
      map['paused_at'] = Variable<int>(pausedAt);
    }
    if (!nullToAbsent || pauseReason != null) {
      map['pause_reason'] = Variable<String>(pauseReason);
    }
    if (!nullToAbsent || pausedBy != null) {
      map['paused_by'] = Variable<String>(
        $SesoriAgentsTableTable.$converterpausedByn.toSql(pausedBy),
      );
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || pendingOpeningNotice != null) {
      map['pending_opening_notice'] = Variable<String>(
        $SesoriAgentsTableTable.$converterpendingOpeningNoticen.toSql(
          pendingOpeningNotice,
        ),
      );
    }
    if (!nullToAbsent || unreachableToldAt != null) {
      map['unreachable_told_at'] = Variable<int>(unreachableToldAt);
    }
    if (!nullToAbsent || retiredAt != null) {
      map['retired_at'] = Variable<int>(retiredAt);
    }
    return map;
  }
}

class $SesoriAgentsTableTable extends SesoriAgentsTable with TableInfo<$SesoriAgentsTableTable, SesoriAgentDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesoriAgentsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesori_profiles (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriAgentKind, String> kind = GeneratedColumn<String>(
    'kind',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  ).withConverter<SesoriAgentKind>($SesoriAgentsTableTable.$converterkind);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _labelMeta = const VerificationMeta('label');
  @override
  late final GeneratedColumn<String> label = GeneratedColumn<String>(
    'label',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _pluginIdMeta = const VerificationMeta(
    'pluginId',
  );
  @override
  late final GeneratedColumn<String> pluginId = GeneratedColumn<String>(
    'plugin_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _sessionNumberMeta = const VerificationMeta(
    'sessionNumber',
  );
  @override
  late final GeneratedColumn<int> sessionNumber = GeneratedColumn<int>(
    'session_number',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(1),
  );
  static const VerificationMeta _pausedAtMeta = const VerificationMeta(
    'pausedAt',
  );
  @override
  late final GeneratedColumn<int> pausedAt = GeneratedColumn<int>(
    'paused_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _pauseReasonMeta = const VerificationMeta(
    'pauseReason',
  );
  @override
  late final GeneratedColumn<String> pauseReason = GeneratedColumn<String>(
    'pause_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriAgentPauserKind?, String> pausedBy =
      GeneratedColumn<String>(
        'paused_by',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NULL CHECK (paused_by IS NULL OR paused_at IS NOT NULL)',
      ).withConverter<SesoriAgentPauserKind?>(
        $SesoriAgentsTableTable.$converterpausedByn,
      );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriOpeningNoticeKind?, String> pendingOpeningNotice =
      GeneratedColumn<String>(
        'pending_opening_notice',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
        $customConstraints: 'NULL CHECK (pending_opening_notice IS NULL OR kind = \'agent\')',
      ).withConverter<SesoriOpeningNoticeKind?>(
        $SesoriAgentsTableTable.$converterpendingOpeningNoticen,
      );
  static const VerificationMeta _unreachableToldAtMeta = const VerificationMeta(
    'unreachableToldAt',
  );
  @override
  late final GeneratedColumn<int> unreachableToldAt = GeneratedColumn<int>(
    'unreachable_told_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _retiredAtMeta = const VerificationMeta(
    'retiredAt',
  );
  @override
  late final GeneratedColumn<int> retiredAt = GeneratedColumn<int>(
    'retired_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    $customConstraints: 'NULL CHECK (retired_at IS NULL OR kind = \'agent\')',
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    profileId,
    kind,
    name,
    label,
    sessionId,
    pluginId,
    sessionNumber,
    pausedAt,
    pauseReason,
    pausedBy,
    createdAt,
    pendingOpeningNotice,
    unreachableToldAt,
    retiredAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesori_agents';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesoriAgentDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('label')) {
      context.handle(
        _labelMeta,
        label.isAcceptableOrUnknown(data['label']!, _labelMeta),
      );
    }
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('plugin_id')) {
      context.handle(
        _pluginIdMeta,
        pluginId.isAcceptableOrUnknown(data['plugin_id']!, _pluginIdMeta),
      );
    } else if (isInserting) {
      context.missing(_pluginIdMeta);
    }
    if (data.containsKey('session_number')) {
      context.handle(
        _sessionNumberMeta,
        sessionNumber.isAcceptableOrUnknown(
          data['session_number']!,
          _sessionNumberMeta,
        ),
      );
    }
    if (data.containsKey('paused_at')) {
      context.handle(
        _pausedAtMeta,
        pausedAt.isAcceptableOrUnknown(data['paused_at']!, _pausedAtMeta),
      );
    }
    if (data.containsKey('pause_reason')) {
      context.handle(
        _pauseReasonMeta,
        pauseReason.isAcceptableOrUnknown(
          data['pause_reason']!,
          _pauseReasonMeta,
        ),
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
    if (data.containsKey('unreachable_told_at')) {
      context.handle(
        _unreachableToldAtMeta,
        unreachableToldAt.isAcceptableOrUnknown(
          data['unreachable_told_at']!,
          _unreachableToldAtMeta,
        ),
      );
    }
    if (data.containsKey('retired_at')) {
      context.handle(
        _retiredAtMeta,
        retiredAt.isAcceptableOrUnknown(data['retired_at']!, _retiredAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SesoriAgentDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesoriAgentDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      kind: $SesoriAgentsTableTable.$converterkind.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}kind'],
        )!,
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      label: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}label'],
      ),
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      pluginId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}plugin_id'],
      )!,
      sessionNumber: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}session_number'],
      )!,
      pausedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}paused_at'],
      ),
      pauseReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}pause_reason'],
      ),
      pausedBy: $SesoriAgentsTableTable.$converterpausedByn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}paused_by'],
        ),
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      pendingOpeningNotice: $SesoriAgentsTableTable.$converterpendingOpeningNoticen.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}pending_opening_notice'],
        ),
      ),
      unreachableToldAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}unreachable_told_at'],
      ),
      retiredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}retired_at'],
      ),
    );
  }

  @override
  $SesoriAgentsTableTable createAlias(String alias) {
    return $SesoriAgentsTableTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SesoriAgentKind, String, String> $converterkind = const EnumNameConverter<SesoriAgentKind>(
    SesoriAgentKind.values,
  );
  static JsonTypeConverter2<SesoriAgentPauserKind, String, String> $converterpausedBy =
      const EnumNameConverter<SesoriAgentPauserKind>(
        SesoriAgentPauserKind.values,
      );
  static JsonTypeConverter2<SesoriAgentPauserKind?, String?, String?> $converterpausedByn =
      JsonTypeConverter2.asNullable($converterpausedBy);
  static JsonTypeConverter2<SesoriOpeningNoticeKind, String, String> $converterpendingOpeningNotice =
      const EnumNameConverter<SesoriOpeningNoticeKind>(
        SesoriOpeningNoticeKind.values,
      );
  static JsonTypeConverter2<SesoriOpeningNoticeKind?, String?, String?> $converterpendingOpeningNoticen =
      JsonTypeConverter2.asNullable(
        $converterpendingOpeningNotice,
      );
  @override
  bool get withoutRowId => true;
}

class SesoriAgentDto extends DataClass with $SesoriAgentsTableTableToColumns {
  @override
  final String id;
  @override
  final String profileId;
  @override
  final SesoriAgentKind kind;
  @override
  final String name;

  /// A short tag the orchestrator gives the agent, if any.
  @override
  final String? label;
  @override
  final String sessionId;

  /// The harness the session runs on.
  @override
  final String pluginId;

  /// Which of the agent's sessions [sessionId] is: 1 for its first, one more
  /// on each move, so a newer session always has the higher number.
  @override
  final int sessionNumber;

  /// UTC milliseconds; set exactly when [pauseReason] is.
  @override
  final int? pausedAt;
  @override
  final String? pauseReason;

  /// Who paused the agent; set with every pause. A column check, since a
  /// migration can add one with the column: it can only keep the column empty
  /// while the agent runs, because rows paused before it existed get theirs
  /// right after it is added.
  @override
  final SesoriAgentPauserKind? pausedBy;

  /// UTC milliseconds.
  @override
  final int createdAt;

  /// The opening notice the agent has not been sent yet; null once it was
  /// sent, and always for an orchestrator. A column check, since a migration
  /// can add one with the column.
  @override
  final SesoriOpeningNoticeKind? pendingOpeningNotice;

  /// UTC milliseconds when Sesori was told that the agent can't be reached;
  /// null until then, and again once a notice reached the agent or it moved to
  /// another session.
  @override
  final int? unreachableToldAt;

  /// UTC milliseconds of the agent's retirement; null while it is on the
  /// roster, and always for an orchestrator. A column check, as above.
  @override
  final int? retiredAt;
  const SesoriAgentDto({
    required this.id,
    required this.profileId,
    required this.kind,
    required this.name,
    this.label,
    required this.sessionId,
    required this.pluginId,
    required this.sessionNumber,
    this.pausedAt,
    this.pauseReason,
    this.pausedBy,
    required this.createdAt,
    this.pendingOpeningNotice,
    this.unreachableToldAt,
    this.retiredAt,
  });
  SesoriAgentsTableCompanion toCompanion(bool nullToAbsent) {
    return SesoriAgentsTableCompanion(
      id: Value(id),
      profileId: Value(profileId),
      kind: Value(kind),
      name: Value(name),
      label: label == null && nullToAbsent ? const Value.absent() : Value(label),
      sessionId: Value(sessionId),
      pluginId: Value(pluginId),
      sessionNumber: Value(sessionNumber),
      pausedAt: pausedAt == null && nullToAbsent ? const Value.absent() : Value(pausedAt),
      pauseReason: pauseReason == null && nullToAbsent ? const Value.absent() : Value(pauseReason),
      pausedBy: pausedBy == null && nullToAbsent ? const Value.absent() : Value(pausedBy),
      createdAt: Value(createdAt),
      pendingOpeningNotice: pendingOpeningNotice == null && nullToAbsent
          ? const Value.absent()
          : Value(pendingOpeningNotice),
      unreachableToldAt: unreachableToldAt == null && nullToAbsent ? const Value.absent() : Value(unreachableToldAt),
      retiredAt: retiredAt == null && nullToAbsent ? const Value.absent() : Value(retiredAt),
    );
  }

  factory SesoriAgentDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesoriAgentDto(
      id: serializer.fromJson<String>(json['id']),
      profileId: serializer.fromJson<String>(json['profileId']),
      kind: $SesoriAgentsTableTable.$converterkind.fromJson(
        serializer.fromJson<String>(json['kind']),
      ),
      name: serializer.fromJson<String>(json['name']),
      label: serializer.fromJson<String?>(json['label']),
      sessionId: serializer.fromJson<String>(json['sessionId']),
      pluginId: serializer.fromJson<String>(json['pluginId']),
      sessionNumber: serializer.fromJson<int>(json['sessionNumber']),
      pausedAt: serializer.fromJson<int?>(json['pausedAt']),
      pauseReason: serializer.fromJson<String?>(json['pauseReason']),
      pausedBy: $SesoriAgentsTableTable.$converterpausedByn.fromJson(
        serializer.fromJson<String?>(json['pausedBy']),
      ),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      pendingOpeningNotice: $SesoriAgentsTableTable.$converterpendingOpeningNoticen.fromJson(
        serializer.fromJson<String?>(json['pendingOpeningNotice']),
      ),
      unreachableToldAt: serializer.fromJson<int?>(json['unreachableToldAt']),
      retiredAt: serializer.fromJson<int?>(json['retiredAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'profileId': serializer.toJson<String>(profileId),
      'kind': serializer.toJson<String>(
        $SesoriAgentsTableTable.$converterkind.toJson(kind),
      ),
      'name': serializer.toJson<String>(name),
      'label': serializer.toJson<String?>(label),
      'sessionId': serializer.toJson<String>(sessionId),
      'pluginId': serializer.toJson<String>(pluginId),
      'sessionNumber': serializer.toJson<int>(sessionNumber),
      'pausedAt': serializer.toJson<int?>(pausedAt),
      'pauseReason': serializer.toJson<String?>(pauseReason),
      'pausedBy': serializer.toJson<String?>(
        $SesoriAgentsTableTable.$converterpausedByn.toJson(pausedBy),
      ),
      'createdAt': serializer.toJson<int>(createdAt),
      'pendingOpeningNotice': serializer.toJson<String?>(
        $SesoriAgentsTableTable.$converterpendingOpeningNoticen.toJson(
          pendingOpeningNotice,
        ),
      ),
      'unreachableToldAt': serializer.toJson<int?>(unreachableToldAt),
      'retiredAt': serializer.toJson<int?>(retiredAt),
    };
  }

  SesoriAgentDto copyWith({
    String? id,
    String? profileId,
    SesoriAgentKind? kind,
    String? name,
    Value<String?> label = const Value.absent(),
    String? sessionId,
    String? pluginId,
    int? sessionNumber,
    Value<int?> pausedAt = const Value.absent(),
    Value<String?> pauseReason = const Value.absent(),
    Value<SesoriAgentPauserKind?> pausedBy = const Value.absent(),
    int? createdAt,
    Value<SesoriOpeningNoticeKind?> pendingOpeningNotice = const Value.absent(),
    Value<int?> unreachableToldAt = const Value.absent(),
    Value<int?> retiredAt = const Value.absent(),
  }) => SesoriAgentDto(
    id: id ?? this.id,
    profileId: profileId ?? this.profileId,
    kind: kind ?? this.kind,
    name: name ?? this.name,
    label: label.present ? label.value : this.label,
    sessionId: sessionId ?? this.sessionId,
    pluginId: pluginId ?? this.pluginId,
    sessionNumber: sessionNumber ?? this.sessionNumber,
    pausedAt: pausedAt.present ? pausedAt.value : this.pausedAt,
    pauseReason: pauseReason.present ? pauseReason.value : this.pauseReason,
    pausedBy: pausedBy.present ? pausedBy.value : this.pausedBy,
    createdAt: createdAt ?? this.createdAt,
    pendingOpeningNotice: pendingOpeningNotice.present ? pendingOpeningNotice.value : this.pendingOpeningNotice,
    unreachableToldAt: unreachableToldAt.present ? unreachableToldAt.value : this.unreachableToldAt,
    retiredAt: retiredAt.present ? retiredAt.value : this.retiredAt,
  );
  SesoriAgentDto copyWithCompanion(SesoriAgentsTableCompanion data) {
    return SesoriAgentDto(
      id: data.id.present ? data.id.value : this.id,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      kind: data.kind.present ? data.kind.value : this.kind,
      name: data.name.present ? data.name.value : this.name,
      label: data.label.present ? data.label.value : this.label,
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      pluginId: data.pluginId.present ? data.pluginId.value : this.pluginId,
      sessionNumber: data.sessionNumber.present ? data.sessionNumber.value : this.sessionNumber,
      pausedAt: data.pausedAt.present ? data.pausedAt.value : this.pausedAt,
      pauseReason: data.pauseReason.present ? data.pauseReason.value : this.pauseReason,
      pausedBy: data.pausedBy.present ? data.pausedBy.value : this.pausedBy,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      pendingOpeningNotice: data.pendingOpeningNotice.present
          ? data.pendingOpeningNotice.value
          : this.pendingOpeningNotice,
      unreachableToldAt: data.unreachableToldAt.present ? data.unreachableToldAt.value : this.unreachableToldAt,
      retiredAt: data.retiredAt.present ? data.retiredAt.value : this.retiredAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesoriAgentDto(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('label: $label, ')
          ..write('sessionId: $sessionId, ')
          ..write('pluginId: $pluginId, ')
          ..write('sessionNumber: $sessionNumber, ')
          ..write('pausedAt: $pausedAt, ')
          ..write('pauseReason: $pauseReason, ')
          ..write('pausedBy: $pausedBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('pendingOpeningNotice: $pendingOpeningNotice, ')
          ..write('unreachableToldAt: $unreachableToldAt, ')
          ..write('retiredAt: $retiredAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    profileId,
    kind,
    name,
    label,
    sessionId,
    pluginId,
    sessionNumber,
    pausedAt,
    pauseReason,
    pausedBy,
    createdAt,
    pendingOpeningNotice,
    unreachableToldAt,
    retiredAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesoriAgentDto &&
          other.id == this.id &&
          other.profileId == this.profileId &&
          other.kind == this.kind &&
          other.name == this.name &&
          other.label == this.label &&
          other.sessionId == this.sessionId &&
          other.pluginId == this.pluginId &&
          other.sessionNumber == this.sessionNumber &&
          other.pausedAt == this.pausedAt &&
          other.pauseReason == this.pauseReason &&
          other.pausedBy == this.pausedBy &&
          other.createdAt == this.createdAt &&
          other.pendingOpeningNotice == this.pendingOpeningNotice &&
          other.unreachableToldAt == this.unreachableToldAt &&
          other.retiredAt == this.retiredAt);
}

class SesoriAgentsTableCompanion extends UpdateCompanion<SesoriAgentDto> {
  final Value<String> id;
  final Value<String> profileId;
  final Value<SesoriAgentKind> kind;
  final Value<String> name;
  final Value<String?> label;
  final Value<String> sessionId;
  final Value<String> pluginId;
  final Value<int> sessionNumber;
  final Value<int?> pausedAt;
  final Value<String?> pauseReason;
  final Value<SesoriAgentPauserKind?> pausedBy;
  final Value<int> createdAt;
  final Value<SesoriOpeningNoticeKind?> pendingOpeningNotice;
  final Value<int?> unreachableToldAt;
  final Value<int?> retiredAt;
  const SesoriAgentsTableCompanion({
    this.id = const Value.absent(),
    this.profileId = const Value.absent(),
    this.kind = const Value.absent(),
    this.name = const Value.absent(),
    this.label = const Value.absent(),
    this.sessionId = const Value.absent(),
    this.pluginId = const Value.absent(),
    this.sessionNumber = const Value.absent(),
    this.pausedAt = const Value.absent(),
    this.pauseReason = const Value.absent(),
    this.pausedBy = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.pendingOpeningNotice = const Value.absent(),
    this.unreachableToldAt = const Value.absent(),
    this.retiredAt = const Value.absent(),
  });
  SesoriAgentsTableCompanion.insert({
    required String id,
    required String profileId,
    required SesoriAgentKind kind,
    required String name,
    this.label = const Value.absent(),
    required String sessionId,
    required String pluginId,
    this.sessionNumber = const Value.absent(),
    this.pausedAt = const Value.absent(),
    this.pauseReason = const Value.absent(),
    this.pausedBy = const Value.absent(),
    required int createdAt,
    this.pendingOpeningNotice = const Value.absent(),
    this.unreachableToldAt = const Value.absent(),
    this.retiredAt = const Value.absent(),
  }) : id = Value(id),
       profileId = Value(profileId),
       kind = Value(kind),
       name = Value(name),
       sessionId = Value(sessionId),
       pluginId = Value(pluginId),
       createdAt = Value(createdAt);
  static Insertable<SesoriAgentDto> custom({
    Expression<String>? id,
    Expression<String>? profileId,
    Expression<String>? kind,
    Expression<String>? name,
    Expression<String>? label,
    Expression<String>? sessionId,
    Expression<String>? pluginId,
    Expression<int>? sessionNumber,
    Expression<int>? pausedAt,
    Expression<String>? pauseReason,
    Expression<String>? pausedBy,
    Expression<int>? createdAt,
    Expression<String>? pendingOpeningNotice,
    Expression<int>? unreachableToldAt,
    Expression<int>? retiredAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (profileId != null) 'profile_id': profileId,
      if (kind != null) 'kind': kind,
      if (name != null) 'name': name,
      if (label != null) 'label': label,
      if (sessionId != null) 'session_id': sessionId,
      if (pluginId != null) 'plugin_id': pluginId,
      if (sessionNumber != null) 'session_number': sessionNumber,
      if (pausedAt != null) 'paused_at': pausedAt,
      if (pauseReason != null) 'pause_reason': pauseReason,
      if (pausedBy != null) 'paused_by': pausedBy,
      if (createdAt != null) 'created_at': createdAt,
      if (pendingOpeningNotice != null) 'pending_opening_notice': pendingOpeningNotice,
      if (unreachableToldAt != null) 'unreachable_told_at': unreachableToldAt,
      if (retiredAt != null) 'retired_at': retiredAt,
    });
  }

  SesoriAgentsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? profileId,
    Value<SesoriAgentKind>? kind,
    Value<String>? name,
    Value<String?>? label,
    Value<String>? sessionId,
    Value<String>? pluginId,
    Value<int>? sessionNumber,
    Value<int?>? pausedAt,
    Value<String?>? pauseReason,
    Value<SesoriAgentPauserKind?>? pausedBy,
    Value<int>? createdAt,
    Value<SesoriOpeningNoticeKind?>? pendingOpeningNotice,
    Value<int?>? unreachableToldAt,
    Value<int?>? retiredAt,
  }) {
    return SesoriAgentsTableCompanion(
      id: id ?? this.id,
      profileId: profileId ?? this.profileId,
      kind: kind ?? this.kind,
      name: name ?? this.name,
      label: label ?? this.label,
      sessionId: sessionId ?? this.sessionId,
      pluginId: pluginId ?? this.pluginId,
      sessionNumber: sessionNumber ?? this.sessionNumber,
      pausedAt: pausedAt ?? this.pausedAt,
      pauseReason: pauseReason ?? this.pauseReason,
      pausedBy: pausedBy ?? this.pausedBy,
      createdAt: createdAt ?? this.createdAt,
      pendingOpeningNotice: pendingOpeningNotice ?? this.pendingOpeningNotice,
      unreachableToldAt: unreachableToldAt ?? this.unreachableToldAt,
      retiredAt: retiredAt ?? this.retiredAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(
        $SesoriAgentsTableTable.$converterkind.toSql(kind.value),
      );
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (label.present) {
      map['label'] = Variable<String>(label.value);
    }
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (pluginId.present) {
      map['plugin_id'] = Variable<String>(pluginId.value);
    }
    if (sessionNumber.present) {
      map['session_number'] = Variable<int>(sessionNumber.value);
    }
    if (pausedAt.present) {
      map['paused_at'] = Variable<int>(pausedAt.value);
    }
    if (pauseReason.present) {
      map['pause_reason'] = Variable<String>(pauseReason.value);
    }
    if (pausedBy.present) {
      map['paused_by'] = Variable<String>(
        $SesoriAgentsTableTable.$converterpausedByn.toSql(pausedBy.value),
      );
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (pendingOpeningNotice.present) {
      map['pending_opening_notice'] = Variable<String>(
        $SesoriAgentsTableTable.$converterpendingOpeningNoticen.toSql(
          pendingOpeningNotice.value,
        ),
      );
    }
    if (unreachableToldAt.present) {
      map['unreachable_told_at'] = Variable<int>(unreachableToldAt.value);
    }
    if (retiredAt.present) {
      map['retired_at'] = Variable<int>(retiredAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesoriAgentsTableCompanion(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('kind: $kind, ')
          ..write('name: $name, ')
          ..write('label: $label, ')
          ..write('sessionId: $sessionId, ')
          ..write('pluginId: $pluginId, ')
          ..write('sessionNumber: $sessionNumber, ')
          ..write('pausedAt: $pausedAt, ')
          ..write('pauseReason: $pauseReason, ')
          ..write('pausedBy: $pausedBy, ')
          ..write('createdAt: $createdAt, ')
          ..write('pendingOpeningNotice: $pendingOpeningNotice, ')
          ..write('unreachableToldAt: $unreachableToldAt, ')
          ..write('retiredAt: $retiredAt')
          ..write(')'))
        .toString();
  }
}

mixin $SesoriQuestionPagesTableTableToColumns implements Insertable<SesoriQuestionPageDto> {
  String get id;
  String get profileId;
  PendingPage get pageJson;
  SesoriInboxPriority get priority;

  /// The agent the page is for, as a display tag; the answers go to Sesori.
  String? get forAgentId;
  SesoriQuestionPageStatus get status;

  /// How the page settled, as JSON whose shape [status] names: the answers,
  /// Sesori's withdraw reason or the user's reject note. Set exactly when the
  /// page settles.
  String? get outcomeJson;

  /// UTC milliseconds.
  int get createdAt;

  /// When the user first opened the page, in UTC milliseconds. Sesori adds
  /// questions only before then.
  int? get openedAt;

  /// UTC milliseconds; set exactly when the page settles.
  int? get settledAt;

  /// When Sesori was told how the page settled, in UTC milliseconds. A page
  /// Sesori withdrew needs no telling, so it is stamped as it settles.
  int? get notifiedAt;

  /// When Sesori last replaced the page's content, in UTC milliseconds. Null
  /// for a page it never updated.
  int? get updatedAt;

  /// Counts the changes to the page's content: 0 as filed, then bumped in
  /// the same write by every update and every addition. A submit names the
  /// revision the user saw and settles only while it is still current.
  int get revision;

  /// What the bridge does once the user decides the page, as JSON, for a
  /// page the bridge filed itself rather than Sesori; null for Sesori's
  /// pages. Sesori cannot change or withdraw a page that has one.
  String? get actionJson;

  /// When the user last read the page, in UTC milliseconds; opening it reads
  /// it. Null while unread: Sesori changing the page, the user marking it
  /// unread and a snooze ending all clear it. Separate from [openedAt], which
  /// marking it unread leaves alone.
  int? get readAt;

  /// When the snoozed page comes back unread, in UTC milliseconds; null when
  /// it is not snoozed.
  int? get snoozedUntil;

  /// Which of the first run's two pages it is, which the app shows as a
  /// one-tap card in the chat; null for every other page.
  SesoriOpeningPage? get opening;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['profile_id'] = Variable<String>(profileId);
    {
      map['page_json'] = Variable<String>(
        $SesoriQuestionPagesTableTable.$converterpageJson.toSql(pageJson),
      );
    }
    {
      map['priority'] = Variable<String>(
        $SesoriQuestionPagesTableTable.$converterpriority.toSql(priority),
      );
    }
    if (!nullToAbsent || forAgentId != null) {
      map['for_agent_id'] = Variable<String>(forAgentId);
    }
    {
      map['status'] = Variable<String>(
        $SesoriQuestionPagesTableTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || outcomeJson != null) {
      map['outcome_json'] = Variable<String>(outcomeJson);
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || openedAt != null) {
      map['opened_at'] = Variable<int>(openedAt);
    }
    if (!nullToAbsent || settledAt != null) {
      map['settled_at'] = Variable<int>(settledAt);
    }
    if (!nullToAbsent || notifiedAt != null) {
      map['notified_at'] = Variable<int>(notifiedAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<int>(updatedAt);
    }
    map['revision'] = Variable<int>(revision);
    if (!nullToAbsent || actionJson != null) {
      map['action_json'] = Variable<String>(actionJson);
    }
    if (!nullToAbsent || readAt != null) {
      map['read_at'] = Variable<int>(readAt);
    }
    if (!nullToAbsent || snoozedUntil != null) {
      map['snoozed_until'] = Variable<int>(snoozedUntil);
    }
    if (!nullToAbsent || opening != null) {
      map['opening'] = Variable<String>(
        $SesoriQuestionPagesTableTable.$converteropeningn.toSql(opening),
      );
    }
    return map;
  }
}

class $SesoriQuestionPagesTableTable extends SesoriQuestionPagesTable
    with TableInfo<$SesoriQuestionPagesTableTable, SesoriQuestionPageDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesoriQuestionPagesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesori_profiles (id) ON DELETE CASCADE',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<PendingPage, String> pageJson =
      GeneratedColumn<String>(
        'page_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<PendingPage>(
        $SesoriQuestionPagesTableTable.$converterpageJson,
      );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriInboxPriority, String> priority =
      GeneratedColumn<String>(
        'priority',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SesoriInboxPriority>(
        $SesoriQuestionPagesTableTable.$converterpriority,
      );
  static const VerificationMeta _forAgentIdMeta = const VerificationMeta(
    'forAgentId',
  );
  @override
  late final GeneratedColumn<String> forAgentId = GeneratedColumn<String>(
    'for_agent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesori_agents (id) ON DELETE SET NULL',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriQuestionPageStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SesoriQuestionPageStatus>(
        $SesoriQuestionPagesTableTable.$converterstatus,
      );
  static const VerificationMeta _outcomeJsonMeta = const VerificationMeta(
    'outcomeJson',
  );
  @override
  late final GeneratedColumn<String> outcomeJson = GeneratedColumn<String>(
    'outcome_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _openedAtMeta = const VerificationMeta(
    'openedAt',
  );
  @override
  late final GeneratedColumn<int> openedAt = GeneratedColumn<int>(
    'opened_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _settledAtMeta = const VerificationMeta(
    'settledAt',
  );
  @override
  late final GeneratedColumn<int> settledAt = GeneratedColumn<int>(
    'settled_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notifiedAtMeta = const VerificationMeta(
    'notifiedAt',
  );
  @override
  late final GeneratedColumn<int> notifiedAt = GeneratedColumn<int>(
    'notified_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _revisionMeta = const VerificationMeta(
    'revision',
  );
  @override
  late final GeneratedColumn<int> revision = GeneratedColumn<int>(
    'revision',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _actionJsonMeta = const VerificationMeta(
    'actionJson',
  );
  @override
  late final GeneratedColumn<String> actionJson = GeneratedColumn<String>(
    'action_json',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<int> readAt = GeneratedColumn<int>(
    'read_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snoozedUntilMeta = const VerificationMeta(
    'snoozedUntil',
  );
  @override
  late final GeneratedColumn<int> snoozedUntil = GeneratedColumn<int>(
    'snoozed_until',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriOpeningPage?, String> opening =
      GeneratedColumn<String>(
        'opening',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<SesoriOpeningPage?>(
        $SesoriQuestionPagesTableTable.$converteropeningn,
      );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    profileId,
    pageJson,
    priority,
    forAgentId,
    status,
    outcomeJson,
    createdAt,
    openedAt,
    settledAt,
    notifiedAt,
    updatedAt,
    revision,
    actionJson,
    readAt,
    snoozedUntil,
    opening,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesori_question_pages';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesoriQuestionPageDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('for_agent_id')) {
      context.handle(
        _forAgentIdMeta,
        forAgentId.isAcceptableOrUnknown(
          data['for_agent_id']!,
          _forAgentIdMeta,
        ),
      );
    }
    if (data.containsKey('outcome_json')) {
      context.handle(
        _outcomeJsonMeta,
        outcomeJson.isAcceptableOrUnknown(
          data['outcome_json']!,
          _outcomeJsonMeta,
        ),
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
    if (data.containsKey('opened_at')) {
      context.handle(
        _openedAtMeta,
        openedAt.isAcceptableOrUnknown(data['opened_at']!, _openedAtMeta),
      );
    }
    if (data.containsKey('settled_at')) {
      context.handle(
        _settledAtMeta,
        settledAt.isAcceptableOrUnknown(data['settled_at']!, _settledAtMeta),
      );
    }
    if (data.containsKey('notified_at')) {
      context.handle(
        _notifiedAtMeta,
        notifiedAt.isAcceptableOrUnknown(data['notified_at']!, _notifiedAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('revision')) {
      context.handle(
        _revisionMeta,
        revision.isAcceptableOrUnknown(data['revision']!, _revisionMeta),
      );
    }
    if (data.containsKey('action_json')) {
      context.handle(
        _actionJsonMeta,
        actionJson.isAcceptableOrUnknown(data['action_json']!, _actionJsonMeta),
      );
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    if (data.containsKey('snoozed_until')) {
      context.handle(
        _snoozedUntilMeta,
        snoozedUntil.isAcceptableOrUnknown(
          data['snoozed_until']!,
          _snoozedUntilMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SesoriQuestionPageDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesoriQuestionPageDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      pageJson: $SesoriQuestionPagesTableTable.$converterpageJson.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}page_json'],
        )!,
      ),
      priority: $SesoriQuestionPagesTableTable.$converterpriority.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}priority'],
        )!,
      ),
      forAgentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}for_agent_id'],
      ),
      status: $SesoriQuestionPagesTableTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      outcomeJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}outcome_json'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      openedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}opened_at'],
      ),
      settledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}settled_at'],
      ),
      notifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notified_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      ),
      revision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}revision'],
      )!,
      actionJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}action_json'],
      ),
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_at'],
      ),
      snoozedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}snoozed_until'],
      ),
      opening: $SesoriQuestionPagesTableTable.$converteropeningn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}opening'],
        ),
      ),
    );
  }

  @override
  $SesoriQuestionPagesTableTable createAlias(String alias) {
    return $SesoriQuestionPagesTableTable(attachedDatabase, alias);
  }

  static TypeConverter<PendingPage, String> $converterpageJson = const PendingPageConverter();
  static JsonTypeConverter2<SesoriInboxPriority, String, String> $converterpriority =
      const EnumNameConverter<SesoriInboxPriority>(
        SesoriInboxPriority.values,
      );
  static JsonTypeConverter2<SesoriQuestionPageStatus, String, String> $converterstatus =
      const EnumNameConverter<SesoriQuestionPageStatus>(
        SesoriQuestionPageStatus.values,
      );
  static JsonTypeConverter2<SesoriOpeningPage, String, String> $converteropening =
      const EnumNameConverter<SesoriOpeningPage>(
        SesoriOpeningPage.values,
      );
  static JsonTypeConverter2<SesoriOpeningPage?, String?, String?> $converteropeningn = JsonTypeConverter2.asNullable(
    $converteropening,
  );
  @override
  bool get withoutRowId => true;
}

class SesoriQuestionPageDto extends DataClass with $SesoriQuestionPagesTableTableToColumns {
  @override
  final String id;
  @override
  final String profileId;
  @override
  final PendingPage pageJson;
  @override
  final SesoriInboxPriority priority;

  /// The agent the page is for, as a display tag; the answers go to Sesori.
  @override
  final String? forAgentId;
  @override
  final SesoriQuestionPageStatus status;

  /// How the page settled, as JSON whose shape [status] names: the answers,
  /// Sesori's withdraw reason or the user's reject note. Set exactly when the
  /// page settles.
  @override
  final String? outcomeJson;

  /// UTC milliseconds.
  @override
  final int createdAt;

  /// When the user first opened the page, in UTC milliseconds. Sesori adds
  /// questions only before then.
  @override
  final int? openedAt;

  /// UTC milliseconds; set exactly when the page settles.
  @override
  final int? settledAt;

  /// When Sesori was told how the page settled, in UTC milliseconds. A page
  /// Sesori withdrew needs no telling, so it is stamped as it settles.
  @override
  final int? notifiedAt;

  /// When Sesori last replaced the page's content, in UTC milliseconds. Null
  /// for a page it never updated.
  @override
  final int? updatedAt;

  /// Counts the changes to the page's content: 0 as filed, then bumped in
  /// the same write by every update and every addition. A submit names the
  /// revision the user saw and settles only while it is still current.
  @override
  final int revision;

  /// What the bridge does once the user decides the page, as JSON, for a
  /// page the bridge filed itself rather than Sesori; null for Sesori's
  /// pages. Sesori cannot change or withdraw a page that has one.
  @override
  final String? actionJson;

  /// When the user last read the page, in UTC milliseconds; opening it reads
  /// it. Null while unread: Sesori changing the page, the user marking it
  /// unread and a snooze ending all clear it. Separate from [openedAt], which
  /// marking it unread leaves alone.
  @override
  final int? readAt;

  /// When the snoozed page comes back unread, in UTC milliseconds; null when
  /// it is not snoozed.
  @override
  final int? snoozedUntil;

  /// Which of the first run's two pages it is, which the app shows as a
  /// one-tap card in the chat; null for every other page.
  @override
  final SesoriOpeningPage? opening;
  const SesoriQuestionPageDto({
    required this.id,
    required this.profileId,
    required this.pageJson,
    required this.priority,
    this.forAgentId,
    required this.status,
    this.outcomeJson,
    required this.createdAt,
    this.openedAt,
    this.settledAt,
    this.notifiedAt,
    this.updatedAt,
    required this.revision,
    this.actionJson,
    this.readAt,
    this.snoozedUntil,
    this.opening,
  });
  SesoriQuestionPagesTableCompanion toCompanion(bool nullToAbsent) {
    return SesoriQuestionPagesTableCompanion(
      id: Value(id),
      profileId: Value(profileId),
      pageJson: Value(pageJson),
      priority: Value(priority),
      forAgentId: forAgentId == null && nullToAbsent ? const Value.absent() : Value(forAgentId),
      status: Value(status),
      outcomeJson: outcomeJson == null && nullToAbsent ? const Value.absent() : Value(outcomeJson),
      createdAt: Value(createdAt),
      openedAt: openedAt == null && nullToAbsent ? const Value.absent() : Value(openedAt),
      settledAt: settledAt == null && nullToAbsent ? const Value.absent() : Value(settledAt),
      notifiedAt: notifiedAt == null && nullToAbsent ? const Value.absent() : Value(notifiedAt),
      updatedAt: updatedAt == null && nullToAbsent ? const Value.absent() : Value(updatedAt),
      revision: Value(revision),
      actionJson: actionJson == null && nullToAbsent ? const Value.absent() : Value(actionJson),
      readAt: readAt == null && nullToAbsent ? const Value.absent() : Value(readAt),
      snoozedUntil: snoozedUntil == null && nullToAbsent ? const Value.absent() : Value(snoozedUntil),
      opening: opening == null && nullToAbsent ? const Value.absent() : Value(opening),
    );
  }

  factory SesoriQuestionPageDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesoriQuestionPageDto(
      id: serializer.fromJson<String>(json['id']),
      profileId: serializer.fromJson<String>(json['profileId']),
      pageJson: serializer.fromJson<PendingPage>(json['pageJson']),
      priority: $SesoriQuestionPagesTableTable.$converterpriority.fromJson(
        serializer.fromJson<String>(json['priority']),
      ),
      forAgentId: serializer.fromJson<String?>(json['forAgentId']),
      status: $SesoriQuestionPagesTableTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      outcomeJson: serializer.fromJson<String?>(json['outcomeJson']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      openedAt: serializer.fromJson<int?>(json['openedAt']),
      settledAt: serializer.fromJson<int?>(json['settledAt']),
      notifiedAt: serializer.fromJson<int?>(json['notifiedAt']),
      updatedAt: serializer.fromJson<int?>(json['updatedAt']),
      revision: serializer.fromJson<int>(json['revision']),
      actionJson: serializer.fromJson<String?>(json['actionJson']),
      readAt: serializer.fromJson<int?>(json['readAt']),
      snoozedUntil: serializer.fromJson<int?>(json['snoozedUntil']),
      opening: $SesoriQuestionPagesTableTable.$converteropeningn.fromJson(
        serializer.fromJson<String?>(json['opening']),
      ),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'profileId': serializer.toJson<String>(profileId),
      'pageJson': serializer.toJson<PendingPage>(pageJson),
      'priority': serializer.toJson<String>(
        $SesoriQuestionPagesTableTable.$converterpriority.toJson(priority),
      ),
      'forAgentId': serializer.toJson<String?>(forAgentId),
      'status': serializer.toJson<String>(
        $SesoriQuestionPagesTableTable.$converterstatus.toJson(status),
      ),
      'outcomeJson': serializer.toJson<String?>(outcomeJson),
      'createdAt': serializer.toJson<int>(createdAt),
      'openedAt': serializer.toJson<int?>(openedAt),
      'settledAt': serializer.toJson<int?>(settledAt),
      'notifiedAt': serializer.toJson<int?>(notifiedAt),
      'updatedAt': serializer.toJson<int?>(updatedAt),
      'revision': serializer.toJson<int>(revision),
      'actionJson': serializer.toJson<String?>(actionJson),
      'readAt': serializer.toJson<int?>(readAt),
      'snoozedUntil': serializer.toJson<int?>(snoozedUntil),
      'opening': serializer.toJson<String?>(
        $SesoriQuestionPagesTableTable.$converteropeningn.toJson(opening),
      ),
    };
  }

  SesoriQuestionPageDto copyWith({
    String? id,
    String? profileId,
    PendingPage? pageJson,
    SesoriInboxPriority? priority,
    Value<String?> forAgentId = const Value.absent(),
    SesoriQuestionPageStatus? status,
    Value<String?> outcomeJson = const Value.absent(),
    int? createdAt,
    Value<int?> openedAt = const Value.absent(),
    Value<int?> settledAt = const Value.absent(),
    Value<int?> notifiedAt = const Value.absent(),
    Value<int?> updatedAt = const Value.absent(),
    int? revision,
    Value<String?> actionJson = const Value.absent(),
    Value<int?> readAt = const Value.absent(),
    Value<int?> snoozedUntil = const Value.absent(),
    Value<SesoriOpeningPage?> opening = const Value.absent(),
  }) => SesoriQuestionPageDto(
    id: id ?? this.id,
    profileId: profileId ?? this.profileId,
    pageJson: pageJson ?? this.pageJson,
    priority: priority ?? this.priority,
    forAgentId: forAgentId.present ? forAgentId.value : this.forAgentId,
    status: status ?? this.status,
    outcomeJson: outcomeJson.present ? outcomeJson.value : this.outcomeJson,
    createdAt: createdAt ?? this.createdAt,
    openedAt: openedAt.present ? openedAt.value : this.openedAt,
    settledAt: settledAt.present ? settledAt.value : this.settledAt,
    notifiedAt: notifiedAt.present ? notifiedAt.value : this.notifiedAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    revision: revision ?? this.revision,
    actionJson: actionJson.present ? actionJson.value : this.actionJson,
    readAt: readAt.present ? readAt.value : this.readAt,
    snoozedUntil: snoozedUntil.present ? snoozedUntil.value : this.snoozedUntil,
    opening: opening.present ? opening.value : this.opening,
  );
  SesoriQuestionPageDto copyWithCompanion(
    SesoriQuestionPagesTableCompanion data,
  ) {
    return SesoriQuestionPageDto(
      id: data.id.present ? data.id.value : this.id,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      pageJson: data.pageJson.present ? data.pageJson.value : this.pageJson,
      priority: data.priority.present ? data.priority.value : this.priority,
      forAgentId: data.forAgentId.present ? data.forAgentId.value : this.forAgentId,
      status: data.status.present ? data.status.value : this.status,
      outcomeJson: data.outcomeJson.present ? data.outcomeJson.value : this.outcomeJson,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      openedAt: data.openedAt.present ? data.openedAt.value : this.openedAt,
      settledAt: data.settledAt.present ? data.settledAt.value : this.settledAt,
      notifiedAt: data.notifiedAt.present ? data.notifiedAt.value : this.notifiedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      revision: data.revision.present ? data.revision.value : this.revision,
      actionJson: data.actionJson.present ? data.actionJson.value : this.actionJson,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      snoozedUntil: data.snoozedUntil.present ? data.snoozedUntil.value : this.snoozedUntil,
      opening: data.opening.present ? data.opening.value : this.opening,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesoriQuestionPageDto(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('pageJson: $pageJson, ')
          ..write('priority: $priority, ')
          ..write('forAgentId: $forAgentId, ')
          ..write('status: $status, ')
          ..write('outcomeJson: $outcomeJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('openedAt: $openedAt, ')
          ..write('settledAt: $settledAt, ')
          ..write('notifiedAt: $notifiedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('actionJson: $actionJson, ')
          ..write('readAt: $readAt, ')
          ..write('snoozedUntil: $snoozedUntil, ')
          ..write('opening: $opening')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    profileId,
    pageJson,
    priority,
    forAgentId,
    status,
    outcomeJson,
    createdAt,
    openedAt,
    settledAt,
    notifiedAt,
    updatedAt,
    revision,
    actionJson,
    readAt,
    snoozedUntil,
    opening,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesoriQuestionPageDto &&
          other.id == this.id &&
          other.profileId == this.profileId &&
          other.pageJson == this.pageJson &&
          other.priority == this.priority &&
          other.forAgentId == this.forAgentId &&
          other.status == this.status &&
          other.outcomeJson == this.outcomeJson &&
          other.createdAt == this.createdAt &&
          other.openedAt == this.openedAt &&
          other.settledAt == this.settledAt &&
          other.notifiedAt == this.notifiedAt &&
          other.updatedAt == this.updatedAt &&
          other.revision == this.revision &&
          other.actionJson == this.actionJson &&
          other.readAt == this.readAt &&
          other.snoozedUntil == this.snoozedUntil &&
          other.opening == this.opening);
}

class SesoriQuestionPagesTableCompanion extends UpdateCompanion<SesoriQuestionPageDto> {
  final Value<String> id;
  final Value<String> profileId;
  final Value<PendingPage> pageJson;
  final Value<SesoriInboxPriority> priority;
  final Value<String?> forAgentId;
  final Value<SesoriQuestionPageStatus> status;
  final Value<String?> outcomeJson;
  final Value<int> createdAt;
  final Value<int?> openedAt;
  final Value<int?> settledAt;
  final Value<int?> notifiedAt;
  final Value<int?> updatedAt;
  final Value<int> revision;
  final Value<String?> actionJson;
  final Value<int?> readAt;
  final Value<int?> snoozedUntil;
  final Value<SesoriOpeningPage?> opening;
  const SesoriQuestionPagesTableCompanion({
    this.id = const Value.absent(),
    this.profileId = const Value.absent(),
    this.pageJson = const Value.absent(),
    this.priority = const Value.absent(),
    this.forAgentId = const Value.absent(),
    this.status = const Value.absent(),
    this.outcomeJson = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.openedAt = const Value.absent(),
    this.settledAt = const Value.absent(),
    this.notifiedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.actionJson = const Value.absent(),
    this.readAt = const Value.absent(),
    this.snoozedUntil = const Value.absent(),
    this.opening = const Value.absent(),
  });
  SesoriQuestionPagesTableCompanion.insert({
    required String id,
    required String profileId,
    required PendingPage pageJson,
    required SesoriInboxPriority priority,
    this.forAgentId = const Value.absent(),
    required SesoriQuestionPageStatus status,
    this.outcomeJson = const Value.absent(),
    required int createdAt,
    this.openedAt = const Value.absent(),
    this.settledAt = const Value.absent(),
    this.notifiedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.revision = const Value.absent(),
    this.actionJson = const Value.absent(),
    this.readAt = const Value.absent(),
    this.snoozedUntil = const Value.absent(),
    this.opening = const Value.absent(),
  }) : id = Value(id),
       profileId = Value(profileId),
       pageJson = Value(pageJson),
       priority = Value(priority),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<SesoriQuestionPageDto> custom({
    Expression<String>? id,
    Expression<String>? profileId,
    Expression<String>? pageJson,
    Expression<String>? priority,
    Expression<String>? forAgentId,
    Expression<String>? status,
    Expression<String>? outcomeJson,
    Expression<int>? createdAt,
    Expression<int>? openedAt,
    Expression<int>? settledAt,
    Expression<int>? notifiedAt,
    Expression<int>? updatedAt,
    Expression<int>? revision,
    Expression<String>? actionJson,
    Expression<int>? readAt,
    Expression<int>? snoozedUntil,
    Expression<String>? opening,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (profileId != null) 'profile_id': profileId,
      if (pageJson != null) 'page_json': pageJson,
      if (priority != null) 'priority': priority,
      if (forAgentId != null) 'for_agent_id': forAgentId,
      if (status != null) 'status': status,
      if (outcomeJson != null) 'outcome_json': outcomeJson,
      if (createdAt != null) 'created_at': createdAt,
      if (openedAt != null) 'opened_at': openedAt,
      if (settledAt != null) 'settled_at': settledAt,
      if (notifiedAt != null) 'notified_at': notifiedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (revision != null) 'revision': revision,
      if (actionJson != null) 'action_json': actionJson,
      if (readAt != null) 'read_at': readAt,
      if (snoozedUntil != null) 'snoozed_until': snoozedUntil,
      if (opening != null) 'opening': opening,
    });
  }

  SesoriQuestionPagesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? profileId,
    Value<PendingPage>? pageJson,
    Value<SesoriInboxPriority>? priority,
    Value<String?>? forAgentId,
    Value<SesoriQuestionPageStatus>? status,
    Value<String?>? outcomeJson,
    Value<int>? createdAt,
    Value<int?>? openedAt,
    Value<int?>? settledAt,
    Value<int?>? notifiedAt,
    Value<int?>? updatedAt,
    Value<int>? revision,
    Value<String?>? actionJson,
    Value<int?>? readAt,
    Value<int?>? snoozedUntil,
    Value<SesoriOpeningPage?>? opening,
  }) {
    return SesoriQuestionPagesTableCompanion(
      id: id ?? this.id,
      profileId: profileId ?? this.profileId,
      pageJson: pageJson ?? this.pageJson,
      priority: priority ?? this.priority,
      forAgentId: forAgentId ?? this.forAgentId,
      status: status ?? this.status,
      outcomeJson: outcomeJson ?? this.outcomeJson,
      createdAt: createdAt ?? this.createdAt,
      openedAt: openedAt ?? this.openedAt,
      settledAt: settledAt ?? this.settledAt,
      notifiedAt: notifiedAt ?? this.notifiedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      revision: revision ?? this.revision,
      actionJson: actionJson ?? this.actionJson,
      readAt: readAt ?? this.readAt,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
      opening: opening ?? this.opening,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (pageJson.present) {
      map['page_json'] = Variable<String>(
        $SesoriQuestionPagesTableTable.$converterpageJson.toSql(pageJson.value),
      );
    }
    if (priority.present) {
      map['priority'] = Variable<String>(
        $SesoriQuestionPagesTableTable.$converterpriority.toSql(priority.value),
      );
    }
    if (forAgentId.present) {
      map['for_agent_id'] = Variable<String>(forAgentId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $SesoriQuestionPagesTableTable.$converterstatus.toSql(status.value),
      );
    }
    if (outcomeJson.present) {
      map['outcome_json'] = Variable<String>(outcomeJson.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (openedAt.present) {
      map['opened_at'] = Variable<int>(openedAt.value);
    }
    if (settledAt.present) {
      map['settled_at'] = Variable<int>(settledAt.value);
    }
    if (notifiedAt.present) {
      map['notified_at'] = Variable<int>(notifiedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (revision.present) {
      map['revision'] = Variable<int>(revision.value);
    }
    if (actionJson.present) {
      map['action_json'] = Variable<String>(actionJson.value);
    }
    if (readAt.present) {
      map['read_at'] = Variable<int>(readAt.value);
    }
    if (snoozedUntil.present) {
      map['snoozed_until'] = Variable<int>(snoozedUntil.value);
    }
    if (opening.present) {
      map['opening'] = Variable<String>(
        $SesoriQuestionPagesTableTable.$converteropeningn.toSql(opening.value),
      );
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesoriQuestionPagesTableCompanion(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('pageJson: $pageJson, ')
          ..write('priority: $priority, ')
          ..write('forAgentId: $forAgentId, ')
          ..write('status: $status, ')
          ..write('outcomeJson: $outcomeJson, ')
          ..write('createdAt: $createdAt, ')
          ..write('openedAt: $openedAt, ')
          ..write('settledAt: $settledAt, ')
          ..write('notifiedAt: $notifiedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('revision: $revision, ')
          ..write('actionJson: $actionJson, ')
          ..write('readAt: $readAt, ')
          ..write('snoozedUntil: $snoozedUntil, ')
          ..write('opening: $opening')
          ..write(')'))
        .toString();
  }
}

mixin $SesoriTodosTableTableToColumns implements Insertable<SesoriTodoDto> {
  String get id;
  String get profileId;
  String get title;

  /// Markdown; Sesori may replace or extend it while the To-do is open.
  String get details;

  /// Sesori's one-line summary for the list row. Null when it gave none: the
  /// app shows the first line of [details] instead.
  String? get summary;
  SesoriInboxPriority get priority;

  /// The agent the To-do is for, as a display tag; the outcome goes to Sesori.
  String? get forAgentId;
  SesoriTodoStatus get status;

  /// The user's note; required for can't do.
  String? get note;

  /// UTC milliseconds.
  int get createdAt;

  /// UTC milliseconds; set exactly when the To-do is no longer open.
  int? get settledAt;

  /// When Sesori was told the outcome, in UTC milliseconds. A To-do Sesori
  /// withdrew needs no telling, so it is stamped as it settles.
  int? get notifiedAt;

  /// When Sesori last changed the To-do, in UTC milliseconds. Null for one it
  /// never updated. No earlier version is kept.
  int? get updatedAt;

  /// The user's latest question about the To-do; a new one replaces it.
  String? get question;

  /// UTC milliseconds; set exactly when [question] is.
  int? get askedAt;

  /// Counts the user's questions on the To-do, so the latest one has a number
  /// no earlier one had; set exactly when [question] is. Sesori names it when
  /// it answers, and delivery stamps the question it names.
  int? get questionRevision;

  /// When Sesori was told [question], in UTC milliseconds.
  int? get questionNotifiedAt;

  /// When Sesori answered [question] by updating the To-do, in UTC
  /// milliseconds. Null while the question is open.
  int? get answeredAt;

  /// Sesori's optional short reply to [question].
  String? get reply;

  /// Sesori's reason; set exactly when the To-do is withdrawn.
  String? get withdrawReason;

  /// For a To-do asking the user to sign in to an MCP server: the server's key
  /// in the MCP inventory of [forAgentId]'s session, which settles the To-do
  /// once a sign-in to it succeeds. Null for any other To-do.
  String? get mcpServerKey;

  /// For a To-do asking the user to sign in to an MCP server: the server's
  /// display name in that inventory when the To-do was filed. Null when none
  /// was known, and for any other To-do.
  String? get mcpServerName;

  /// For an issue report an agent drafted: its excerpt and versions, already
  /// redacted; its title and description are [title] and [details]. Null for
  /// any other To-do.
  SesoriInboxIssueReport? get issueReport;

  /// For a notification an agent or Sesori sent the user: its kind and
  /// reason; its title and body are [title] and [details]. Null for any other
  /// To-do.
  SesoriInboxTodoNotification? get notification;

  /// For an approval the bridge needs before it acts, such as a run with a
  /// secret: what it would do, never a secret's value. Its outcome goes to
  /// the asking session, never to Sesori, so it is stamped told as it
  /// settles. Null for any other To-do.
  SesoriInboxApproval? get approval;

  /// When the user last read the To-do, in UTC milliseconds. Null while
  /// unread: Sesori changing the To-do, the user marking it unread and a
  /// snooze ending all clear it.
  int? get readAt;

  /// When the snoozed To-do comes back unread, in UTC milliseconds; null when
  /// it is not snoozed.
  int? get snoozedUntil;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['profile_id'] = Variable<String>(profileId);
    map['title'] = Variable<String>(title);
    map['details'] = Variable<String>(details);
    if (!nullToAbsent || summary != null) {
      map['summary'] = Variable<String>(summary);
    }
    {
      map['priority'] = Variable<String>(
        $SesoriTodosTableTable.$converterpriority.toSql(priority),
      );
    }
    if (!nullToAbsent || forAgentId != null) {
      map['for_agent_id'] = Variable<String>(forAgentId);
    }
    {
      map['status'] = Variable<String>(
        $SesoriTodosTableTable.$converterstatus.toSql(status),
      );
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<int>(createdAt);
    if (!nullToAbsent || settledAt != null) {
      map['settled_at'] = Variable<int>(settledAt);
    }
    if (!nullToAbsent || notifiedAt != null) {
      map['notified_at'] = Variable<int>(notifiedAt);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<int>(updatedAt);
    }
    if (!nullToAbsent || question != null) {
      map['question'] = Variable<String>(question);
    }
    if (!nullToAbsent || askedAt != null) {
      map['asked_at'] = Variable<int>(askedAt);
    }
    if (!nullToAbsent || questionRevision != null) {
      map['question_revision'] = Variable<int>(questionRevision);
    }
    if (!nullToAbsent || questionNotifiedAt != null) {
      map['question_notified_at'] = Variable<int>(questionNotifiedAt);
    }
    if (!nullToAbsent || answeredAt != null) {
      map['answered_at'] = Variable<int>(answeredAt);
    }
    if (!nullToAbsent || reply != null) {
      map['reply'] = Variable<String>(reply);
    }
    if (!nullToAbsent || withdrawReason != null) {
      map['withdraw_reason'] = Variable<String>(withdrawReason);
    }
    if (!nullToAbsent || mcpServerKey != null) {
      map['mcp_server_key'] = Variable<String>(mcpServerKey);
    }
    if (!nullToAbsent || mcpServerName != null) {
      map['mcp_server_name'] = Variable<String>(mcpServerName);
    }
    if (!nullToAbsent || issueReport != null) {
      map['issue_report'] = Variable<String>(
        $SesoriTodosTableTable.$converterissueReportn.toSql(issueReport),
      );
    }
    if (!nullToAbsent || notification != null) {
      map['notification'] = Variable<String>(
        $SesoriTodosTableTable.$converternotificationn.toSql(notification),
      );
    }
    if (!nullToAbsent || approval != null) {
      map['approval'] = Variable<String>(
        $SesoriTodosTableTable.$converterapprovaln.toSql(approval),
      );
    }
    if (!nullToAbsent || readAt != null) {
      map['read_at'] = Variable<int>(readAt);
    }
    if (!nullToAbsent || snoozedUntil != null) {
      map['snoozed_until'] = Variable<int>(snoozedUntil);
    }
    return map;
  }
}

class $SesoriTodosTableTable extends SesoriTodosTable with TableInfo<$SesoriTodosTableTable, SesoriTodoDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesoriTodosTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesori_profiles (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _detailsMeta = const VerificationMeta(
    'details',
  );
  @override
  late final GeneratedColumn<String> details = GeneratedColumn<String>(
    'details',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _summaryMeta = const VerificationMeta(
    'summary',
  );
  @override
  late final GeneratedColumn<String> summary = GeneratedColumn<String>(
    'summary',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriInboxPriority, String> priority =
      GeneratedColumn<String>(
        'priority',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SesoriInboxPriority>(
        $SesoriTodosTableTable.$converterpriority,
      );
  static const VerificationMeta _forAgentIdMeta = const VerificationMeta(
    'forAgentId',
  );
  @override
  late final GeneratedColumn<String> forAgentId = GeneratedColumn<String>(
    'for_agent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesori_agents (id) ON DELETE SET NULL',
    ),
  );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriTodoStatus, String> status =
      GeneratedColumn<String>(
        'status',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SesoriTodoStatus>(
        $SesoriTodosTableTable.$converterstatus,
      );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _settledAtMeta = const VerificationMeta(
    'settledAt',
  );
  @override
  late final GeneratedColumn<int> settledAt = GeneratedColumn<int>(
    'settled_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _notifiedAtMeta = const VerificationMeta(
    'notifiedAt',
  );
  @override
  late final GeneratedColumn<int> notifiedAt = GeneratedColumn<int>(
    'notified_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _questionMeta = const VerificationMeta(
    'question',
  );
  @override
  late final GeneratedColumn<String> question = GeneratedColumn<String>(
    'question',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _askedAtMeta = const VerificationMeta(
    'askedAt',
  );
  @override
  late final GeneratedColumn<int> askedAt = GeneratedColumn<int>(
    'asked_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _questionRevisionMeta = const VerificationMeta(
    'questionRevision',
  );
  @override
  late final GeneratedColumn<int> questionRevision = GeneratedColumn<int>(
    'question_revision',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _questionNotifiedAtMeta = const VerificationMeta('questionNotifiedAt');
  @override
  late final GeneratedColumn<int> questionNotifiedAt = GeneratedColumn<int>(
    'question_notified_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _answeredAtMeta = const VerificationMeta(
    'answeredAt',
  );
  @override
  late final GeneratedColumn<int> answeredAt = GeneratedColumn<int>(
    'answered_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _replyMeta = const VerificationMeta('reply');
  @override
  late final GeneratedColumn<String> reply = GeneratedColumn<String>(
    'reply',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _withdrawReasonMeta = const VerificationMeta(
    'withdrawReason',
  );
  @override
  late final GeneratedColumn<String> withdrawReason = GeneratedColumn<String>(
    'withdraw_reason',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mcpServerKeyMeta = const VerificationMeta(
    'mcpServerKey',
  );
  @override
  late final GeneratedColumn<String> mcpServerKey = GeneratedColumn<String>(
    'mcp_server_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _mcpServerNameMeta = const VerificationMeta(
    'mcpServerName',
  );
  @override
  late final GeneratedColumn<String> mcpServerName = GeneratedColumn<String>(
    'mcp_server_name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriInboxIssueReport?, String> issueReport =
      GeneratedColumn<String>(
        'issue_report',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<SesoriInboxIssueReport?>(
        $SesoriTodosTableTable.$converterissueReportn,
      );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriInboxTodoNotification?, String> notification =
      GeneratedColumn<String>(
        'notification',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<SesoriInboxTodoNotification?>(
        $SesoriTodosTableTable.$converternotificationn,
      );
  @override
  late final GeneratedColumnWithTypeConverter<SesoriInboxApproval?, String> approval =
      GeneratedColumn<String>(
        'approval',
        aliasedName,
        true,
        type: DriftSqlType.string,
        requiredDuringInsert: false,
      ).withConverter<SesoriInboxApproval?>(
        $SesoriTodosTableTable.$converterapprovaln,
      );
  static const VerificationMeta _readAtMeta = const VerificationMeta('readAt');
  @override
  late final GeneratedColumn<int> readAt = GeneratedColumn<int>(
    'read_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _snoozedUntilMeta = const VerificationMeta(
    'snoozedUntil',
  );
  @override
  late final GeneratedColumn<int> snoozedUntil = GeneratedColumn<int>(
    'snoozed_until',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    profileId,
    title,
    details,
    summary,
    priority,
    forAgentId,
    status,
    note,
    createdAt,
    settledAt,
    notifiedAt,
    updatedAt,
    question,
    askedAt,
    questionRevision,
    questionNotifiedAt,
    answeredAt,
    reply,
    withdrawReason,
    mcpServerKey,
    mcpServerName,
    issueReport,
    notification,
    approval,
    readAt,
    snoozedUntil,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesori_todos';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesoriTodoDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('details')) {
      context.handle(
        _detailsMeta,
        details.isAcceptableOrUnknown(data['details']!, _detailsMeta),
      );
    } else if (isInserting) {
      context.missing(_detailsMeta);
    }
    if (data.containsKey('summary')) {
      context.handle(
        _summaryMeta,
        summary.isAcceptableOrUnknown(data['summary']!, _summaryMeta),
      );
    }
    if (data.containsKey('for_agent_id')) {
      context.handle(
        _forAgentIdMeta,
        forAgentId.isAcceptableOrUnknown(
          data['for_agent_id']!,
          _forAgentIdMeta,
        ),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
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
    if (data.containsKey('settled_at')) {
      context.handle(
        _settledAtMeta,
        settledAt.isAcceptableOrUnknown(data['settled_at']!, _settledAtMeta),
      );
    }
    if (data.containsKey('notified_at')) {
      context.handle(
        _notifiedAtMeta,
        notifiedAt.isAcceptableOrUnknown(data['notified_at']!, _notifiedAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    if (data.containsKey('question')) {
      context.handle(
        _questionMeta,
        question.isAcceptableOrUnknown(data['question']!, _questionMeta),
      );
    }
    if (data.containsKey('asked_at')) {
      context.handle(
        _askedAtMeta,
        askedAt.isAcceptableOrUnknown(data['asked_at']!, _askedAtMeta),
      );
    }
    if (data.containsKey('question_revision')) {
      context.handle(
        _questionRevisionMeta,
        questionRevision.isAcceptableOrUnknown(
          data['question_revision']!,
          _questionRevisionMeta,
        ),
      );
    }
    if (data.containsKey('question_notified_at')) {
      context.handle(
        _questionNotifiedAtMeta,
        questionNotifiedAt.isAcceptableOrUnknown(
          data['question_notified_at']!,
          _questionNotifiedAtMeta,
        ),
      );
    }
    if (data.containsKey('answered_at')) {
      context.handle(
        _answeredAtMeta,
        answeredAt.isAcceptableOrUnknown(data['answered_at']!, _answeredAtMeta),
      );
    }
    if (data.containsKey('reply')) {
      context.handle(
        _replyMeta,
        reply.isAcceptableOrUnknown(data['reply']!, _replyMeta),
      );
    }
    if (data.containsKey('withdraw_reason')) {
      context.handle(
        _withdrawReasonMeta,
        withdrawReason.isAcceptableOrUnknown(
          data['withdraw_reason']!,
          _withdrawReasonMeta,
        ),
      );
    }
    if (data.containsKey('mcp_server_key')) {
      context.handle(
        _mcpServerKeyMeta,
        mcpServerKey.isAcceptableOrUnknown(
          data['mcp_server_key']!,
          _mcpServerKeyMeta,
        ),
      );
    }
    if (data.containsKey('mcp_server_name')) {
      context.handle(
        _mcpServerNameMeta,
        mcpServerName.isAcceptableOrUnknown(
          data['mcp_server_name']!,
          _mcpServerNameMeta,
        ),
      );
    }
    if (data.containsKey('read_at')) {
      context.handle(
        _readAtMeta,
        readAt.isAcceptableOrUnknown(data['read_at']!, _readAtMeta),
      );
    }
    if (data.containsKey('snoozed_until')) {
      context.handle(
        _snoozedUntilMeta,
        snoozedUntil.isAcceptableOrUnknown(
          data['snoozed_until']!,
          _snoozedUntilMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SesoriTodoDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesoriTodoDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      details: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}details'],
      )!,
      summary: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}summary'],
      ),
      priority: $SesoriTodosTableTable.$converterpriority.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}priority'],
        )!,
      ),
      forAgentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}for_agent_id'],
      ),
      status: $SesoriTodosTableTable.$converterstatus.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}status'],
        )!,
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      settledAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}settled_at'],
      ),
      notifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}notified_at'],
      ),
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      ),
      question: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}question'],
      ),
      askedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}asked_at'],
      ),
      questionRevision: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}question_revision'],
      ),
      questionNotifiedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}question_notified_at'],
      ),
      answeredAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}answered_at'],
      ),
      reply: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}reply'],
      ),
      withdrawReason: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}withdraw_reason'],
      ),
      mcpServerKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mcp_server_key'],
      ),
      mcpServerName: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}mcp_server_name'],
      ),
      issueReport: $SesoriTodosTableTable.$converterissueReportn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}issue_report'],
        ),
      ),
      notification: $SesoriTodosTableTable.$converternotificationn.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}notification'],
        ),
      ),
      approval: $SesoriTodosTableTable.$converterapprovaln.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}approval'],
        ),
      ),
      readAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}read_at'],
      ),
      snoozedUntil: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}snoozed_until'],
      ),
    );
  }

  @override
  $SesoriTodosTableTable createAlias(String alias) {
    return $SesoriTodosTableTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<SesoriInboxPriority, String, String> $converterpriority =
      const EnumNameConverter<SesoriInboxPriority>(
        SesoriInboxPriority.values,
      );
  static JsonTypeConverter2<SesoriTodoStatus, String, String> $converterstatus =
      const EnumNameConverter<SesoriTodoStatus>(SesoriTodoStatus.values);
  static TypeConverter<SesoriInboxIssueReport, String> $converterissueReport = const IssueReportConverter();
  static TypeConverter<SesoriInboxIssueReport?, String?> $converterissueReportn = NullAwareTypeConverter.wrap(
    $converterissueReport,
  );
  static TypeConverter<SesoriInboxTodoNotification, String> $converternotification = const TodoNotificationConverter();
  static TypeConverter<SesoriInboxTodoNotification?, String?> $converternotificationn = NullAwareTypeConverter.wrap(
    $converternotification,
  );
  static TypeConverter<SesoriInboxApproval, String> $converterapproval = const TodoApprovalConverter();
  static TypeConverter<SesoriInboxApproval?, String?> $converterapprovaln = NullAwareTypeConverter.wrap(
    $converterapproval,
  );
  @override
  bool get withoutRowId => true;
}

class SesoriTodoDto extends DataClass with $SesoriTodosTableTableToColumns {
  @override
  final String id;
  @override
  final String profileId;
  @override
  final String title;

  /// Markdown; Sesori may replace or extend it while the To-do is open.
  @override
  final String details;

  /// Sesori's one-line summary for the list row. Null when it gave none: the
  /// app shows the first line of [details] instead.
  @override
  final String? summary;
  @override
  final SesoriInboxPriority priority;

  /// The agent the To-do is for, as a display tag; the outcome goes to Sesori.
  @override
  final String? forAgentId;
  @override
  final SesoriTodoStatus status;

  /// The user's note; required for can't do.
  @override
  final String? note;

  /// UTC milliseconds.
  @override
  final int createdAt;

  /// UTC milliseconds; set exactly when the To-do is no longer open.
  @override
  final int? settledAt;

  /// When Sesori was told the outcome, in UTC milliseconds. A To-do Sesori
  /// withdrew needs no telling, so it is stamped as it settles.
  @override
  final int? notifiedAt;

  /// When Sesori last changed the To-do, in UTC milliseconds. Null for one it
  /// never updated. No earlier version is kept.
  @override
  final int? updatedAt;

  /// The user's latest question about the To-do; a new one replaces it.
  @override
  final String? question;

  /// UTC milliseconds; set exactly when [question] is.
  @override
  final int? askedAt;

  /// Counts the user's questions on the To-do, so the latest one has a number
  /// no earlier one had; set exactly when [question] is. Sesori names it when
  /// it answers, and delivery stamps the question it names.
  @override
  final int? questionRevision;

  /// When Sesori was told [question], in UTC milliseconds.
  @override
  final int? questionNotifiedAt;

  /// When Sesori answered [question] by updating the To-do, in UTC
  /// milliseconds. Null while the question is open.
  @override
  final int? answeredAt;

  /// Sesori's optional short reply to [question].
  @override
  final String? reply;

  /// Sesori's reason; set exactly when the To-do is withdrawn.
  @override
  final String? withdrawReason;

  /// For a To-do asking the user to sign in to an MCP server: the server's key
  /// in the MCP inventory of [forAgentId]'s session, which settles the To-do
  /// once a sign-in to it succeeds. Null for any other To-do.
  @override
  final String? mcpServerKey;

  /// For a To-do asking the user to sign in to an MCP server: the server's
  /// display name in that inventory when the To-do was filed. Null when none
  /// was known, and for any other To-do.
  @override
  final String? mcpServerName;

  /// For an issue report an agent drafted: its excerpt and versions, already
  /// redacted; its title and description are [title] and [details]. Null for
  /// any other To-do.
  @override
  final SesoriInboxIssueReport? issueReport;

  /// For a notification an agent or Sesori sent the user: its kind and
  /// reason; its title and body are [title] and [details]. Null for any other
  /// To-do.
  @override
  final SesoriInboxTodoNotification? notification;

  /// For an approval the bridge needs before it acts, such as a run with a
  /// secret: what it would do, never a secret's value. Its outcome goes to
  /// the asking session, never to Sesori, so it is stamped told as it
  /// settles. Null for any other To-do.
  @override
  final SesoriInboxApproval? approval;

  /// When the user last read the To-do, in UTC milliseconds. Null while
  /// unread: Sesori changing the To-do, the user marking it unread and a
  /// snooze ending all clear it.
  @override
  final int? readAt;

  /// When the snoozed To-do comes back unread, in UTC milliseconds; null when
  /// it is not snoozed.
  @override
  final int? snoozedUntil;
  const SesoriTodoDto({
    required this.id,
    required this.profileId,
    required this.title,
    required this.details,
    this.summary,
    required this.priority,
    this.forAgentId,
    required this.status,
    this.note,
    required this.createdAt,
    this.settledAt,
    this.notifiedAt,
    this.updatedAt,
    this.question,
    this.askedAt,
    this.questionRevision,
    this.questionNotifiedAt,
    this.answeredAt,
    this.reply,
    this.withdrawReason,
    this.mcpServerKey,
    this.mcpServerName,
    this.issueReport,
    this.notification,
    this.approval,
    this.readAt,
    this.snoozedUntil,
  });
  SesoriTodosTableCompanion toCompanion(bool nullToAbsent) {
    return SesoriTodosTableCompanion(
      id: Value(id),
      profileId: Value(profileId),
      title: Value(title),
      details: Value(details),
      summary: summary == null && nullToAbsent ? const Value.absent() : Value(summary),
      priority: Value(priority),
      forAgentId: forAgentId == null && nullToAbsent ? const Value.absent() : Value(forAgentId),
      status: Value(status),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      settledAt: settledAt == null && nullToAbsent ? const Value.absent() : Value(settledAt),
      notifiedAt: notifiedAt == null && nullToAbsent ? const Value.absent() : Value(notifiedAt),
      updatedAt: updatedAt == null && nullToAbsent ? const Value.absent() : Value(updatedAt),
      question: question == null && nullToAbsent ? const Value.absent() : Value(question),
      askedAt: askedAt == null && nullToAbsent ? const Value.absent() : Value(askedAt),
      questionRevision: questionRevision == null && nullToAbsent ? const Value.absent() : Value(questionRevision),
      questionNotifiedAt: questionNotifiedAt == null && nullToAbsent ? const Value.absent() : Value(questionNotifiedAt),
      answeredAt: answeredAt == null && nullToAbsent ? const Value.absent() : Value(answeredAt),
      reply: reply == null && nullToAbsent ? const Value.absent() : Value(reply),
      withdrawReason: withdrawReason == null && nullToAbsent ? const Value.absent() : Value(withdrawReason),
      mcpServerKey: mcpServerKey == null && nullToAbsent ? const Value.absent() : Value(mcpServerKey),
      mcpServerName: mcpServerName == null && nullToAbsent ? const Value.absent() : Value(mcpServerName),
      issueReport: issueReport == null && nullToAbsent ? const Value.absent() : Value(issueReport),
      notification: notification == null && nullToAbsent ? const Value.absent() : Value(notification),
      approval: approval == null && nullToAbsent ? const Value.absent() : Value(approval),
      readAt: readAt == null && nullToAbsent ? const Value.absent() : Value(readAt),
      snoozedUntil: snoozedUntil == null && nullToAbsent ? const Value.absent() : Value(snoozedUntil),
    );
  }

  factory SesoriTodoDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesoriTodoDto(
      id: serializer.fromJson<String>(json['id']),
      profileId: serializer.fromJson<String>(json['profileId']),
      title: serializer.fromJson<String>(json['title']),
      details: serializer.fromJson<String>(json['details']),
      summary: serializer.fromJson<String?>(json['summary']),
      priority: $SesoriTodosTableTable.$converterpriority.fromJson(
        serializer.fromJson<String>(json['priority']),
      ),
      forAgentId: serializer.fromJson<String?>(json['forAgentId']),
      status: $SesoriTodosTableTable.$converterstatus.fromJson(
        serializer.fromJson<String>(json['status']),
      ),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      settledAt: serializer.fromJson<int?>(json['settledAt']),
      notifiedAt: serializer.fromJson<int?>(json['notifiedAt']),
      updatedAt: serializer.fromJson<int?>(json['updatedAt']),
      question: serializer.fromJson<String?>(json['question']),
      askedAt: serializer.fromJson<int?>(json['askedAt']),
      questionRevision: serializer.fromJson<int?>(json['questionRevision']),
      questionNotifiedAt: serializer.fromJson<int?>(json['questionNotifiedAt']),
      answeredAt: serializer.fromJson<int?>(json['answeredAt']),
      reply: serializer.fromJson<String?>(json['reply']),
      withdrawReason: serializer.fromJson<String?>(json['withdrawReason']),
      mcpServerKey: serializer.fromJson<String?>(json['mcpServerKey']),
      mcpServerName: serializer.fromJson<String?>(json['mcpServerName']),
      issueReport: serializer.fromJson<SesoriInboxIssueReport?>(
        json['issueReport'],
      ),
      notification: serializer.fromJson<SesoriInboxTodoNotification?>(
        json['notification'],
      ),
      approval: serializer.fromJson<SesoriInboxApproval?>(json['approval']),
      readAt: serializer.fromJson<int?>(json['readAt']),
      snoozedUntil: serializer.fromJson<int?>(json['snoozedUntil']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'profileId': serializer.toJson<String>(profileId),
      'title': serializer.toJson<String>(title),
      'details': serializer.toJson<String>(details),
      'summary': serializer.toJson<String?>(summary),
      'priority': serializer.toJson<String>(
        $SesoriTodosTableTable.$converterpriority.toJson(priority),
      ),
      'forAgentId': serializer.toJson<String?>(forAgentId),
      'status': serializer.toJson<String>(
        $SesoriTodosTableTable.$converterstatus.toJson(status),
      ),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<int>(createdAt),
      'settledAt': serializer.toJson<int?>(settledAt),
      'notifiedAt': serializer.toJson<int?>(notifiedAt),
      'updatedAt': serializer.toJson<int?>(updatedAt),
      'question': serializer.toJson<String?>(question),
      'askedAt': serializer.toJson<int?>(askedAt),
      'questionRevision': serializer.toJson<int?>(questionRevision),
      'questionNotifiedAt': serializer.toJson<int?>(questionNotifiedAt),
      'answeredAt': serializer.toJson<int?>(answeredAt),
      'reply': serializer.toJson<String?>(reply),
      'withdrawReason': serializer.toJson<String?>(withdrawReason),
      'mcpServerKey': serializer.toJson<String?>(mcpServerKey),
      'mcpServerName': serializer.toJson<String?>(mcpServerName),
      'issueReport': serializer.toJson<SesoriInboxIssueReport?>(issueReport),
      'notification': serializer.toJson<SesoriInboxTodoNotification?>(
        notification,
      ),
      'approval': serializer.toJson<SesoriInboxApproval?>(approval),
      'readAt': serializer.toJson<int?>(readAt),
      'snoozedUntil': serializer.toJson<int?>(snoozedUntil),
    };
  }

  SesoriTodoDto copyWith({
    String? id,
    String? profileId,
    String? title,
    String? details,
    Value<String?> summary = const Value.absent(),
    SesoriInboxPriority? priority,
    Value<String?> forAgentId = const Value.absent(),
    SesoriTodoStatus? status,
    Value<String?> note = const Value.absent(),
    int? createdAt,
    Value<int?> settledAt = const Value.absent(),
    Value<int?> notifiedAt = const Value.absent(),
    Value<int?> updatedAt = const Value.absent(),
    Value<String?> question = const Value.absent(),
    Value<int?> askedAt = const Value.absent(),
    Value<int?> questionRevision = const Value.absent(),
    Value<int?> questionNotifiedAt = const Value.absent(),
    Value<int?> answeredAt = const Value.absent(),
    Value<String?> reply = const Value.absent(),
    Value<String?> withdrawReason = const Value.absent(),
    Value<String?> mcpServerKey = const Value.absent(),
    Value<String?> mcpServerName = const Value.absent(),
    Value<SesoriInboxIssueReport?> issueReport = const Value.absent(),
    Value<SesoriInboxTodoNotification?> notification = const Value.absent(),
    Value<SesoriInboxApproval?> approval = const Value.absent(),
    Value<int?> readAt = const Value.absent(),
    Value<int?> snoozedUntil = const Value.absent(),
  }) => SesoriTodoDto(
    id: id ?? this.id,
    profileId: profileId ?? this.profileId,
    title: title ?? this.title,
    details: details ?? this.details,
    summary: summary.present ? summary.value : this.summary,
    priority: priority ?? this.priority,
    forAgentId: forAgentId.present ? forAgentId.value : this.forAgentId,
    status: status ?? this.status,
    note: note.present ? note.value : this.note,
    createdAt: createdAt ?? this.createdAt,
    settledAt: settledAt.present ? settledAt.value : this.settledAt,
    notifiedAt: notifiedAt.present ? notifiedAt.value : this.notifiedAt,
    updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
    question: question.present ? question.value : this.question,
    askedAt: askedAt.present ? askedAt.value : this.askedAt,
    questionRevision: questionRevision.present ? questionRevision.value : this.questionRevision,
    questionNotifiedAt: questionNotifiedAt.present ? questionNotifiedAt.value : this.questionNotifiedAt,
    answeredAt: answeredAt.present ? answeredAt.value : this.answeredAt,
    reply: reply.present ? reply.value : this.reply,
    withdrawReason: withdrawReason.present ? withdrawReason.value : this.withdrawReason,
    mcpServerKey: mcpServerKey.present ? mcpServerKey.value : this.mcpServerKey,
    mcpServerName: mcpServerName.present ? mcpServerName.value : this.mcpServerName,
    issueReport: issueReport.present ? issueReport.value : this.issueReport,
    notification: notification.present ? notification.value : this.notification,
    approval: approval.present ? approval.value : this.approval,
    readAt: readAt.present ? readAt.value : this.readAt,
    snoozedUntil: snoozedUntil.present ? snoozedUntil.value : this.snoozedUntil,
  );
  SesoriTodoDto copyWithCompanion(SesoriTodosTableCompanion data) {
    return SesoriTodoDto(
      id: data.id.present ? data.id.value : this.id,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      title: data.title.present ? data.title.value : this.title,
      details: data.details.present ? data.details.value : this.details,
      summary: data.summary.present ? data.summary.value : this.summary,
      priority: data.priority.present ? data.priority.value : this.priority,
      forAgentId: data.forAgentId.present ? data.forAgentId.value : this.forAgentId,
      status: data.status.present ? data.status.value : this.status,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      settledAt: data.settledAt.present ? data.settledAt.value : this.settledAt,
      notifiedAt: data.notifiedAt.present ? data.notifiedAt.value : this.notifiedAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      question: data.question.present ? data.question.value : this.question,
      askedAt: data.askedAt.present ? data.askedAt.value : this.askedAt,
      questionRevision: data.questionRevision.present ? data.questionRevision.value : this.questionRevision,
      questionNotifiedAt: data.questionNotifiedAt.present ? data.questionNotifiedAt.value : this.questionNotifiedAt,
      answeredAt: data.answeredAt.present ? data.answeredAt.value : this.answeredAt,
      reply: data.reply.present ? data.reply.value : this.reply,
      withdrawReason: data.withdrawReason.present ? data.withdrawReason.value : this.withdrawReason,
      mcpServerKey: data.mcpServerKey.present ? data.mcpServerKey.value : this.mcpServerKey,
      mcpServerName: data.mcpServerName.present ? data.mcpServerName.value : this.mcpServerName,
      issueReport: data.issueReport.present ? data.issueReport.value : this.issueReport,
      notification: data.notification.present ? data.notification.value : this.notification,
      approval: data.approval.present ? data.approval.value : this.approval,
      readAt: data.readAt.present ? data.readAt.value : this.readAt,
      snoozedUntil: data.snoozedUntil.present ? data.snoozedUntil.value : this.snoozedUntil,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesoriTodoDto(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('title: $title, ')
          ..write('details: $details, ')
          ..write('summary: $summary, ')
          ..write('priority: $priority, ')
          ..write('forAgentId: $forAgentId, ')
          ..write('status: $status, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('settledAt: $settledAt, ')
          ..write('notifiedAt: $notifiedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('question: $question, ')
          ..write('askedAt: $askedAt, ')
          ..write('questionRevision: $questionRevision, ')
          ..write('questionNotifiedAt: $questionNotifiedAt, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('reply: $reply, ')
          ..write('withdrawReason: $withdrawReason, ')
          ..write('mcpServerKey: $mcpServerKey, ')
          ..write('mcpServerName: $mcpServerName, ')
          ..write('issueReport: $issueReport, ')
          ..write('notification: $notification, ')
          ..write('approval: $approval, ')
          ..write('readAt: $readAt, ')
          ..write('snoozedUntil: $snoozedUntil')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    id,
    profileId,
    title,
    details,
    summary,
    priority,
    forAgentId,
    status,
    note,
    createdAt,
    settledAt,
    notifiedAt,
    updatedAt,
    question,
    askedAt,
    questionRevision,
    questionNotifiedAt,
    answeredAt,
    reply,
    withdrawReason,
    mcpServerKey,
    mcpServerName,
    issueReport,
    notification,
    approval,
    readAt,
    snoozedUntil,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesoriTodoDto &&
          other.id == this.id &&
          other.profileId == this.profileId &&
          other.title == this.title &&
          other.details == this.details &&
          other.summary == this.summary &&
          other.priority == this.priority &&
          other.forAgentId == this.forAgentId &&
          other.status == this.status &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.settledAt == this.settledAt &&
          other.notifiedAt == this.notifiedAt &&
          other.updatedAt == this.updatedAt &&
          other.question == this.question &&
          other.askedAt == this.askedAt &&
          other.questionRevision == this.questionRevision &&
          other.questionNotifiedAt == this.questionNotifiedAt &&
          other.answeredAt == this.answeredAt &&
          other.reply == this.reply &&
          other.withdrawReason == this.withdrawReason &&
          other.mcpServerKey == this.mcpServerKey &&
          other.mcpServerName == this.mcpServerName &&
          other.issueReport == this.issueReport &&
          other.notification == this.notification &&
          other.approval == this.approval &&
          other.readAt == this.readAt &&
          other.snoozedUntil == this.snoozedUntil);
}

class SesoriTodosTableCompanion extends UpdateCompanion<SesoriTodoDto> {
  final Value<String> id;
  final Value<String> profileId;
  final Value<String> title;
  final Value<String> details;
  final Value<String?> summary;
  final Value<SesoriInboxPriority> priority;
  final Value<String?> forAgentId;
  final Value<SesoriTodoStatus> status;
  final Value<String?> note;
  final Value<int> createdAt;
  final Value<int?> settledAt;
  final Value<int?> notifiedAt;
  final Value<int?> updatedAt;
  final Value<String?> question;
  final Value<int?> askedAt;
  final Value<int?> questionRevision;
  final Value<int?> questionNotifiedAt;
  final Value<int?> answeredAt;
  final Value<String?> reply;
  final Value<String?> withdrawReason;
  final Value<String?> mcpServerKey;
  final Value<String?> mcpServerName;
  final Value<SesoriInboxIssueReport?> issueReport;
  final Value<SesoriInboxTodoNotification?> notification;
  final Value<SesoriInboxApproval?> approval;
  final Value<int?> readAt;
  final Value<int?> snoozedUntil;
  const SesoriTodosTableCompanion({
    this.id = const Value.absent(),
    this.profileId = const Value.absent(),
    this.title = const Value.absent(),
    this.details = const Value.absent(),
    this.summary = const Value.absent(),
    this.priority = const Value.absent(),
    this.forAgentId = const Value.absent(),
    this.status = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.settledAt = const Value.absent(),
    this.notifiedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.question = const Value.absent(),
    this.askedAt = const Value.absent(),
    this.questionRevision = const Value.absent(),
    this.questionNotifiedAt = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.reply = const Value.absent(),
    this.withdrawReason = const Value.absent(),
    this.mcpServerKey = const Value.absent(),
    this.mcpServerName = const Value.absent(),
    this.issueReport = const Value.absent(),
    this.notification = const Value.absent(),
    this.approval = const Value.absent(),
    this.readAt = const Value.absent(),
    this.snoozedUntil = const Value.absent(),
  });
  SesoriTodosTableCompanion.insert({
    required String id,
    required String profileId,
    required String title,
    required String details,
    this.summary = const Value.absent(),
    required SesoriInboxPriority priority,
    this.forAgentId = const Value.absent(),
    required SesoriTodoStatus status,
    this.note = const Value.absent(),
    required int createdAt,
    this.settledAt = const Value.absent(),
    this.notifiedAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.question = const Value.absent(),
    this.askedAt = const Value.absent(),
    this.questionRevision = const Value.absent(),
    this.questionNotifiedAt = const Value.absent(),
    this.answeredAt = const Value.absent(),
    this.reply = const Value.absent(),
    this.withdrawReason = const Value.absent(),
    this.mcpServerKey = const Value.absent(),
    this.mcpServerName = const Value.absent(),
    this.issueReport = const Value.absent(),
    this.notification = const Value.absent(),
    this.approval = const Value.absent(),
    this.readAt = const Value.absent(),
    this.snoozedUntil = const Value.absent(),
  }) : id = Value(id),
       profileId = Value(profileId),
       title = Value(title),
       details = Value(details),
       priority = Value(priority),
       status = Value(status),
       createdAt = Value(createdAt);
  static Insertable<SesoriTodoDto> custom({
    Expression<String>? id,
    Expression<String>? profileId,
    Expression<String>? title,
    Expression<String>? details,
    Expression<String>? summary,
    Expression<String>? priority,
    Expression<String>? forAgentId,
    Expression<String>? status,
    Expression<String>? note,
    Expression<int>? createdAt,
    Expression<int>? settledAt,
    Expression<int>? notifiedAt,
    Expression<int>? updatedAt,
    Expression<String>? question,
    Expression<int>? askedAt,
    Expression<int>? questionRevision,
    Expression<int>? questionNotifiedAt,
    Expression<int>? answeredAt,
    Expression<String>? reply,
    Expression<String>? withdrawReason,
    Expression<String>? mcpServerKey,
    Expression<String>? mcpServerName,
    Expression<String>? issueReport,
    Expression<String>? notification,
    Expression<String>? approval,
    Expression<int>? readAt,
    Expression<int>? snoozedUntil,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (profileId != null) 'profile_id': profileId,
      if (title != null) 'title': title,
      if (details != null) 'details': details,
      if (summary != null) 'summary': summary,
      if (priority != null) 'priority': priority,
      if (forAgentId != null) 'for_agent_id': forAgentId,
      if (status != null) 'status': status,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (settledAt != null) 'settled_at': settledAt,
      if (notifiedAt != null) 'notified_at': notifiedAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (question != null) 'question': question,
      if (askedAt != null) 'asked_at': askedAt,
      if (questionRevision != null) 'question_revision': questionRevision,
      if (questionNotifiedAt != null) 'question_notified_at': questionNotifiedAt,
      if (answeredAt != null) 'answered_at': answeredAt,
      if (reply != null) 'reply': reply,
      if (withdrawReason != null) 'withdraw_reason': withdrawReason,
      if (mcpServerKey != null) 'mcp_server_key': mcpServerKey,
      if (mcpServerName != null) 'mcp_server_name': mcpServerName,
      if (issueReport != null) 'issue_report': issueReport,
      if (notification != null) 'notification': notification,
      if (approval != null) 'approval': approval,
      if (readAt != null) 'read_at': readAt,
      if (snoozedUntil != null) 'snoozed_until': snoozedUntil,
    });
  }

  SesoriTodosTableCompanion copyWith({
    Value<String>? id,
    Value<String>? profileId,
    Value<String>? title,
    Value<String>? details,
    Value<String?>? summary,
    Value<SesoriInboxPriority>? priority,
    Value<String?>? forAgentId,
    Value<SesoriTodoStatus>? status,
    Value<String?>? note,
    Value<int>? createdAt,
    Value<int?>? settledAt,
    Value<int?>? notifiedAt,
    Value<int?>? updatedAt,
    Value<String?>? question,
    Value<int?>? askedAt,
    Value<int?>? questionRevision,
    Value<int?>? questionNotifiedAt,
    Value<int?>? answeredAt,
    Value<String?>? reply,
    Value<String?>? withdrawReason,
    Value<String?>? mcpServerKey,
    Value<String?>? mcpServerName,
    Value<SesoriInboxIssueReport?>? issueReport,
    Value<SesoriInboxTodoNotification?>? notification,
    Value<SesoriInboxApproval?>? approval,
    Value<int?>? readAt,
    Value<int?>? snoozedUntil,
  }) {
    return SesoriTodosTableCompanion(
      id: id ?? this.id,
      profileId: profileId ?? this.profileId,
      title: title ?? this.title,
      details: details ?? this.details,
      summary: summary ?? this.summary,
      priority: priority ?? this.priority,
      forAgentId: forAgentId ?? this.forAgentId,
      status: status ?? this.status,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      settledAt: settledAt ?? this.settledAt,
      notifiedAt: notifiedAt ?? this.notifiedAt,
      updatedAt: updatedAt ?? this.updatedAt,
      question: question ?? this.question,
      askedAt: askedAt ?? this.askedAt,
      questionRevision: questionRevision ?? this.questionRevision,
      questionNotifiedAt: questionNotifiedAt ?? this.questionNotifiedAt,
      answeredAt: answeredAt ?? this.answeredAt,
      reply: reply ?? this.reply,
      withdrawReason: withdrawReason ?? this.withdrawReason,
      mcpServerKey: mcpServerKey ?? this.mcpServerKey,
      mcpServerName: mcpServerName ?? this.mcpServerName,
      issueReport: issueReport ?? this.issueReport,
      notification: notification ?? this.notification,
      approval: approval ?? this.approval,
      readAt: readAt ?? this.readAt,
      snoozedUntil: snoozedUntil ?? this.snoozedUntil,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (details.present) {
      map['details'] = Variable<String>(details.value);
    }
    if (summary.present) {
      map['summary'] = Variable<String>(summary.value);
    }
    if (priority.present) {
      map['priority'] = Variable<String>(
        $SesoriTodosTableTable.$converterpriority.toSql(priority.value),
      );
    }
    if (forAgentId.present) {
      map['for_agent_id'] = Variable<String>(forAgentId.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(
        $SesoriTodosTableTable.$converterstatus.toSql(status.value),
      );
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (settledAt.present) {
      map['settled_at'] = Variable<int>(settledAt.value);
    }
    if (notifiedAt.present) {
      map['notified_at'] = Variable<int>(notifiedAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    if (question.present) {
      map['question'] = Variable<String>(question.value);
    }
    if (askedAt.present) {
      map['asked_at'] = Variable<int>(askedAt.value);
    }
    if (questionRevision.present) {
      map['question_revision'] = Variable<int>(questionRevision.value);
    }
    if (questionNotifiedAt.present) {
      map['question_notified_at'] = Variable<int>(questionNotifiedAt.value);
    }
    if (answeredAt.present) {
      map['answered_at'] = Variable<int>(answeredAt.value);
    }
    if (reply.present) {
      map['reply'] = Variable<String>(reply.value);
    }
    if (withdrawReason.present) {
      map['withdraw_reason'] = Variable<String>(withdrawReason.value);
    }
    if (mcpServerKey.present) {
      map['mcp_server_key'] = Variable<String>(mcpServerKey.value);
    }
    if (mcpServerName.present) {
      map['mcp_server_name'] = Variable<String>(mcpServerName.value);
    }
    if (issueReport.present) {
      map['issue_report'] = Variable<String>(
        $SesoriTodosTableTable.$converterissueReportn.toSql(issueReport.value),
      );
    }
    if (notification.present) {
      map['notification'] = Variable<String>(
        $SesoriTodosTableTable.$converternotificationn.toSql(
          notification.value,
        ),
      );
    }
    if (approval.present) {
      map['approval'] = Variable<String>(
        $SesoriTodosTableTable.$converterapprovaln.toSql(approval.value),
      );
    }
    if (readAt.present) {
      map['read_at'] = Variable<int>(readAt.value);
    }
    if (snoozedUntil.present) {
      map['snoozed_until'] = Variable<int>(snoozedUntil.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesoriTodosTableCompanion(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('title: $title, ')
          ..write('details: $details, ')
          ..write('summary: $summary, ')
          ..write('priority: $priority, ')
          ..write('forAgentId: $forAgentId, ')
          ..write('status: $status, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('settledAt: $settledAt, ')
          ..write('notifiedAt: $notifiedAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('question: $question, ')
          ..write('askedAt: $askedAt, ')
          ..write('questionRevision: $questionRevision, ')
          ..write('questionNotifiedAt: $questionNotifiedAt, ')
          ..write('answeredAt: $answeredAt, ')
          ..write('reply: $reply, ')
          ..write('withdrawReason: $withdrawReason, ')
          ..write('mcpServerKey: $mcpServerKey, ')
          ..write('mcpServerName: $mcpServerName, ')
          ..write('issueReport: $issueReport, ')
          ..write('notification: $notification, ')
          ..write('approval: $approval, ')
          ..write('readAt: $readAt, ')
          ..write('snoozedUntil: $snoozedUntil')
          ..write(')'))
        .toString();
  }
}

mixin $SesoriDutiesTableTableToColumns implements Insertable<SesoriDutyDto> {
  String get id;
  String get profileId;

  /// The agent that owns the duty, or null when the profile's orchestrator
  /// does. A deleted agent's duties go back to the orchestrator.
  String? get ownerAgentId;
  String get name;

  /// The generic kind of work the duty is, such as Maintenance or SEO, if
  /// the orchestrator gave one.
  String? get category;

  /// A JSON list of the project folders the duty targets; possibly empty.
  String get projectsJson;
  String get cadenceJson;
  String get workTemplateJson;
  bool get enabled;

  /// UTC milliseconds of the next fire. Null while disabled, or once a
  /// one-off duty has fired.
  int? get nextDueAt;

  /// Set on a duty that came from a pre-pivot task, until Sesori was told to
  /// give it an owner.
  bool get needsReassignment;

  /// The id of the persistent secret a script duty's script runs with;
  /// never its value.
  String? get secretId;

  /// The open approval To-do asking the user for a run with [secretId].
  String? get secretTodoId;

  /// Set once the user denied a run with [secretId], until its script or
  /// secret changes.
  bool get secretDenied;

  /// UTC milliseconds.
  int get createdAt;

  /// UTC milliseconds of the last edit; a fire leaves it alone.
  int get updatedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['profile_id'] = Variable<String>(profileId);
    if (!nullToAbsent || ownerAgentId != null) {
      map['owner_agent_id'] = Variable<String>(ownerAgentId);
    }
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    map['projects_json'] = Variable<String>(projectsJson);
    map['cadence_json'] = Variable<String>(cadenceJson);
    map['work_template_json'] = Variable<String>(workTemplateJson);
    map['enabled'] = Variable<bool>(enabled);
    if (!nullToAbsent || nextDueAt != null) {
      map['next_due_at'] = Variable<int>(nextDueAt);
    }
    map['needs_reassignment'] = Variable<bool>(needsReassignment);
    if (!nullToAbsent || secretId != null) {
      map['secret_id'] = Variable<String>(secretId);
    }
    if (!nullToAbsent || secretTodoId != null) {
      map['secret_todo_id'] = Variable<String>(secretTodoId);
    }
    map['secret_denied'] = Variable<bool>(secretDenied);
    map['created_at'] = Variable<int>(createdAt);
    map['updated_at'] = Variable<int>(updatedAt);
    return map;
  }
}

class $SesoriDutiesTableTable extends SesoriDutiesTable with TableInfo<$SesoriDutiesTableTable, SesoriDutyDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesoriDutiesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _profileIdMeta = const VerificationMeta(
    'profileId',
  );
  @override
  late final GeneratedColumn<String> profileId = GeneratedColumn<String>(
    'profile_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesori_profiles (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _ownerAgentIdMeta = const VerificationMeta(
    'ownerAgentId',
  );
  @override
  late final GeneratedColumn<String> ownerAgentId = GeneratedColumn<String>(
    'owner_agent_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesori_agents (id) ON DELETE SET NULL',
    ),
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
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _projectsJsonMeta = const VerificationMeta(
    'projectsJson',
  );
  @override
  late final GeneratedColumn<String> projectsJson = GeneratedColumn<String>(
    'projects_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant("[]"),
  );
  static const VerificationMeta _cadenceJsonMeta = const VerificationMeta(
    'cadenceJson',
  );
  @override
  late final GeneratedColumn<String> cadenceJson = GeneratedColumn<String>(
    'cadence_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _workTemplateJsonMeta = const VerificationMeta(
    'workTemplateJson',
  );
  @override
  late final GeneratedColumn<String> workTemplateJson = GeneratedColumn<String>(
    'work_template_json',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _enabledMeta = const VerificationMeta(
    'enabled',
  );
  @override
  late final GeneratedColumn<bool> enabled = GeneratedColumn<bool>(
    'enabled',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("enabled" IN (0, 1))',
    ),
  );
  static const VerificationMeta _nextDueAtMeta = const VerificationMeta(
    'nextDueAt',
  );
  @override
  late final GeneratedColumn<int> nextDueAt = GeneratedColumn<int>(
    'next_due_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _needsReassignmentMeta = const VerificationMeta(
    'needsReassignment',
  );
  @override
  late final GeneratedColumn<bool> needsReassignment = GeneratedColumn<bool>(
    'needs_reassignment',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("needs_reassignment" IN (0, 1))',
    ),
  );
  static const VerificationMeta _secretIdMeta = const VerificationMeta(
    'secretId',
  );
  @override
  late final GeneratedColumn<String> secretId = GeneratedColumn<String>(
    'secret_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _secretTodoIdMeta = const VerificationMeta(
    'secretTodoId',
  );
  @override
  late final GeneratedColumn<String> secretTodoId = GeneratedColumn<String>(
    'secret_todo_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _secretDeniedMeta = const VerificationMeta(
    'secretDenied',
  );
  @override
  late final GeneratedColumn<bool> secretDenied = GeneratedColumn<bool>(
    'secret_denied',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("secret_denied" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<int> updatedAt = GeneratedColumn<int>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    profileId,
    ownerAgentId,
    name,
    category,
    projectsJson,
    cadenceJson,
    workTemplateJson,
    enabled,
    nextDueAt,
    needsReassignment,
    secretId,
    secretTodoId,
    secretDenied,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesori_duties';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesoriDutyDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('profile_id')) {
      context.handle(
        _profileIdMeta,
        profileId.isAcceptableOrUnknown(data['profile_id']!, _profileIdMeta),
      );
    } else if (isInserting) {
      context.missing(_profileIdMeta);
    }
    if (data.containsKey('owner_agent_id')) {
      context.handle(
        _ownerAgentIdMeta,
        ownerAgentId.isAcceptableOrUnknown(
          data['owner_agent_id']!,
          _ownerAgentIdMeta,
        ),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('projects_json')) {
      context.handle(
        _projectsJsonMeta,
        projectsJson.isAcceptableOrUnknown(
          data['projects_json']!,
          _projectsJsonMeta,
        ),
      );
    }
    if (data.containsKey('cadence_json')) {
      context.handle(
        _cadenceJsonMeta,
        cadenceJson.isAcceptableOrUnknown(
          data['cadence_json']!,
          _cadenceJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_cadenceJsonMeta);
    }
    if (data.containsKey('work_template_json')) {
      context.handle(
        _workTemplateJsonMeta,
        workTemplateJson.isAcceptableOrUnknown(
          data['work_template_json']!,
          _workTemplateJsonMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_workTemplateJsonMeta);
    }
    if (data.containsKey('enabled')) {
      context.handle(
        _enabledMeta,
        enabled.isAcceptableOrUnknown(data['enabled']!, _enabledMeta),
      );
    } else if (isInserting) {
      context.missing(_enabledMeta);
    }
    if (data.containsKey('next_due_at')) {
      context.handle(
        _nextDueAtMeta,
        nextDueAt.isAcceptableOrUnknown(data['next_due_at']!, _nextDueAtMeta),
      );
    }
    if (data.containsKey('needs_reassignment')) {
      context.handle(
        _needsReassignmentMeta,
        needsReassignment.isAcceptableOrUnknown(
          data['needs_reassignment']!,
          _needsReassignmentMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_needsReassignmentMeta);
    }
    if (data.containsKey('secret_id')) {
      context.handle(
        _secretIdMeta,
        secretId.isAcceptableOrUnknown(data['secret_id']!, _secretIdMeta),
      );
    }
    if (data.containsKey('secret_todo_id')) {
      context.handle(
        _secretTodoIdMeta,
        secretTodoId.isAcceptableOrUnknown(
          data['secret_todo_id']!,
          _secretTodoIdMeta,
        ),
      );
    }
    if (data.containsKey('secret_denied')) {
      context.handle(
        _secretDeniedMeta,
        secretDenied.isAcceptableOrUnknown(
          data['secret_denied']!,
          _secretDeniedMeta,
        ),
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
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SesoriDutyDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesoriDutyDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      profileId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}profile_id'],
      )!,
      ownerAgentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_agent_id'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      )!,
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      projectsJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}projects_json'],
      )!,
      cadenceJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}cadence_json'],
      )!,
      workTemplateJson: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}work_template_json'],
      )!,
      enabled: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}enabled'],
      )!,
      nextDueAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}next_due_at'],
      ),
      needsReassignment: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}needs_reassignment'],
      )!,
      secretId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}secret_id'],
      ),
      secretTodoId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}secret_todo_id'],
      ),
      secretDenied: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}secret_denied'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $SesoriDutiesTableTable createAlias(String alias) {
    return $SesoriDutiesTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SesoriDutyDto extends DataClass with $SesoriDutiesTableTableToColumns {
  @override
  final String id;
  @override
  final String profileId;

  /// The agent that owns the duty, or null when the profile's orchestrator
  /// does. A deleted agent's duties go back to the orchestrator.
  @override
  final String? ownerAgentId;
  @override
  final String name;

  /// The generic kind of work the duty is, such as Maintenance or SEO, if
  /// the orchestrator gave one.
  @override
  final String? category;

  /// A JSON list of the project folders the duty targets; possibly empty.
  @override
  final String projectsJson;
  @override
  final String cadenceJson;
  @override
  final String workTemplateJson;
  @override
  final bool enabled;

  /// UTC milliseconds of the next fire. Null while disabled, or once a
  /// one-off duty has fired.
  @override
  final int? nextDueAt;

  /// Set on a duty that came from a pre-pivot task, until Sesori was told to
  /// give it an owner.
  @override
  final bool needsReassignment;

  /// The id of the persistent secret a script duty's script runs with;
  /// never its value.
  @override
  final String? secretId;

  /// The open approval To-do asking the user for a run with [secretId].
  @override
  final String? secretTodoId;

  /// Set once the user denied a run with [secretId], until its script or
  /// secret changes.
  @override
  final bool secretDenied;

  /// UTC milliseconds.
  @override
  final int createdAt;

  /// UTC milliseconds of the last edit; a fire leaves it alone.
  @override
  final int updatedAt;
  const SesoriDutyDto({
    required this.id,
    required this.profileId,
    this.ownerAgentId,
    required this.name,
    this.category,
    required this.projectsJson,
    required this.cadenceJson,
    required this.workTemplateJson,
    required this.enabled,
    this.nextDueAt,
    required this.needsReassignment,
    this.secretId,
    this.secretTodoId,
    required this.secretDenied,
    required this.createdAt,
    required this.updatedAt,
  });
  SesoriDutiesTableCompanion toCompanion(bool nullToAbsent) {
    return SesoriDutiesTableCompanion(
      id: Value(id),
      profileId: Value(profileId),
      ownerAgentId: ownerAgentId == null && nullToAbsent ? const Value.absent() : Value(ownerAgentId),
      name: Value(name),
      category: category == null && nullToAbsent ? const Value.absent() : Value(category),
      projectsJson: Value(projectsJson),
      cadenceJson: Value(cadenceJson),
      workTemplateJson: Value(workTemplateJson),
      enabled: Value(enabled),
      nextDueAt: nextDueAt == null && nullToAbsent ? const Value.absent() : Value(nextDueAt),
      needsReassignment: Value(needsReassignment),
      secretId: secretId == null && nullToAbsent ? const Value.absent() : Value(secretId),
      secretTodoId: secretTodoId == null && nullToAbsent ? const Value.absent() : Value(secretTodoId),
      secretDenied: Value(secretDenied),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory SesoriDutyDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesoriDutyDto(
      id: serializer.fromJson<String>(json['id']),
      profileId: serializer.fromJson<String>(json['profileId']),
      ownerAgentId: serializer.fromJson<String?>(json['ownerAgentId']),
      name: serializer.fromJson<String>(json['name']),
      category: serializer.fromJson<String?>(json['category']),
      projectsJson: serializer.fromJson<String>(json['projectsJson']),
      cadenceJson: serializer.fromJson<String>(json['cadenceJson']),
      workTemplateJson: serializer.fromJson<String>(json['workTemplateJson']),
      enabled: serializer.fromJson<bool>(json['enabled']),
      nextDueAt: serializer.fromJson<int?>(json['nextDueAt']),
      needsReassignment: serializer.fromJson<bool>(json['needsReassignment']),
      secretId: serializer.fromJson<String?>(json['secretId']),
      secretTodoId: serializer.fromJson<String?>(json['secretTodoId']),
      secretDenied: serializer.fromJson<bool>(json['secretDenied']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      updatedAt: serializer.fromJson<int>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'profileId': serializer.toJson<String>(profileId),
      'ownerAgentId': serializer.toJson<String?>(ownerAgentId),
      'name': serializer.toJson<String>(name),
      'category': serializer.toJson<String?>(category),
      'projectsJson': serializer.toJson<String>(projectsJson),
      'cadenceJson': serializer.toJson<String>(cadenceJson),
      'workTemplateJson': serializer.toJson<String>(workTemplateJson),
      'enabled': serializer.toJson<bool>(enabled),
      'nextDueAt': serializer.toJson<int?>(nextDueAt),
      'needsReassignment': serializer.toJson<bool>(needsReassignment),
      'secretId': serializer.toJson<String?>(secretId),
      'secretTodoId': serializer.toJson<String?>(secretTodoId),
      'secretDenied': serializer.toJson<bool>(secretDenied),
      'createdAt': serializer.toJson<int>(createdAt),
      'updatedAt': serializer.toJson<int>(updatedAt),
    };
  }

  SesoriDutyDto copyWith({
    String? id,
    String? profileId,
    Value<String?> ownerAgentId = const Value.absent(),
    String? name,
    Value<String?> category = const Value.absent(),
    String? projectsJson,
    String? cadenceJson,
    String? workTemplateJson,
    bool? enabled,
    Value<int?> nextDueAt = const Value.absent(),
    bool? needsReassignment,
    Value<String?> secretId = const Value.absent(),
    Value<String?> secretTodoId = const Value.absent(),
    bool? secretDenied,
    int? createdAt,
    int? updatedAt,
  }) => SesoriDutyDto(
    id: id ?? this.id,
    profileId: profileId ?? this.profileId,
    ownerAgentId: ownerAgentId.present ? ownerAgentId.value : this.ownerAgentId,
    name: name ?? this.name,
    category: category.present ? category.value : this.category,
    projectsJson: projectsJson ?? this.projectsJson,
    cadenceJson: cadenceJson ?? this.cadenceJson,
    workTemplateJson: workTemplateJson ?? this.workTemplateJson,
    enabled: enabled ?? this.enabled,
    nextDueAt: nextDueAt.present ? nextDueAt.value : this.nextDueAt,
    needsReassignment: needsReassignment ?? this.needsReassignment,
    secretId: secretId.present ? secretId.value : this.secretId,
    secretTodoId: secretTodoId.present ? secretTodoId.value : this.secretTodoId,
    secretDenied: secretDenied ?? this.secretDenied,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  SesoriDutyDto copyWithCompanion(SesoriDutiesTableCompanion data) {
    return SesoriDutyDto(
      id: data.id.present ? data.id.value : this.id,
      profileId: data.profileId.present ? data.profileId.value : this.profileId,
      ownerAgentId: data.ownerAgentId.present ? data.ownerAgentId.value : this.ownerAgentId,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      projectsJson: data.projectsJson.present ? data.projectsJson.value : this.projectsJson,
      cadenceJson: data.cadenceJson.present ? data.cadenceJson.value : this.cadenceJson,
      workTemplateJson: data.workTemplateJson.present ? data.workTemplateJson.value : this.workTemplateJson,
      enabled: data.enabled.present ? data.enabled.value : this.enabled,
      nextDueAt: data.nextDueAt.present ? data.nextDueAt.value : this.nextDueAt,
      needsReassignment: data.needsReassignment.present ? data.needsReassignment.value : this.needsReassignment,
      secretId: data.secretId.present ? data.secretId.value : this.secretId,
      secretTodoId: data.secretTodoId.present ? data.secretTodoId.value : this.secretTodoId,
      secretDenied: data.secretDenied.present ? data.secretDenied.value : this.secretDenied,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesoriDutyDto(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('ownerAgentId: $ownerAgentId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('projectsJson: $projectsJson, ')
          ..write('cadenceJson: $cadenceJson, ')
          ..write('workTemplateJson: $workTemplateJson, ')
          ..write('enabled: $enabled, ')
          ..write('nextDueAt: $nextDueAt, ')
          ..write('needsReassignment: $needsReassignment, ')
          ..write('secretId: $secretId, ')
          ..write('secretTodoId: $secretTodoId, ')
          ..write('secretDenied: $secretDenied, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    profileId,
    ownerAgentId,
    name,
    category,
    projectsJson,
    cadenceJson,
    workTemplateJson,
    enabled,
    nextDueAt,
    needsReassignment,
    secretId,
    secretTodoId,
    secretDenied,
    createdAt,
    updatedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesoriDutyDto &&
          other.id == this.id &&
          other.profileId == this.profileId &&
          other.ownerAgentId == this.ownerAgentId &&
          other.name == this.name &&
          other.category == this.category &&
          other.projectsJson == this.projectsJson &&
          other.cadenceJson == this.cadenceJson &&
          other.workTemplateJson == this.workTemplateJson &&
          other.enabled == this.enabled &&
          other.nextDueAt == this.nextDueAt &&
          other.needsReassignment == this.needsReassignment &&
          other.secretId == this.secretId &&
          other.secretTodoId == this.secretTodoId &&
          other.secretDenied == this.secretDenied &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class SesoriDutiesTableCompanion extends UpdateCompanion<SesoriDutyDto> {
  final Value<String> id;
  final Value<String> profileId;
  final Value<String?> ownerAgentId;
  final Value<String> name;
  final Value<String?> category;
  final Value<String> projectsJson;
  final Value<String> cadenceJson;
  final Value<String> workTemplateJson;
  final Value<bool> enabled;
  final Value<int?> nextDueAt;
  final Value<bool> needsReassignment;
  final Value<String?> secretId;
  final Value<String?> secretTodoId;
  final Value<bool> secretDenied;
  final Value<int> createdAt;
  final Value<int> updatedAt;
  const SesoriDutiesTableCompanion({
    this.id = const Value.absent(),
    this.profileId = const Value.absent(),
    this.ownerAgentId = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.projectsJson = const Value.absent(),
    this.cadenceJson = const Value.absent(),
    this.workTemplateJson = const Value.absent(),
    this.enabled = const Value.absent(),
    this.nextDueAt = const Value.absent(),
    this.needsReassignment = const Value.absent(),
    this.secretId = const Value.absent(),
    this.secretTodoId = const Value.absent(),
    this.secretDenied = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
  });
  SesoriDutiesTableCompanion.insert({
    required String id,
    required String profileId,
    this.ownerAgentId = const Value.absent(),
    required String name,
    this.category = const Value.absent(),
    this.projectsJson = const Value.absent(),
    required String cadenceJson,
    required String workTemplateJson,
    required bool enabled,
    this.nextDueAt = const Value.absent(),
    required bool needsReassignment,
    this.secretId = const Value.absent(),
    this.secretTodoId = const Value.absent(),
    this.secretDenied = const Value.absent(),
    required int createdAt,
    required int updatedAt,
  }) : id = Value(id),
       profileId = Value(profileId),
       name = Value(name),
       cadenceJson = Value(cadenceJson),
       workTemplateJson = Value(workTemplateJson),
       enabled = Value(enabled),
       needsReassignment = Value(needsReassignment),
       createdAt = Value(createdAt),
       updatedAt = Value(updatedAt);
  static Insertable<SesoriDutyDto> custom({
    Expression<String>? id,
    Expression<String>? profileId,
    Expression<String>? ownerAgentId,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? projectsJson,
    Expression<String>? cadenceJson,
    Expression<String>? workTemplateJson,
    Expression<bool>? enabled,
    Expression<int>? nextDueAt,
    Expression<bool>? needsReassignment,
    Expression<String>? secretId,
    Expression<String>? secretTodoId,
    Expression<bool>? secretDenied,
    Expression<int>? createdAt,
    Expression<int>? updatedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (profileId != null) 'profile_id': profileId,
      if (ownerAgentId != null) 'owner_agent_id': ownerAgentId,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (projectsJson != null) 'projects_json': projectsJson,
      if (cadenceJson != null) 'cadence_json': cadenceJson,
      if (workTemplateJson != null) 'work_template_json': workTemplateJson,
      if (enabled != null) 'enabled': enabled,
      if (nextDueAt != null) 'next_due_at': nextDueAt,
      if (needsReassignment != null) 'needs_reassignment': needsReassignment,
      if (secretId != null) 'secret_id': secretId,
      if (secretTodoId != null) 'secret_todo_id': secretTodoId,
      if (secretDenied != null) 'secret_denied': secretDenied,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    });
  }

  SesoriDutiesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? profileId,
    Value<String?>? ownerAgentId,
    Value<String>? name,
    Value<String?>? category,
    Value<String>? projectsJson,
    Value<String>? cadenceJson,
    Value<String>? workTemplateJson,
    Value<bool>? enabled,
    Value<int?>? nextDueAt,
    Value<bool>? needsReassignment,
    Value<String?>? secretId,
    Value<String?>? secretTodoId,
    Value<bool>? secretDenied,
    Value<int>? createdAt,
    Value<int>? updatedAt,
  }) {
    return SesoriDutiesTableCompanion(
      id: id ?? this.id,
      profileId: profileId ?? this.profileId,
      ownerAgentId: ownerAgentId ?? this.ownerAgentId,
      name: name ?? this.name,
      category: category ?? this.category,
      projectsJson: projectsJson ?? this.projectsJson,
      cadenceJson: cadenceJson ?? this.cadenceJson,
      workTemplateJson: workTemplateJson ?? this.workTemplateJson,
      enabled: enabled ?? this.enabled,
      nextDueAt: nextDueAt ?? this.nextDueAt,
      needsReassignment: needsReassignment ?? this.needsReassignment,
      secretId: secretId ?? this.secretId,
      secretTodoId: secretTodoId ?? this.secretTodoId,
      secretDenied: secretDenied ?? this.secretDenied,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (profileId.present) {
      map['profile_id'] = Variable<String>(profileId.value);
    }
    if (ownerAgentId.present) {
      map['owner_agent_id'] = Variable<String>(ownerAgentId.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (projectsJson.present) {
      map['projects_json'] = Variable<String>(projectsJson.value);
    }
    if (cadenceJson.present) {
      map['cadence_json'] = Variable<String>(cadenceJson.value);
    }
    if (workTemplateJson.present) {
      map['work_template_json'] = Variable<String>(workTemplateJson.value);
    }
    if (enabled.present) {
      map['enabled'] = Variable<bool>(enabled.value);
    }
    if (nextDueAt.present) {
      map['next_due_at'] = Variable<int>(nextDueAt.value);
    }
    if (needsReassignment.present) {
      map['needs_reassignment'] = Variable<bool>(needsReassignment.value);
    }
    if (secretId.present) {
      map['secret_id'] = Variable<String>(secretId.value);
    }
    if (secretTodoId.present) {
      map['secret_todo_id'] = Variable<String>(secretTodoId.value);
    }
    if (secretDenied.present) {
      map['secret_denied'] = Variable<bool>(secretDenied.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<int>(updatedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesoriDutiesTableCompanion(')
          ..write('id: $id, ')
          ..write('profileId: $profileId, ')
          ..write('ownerAgentId: $ownerAgentId, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('projectsJson: $projectsJson, ')
          ..write('cadenceJson: $cadenceJson, ')
          ..write('workTemplateJson: $workTemplateJson, ')
          ..write('enabled: $enabled, ')
          ..write('nextDueAt: $nextDueAt, ')
          ..write('needsReassignment: $needsReassignment, ')
          ..write('secretId: $secretId, ')
          ..write('secretTodoId: $secretTodoId, ')
          ..write('secretDenied: $secretDenied, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }
}

mixin $SesoriAgentWorktreesTableTableToColumns implements Insertable<SesoriAgentWorktreeDto> {
  String get id;
  String get agentId;

  /// The catalog project of the repository the worktree belongs to.
  String get projectId;

  /// The worktree's folder, under the bridge's worktrees root.
  String get path;
  String get branch;

  /// UTC milliseconds.
  int get createdAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['agent_id'] = Variable<String>(agentId);
    map['project_id'] = Variable<String>(projectId);
    map['path'] = Variable<String>(path);
    map['branch'] = Variable<String>(branch);
    map['created_at'] = Variable<int>(createdAt);
    return map;
  }
}

class $SesoriAgentWorktreesTableTable extends SesoriAgentWorktreesTable
    with TableInfo<$SesoriAgentWorktreesTableTable, SesoriAgentWorktreeDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SesoriAgentWorktreesTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _agentIdMeta = const VerificationMeta(
    'agentId',
  );
  @override
  late final GeneratedColumn<String> agentId = GeneratedColumn<String>(
    'agent_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sesori_agents (id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _projectIdMeta = const VerificationMeta(
    'projectId',
  );
  @override
  late final GeneratedColumn<String> projectId = GeneratedColumn<String>(
    'project_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _pathMeta = const VerificationMeta('path');
  @override
  late final GeneratedColumn<String> path = GeneratedColumn<String>(
    'path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _branchMeta = const VerificationMeta('branch');
  @override
  late final GeneratedColumn<String> branch = GeneratedColumn<String>(
    'branch',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    agentId,
    projectId,
    path,
    branch,
    createdAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sesori_agent_worktrees';
  @override
  VerificationContext validateIntegrity(
    Insertable<SesoriAgentWorktreeDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('agent_id')) {
      context.handle(
        _agentIdMeta,
        agentId.isAcceptableOrUnknown(data['agent_id']!, _agentIdMeta),
      );
    } else if (isInserting) {
      context.missing(_agentIdMeta);
    }
    if (data.containsKey('project_id')) {
      context.handle(
        _projectIdMeta,
        projectId.isAcceptableOrUnknown(data['project_id']!, _projectIdMeta),
      );
    } else if (isInserting) {
      context.missing(_projectIdMeta);
    }
    if (data.containsKey('path')) {
      context.handle(
        _pathMeta,
        path.isAcceptableOrUnknown(data['path']!, _pathMeta),
      );
    } else if (isInserting) {
      context.missing(_pathMeta);
    }
    if (data.containsKey('branch')) {
      context.handle(
        _branchMeta,
        branch.isAcceptableOrUnknown(data['branch']!, _branchMeta),
      );
    } else if (isInserting) {
      context.missing(_branchMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  SesoriAgentWorktreeDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SesoriAgentWorktreeDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      agentId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}agent_id'],
      )!,
      projectId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}project_id'],
      )!,
      path: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}path'],
      )!,
      branch: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}branch'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
    );
  }

  @override
  $SesoriAgentWorktreesTableTable createAlias(String alias) {
    return $SesoriAgentWorktreesTableTable(attachedDatabase, alias);
  }

  @override
  bool get withoutRowId => true;
}

class SesoriAgentWorktreeDto extends DataClass with $SesoriAgentWorktreesTableTableToColumns {
  @override
  final String id;
  @override
  final String agentId;

  /// The catalog project of the repository the worktree belongs to.
  @override
  final String projectId;

  /// The worktree's folder, under the bridge's worktrees root.
  @override
  final String path;
  @override
  final String branch;

  /// UTC milliseconds.
  @override
  final int createdAt;
  const SesoriAgentWorktreeDto({
    required this.id,
    required this.agentId,
    required this.projectId,
    required this.path,
    required this.branch,
    required this.createdAt,
  });
  SesoriAgentWorktreesTableCompanion toCompanion(bool nullToAbsent) {
    return SesoriAgentWorktreesTableCompanion(
      id: Value(id),
      agentId: Value(agentId),
      projectId: Value(projectId),
      path: Value(path),
      branch: Value(branch),
      createdAt: Value(createdAt),
    );
  }

  factory SesoriAgentWorktreeDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SesoriAgentWorktreeDto(
      id: serializer.fromJson<String>(json['id']),
      agentId: serializer.fromJson<String>(json['agentId']),
      projectId: serializer.fromJson<String>(json['projectId']),
      path: serializer.fromJson<String>(json['path']),
      branch: serializer.fromJson<String>(json['branch']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'agentId': serializer.toJson<String>(agentId),
      'projectId': serializer.toJson<String>(projectId),
      'path': serializer.toJson<String>(path),
      'branch': serializer.toJson<String>(branch),
      'createdAt': serializer.toJson<int>(createdAt),
    };
  }

  SesoriAgentWorktreeDto copyWith({
    String? id,
    String? agentId,
    String? projectId,
    String? path,
    String? branch,
    int? createdAt,
  }) => SesoriAgentWorktreeDto(
    id: id ?? this.id,
    agentId: agentId ?? this.agentId,
    projectId: projectId ?? this.projectId,
    path: path ?? this.path,
    branch: branch ?? this.branch,
    createdAt: createdAt ?? this.createdAt,
  );
  SesoriAgentWorktreeDto copyWithCompanion(
    SesoriAgentWorktreesTableCompanion data,
  ) {
    return SesoriAgentWorktreeDto(
      id: data.id.present ? data.id.value : this.id,
      agentId: data.agentId.present ? data.agentId.value : this.agentId,
      projectId: data.projectId.present ? data.projectId.value : this.projectId,
      path: data.path.present ? data.path.value : this.path,
      branch: data.branch.present ? data.branch.value : this.branch,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SesoriAgentWorktreeDto(')
          ..write('id: $id, ')
          ..write('agentId: $agentId, ')
          ..write('projectId: $projectId, ')
          ..write('path: $path, ')
          ..write('branch: $branch, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, agentId, projectId, path, branch, createdAt);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SesoriAgentWorktreeDto &&
          other.id == this.id &&
          other.agentId == this.agentId &&
          other.projectId == this.projectId &&
          other.path == this.path &&
          other.branch == this.branch &&
          other.createdAt == this.createdAt);
}

class SesoriAgentWorktreesTableCompanion extends UpdateCompanion<SesoriAgentWorktreeDto> {
  final Value<String> id;
  final Value<String> agentId;
  final Value<String> projectId;
  final Value<String> path;
  final Value<String> branch;
  final Value<int> createdAt;
  const SesoriAgentWorktreesTableCompanion({
    this.id = const Value.absent(),
    this.agentId = const Value.absent(),
    this.projectId = const Value.absent(),
    this.path = const Value.absent(),
    this.branch = const Value.absent(),
    this.createdAt = const Value.absent(),
  });
  SesoriAgentWorktreesTableCompanion.insert({
    required String id,
    required String agentId,
    required String projectId,
    required String path,
    required String branch,
    required int createdAt,
  }) : id = Value(id),
       agentId = Value(agentId),
       projectId = Value(projectId),
       path = Value(path),
       branch = Value(branch),
       createdAt = Value(createdAt);
  static Insertable<SesoriAgentWorktreeDto> custom({
    Expression<String>? id,
    Expression<String>? agentId,
    Expression<String>? projectId,
    Expression<String>? path,
    Expression<String>? branch,
    Expression<int>? createdAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (agentId != null) 'agent_id': agentId,
      if (projectId != null) 'project_id': projectId,
      if (path != null) 'path': path,
      if (branch != null) 'branch': branch,
      if (createdAt != null) 'created_at': createdAt,
    });
  }

  SesoriAgentWorktreesTableCompanion copyWith({
    Value<String>? id,
    Value<String>? agentId,
    Value<String>? projectId,
    Value<String>? path,
    Value<String>? branch,
    Value<int>? createdAt,
  }) {
    return SesoriAgentWorktreesTableCompanion(
      id: id ?? this.id,
      agentId: agentId ?? this.agentId,
      projectId: projectId ?? this.projectId,
      path: path ?? this.path,
      branch: branch ?? this.branch,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (agentId.present) {
      map['agent_id'] = Variable<String>(agentId.value);
    }
    if (projectId.present) {
      map['project_id'] = Variable<String>(projectId.value);
    }
    if (path.present) {
      map['path'] = Variable<String>(path.value);
    }
    if (branch.present) {
      map['branch'] = Variable<String>(branch.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SesoriAgentWorktreesTableCompanion(')
          ..write('id: $id, ')
          ..write('agentId: $agentId, ')
          ..write('projectId: $projectId, ')
          ..write('path: $path, ')
          ..write('branch: $branch, ')
          ..write('createdAt: $createdAt')
          ..write(')'))
        .toString();
  }
}

mixin $PersistentSecretsTableTableToColumns implements Insertable<PersistentSecretDto> {
  String get id;

  /// The title of the question that asked for it.
  String get title;

  /// The [PageSecretForm] name.
  String get form;

  /// The sessions its answer notice went to, the only ones that may use it.
  Set<String> get receiverSessionIds;

  /// UTC milliseconds.
  int get receivedAt;
  bool get alwaysAllowed;

  /// UTC milliseconds; null before its first run.
  int? get lastUsedAt;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['title'] = Variable<String>(title);
    map['form'] = Variable<String>(form);
    {
      map['receiver_session_ids'] = Variable<String>(
        $PersistentSecretsTableTable.$converterreceiverSessionIds.toSql(
          receiverSessionIds,
        ),
      );
    }
    map['received_at'] = Variable<int>(receivedAt);
    map['always_allowed'] = Variable<bool>(alwaysAllowed);
    if (!nullToAbsent || lastUsedAt != null) {
      map['last_used_at'] = Variable<int>(lastUsedAt);
    }
    return map;
  }
}

class $PersistentSecretsTableTable extends PersistentSecretsTable
    with TableInfo<$PersistentSecretsTableTable, PersistentSecretDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PersistentSecretsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _titleMeta = const VerificationMeta('title');
  @override
  late final GeneratedColumn<String> title = GeneratedColumn<String>(
    'title',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _formMeta = const VerificationMeta('form');
  @override
  late final GeneratedColumn<String> form = GeneratedColumn<String>(
    'form',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<Set<String>, String> receiverSessionIds =
      GeneratedColumn<String>(
        'receiver_session_ids',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<Set<String>>(
        $PersistentSecretsTableTable.$converterreceiverSessionIds,
      );
  static const VerificationMeta _receivedAtMeta = const VerificationMeta(
    'receivedAt',
  );
  @override
  late final GeneratedColumn<int> receivedAt = GeneratedColumn<int>(
    'received_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _alwaysAllowedMeta = const VerificationMeta(
    'alwaysAllowed',
  );
  @override
  late final GeneratedColumn<bool> alwaysAllowed = GeneratedColumn<bool>(
    'always_allowed',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("always_allowed" IN (0, 1))',
    ),
  );
  static const VerificationMeta _lastUsedAtMeta = const VerificationMeta(
    'lastUsedAt',
  );
  @override
  late final GeneratedColumn<int> lastUsedAt = GeneratedColumn<int>(
    'last_used_at',
    aliasedName,
    true,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    title,
    form,
    receiverSessionIds,
    receivedAt,
    alwaysAllowed,
    lastUsedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'persistent_secrets';
  @override
  VerificationContext validateIntegrity(
    Insertable<PersistentSecretDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('title')) {
      context.handle(
        _titleMeta,
        title.isAcceptableOrUnknown(data['title']!, _titleMeta),
      );
    } else if (isInserting) {
      context.missing(_titleMeta);
    }
    if (data.containsKey('form')) {
      context.handle(
        _formMeta,
        form.isAcceptableOrUnknown(data['form']!, _formMeta),
      );
    } else if (isInserting) {
      context.missing(_formMeta);
    }
    if (data.containsKey('received_at')) {
      context.handle(
        _receivedAtMeta,
        receivedAt.isAcceptableOrUnknown(data['received_at']!, _receivedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_receivedAtMeta);
    }
    if (data.containsKey('always_allowed')) {
      context.handle(
        _alwaysAllowedMeta,
        alwaysAllowed.isAcceptableOrUnknown(
          data['always_allowed']!,
          _alwaysAllowedMeta,
        ),
      );
    } else if (isInserting) {
      context.missing(_alwaysAllowedMeta);
    }
    if (data.containsKey('last_used_at')) {
      context.handle(
        _lastUsedAtMeta,
        lastUsedAt.isAcceptableOrUnknown(
          data['last_used_at']!,
          _lastUsedAtMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PersistentSecretDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PersistentSecretDto(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      title: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}title'],
      )!,
      form: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}form'],
      )!,
      receiverSessionIds: $PersistentSecretsTableTable.$converterreceiverSessionIds.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}receiver_session_ids'],
        )!,
      ),
      receivedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}received_at'],
      )!,
      alwaysAllowed: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}always_allowed'],
      )!,
      lastUsedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}last_used_at'],
      ),
    );
  }

  @override
  $PersistentSecretsTableTable createAlias(String alias) {
    return $PersistentSecretsTableTable(attachedDatabase, alias);
  }

  static TypeConverter<Set<String>, String> $converterreceiverSessionIds = const SessionIdsConverter();
  @override
  bool get withoutRowId => true;
}

class PersistentSecretDto extends DataClass with $PersistentSecretsTableTableToColumns {
  @override
  final String id;

  /// The title of the question that asked for it.
  @override
  final String title;

  /// The [PageSecretForm] name.
  @override
  final String form;

  /// The sessions its answer notice went to, the only ones that may use it.
  @override
  final Set<String> receiverSessionIds;

  /// UTC milliseconds.
  @override
  final int receivedAt;
  @override
  final bool alwaysAllowed;

  /// UTC milliseconds; null before its first run.
  @override
  final int? lastUsedAt;
  const PersistentSecretDto({
    required this.id,
    required this.title,
    required this.form,
    required this.receiverSessionIds,
    required this.receivedAt,
    required this.alwaysAllowed,
    this.lastUsedAt,
  });
  PersistentSecretsTableCompanion toCompanion(bool nullToAbsent) {
    return PersistentSecretsTableCompanion(
      id: Value(id),
      title: Value(title),
      form: Value(form),
      receiverSessionIds: Value(receiverSessionIds),
      receivedAt: Value(receivedAt),
      alwaysAllowed: Value(alwaysAllowed),
      lastUsedAt: lastUsedAt == null && nullToAbsent ? const Value.absent() : Value(lastUsedAt),
    );
  }

  factory PersistentSecretDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PersistentSecretDto(
      id: serializer.fromJson<String>(json['id']),
      title: serializer.fromJson<String>(json['title']),
      form: serializer.fromJson<String>(json['form']),
      receiverSessionIds: serializer.fromJson<Set<String>>(
        json['receiverSessionIds'],
      ),
      receivedAt: serializer.fromJson<int>(json['receivedAt']),
      alwaysAllowed: serializer.fromJson<bool>(json['alwaysAllowed']),
      lastUsedAt: serializer.fromJson<int?>(json['lastUsedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'title': serializer.toJson<String>(title),
      'form': serializer.toJson<String>(form),
      'receiverSessionIds': serializer.toJson<Set<String>>(receiverSessionIds),
      'receivedAt': serializer.toJson<int>(receivedAt),
      'alwaysAllowed': serializer.toJson<bool>(alwaysAllowed),
      'lastUsedAt': serializer.toJson<int?>(lastUsedAt),
    };
  }

  PersistentSecretDto copyWith({
    String? id,
    String? title,
    String? form,
    Set<String>? receiverSessionIds,
    int? receivedAt,
    bool? alwaysAllowed,
    Value<int?> lastUsedAt = const Value.absent(),
  }) => PersistentSecretDto(
    id: id ?? this.id,
    title: title ?? this.title,
    form: form ?? this.form,
    receiverSessionIds: receiverSessionIds ?? this.receiverSessionIds,
    receivedAt: receivedAt ?? this.receivedAt,
    alwaysAllowed: alwaysAllowed ?? this.alwaysAllowed,
    lastUsedAt: lastUsedAt.present ? lastUsedAt.value : this.lastUsedAt,
  );
  PersistentSecretDto copyWithCompanion(PersistentSecretsTableCompanion data) {
    return PersistentSecretDto(
      id: data.id.present ? data.id.value : this.id,
      title: data.title.present ? data.title.value : this.title,
      form: data.form.present ? data.form.value : this.form,
      receiverSessionIds: data.receiverSessionIds.present ? data.receiverSessionIds.value : this.receiverSessionIds,
      receivedAt: data.receivedAt.present ? data.receivedAt.value : this.receivedAt,
      alwaysAllowed: data.alwaysAllowed.present ? data.alwaysAllowed.value : this.alwaysAllowed,
      lastUsedAt: data.lastUsedAt.present ? data.lastUsedAt.value : this.lastUsedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PersistentSecretDto(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('form: $form, ')
          ..write('receiverSessionIds: $receiverSessionIds, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('alwaysAllowed: $alwaysAllowed, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
    id,
    title,
    form,
    receiverSessionIds,
    receivedAt,
    alwaysAllowed,
    lastUsedAt,
  );
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PersistentSecretDto &&
          other.id == this.id &&
          other.title == this.title &&
          other.form == this.form &&
          other.receiverSessionIds == this.receiverSessionIds &&
          other.receivedAt == this.receivedAt &&
          other.alwaysAllowed == this.alwaysAllowed &&
          other.lastUsedAt == this.lastUsedAt);
}

class PersistentSecretsTableCompanion extends UpdateCompanion<PersistentSecretDto> {
  final Value<String> id;
  final Value<String> title;
  final Value<String> form;
  final Value<Set<String>> receiverSessionIds;
  final Value<int> receivedAt;
  final Value<bool> alwaysAllowed;
  final Value<int?> lastUsedAt;
  const PersistentSecretsTableCompanion({
    this.id = const Value.absent(),
    this.title = const Value.absent(),
    this.form = const Value.absent(),
    this.receiverSessionIds = const Value.absent(),
    this.receivedAt = const Value.absent(),
    this.alwaysAllowed = const Value.absent(),
    this.lastUsedAt = const Value.absent(),
  });
  PersistentSecretsTableCompanion.insert({
    required String id,
    required String title,
    required String form,
    required Set<String> receiverSessionIds,
    required int receivedAt,
    required bool alwaysAllowed,
    this.lastUsedAt = const Value.absent(),
  }) : id = Value(id),
       title = Value(title),
       form = Value(form),
       receiverSessionIds = Value(receiverSessionIds),
       receivedAt = Value(receivedAt),
       alwaysAllowed = Value(alwaysAllowed);
  static Insertable<PersistentSecretDto> custom({
    Expression<String>? id,
    Expression<String>? title,
    Expression<String>? form,
    Expression<String>? receiverSessionIds,
    Expression<int>? receivedAt,
    Expression<bool>? alwaysAllowed,
    Expression<int>? lastUsedAt,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (title != null) 'title': title,
      if (form != null) 'form': form,
      if (receiverSessionIds != null) 'receiver_session_ids': receiverSessionIds,
      if (receivedAt != null) 'received_at': receivedAt,
      if (alwaysAllowed != null) 'always_allowed': alwaysAllowed,
      if (lastUsedAt != null) 'last_used_at': lastUsedAt,
    });
  }

  PersistentSecretsTableCompanion copyWith({
    Value<String>? id,
    Value<String>? title,
    Value<String>? form,
    Value<Set<String>>? receiverSessionIds,
    Value<int>? receivedAt,
    Value<bool>? alwaysAllowed,
    Value<int?>? lastUsedAt,
  }) {
    return PersistentSecretsTableCompanion(
      id: id ?? this.id,
      title: title ?? this.title,
      form: form ?? this.form,
      receiverSessionIds: receiverSessionIds ?? this.receiverSessionIds,
      receivedAt: receivedAt ?? this.receivedAt,
      alwaysAllowed: alwaysAllowed ?? this.alwaysAllowed,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (title.present) {
      map['title'] = Variable<String>(title.value);
    }
    if (form.present) {
      map['form'] = Variable<String>(form.value);
    }
    if (receiverSessionIds.present) {
      map['receiver_session_ids'] = Variable<String>(
        $PersistentSecretsTableTable.$converterreceiverSessionIds.toSql(
          receiverSessionIds.value,
        ),
      );
    }
    if (receivedAt.present) {
      map['received_at'] = Variable<int>(receivedAt.value);
    }
    if (alwaysAllowed.present) {
      map['always_allowed'] = Variable<bool>(alwaysAllowed.value);
    }
    if (lastUsedAt.present) {
      map['last_used_at'] = Variable<int>(lastUsedAt.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PersistentSecretsTableCompanion(')
          ..write('id: $id, ')
          ..write('title: $title, ')
          ..write('form: $form, ')
          ..write('receiverSessionIds: $receiverSessionIds, ')
          ..write('receivedAt: $receivedAt, ')
          ..write('alwaysAllowed: $alwaysAllowed, ')
          ..write('lastUsedAt: $lastUsedAt')
          ..write(')'))
        .toString();
  }
}

mixin $WaitingPromptsTableTableToColumns implements Insertable<WaitingPromptDto> {
  String get sessionId;
  String get promptId;
  int get createdAt;
  WaitingPromptState get state;
  SendPromptRequest get requestJson;
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['session_id'] = Variable<String>(sessionId);
    map['prompt_id'] = Variable<String>(promptId);
    map['created_at'] = Variable<int>(createdAt);
    {
      map['state'] = Variable<String>(
        $WaitingPromptsTableTable.$converterstate.toSql(state),
      );
    }
    {
      map['request_json'] = Variable<String>(
        $WaitingPromptsTableTable.$converterrequestJson.toSql(requestJson),
      );
    }
    return map;
  }
}

class $WaitingPromptsTableTable extends WaitingPromptsTable
    with TableInfo<$WaitingPromptsTableTable, WaitingPromptDto> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $WaitingPromptsTableTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _sessionIdMeta = const VerificationMeta(
    'sessionId',
  );
  @override
  late final GeneratedColumn<String> sessionId = GeneratedColumn<String>(
    'session_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES sessions_table (session_id) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _promptIdMeta = const VerificationMeta(
    'promptId',
  );
  @override
  late final GeneratedColumn<String> promptId = GeneratedColumn<String>(
    'prompt_id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<int> createdAt = GeneratedColumn<int>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  @override
  late final GeneratedColumnWithTypeConverter<WaitingPromptState, String> state =
      GeneratedColumn<String>(
        'state',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<WaitingPromptState>(
        $WaitingPromptsTableTable.$converterstate,
      );
  @override
  late final GeneratedColumnWithTypeConverter<SendPromptRequest, String> requestJson =
      GeneratedColumn<String>(
        'request_json',
        aliasedName,
        false,
        type: DriftSqlType.string,
        requiredDuringInsert: true,
      ).withConverter<SendPromptRequest>(
        $WaitingPromptsTableTable.$converterrequestJson,
      );
  @override
  List<GeneratedColumn> get $columns => [
    sessionId,
    promptId,
    createdAt,
    state,
    requestJson,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'waiting_prompts';
  @override
  VerificationContext validateIntegrity(
    Insertable<WaitingPromptDto> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('session_id')) {
      context.handle(
        _sessionIdMeta,
        sessionId.isAcceptableOrUnknown(data['session_id']!, _sessionIdMeta),
      );
    } else if (isInserting) {
      context.missing(_sessionIdMeta);
    }
    if (data.containsKey('prompt_id')) {
      context.handle(
        _promptIdMeta,
        promptId.isAcceptableOrUnknown(data['prompt_id']!, _promptIdMeta),
      );
    } else if (isInserting) {
      context.missing(_promptIdMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {sessionId, promptId};
  @override
  WaitingPromptDto map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return WaitingPromptDto(
      sessionId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}session_id'],
      )!,
      promptId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}prompt_id'],
      )!,
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}created_at'],
      )!,
      state: $WaitingPromptsTableTable.$converterstate.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}state'],
        )!,
      ),
      requestJson: $WaitingPromptsTableTable.$converterrequestJson.fromSql(
        attachedDatabase.typeMapping.read(
          DriftSqlType.string,
          data['${effectivePrefix}request_json'],
        )!,
      ),
    );
  }

  @override
  $WaitingPromptsTableTable createAlias(String alias) {
    return $WaitingPromptsTableTable(attachedDatabase, alias);
  }

  static JsonTypeConverter2<WaitingPromptState, String, String> $converterstate =
      const EnumNameConverter<WaitingPromptState>(
        WaitingPromptState.values,
      );
  static TypeConverter<SendPromptRequest, String> $converterrequestJson = const SendPromptRequestConverter();
}

class WaitingPromptDto extends DataClass with $WaitingPromptsTableTableToColumns {
  @override
  final String sessionId;
  @override
  final String promptId;
  @override
  final int createdAt;
  @override
  final WaitingPromptState state;
  @override
  final SendPromptRequest requestJson;
  const WaitingPromptDto({
    required this.sessionId,
    required this.promptId,
    required this.createdAt,
    required this.state,
    required this.requestJson,
  });
  WaitingPromptsTableCompanion toCompanion(bool nullToAbsent) {
    return WaitingPromptsTableCompanion(
      sessionId: Value(sessionId),
      promptId: Value(promptId),
      createdAt: Value(createdAt),
      state: Value(state),
      requestJson: Value(requestJson),
    );
  }

  factory WaitingPromptDto.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return WaitingPromptDto(
      sessionId: serializer.fromJson<String>(json['sessionId']),
      promptId: serializer.fromJson<String>(json['promptId']),
      createdAt: serializer.fromJson<int>(json['createdAt']),
      state: $WaitingPromptsTableTable.$converterstate.fromJson(
        serializer.fromJson<String>(json['state']),
      ),
      requestJson: serializer.fromJson<SendPromptRequest>(json['requestJson']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'sessionId': serializer.toJson<String>(sessionId),
      'promptId': serializer.toJson<String>(promptId),
      'createdAt': serializer.toJson<int>(createdAt),
      'state': serializer.toJson<String>(
        $WaitingPromptsTableTable.$converterstate.toJson(state),
      ),
      'requestJson': serializer.toJson<SendPromptRequest>(requestJson),
    };
  }

  WaitingPromptDto copyWith({
    String? sessionId,
    String? promptId,
    int? createdAt,
    WaitingPromptState? state,
    SendPromptRequest? requestJson,
  }) => WaitingPromptDto(
    sessionId: sessionId ?? this.sessionId,
    promptId: promptId ?? this.promptId,
    createdAt: createdAt ?? this.createdAt,
    state: state ?? this.state,
    requestJson: requestJson ?? this.requestJson,
  );
  WaitingPromptDto copyWithCompanion(WaitingPromptsTableCompanion data) {
    return WaitingPromptDto(
      sessionId: data.sessionId.present ? data.sessionId.value : this.sessionId,
      promptId: data.promptId.present ? data.promptId.value : this.promptId,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      state: data.state.present ? data.state.value : this.state,
      requestJson: data.requestJson.present ? data.requestJson.value : this.requestJson,
    );
  }

  @override
  String toString() {
    return (StringBuffer('WaitingPromptDto(')
          ..write('sessionId: $sessionId, ')
          ..write('promptId: $promptId, ')
          ..write('createdAt: $createdAt, ')
          ..write('state: $state, ')
          ..write('requestJson: $requestJson')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(sessionId, promptId, createdAt, state, requestJson);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is WaitingPromptDto &&
          other.sessionId == this.sessionId &&
          other.promptId == this.promptId &&
          other.createdAt == this.createdAt &&
          other.state == this.state &&
          other.requestJson == this.requestJson);
}

class WaitingPromptsTableCompanion extends UpdateCompanion<WaitingPromptDto> {
  final Value<String> sessionId;
  final Value<String> promptId;
  final Value<int> createdAt;
  final Value<WaitingPromptState> state;
  final Value<SendPromptRequest> requestJson;
  final Value<int> rowid;
  const WaitingPromptsTableCompanion({
    this.sessionId = const Value.absent(),
    this.promptId = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.state = const Value.absent(),
    this.requestJson = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  WaitingPromptsTableCompanion.insert({
    required String sessionId,
    required String promptId,
    required int createdAt,
    required WaitingPromptState state,
    required SendPromptRequest requestJson,
    this.rowid = const Value.absent(),
  }) : sessionId = Value(sessionId),
       promptId = Value(promptId),
       createdAt = Value(createdAt),
       state = Value(state),
       requestJson = Value(requestJson);
  static Insertable<WaitingPromptDto> custom({
    Expression<String>? sessionId,
    Expression<String>? promptId,
    Expression<int>? createdAt,
    Expression<String>? state,
    Expression<String>? requestJson,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (sessionId != null) 'session_id': sessionId,
      if (promptId != null) 'prompt_id': promptId,
      if (createdAt != null) 'created_at': createdAt,
      if (state != null) 'state': state,
      if (requestJson != null) 'request_json': requestJson,
      if (rowid != null) 'rowid': rowid,
    });
  }

  WaitingPromptsTableCompanion copyWith({
    Value<String>? sessionId,
    Value<String>? promptId,
    Value<int>? createdAt,
    Value<WaitingPromptState>? state,
    Value<SendPromptRequest>? requestJson,
    Value<int>? rowid,
  }) {
    return WaitingPromptsTableCompanion(
      sessionId: sessionId ?? this.sessionId,
      promptId: promptId ?? this.promptId,
      createdAt: createdAt ?? this.createdAt,
      state: state ?? this.state,
      requestJson: requestJson ?? this.requestJson,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (sessionId.present) {
      map['session_id'] = Variable<String>(sessionId.value);
    }
    if (promptId.present) {
      map['prompt_id'] = Variable<String>(promptId.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<int>(createdAt.value);
    }
    if (state.present) {
      map['state'] = Variable<String>(
        $WaitingPromptsTableTable.$converterstate.toSql(state.value),
      );
    }
    if (requestJson.present) {
      map['request_json'] = Variable<String>(
        $WaitingPromptsTableTable.$converterrequestJson.toSql(
          requestJson.value,
        ),
      );
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('WaitingPromptsTableCompanion(')
          ..write('sessionId: $sessionId, ')
          ..write('promptId: $promptId, ')
          ..write('createdAt: $createdAt, ')
          ..write('state: $state, ')
          ..write('requestJson: $requestJson, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $ProjectsTableTable projectsTable = $ProjectsTableTable(this);
  late final $HarnessAccountsTableTable harnessAccountsTable = $HarnessAccountsTableTable(this);
  late final $ScheduledTasksTableTable scheduledTasksTable = $ScheduledTasksTableTable(this);
  late final $SessionTableTable sessionTable = $SessionTableTable(this);
  late final $DeletedSessionsTableTable deletedSessionsTable = $DeletedSessionsTableTable(this);
  late final $CatalogHydrationsTableTable catalogHydrationsTable = $CatalogHydrationsTableTable(this);
  late final $SessionOptionsCacheTableTable sessionOptionsCacheTable = $SessionOptionsCacheTableTable(this);
  late final $NewSessionDefaultsTableTable newSessionDefaultsTable = $NewSessionDefaultsTableTable(this);
  late final $AcceptedPromptsTableTable acceptedPromptsTable = $AcceptedPromptsTableTable(this);
  late final $SessionContinuationTableTable sessionContinuationTable = $SessionContinuationTableTable(this);
  late final $SideChatExchangesTableTable sideChatExchangesTable = $SideChatExchangesTableTable(this);
  late final $ScheduledTaskRunsTableTable scheduledTaskRunsTable = $ScheduledTaskRunsTableTable(this);
  late final $SessionRunningTurnsTableTable sessionRunningTurnsTable = $SessionRunningTurnsTableTable(this);
  late final $SessionInterruptionsTableTable sessionInterruptionsTable = $SessionInterruptionsTableTable(this);
  late final $AgentPagesTableTable agentPagesTable = $AgentPagesTableTable(
    this,
  );
  late final $SessionWakeUpsTableTable sessionWakeUpsTable = $SessionWakeUpsTableTable(this);
  late final $SesoriToolSessionRecordsTableTable sesoriToolSessionRecordsTable = $SesoriToolSessionRecordsTableTable(
    this,
  );
  late final $SesoriToolRecordsTableTable sesoriToolRecordsTable = $SesoriToolRecordsTableTable(this);
  late final $SesoriProfilesTableTable sesoriProfilesTable = $SesoriProfilesTableTable(this);
  late final $SesoriAgentsTableTable sesoriAgentsTable = $SesoriAgentsTableTable(this);
  late final $SesoriQuestionPagesTableTable sesoriQuestionPagesTable = $SesoriQuestionPagesTableTable(this);
  late final $SesoriTodosTableTable sesoriTodosTable = $SesoriTodosTableTable(
    this,
  );
  late final $SesoriDutiesTableTable sesoriDutiesTable = $SesoriDutiesTableTable(this);
  late final $SesoriAgentWorktreesTableTable sesoriAgentWorktreesTable = $SesoriAgentWorktreesTableTable(this);
  late final $PersistentSecretsTableTable persistentSecretsTable = $PersistentSecretsTableTable(this);
  late final $WaitingPromptsTableTable waitingPromptsTable = $WaitingPromptsTableTable(this);
  late final Index idxProjectsUpdated = Index(
    'idx_projects_updated',
    'CREATE INDEX idx_projects_updated ON projects_table (updated_at DESC, project_id DESC)',
  );
  late final Index idxSessionsPluginBackend = Index(
    'idx_sessions_plugin_backend',
    'CREATE UNIQUE INDEX idx_sessions_plugin_backend ON sessions_table (plugin_id, backend_session_id)',
  );
  late final Index idxSessionsRoots = Index(
    'idx_sessions_roots',
    'CREATE INDEX idx_sessions_roots ON sessions_table (project_id, parent_session_id, updated_at, session_id)',
  );
  late final Index idxSessionsChildren = Index(
    'idx_sessions_children',
    'CREATE INDEX idx_sessions_children ON sessions_table (parent_session_id, updated_at, session_id)',
  );
  late final Index idxSessionsForkedFrom = Index(
    'idx_sessions_forked_from',
    'CREATE INDEX idx_sessions_forked_from ON sessions_table (forked_from_session_id)',
  );
  late final Index idxSideChatExchangesSession = Index(
    'idx_side_chat_exchanges_session',
    'CREATE INDEX idx_side_chat_exchanges_session ON side_chat_exchanges (session_id, side_chat_id, answered_at)',
  );
  late final Index idxScheduledTasksNextDue = Index(
    'idx_scheduled_tasks_next_due',
    'CREATE INDEX idx_scheduled_tasks_next_due ON scheduled_tasks (next_due_at)',
  );
  late final Index idxScheduledTaskRunsTask = Index(
    'idx_scheduled_task_runs_task',
    'CREATE INDEX idx_scheduled_task_runs_task ON scheduled_task_runs (task_id, fired_at)',
  );
  late final Index idxScheduledTaskRunsSession = Index(
    'idx_scheduled_task_runs_session',
    'CREATE INDEX idx_scheduled_task_runs_session ON scheduled_task_runs (session_id)',
  );
  late final Index idxAgentPagesStatusRoot = Index(
    'idx_agent_pages_status_root',
    'CREATE INDEX idx_agent_pages_status_root ON agent_pages (status, root_session_id)',
  );
  late final Index idxSessionWakeUpsNextDue = Index(
    'idx_session_wake_ups_next_due',
    'CREATE INDEX idx_session_wake_ups_next_due ON session_wake_ups (next_due_at)',
  );
  late final Index idxSessionWakeUpsSession = Index(
    'idx_session_wake_ups_session',
    'CREATE INDEX idx_session_wake_ups_session ON session_wake_ups (session_id)',
  );
  late final Index idxSesoriToolSessionRecordsSession = Index(
    'idx_sesori_tool_session_records_session',
    'CREATE INDEX idx_sesori_tool_session_records_session ON sesori_tool_session_records (session_id)',
  );
  late final Index idxSesoriAgentsSession = Index(
    'idx_sesori_agents_session',
    'CREATE UNIQUE INDEX idx_sesori_agents_session ON sesori_agents (session_id)',
  );
  late final Index idxSesoriAgentsOneOrchestrator = Index(
    'idx_sesori_agents_one_orchestrator',
    'CREATE UNIQUE INDEX idx_sesori_agents_one_orchestrator ON sesori_agents (profile_id) WHERE kind = \'orchestrator\'',
  );
  late final Index idxSesoriQuestionPagesProfileStatus = Index(
    'idx_sesori_question_pages_profile_status',
    'CREATE INDEX idx_sesori_question_pages_profile_status ON sesori_question_pages (profile_id, status)',
  );
  late final Index idxSesoriTodosProfileStatus = Index(
    'idx_sesori_todos_profile_status',
    'CREATE INDEX idx_sesori_todos_profile_status ON sesori_todos (profile_id, status)',
  );
  late final Index idxSesoriDutiesNextDue = Index(
    'idx_sesori_duties_next_due',
    'CREATE INDEX idx_sesori_duties_next_due ON sesori_duties (next_due_at)',
  );
  late final Index idxSesoriDutiesProfile = Index(
    'idx_sesori_duties_profile',
    'CREATE INDEX idx_sesori_duties_profile ON sesori_duties (profile_id, created_at)',
  );
  late final Index idxSesoriAgentWorktreesPath = Index(
    'idx_sesori_agent_worktrees_path',
    'CREATE UNIQUE INDEX idx_sesori_agent_worktrees_path ON sesori_agent_worktrees (path)',
  );
  late final Index idxSesoriAgentWorktreesAgent = Index(
    'idx_sesori_agent_worktrees_agent',
    'CREATE INDEX idx_sesori_agent_worktrees_agent ON sesori_agent_worktrees (agent_id, created_at)',
  );
  late final ProjectsDao projectsDao = ProjectsDao(this as AppDatabase);
  late final SessionDao sessionDao = SessionDao(this as AppDatabase);
  late final CatalogHydrationsDao catalogHydrationsDao = CatalogHydrationsDao(
    this as AppDatabase,
  );
  @override
  Iterable<TableInfo<Table, Object?>> get allTables => allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    projectsTable,
    harnessAccountsTable,
    scheduledTasksTable,
    sessionTable,
    deletedSessionsTable,
    catalogHydrationsTable,
    sessionOptionsCacheTable,
    newSessionDefaultsTable,
    acceptedPromptsTable,
    sessionContinuationTable,
    sideChatExchangesTable,
    scheduledTaskRunsTable,
    sessionRunningTurnsTable,
    sessionInterruptionsTable,
    agentPagesTable,
    sessionWakeUpsTable,
    sesoriToolSessionRecordsTable,
    sesoriToolRecordsTable,
    sesoriProfilesTable,
    sesoriAgentsTable,
    sesoriQuestionPagesTable,
    sesoriTodosTable,
    sesoriDutiesTable,
    sesoriAgentWorktreesTable,
    persistentSecretsTable,
    waitingPromptsTable,
    idxProjectsUpdated,
    idxSessionsPluginBackend,
    idxSessionsRoots,
    idxSessionsChildren,
    idxSessionsForkedFrom,
    idxSideChatExchangesSession,
    idxScheduledTasksNextDue,
    idxScheduledTaskRunsTask,
    idxScheduledTaskRunsSession,
    idxAgentPagesStatusRoot,
    idxSessionWakeUpsNextDue,
    idxSessionWakeUpsSession,
    idxSesoriToolSessionRecordsSession,
    idxSesoriAgentsSession,
    idxSesoriAgentsOneOrchestrator,
    idxSesoriQuestionPagesProfileStatus,
    idxSesoriTodosProfileStatus,
    idxSesoriDutiesNextDue,
    idxSesoriDutiesProfile,
    idxSesoriAgentWorktreesPath,
    idxSesoriAgentWorktreesAgent,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('scheduled_tasks', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'projects_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sessions_table', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sessions_table', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sessions_table', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'scheduled_tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sessions_table', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'harness_accounts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sessions_table', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'harness_accounts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('new_session_defaults_table', kind: UpdateKind.update),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_continuations', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('side_chat_exchanges', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'scheduled_tasks',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('scheduled_task_runs', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('scheduled_task_runs', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_running_turns', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_interruptions', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('agent_pages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('session_wake_ups', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [
        TableUpdate('sesori_tool_session_records', kind: UpdateKind.delete),
      ],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'harness_accounts',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_profiles', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sesori_profiles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_agents', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_agents', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sesori_profiles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_question_pages', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sesori_agents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_question_pages', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sesori_profiles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_todos', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sesori_agents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_todos', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sesori_profiles',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_duties', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sesori_agents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_duties', kind: UpdateKind.update)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sesori_agents',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('sesori_agent_worktrees', kind: UpdateKind.delete)],
    ),
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'sessions_table',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('waiting_prompts', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$ProjectsTableTableCreateCompanionBuilder = ProjectsTableCompanion Function({
  required String projectId,
  required String path,
  Value<bool> hidden,
  Value<String?> baseBranch,
  Value<String?> displayName,
  Value<int> createdAt,
  Value<int> updatedAt,
  required int projectionUpdatedAt,
});
typedef $$ProjectsTableTableUpdateCompanionBuilder = ProjectsTableCompanion Function({
  Value<String> projectId,
  Value<String> path,
  Value<bool> hidden,
  Value<String?> baseBranch,
  Value<String?> displayName,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> projectionUpdatedAt,
});

final class $$ProjectsTableTableReferences extends BaseReferences<_$AppDatabase, $ProjectsTableTable, ProjectDto> {
  $$ProjectsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$SessionTableTable, List<SessionDto>> _sessionTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.sessionTable,
        aliasName: 'projects_table__project_id__sessions_table__project_id',
      );

  $$SessionTableTableProcessedTableManager get sessionTableRefs {
    final manager = $$SessionTableTableTableManager($_db, $_db.sessionTable).filter(
      (f) => f.projectId.projectId.sqlEquals(
        $_itemColumn<String>('project_id')!,
      ),
    );

    final cache = $_typedResult.readTableOrNull(_sessionTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ProjectsTableTableFilterComposer extends Composer<_$AppDatabase, $ProjectsTableTable> {
  $$ProjectsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseBranch => $composableBuilder(
    column: $table.baseBranch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get projectionUpdatedAt => $composableBuilder(
    column: $table.projectionUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sessionTableRefs(
    Expression<bool> Function($$SessionTableTableFilterComposer f) f,
  ) {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProjectsTableTableOrderingComposer extends Composer<_$AppDatabase, $ProjectsTableTable> {
  $$ProjectsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get hidden => $composableBuilder(
    column: $table.hidden,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseBranch => $composableBuilder(
    column: $table.baseBranch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get projectionUpdatedAt => $composableBuilder(
    column: $table.projectionUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$ProjectsTableTableAnnotationComposer extends Composer<_$AppDatabase, $ProjectsTableTable> {
  $$ProjectsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get projectId => $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get path => $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<bool> get hidden => $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<String> get baseBranch => $composableBuilder(
    column: $table.baseBranch,
    builder: (column) => column,
  );

  GeneratedColumn<String> get displayName => $composableBuilder(
    column: $table.displayName,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get projectionUpdatedAt => $composableBuilder(
    column: $table.projectionUpdatedAt,
    builder: (column) => column,
  );

  Expression<T> sessionTableRefs<T extends Object>(
    Expression<T> Function($$SessionTableTableAnnotationComposer a) f,
  ) {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ProjectsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ProjectsTableTable,
          ProjectDto,
          $$ProjectsTableTableFilterComposer,
          $$ProjectsTableTableOrderingComposer,
          $$ProjectsTableTableAnnotationComposer,
          $$ProjectsTableTableCreateCompanionBuilder,
          $$ProjectsTableTableUpdateCompanionBuilder,
          (ProjectDto, $$ProjectsTableTableReferences),
          ProjectDto,
          PrefetchHooks Function({bool sessionTableRefs})
        > {
  $$ProjectsTableTableTableManager(_$AppDatabase db, $ProjectsTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ProjectsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ProjectsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$ProjectsTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> projectId = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<bool> hidden = const Value.absent(),
                Value<String?> baseBranch = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> projectionUpdatedAt = const Value.absent(),
              }) => ProjectsTableCompanion(
                projectId: projectId,
                path: path,
                hidden: hidden,
                baseBranch: baseBranch,
                displayName: displayName,
                createdAt: createdAt,
                updatedAt: updatedAt,
                projectionUpdatedAt: projectionUpdatedAt,
              ),
          createCompanionCallback:
              ({
                required String projectId,
                required String path,
                Value<bool> hidden = const Value.absent(),
                Value<String?> baseBranch = const Value.absent(),
                Value<String?> displayName = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                required int projectionUpdatedAt,
              }) => ProjectsTableCompanion.insert(
                projectId: projectId,
                path: path,
                hidden: hidden,
                baseBranch: baseBranch,
                displayName: displayName,
                createdAt: createdAt,
                updatedAt: updatedAt,
                projectionUpdatedAt: projectionUpdatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ProjectsTableTable, ProjectDto>(table),
                  $$ProjectsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionTableRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [if (sessionTableRefs) db.sessionTable],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (sessionTableRefs)
                    await $_getPrefetchedDataByColumns<ProjectDto, $ProjectsTableTable, SessionDto, $SessionTableTable>(
                      currentTable: table,
                      referencedTable: $$ProjectsTableTableReferences._sessionTableRefsTable(db),
                      managerFromTypedResult: (p0) => $$ProjectsTableTableReferences(
                        db,
                        table,
                        p0,
                      ).sessionTableRefs,
                      currentColumn: 'project_id',
                      referencedColumn: 'project_id',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$ProjectsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ProjectsTableTable,
      ProjectDto,
      $$ProjectsTableTableFilterComposer,
      $$ProjectsTableTableOrderingComposer,
      $$ProjectsTableTableAnnotationComposer,
      $$ProjectsTableTableCreateCompanionBuilder,
      $$ProjectsTableTableUpdateCompanionBuilder,
      (ProjectDto, $$ProjectsTableTableReferences),
      ProjectDto,
      PrefetchHooks Function({bool sessionTableRefs})
    >;
typedef $$HarnessAccountsTableTableCreateCompanionBuilder = HarnessAccountsTableCompanion Function({
  required String id,
  required String pluginId,
  required String label,
  required int createdAt,
});
typedef $$HarnessAccountsTableTableUpdateCompanionBuilder = HarnessAccountsTableCompanion Function({
  Value<String> id,
  Value<String> pluginId,
  Value<String> label,
  Value<int> createdAt,
});

final class $$HarnessAccountsTableTableReferences
    extends BaseReferences<_$AppDatabase, $HarnessAccountsTableTable, HarnessAccountDto> {
  $$HarnessAccountsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$SessionTableTable, List<SessionDto>> _sessionTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.sessionTable,
        aliasName: 'harness_accounts__id__sessions_table__account_id',
      );

  $$SessionTableTableProcessedTableManager get sessionTableRefs {
    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(_sessionTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$NewSessionDefaultsTableTable, List<NewSessionDefaultsTableData>>
  _newSessionDefaultsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.newSessionDefaultsTable,
    aliasName: 'harness_accounts__id__new_session_defaults_table__account_id',
  );

  $$NewSessionDefaultsTableTableProcessedTableManager get newSessionDefaultsTableRefs {
    final manager = $$NewSessionDefaultsTableTableTableManager(
      $_db,
      $_db.newSessionDefaultsTable,
    ).filter((f) => f.accountId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _newSessionDefaultsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriProfilesTableTable, List<SesoriProfileDto>> _sesoriProfilesTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sesoriProfilesTable,
    aliasName: 'harness_accounts__id__sesori_profiles__orchestrator_account_id',
  );

  $$SesoriProfilesTableTableProcessedTableManager get sesoriProfilesTableRefs {
    final manager =
        $$SesoriProfilesTableTableTableManager(
          $_db,
          $_db.sesoriProfilesTable,
        ).filter(
          (f) => f.orchestratorAccountId.id.sqlEquals($_itemColumn<String>('id')!),
        );

    final cache = $_typedResult.readTableOrNull(
      _sesoriProfilesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$HarnessAccountsTableTableFilterComposer extends Composer<_$AppDatabase, $HarnessAccountsTableTable> {
  $$HarnessAccountsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> sessionTableRefs(
    Expression<bool> Function($$SessionTableTableFilterComposer f) f,
  ) {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> newSessionDefaultsTableRefs(
    Expression<bool> Function($$NewSessionDefaultsTableTableFilterComposer f) f,
  ) {
    final $$NewSessionDefaultsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.newSessionDefaultsTable,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NewSessionDefaultsTableTableFilterComposer(
            $db: $db,
            $table: $db.newSessionDefaultsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriProfilesTableRefs(
    Expression<bool> Function($$SesoriProfilesTableTableFilterComposer f) f,
  ) {
    final $$SesoriProfilesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.orchestratorAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HarnessAccountsTableTableOrderingComposer extends Composer<_$AppDatabase, $HarnessAccountsTableTable> {
  $$HarnessAccountsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$HarnessAccountsTableTableAnnotationComposer extends Composer<_$AppDatabase, $HarnessAccountsTableTable> {
  $$HarnessAccountsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get pluginId => $composableBuilder(column: $table.pluginId, builder: (column) => column);

  GeneratedColumn<String> get label => $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  Expression<T> sessionTableRefs<T extends Object>(
    Expression<T> Function($$SessionTableTableAnnotationComposer a) f,
  ) {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> newSessionDefaultsTableRefs<T extends Object>(
    Expression<T> Function($$NewSessionDefaultsTableTableAnnotationComposer a) f,
  ) {
    final $$NewSessionDefaultsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.newSessionDefaultsTable,
      getReferencedColumn: (t) => t.accountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$NewSessionDefaultsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.newSessionDefaultsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriProfilesTableRefs<T extends Object>(
    Expression<T> Function($$SesoriProfilesTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriProfilesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.orchestratorAccountId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$HarnessAccountsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $HarnessAccountsTableTable,
          HarnessAccountDto,
          $$HarnessAccountsTableTableFilterComposer,
          $$HarnessAccountsTableTableOrderingComposer,
          $$HarnessAccountsTableTableAnnotationComposer,
          $$HarnessAccountsTableTableCreateCompanionBuilder,
          $$HarnessAccountsTableTableUpdateCompanionBuilder,
          (HarnessAccountDto, $$HarnessAccountsTableTableReferences),
          HarnessAccountDto,
          PrefetchHooks Function({
            bool sessionTableRefs,
            bool newSessionDefaultsTableRefs,
            bool sesoriProfilesTableRefs,
          })
        > {
  $$HarnessAccountsTableTableTableManager(
    _$AppDatabase db,
    $HarnessAccountsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$HarnessAccountsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$HarnessAccountsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$HarnessAccountsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> pluginId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => HarnessAccountsTableCompanion(
                id: id,
                pluginId: pluginId,
                label: label,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String pluginId,
                required String label,
                required int createdAt,
              }) => HarnessAccountsTableCompanion.insert(
                id: id,
                pluginId: pluginId,
                label: label,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$HarnessAccountsTableTable, HarnessAccountDto>(
                    table,
                  ),
                  $$HarnessAccountsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                sessionTableRefs = false,
                newSessionDefaultsTableRefs = false,
                sesoriProfilesTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionTableRefs) db.sessionTable,
                    if (newSessionDefaultsTableRefs) db.newSessionDefaultsTable,
                    if (sesoriProfilesTableRefs) db.sesoriProfilesTable,
                  ],
                  addJoins: null,
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionTableRefs)
                        await $_getPrefetchedDataByColumns<
                          HarnessAccountDto,
                          $HarnessAccountsTableTable,
                          SessionDto,
                          $SessionTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$HarnessAccountsTableTableReferences._sessionTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$HarnessAccountsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sessionTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (newSessionDefaultsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          HarnessAccountDto,
                          $HarnessAccountsTableTable,
                          NewSessionDefaultsTableData,
                          $NewSessionDefaultsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$HarnessAccountsTableTableReferences._newSessionDefaultsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$HarnessAccountsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).newSessionDefaultsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'account_id',
                          typedResults: items,
                        ),
                      if (sesoriProfilesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          HarnessAccountDto,
                          $HarnessAccountsTableTable,
                          SesoriProfileDto,
                          $SesoriProfilesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$HarnessAccountsTableTableReferences._sesoriProfilesTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$HarnessAccountsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriProfilesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'orchestrator_account_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$HarnessAccountsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $HarnessAccountsTableTable,
      HarnessAccountDto,
      $$HarnessAccountsTableTableFilterComposer,
      $$HarnessAccountsTableTableOrderingComposer,
      $$HarnessAccountsTableTableAnnotationComposer,
      $$HarnessAccountsTableTableCreateCompanionBuilder,
      $$HarnessAccountsTableTableUpdateCompanionBuilder,
      (HarnessAccountDto, $$HarnessAccountsTableTableReferences),
      HarnessAccountDto,
      PrefetchHooks Function({
        bool sessionTableRefs,
        bool newSessionDefaultsTableRefs,
        bool sesoriProfilesTableRefs,
      })
    >;
typedef $$ScheduledTasksTableTableCreateCompanionBuilder = ScheduledTasksTableCompanion Function({
  required String id,
  required String name,
  required String promptJson,
  required String projectId,
  required String pluginId,
  Value<String?> agent,
  Value<String?> modelJson,
  Value<String?> variant,
  required bool fastMode,
  required bool dedicatedWorktree,
  required String scheduleJson,
  required String timeZone,
  required TaskMissedRunPolicy missedRunPolicy,
  required ScheduledTaskRunModeKind runMode,
  required bool autoCompact,
  required TaskApprovalMode approvalMode,
  required bool enabled,
  Value<String?> command,
  Value<int?> nextDueAt,
  Value<String?> targetSessionId,
  Value<int?> completedAt,
  required int createdAt,
  required int updatedAt,
});
typedef $$ScheduledTasksTableTableUpdateCompanionBuilder = ScheduledTasksTableCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> promptJson,
  Value<String> projectId,
  Value<String> pluginId,
  Value<String?> agent,
  Value<String?> modelJson,
  Value<String?> variant,
  Value<bool> fastMode,
  Value<bool> dedicatedWorktree,
  Value<String> scheduleJson,
  Value<String> timeZone,
  Value<TaskMissedRunPolicy> missedRunPolicy,
  Value<ScheduledTaskRunModeKind> runMode,
  Value<bool> autoCompact,
  Value<TaskApprovalMode> approvalMode,
  Value<bool> enabled,
  Value<String?> command,
  Value<int?> nextDueAt,
  Value<String?> targetSessionId,
  Value<int?> completedAt,
  Value<int> createdAt,
  Value<int> updatedAt,
});

final class $$ScheduledTasksTableTableReferences
    extends BaseReferences<_$AppDatabase, $ScheduledTasksTableTable, ScheduledTaskDto> {
  $$ScheduledTasksTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _targetSessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'scheduled_tasks__target_session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager? get targetSessionId {
    final $_column = $_itemColumn<String>('target_session_id');
    if ($_column == null) return null;
    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_targetSessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SessionTableTable, List<SessionDto>> _sessionTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.sessionTable,
        aliasName: 'scheduled_tasks__id__sessions_table__scheduled_task_id',
      );

  $$SessionTableTableProcessedTableManager get sessionTableRefs {
    final manager = $$SessionTableTableTableManager($_db, $_db.sessionTable).filter(
      (f) => f.scheduledTaskId.id.sqlEquals($_itemColumn<String>('id')!),
    );

    final cache = $_typedResult.readTableOrNull(_sessionTableRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ScheduledTaskRunsTableTable, List<ScheduledTaskRunDto>> _scheduledTaskRunsTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.scheduledTaskRunsTable,
    aliasName: 'scheduled_tasks__id__scheduled_task_runs__task_id',
  );

  $$ScheduledTaskRunsTableTableProcessedTableManager get scheduledTaskRunsTableRefs {
    final manager = $$ScheduledTaskRunsTableTableTableManager(
      $_db,
      $_db.scheduledTaskRunsTable,
    ).filter((f) => f.taskId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _scheduledTaskRunsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$ScheduledTasksTableTableFilterComposer extends Composer<_$AppDatabase, $ScheduledTasksTableTable> {
  $$ScheduledTasksTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promptJson => $composableBuilder(
    column: $table.promptJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get agent => $composableBuilder(
    column: $table.agent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get modelJson => $composableBuilder(
    column: $table.modelJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get variant => $composableBuilder(
    column: $table.variant,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get fastMode => $composableBuilder(
    column: $table.fastMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get dedicatedWorktree => $composableBuilder(
    column: $table.dedicatedWorktree,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get scheduleJson => $composableBuilder(
    column: $table.scheduleJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskMissedRunPolicy, TaskMissedRunPolicy, String> get missedRunPolicy =>
      $composableBuilder(
        column: $table.missedRunPolicy,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<ScheduledTaskRunModeKind, ScheduledTaskRunModeKind, String> get runMode =>
      $composableBuilder(
        column: $table.runMode,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<bool> get autoCompact => $composableBuilder(
    column: $table.autoCompact,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<TaskApprovalMode, TaskApprovalMode, String> get approvalMode => $composableBuilder(
    column: $table.approvalMode,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get command => $composableBuilder(
    column: $table.command,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextDueAt => $composableBuilder(
    column: $table.nextDueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionTableTableFilterComposer get targetSessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> sessionTableRefs(
    Expression<bool> Function($$SessionTableTableFilterComposer f) f,
  ) {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.scheduledTaskId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> scheduledTaskRunsTableRefs(
    Expression<bool> Function($$ScheduledTaskRunsTableTableFilterComposer f) f,
  ) {
    final $$ScheduledTaskRunsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduledTaskRunsTable,
      getReferencedColumn: (t) => t.taskId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTaskRunsTableTableFilterComposer(
            $db: $db,
            $table: $db.scheduledTaskRunsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ScheduledTasksTableTableOrderingComposer extends Composer<_$AppDatabase, $ScheduledTasksTableTable> {
  $$ScheduledTasksTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promptJson => $composableBuilder(
    column: $table.promptJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get agent => $composableBuilder(
    column: $table.agent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get modelJson => $composableBuilder(
    column: $table.modelJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get variant => $composableBuilder(
    column: $table.variant,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fastMode => $composableBuilder(
    column: $table.fastMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get dedicatedWorktree => $composableBuilder(
    column: $table.dedicatedWorktree,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduleJson => $composableBuilder(
    column: $table.scheduleJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get timeZone => $composableBuilder(
    column: $table.timeZone,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get missedRunPolicy => $composableBuilder(
    column: $table.missedRunPolicy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get runMode => $composableBuilder(
    column: $table.runMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get autoCompact => $composableBuilder(
    column: $table.autoCompact,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get approvalMode => $composableBuilder(
    column: $table.approvalMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get command => $composableBuilder(
    column: $table.command,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextDueAt => $composableBuilder(
    column: $table.nextDueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get targetSessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledTasksTableTableAnnotationComposer extends Composer<_$AppDatabase, $ScheduledTasksTableTable> {
  $$ScheduledTasksTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get promptJson => $composableBuilder(
    column: $table.promptJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get projectId => $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get pluginId => $composableBuilder(column: $table.pluginId, builder: (column) => column);

  GeneratedColumn<String> get agent => $composableBuilder(column: $table.agent, builder: (column) => column);

  GeneratedColumn<String> get modelJson => $composableBuilder(column: $table.modelJson, builder: (column) => column);

  GeneratedColumn<String> get variant => $composableBuilder(column: $table.variant, builder: (column) => column);

  GeneratedColumn<bool> get fastMode => $composableBuilder(column: $table.fastMode, builder: (column) => column);

  GeneratedColumn<bool> get dedicatedWorktree => $composableBuilder(
    column: $table.dedicatedWorktree,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduleJson => $composableBuilder(
    column: $table.scheduleJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get timeZone => $composableBuilder(column: $table.timeZone, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TaskMissedRunPolicy, String> get missedRunPolicy => $composableBuilder(
    column: $table.missedRunPolicy,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<ScheduledTaskRunModeKind, String> get runMode =>
      $composableBuilder(column: $table.runMode, builder: (column) => column);

  GeneratedColumn<bool> get autoCompact => $composableBuilder(
    column: $table.autoCompact,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<TaskApprovalMode, String> get approvalMode => $composableBuilder(
    column: $table.approvalMode,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled => $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get command => $composableBuilder(column: $table.command, builder: (column) => column);

  GeneratedColumn<int> get nextDueAt => $composableBuilder(column: $table.nextDueAt, builder: (column) => column);

  GeneratedColumn<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$SessionTableTableAnnotationComposer get targetSessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.targetSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> sessionTableRefs<T extends Object>(
    Expression<T> Function($$SessionTableTableAnnotationComposer a) f,
  ) {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.scheduledTaskId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> scheduledTaskRunsTableRefs<T extends Object>(
    Expression<T> Function($$ScheduledTaskRunsTableTableAnnotationComposer a) f,
  ) {
    final $$ScheduledTaskRunsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.scheduledTaskRunsTable,
      getReferencedColumn: (t) => t.taskId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTaskRunsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduledTaskRunsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$ScheduledTasksTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduledTasksTableTable,
          ScheduledTaskDto,
          $$ScheduledTasksTableTableFilterComposer,
          $$ScheduledTasksTableTableOrderingComposer,
          $$ScheduledTasksTableTableAnnotationComposer,
          $$ScheduledTasksTableTableCreateCompanionBuilder,
          $$ScheduledTasksTableTableUpdateCompanionBuilder,
          (ScheduledTaskDto, $$ScheduledTasksTableTableReferences),
          ScheduledTaskDto,
          PrefetchHooks Function({
            bool targetSessionId,
            bool sessionTableRefs,
            bool scheduledTaskRunsTableRefs,
          })
        > {
  $$ScheduledTasksTableTableTableManager(
    _$AppDatabase db,
    $ScheduledTasksTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ScheduledTasksTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$ScheduledTasksTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$ScheduledTasksTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> promptJson = const Value.absent(),
                Value<String> projectId = const Value.absent(),
                Value<String> pluginId = const Value.absent(),
                Value<String?> agent = const Value.absent(),
                Value<String?> modelJson = const Value.absent(),
                Value<String?> variant = const Value.absent(),
                Value<bool> fastMode = const Value.absent(),
                Value<bool> dedicatedWorktree = const Value.absent(),
                Value<String> scheduleJson = const Value.absent(),
                Value<String> timeZone = const Value.absent(),
                Value<TaskMissedRunPolicy> missedRunPolicy = const Value.absent(),
                Value<ScheduledTaskRunModeKind> runMode = const Value.absent(),
                Value<bool> autoCompact = const Value.absent(),
                Value<TaskApprovalMode> approvalMode = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String?> command = const Value.absent(),
                Value<int?> nextDueAt = const Value.absent(),
                Value<String?> targetSessionId = const Value.absent(),
                Value<int?> completedAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => ScheduledTasksTableCompanion(
                id: id,
                name: name,
                promptJson: promptJson,
                projectId: projectId,
                pluginId: pluginId,
                agent: agent,
                modelJson: modelJson,
                variant: variant,
                fastMode: fastMode,
                dedicatedWorktree: dedicatedWorktree,
                scheduleJson: scheduleJson,
                timeZone: timeZone,
                missedRunPolicy: missedRunPolicy,
                runMode: runMode,
                autoCompact: autoCompact,
                approvalMode: approvalMode,
                enabled: enabled,
                command: command,
                nextDueAt: nextDueAt,
                targetSessionId: targetSessionId,
                completedAt: completedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String promptJson,
                required String projectId,
                required String pluginId,
                Value<String?> agent = const Value.absent(),
                Value<String?> modelJson = const Value.absent(),
                Value<String?> variant = const Value.absent(),
                required bool fastMode,
                required bool dedicatedWorktree,
                required String scheduleJson,
                required String timeZone,
                required TaskMissedRunPolicy missedRunPolicy,
                required ScheduledTaskRunModeKind runMode,
                required bool autoCompact,
                required TaskApprovalMode approvalMode,
                required bool enabled,
                Value<String?> command = const Value.absent(),
                Value<int?> nextDueAt = const Value.absent(),
                Value<String?> targetSessionId = const Value.absent(),
                Value<int?> completedAt = const Value.absent(),
                required int createdAt,
                required int updatedAt,
              }) => ScheduledTasksTableCompanion.insert(
                id: id,
                name: name,
                promptJson: promptJson,
                projectId: projectId,
                pluginId: pluginId,
                agent: agent,
                modelJson: modelJson,
                variant: variant,
                fastMode: fastMode,
                dedicatedWorktree: dedicatedWorktree,
                scheduleJson: scheduleJson,
                timeZone: timeZone,
                missedRunPolicy: missedRunPolicy,
                runMode: runMode,
                autoCompact: autoCompact,
                approvalMode: approvalMode,
                enabled: enabled,
                command: command,
                nextDueAt: nextDueAt,
                targetSessionId: targetSessionId,
                completedAt: completedAt,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduledTasksTableTable, ScheduledTaskDto>(
                    table,
                  ),
                  $$ScheduledTasksTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                targetSessionId = false,
                sessionTableRefs = false,
                scheduledTaskRunsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sessionTableRefs) db.sessionTable,
                    if (scheduledTaskRunsTableRefs) db.scheduledTaskRunsTable,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (targetSessionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.targetSessionId,
                            referencedTable: $$ScheduledTasksTableTableReferences._targetSessionIdTable(db),
                            referencedColumn: $$ScheduledTasksTableTableReferences._targetSessionIdTable(db).sessionId,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sessionTableRefs)
                        await $_getPrefetchedDataByColumns<
                          ScheduledTaskDto,
                          $ScheduledTasksTableTable,
                          SessionDto,
                          $SessionTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$ScheduledTasksTableTableReferences._sessionTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$ScheduledTasksTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sessionTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'scheduled_task_id',
                          typedResults: items,
                        ),
                      if (scheduledTaskRunsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          ScheduledTaskDto,
                          $ScheduledTasksTableTable,
                          ScheduledTaskRunDto,
                          $ScheduledTaskRunsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$ScheduledTasksTableTableReferences._scheduledTaskRunsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$ScheduledTasksTableTableReferences(
                            db,
                            table,
                            p0,
                          ).scheduledTaskRunsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'task_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$ScheduledTasksTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduledTasksTableTable,
      ScheduledTaskDto,
      $$ScheduledTasksTableTableFilterComposer,
      $$ScheduledTasksTableTableOrderingComposer,
      $$ScheduledTasksTableTableAnnotationComposer,
      $$ScheduledTasksTableTableCreateCompanionBuilder,
      $$ScheduledTasksTableTableUpdateCompanionBuilder,
      (ScheduledTaskDto, $$ScheduledTasksTableTableReferences),
      ScheduledTaskDto,
      PrefetchHooks Function({
        bool targetSessionId,
        bool sessionTableRefs,
        bool scheduledTaskRunsTableRefs,
      })
    >;
typedef $$SessionTableTableCreateCompanionBuilder = SessionTableCompanion Function({
  required String sessionId,
  required String backendSessionId,
  required String projectId,
  Value<String?> parentSessionId,
  required String directory,
  Value<String?> worktreePath,
  Value<String?> branchName,
  required bool isDedicated,
  Value<int?> archivedAt,
  Value<String?> baseBranch,
  Value<String?> baseCommit,
  Value<String?> lastAgent,
  Value<AgentModel?> lastAgentModel,
  Value<bool> fastMode,
  required int createdAt,
  required int updatedAt,
  required int projectionUpdatedAt,
  Value<int?> lastActivityAt,
  Value<int?> lastSeenAt,
  Value<int?> lastUserMessageAt,
  required String pluginId,
  Value<String?> title,
  Value<String?> catalogTitle,
  Value<SessionApprovalMode?> approvalOverride,
  Value<int?> pinOrder,
  Value<String?> forkedFromSessionId,
  Value<String?> forkedFromTitle,
  Value<String?> scheduledTaskId,
  Value<String?> accountId,
});
typedef $$SessionTableTableUpdateCompanionBuilder = SessionTableCompanion Function({
  Value<String> sessionId,
  Value<String> backendSessionId,
  Value<String> projectId,
  Value<String?> parentSessionId,
  Value<String> directory,
  Value<String?> worktreePath,
  Value<String?> branchName,
  Value<bool> isDedicated,
  Value<int?> archivedAt,
  Value<String?> baseBranch,
  Value<String?> baseCommit,
  Value<String?> lastAgent,
  Value<AgentModel?> lastAgentModel,
  Value<bool> fastMode,
  Value<int> createdAt,
  Value<int> updatedAt,
  Value<int> projectionUpdatedAt,
  Value<int?> lastActivityAt,
  Value<int?> lastSeenAt,
  Value<int?> lastUserMessageAt,
  Value<String> pluginId,
  Value<String?> title,
  Value<String?> catalogTitle,
  Value<SessionApprovalMode?> approvalOverride,
  Value<int?> pinOrder,
  Value<String?> forkedFromSessionId,
  Value<String?> forkedFromTitle,
  Value<String?> scheduledTaskId,
  Value<String?> accountId,
});

final class $$SessionTableTableReferences extends BaseReferences<_$AppDatabase, $SessionTableTable, SessionDto> {
  $$SessionTableTableReferences(super.$_db, super.$_table, super.$_typedResult);

  static $ProjectsTableTable _projectIdTable(_$AppDatabase db) =>
      db.projectsTable.createAlias('sessions_table__project_id__projects_table__project_id');

  $$ProjectsTableTableProcessedTableManager get projectId {
    final $_column = $_itemColumn<String>('project_id')!;

    final manager = $$ProjectsTableTableTableManager(
      $_db,
      $_db.projectsTable,
    ).filter((f) => f.projectId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_projectIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SessionTableTable _parentSessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'sessions_table__parent_session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager? get parentSessionId {
    final $_column = $_itemColumn<String>('parent_session_id');
    if ($_column == null) return null;
    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_parentSessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SessionTableTable _forkedFromSessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'sessions_table__forked_from_session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager? get forkedFromSessionId {
    final $_column = $_itemColumn<String>('forked_from_session_id');
    if ($_column == null) return null;
    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_forkedFromSessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $ScheduledTasksTableTable _scheduledTaskIdTable(_$AppDatabase db) =>
      db.scheduledTasksTable.createAlias('sessions_table__scheduled_task_id__scheduled_tasks__id');

  $$ScheduledTasksTableTableProcessedTableManager? get scheduledTaskId {
    final $_column = $_itemColumn<String>('scheduled_task_id');
    if ($_column == null) return null;
    final manager = $$ScheduledTasksTableTableTableManager(
      $_db,
      $_db.scheduledTasksTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_scheduledTaskIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $HarnessAccountsTableTable _accountIdTable(_$AppDatabase db) =>
      db.harnessAccountsTable.createAlias('sessions_table__account_id__harness_accounts__id');

  $$HarnessAccountsTableTableProcessedTableManager? get accountId {
    final $_column = $_itemColumn<String>('account_id');
    if ($_column == null) return null;
    final manager = $$HarnessAccountsTableTableTableManager(
      $_db,
      $_db.harnessAccountsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$ScheduledTasksTableTable, List<ScheduledTaskDto>> _scheduledTasksTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.scheduledTasksTable,
    aliasName: 'sessions_table__session_id__scheduled_tasks__target_session_id',
  );

  $$ScheduledTasksTableTableProcessedTableManager get scheduledTasksTableRefs {
    final manager =
        $$ScheduledTasksTableTableTableManager(
          $_db,
          $_db.scheduledTasksTable,
        ).filter(
          (f) => f.targetSessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _scheduledTasksTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessionContinuationTableTable, List<SessionContinuationDto>>
  _sessionContinuationTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessionContinuationTable,
    aliasName: 'sessions_table__session_id__session_continuations__session_id',
  );

  $$SessionContinuationTableTableProcessedTableManager get sessionContinuationTableRefs {
    final manager =
        $$SessionContinuationTableTableTableManager(
          $_db,
          $_db.sessionContinuationTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _sessionContinuationTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SideChatExchangesTableTable, List<SideChatExchangeDto>> _sideChatExchangesTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sideChatExchangesTable,
    aliasName: 'sessions_table__session_id__side_chat_exchanges__session_id',
  );

  $$SideChatExchangesTableTableProcessedTableManager get sideChatExchangesTableRefs {
    final manager =
        $$SideChatExchangesTableTableTableManager(
          $_db,
          $_db.sideChatExchangesTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _sideChatExchangesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$ScheduledTaskRunsTableTable, List<ScheduledTaskRunDto>> _scheduledTaskRunsTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.scheduledTaskRunsTable,
    aliasName: 'sessions_table__session_id__scheduled_task_runs__session_id',
  );

  $$ScheduledTaskRunsTableTableProcessedTableManager get scheduledTaskRunsTableRefs {
    final manager =
        $$ScheduledTaskRunsTableTableTableManager(
          $_db,
          $_db.scheduledTaskRunsTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _scheduledTaskRunsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessionRunningTurnsTableTable, List<SessionRunningTurnDto>>
  _sessionRunningTurnsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessionRunningTurnsTable,
    aliasName: 'sessions_table__session_id__session_running_turns__session_id',
  );

  $$SessionRunningTurnsTableTableProcessedTableManager get sessionRunningTurnsTableRefs {
    final manager =
        $$SessionRunningTurnsTableTableTableManager(
          $_db,
          $_db.sessionRunningTurnsTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _sessionRunningTurnsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessionInterruptionsTableTable, List<SessionInterruptionDto>>
  _sessionInterruptionsTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sessionInterruptionsTable,
    aliasName: 'sessions_table__session_id__session_interruptions__session_id',
  );

  $$SessionInterruptionsTableTableProcessedTableManager get sessionInterruptionsTableRefs {
    final manager =
        $$SessionInterruptionsTableTableTableManager(
          $_db,
          $_db.sessionInterruptionsTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _sessionInterruptionsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$AgentPagesTableTable, List<AgentPageDto>> _agentPagesTableRefsTable(_$AppDatabase db) =>
      MultiTypedResultKey.fromTable(
        db.agentPagesTable,
        aliasName: 'sessions_table__session_id__agent_pages__session_id',
      );

  $$AgentPagesTableTableProcessedTableManager get agentPagesTableRefs {
    final manager = $$AgentPagesTableTableTableManager($_db, $_db.agentPagesTable).filter(
      (f) => f.sessionId.sessionId.sqlEquals(
        $_itemColumn<String>('session_id')!,
      ),
    );

    final cache = $_typedResult.readTableOrNull(
      _agentPagesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SessionWakeUpsTableTable, List<SessionWakeUpDto>> _sessionWakeUpsTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sessionWakeUpsTable,
    aliasName: 'sessions_table__session_id__session_wake_ups__session_id',
  );

  $$SessionWakeUpsTableTableProcessedTableManager get sessionWakeUpsTableRefs {
    final manager =
        $$SessionWakeUpsTableTableTableManager(
          $_db,
          $_db.sessionWakeUpsTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _sessionWakeUpsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriToolSessionRecordsTableTable, List<SesoriToolSessionRecordDto>>
  _sesoriToolSessionRecordsTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sesoriToolSessionRecordsTable,
    aliasName: 'sessions_table__session_id__sesori_tool_session_records__session_id',
  );

  $$SesoriToolSessionRecordsTableTableProcessedTableManager get sesoriToolSessionRecordsTableRefs {
    final manager =
        $$SesoriToolSessionRecordsTableTableTableManager(
          $_db,
          $_db.sesoriToolSessionRecordsTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _sesoriToolSessionRecordsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriAgentsTableTable, List<SesoriAgentDto>> _sesoriAgentsTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sesoriAgentsTable,
    aliasName: 'sessions_table__session_id__sesori_agents__session_id',
  );

  $$SesoriAgentsTableTableProcessedTableManager get sesoriAgentsTableRefs {
    final manager =
        $$SesoriAgentsTableTableTableManager(
          $_db,
          $_db.sesoriAgentsTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _sesoriAgentsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$WaitingPromptsTableTable, List<WaitingPromptDto>> _waitingPromptsTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.waitingPromptsTable,
    aliasName: 'sessions_table__session_id__waiting_prompts__session_id',
  );

  $$WaitingPromptsTableTableProcessedTableManager get waitingPromptsTableRefs {
    final manager =
        $$WaitingPromptsTableTableTableManager(
          $_db,
          $_db.waitingPromptsTable,
        ).filter(
          (f) => f.sessionId.sessionId.sqlEquals(
            $_itemColumn<String>('session_id')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(
      _waitingPromptsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SessionTableTableFilterComposer extends Composer<_$AppDatabase, $SessionTableTable> {
  $$SessionTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backendSessionId => $composableBuilder(
    column: $table.backendSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get directory => $composableBuilder(
    column: $table.directory,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get worktreePath => $composableBuilder(
    column: $table.worktreePath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get branchName => $composableBuilder(
    column: $table.branchName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isDedicated => $composableBuilder(
    column: $table.isDedicated,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseBranch => $composableBuilder(
    column: $table.baseBranch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get baseCommit => $composableBuilder(
    column: $table.baseCommit,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastAgent => $composableBuilder(
    column: $table.lastAgent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AgentModel?, AgentModel, String> get lastAgentModel => $composableBuilder(
    column: $table.lastAgentModel,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get fastMode => $composableBuilder(
    column: $table.fastMode,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get projectionUpdatedAt => $composableBuilder(
    column: $table.projectionUpdatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastActivityAt => $composableBuilder(
    column: $table.lastActivityAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastUserMessageAt => $composableBuilder(
    column: $table.lastUserMessageAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get catalogTitle => $composableBuilder(
    column: $table.catalogTitle,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SessionApprovalMode?, SessionApprovalMode, String> get approvalOverride =>
      $composableBuilder(
        column: $table.approvalOverride,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get pinOrder => $composableBuilder(
    column: $table.pinOrder,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get forkedFromTitle => $composableBuilder(
    column: $table.forkedFromTitle,
    builder: (column) => ColumnFilters(column),
  );

  $$ProjectsTableTableFilterComposer get projectId {
    final $$ProjectsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.projectsTable,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProjectsTableTableFilterComposer(
            $db: $db,
            $table: $db.projectsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableFilterComposer get parentSessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableFilterComposer get forkedFromSessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forkedFromSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScheduledTasksTableTableFilterComposer get scheduledTaskId {
    final $$ScheduledTasksTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduledTaskId,
      referencedTable: $db.scheduledTasksTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTasksTableTableFilterComposer(
            $db: $db,
            $table: $db.scheduledTasksTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HarnessAccountsTableTableFilterComposer get accountId {
    final $$HarnessAccountsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableFilterComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> scheduledTasksTableRefs(
    Expression<bool> Function($$ScheduledTasksTableTableFilterComposer f) f,
  ) {
    final $$ScheduledTasksTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.scheduledTasksTable,
      getReferencedColumn: (t) => t.targetSessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTasksTableTableFilterComposer(
            $db: $db,
            $table: $db.scheduledTasksTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionContinuationTableRefs(
    Expression<bool> Function($$SessionContinuationTableTableFilterComposer f) f,
  ) {
    final $$SessionContinuationTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionContinuationTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionContinuationTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionContinuationTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sideChatExchangesTableRefs(
    Expression<bool> Function($$SideChatExchangesTableTableFilterComposer f) f,
  ) {
    final $$SideChatExchangesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sideChatExchangesTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SideChatExchangesTableTableFilterComposer(
            $db: $db,
            $table: $db.sideChatExchangesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> scheduledTaskRunsTableRefs(
    Expression<bool> Function($$ScheduledTaskRunsTableTableFilterComposer f) f,
  ) {
    final $$ScheduledTaskRunsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.scheduledTaskRunsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTaskRunsTableTableFilterComposer(
            $db: $db,
            $table: $db.scheduledTaskRunsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionRunningTurnsTableRefs(
    Expression<bool> Function($$SessionRunningTurnsTableTableFilterComposer f) f,
  ) {
    final $$SessionRunningTurnsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionRunningTurnsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionRunningTurnsTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionRunningTurnsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionInterruptionsTableRefs(
    Expression<bool> Function($$SessionInterruptionsTableTableFilterComposer f) f,
  ) {
    final $$SessionInterruptionsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionInterruptionsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionInterruptionsTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionInterruptionsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> agentPagesTableRefs(
    Expression<bool> Function($$AgentPagesTableTableFilterComposer f) f,
  ) {
    final $$AgentPagesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.agentPagesTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AgentPagesTableTableFilterComposer(
            $db: $db,
            $table: $db.agentPagesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sessionWakeUpsTableRefs(
    Expression<bool> Function($$SessionWakeUpsTableTableFilterComposer f) f,
  ) {
    final $$SessionWakeUpsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionWakeUpsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionWakeUpsTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionWakeUpsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriToolSessionRecordsTableRefs(
    Expression<bool> Function(
      $$SesoriToolSessionRecordsTableTableFilterComposer f,
    )
    f,
  ) {
    final $$SesoriToolSessionRecordsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sesoriToolSessionRecordsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriToolSessionRecordsTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriToolSessionRecordsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriAgentsTableRefs(
    Expression<bool> Function($$SesoriAgentsTableTableFilterComposer f) f,
  ) {
    final $$SesoriAgentsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> waitingPromptsTableRefs(
    Expression<bool> Function($$WaitingPromptsTableTableFilterComposer f) f,
  ) {
    final $$WaitingPromptsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.waitingPromptsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WaitingPromptsTableTableFilterComposer(
            $db: $db,
            $table: $db.waitingPromptsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionTableTableOrderingComposer extends Composer<_$AppDatabase, $SessionTableTable> {
  $$SessionTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backendSessionId => $composableBuilder(
    column: $table.backendSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get directory => $composableBuilder(
    column: $table.directory,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get worktreePath => $composableBuilder(
    column: $table.worktreePath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get branchName => $composableBuilder(
    column: $table.branchName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isDedicated => $composableBuilder(
    column: $table.isDedicated,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseBranch => $composableBuilder(
    column: $table.baseBranch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get baseCommit => $composableBuilder(
    column: $table.baseCommit,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastAgent => $composableBuilder(
    column: $table.lastAgent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastAgentModel => $composableBuilder(
    column: $table.lastAgentModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fastMode => $composableBuilder(
    column: $table.fastMode,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get projectionUpdatedAt => $composableBuilder(
    column: $table.projectionUpdatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastActivityAt => $composableBuilder(
    column: $table.lastActivityAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastUserMessageAt => $composableBuilder(
    column: $table.lastUserMessageAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get catalogTitle => $composableBuilder(
    column: $table.catalogTitle,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get approvalOverride => $composableBuilder(
    column: $table.approvalOverride,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pinOrder => $composableBuilder(
    column: $table.pinOrder,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get forkedFromTitle => $composableBuilder(
    column: $table.forkedFromTitle,
    builder: (column) => ColumnOrderings(column),
  );

  $$ProjectsTableTableOrderingComposer get projectId {
    final $$ProjectsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.projectsTable,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProjectsTableTableOrderingComposer(
            $db: $db,
            $table: $db.projectsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableOrderingComposer get parentSessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableOrderingComposer get forkedFromSessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forkedFromSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScheduledTasksTableTableOrderingComposer get scheduledTaskId {
    final $$ScheduledTasksTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduledTaskId,
      referencedTable: $db.scheduledTasksTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTasksTableTableOrderingComposer(
            $db: $db,
            $table: $db.scheduledTasksTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HarnessAccountsTableTableOrderingComposer get accountId {
    final $$HarnessAccountsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableOrderingComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionTableTableAnnotationComposer extends Composer<_$AppDatabase, $SessionTableTable> {
  $$SessionTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sessionId => $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get backendSessionId => $composableBuilder(
    column: $table.backendSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get directory => $composableBuilder(column: $table.directory, builder: (column) => column);

  GeneratedColumn<String> get worktreePath => $composableBuilder(
    column: $table.worktreePath,
    builder: (column) => column,
  );

  GeneratedColumn<String> get branchName => $composableBuilder(
    column: $table.branchName,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isDedicated => $composableBuilder(
    column: $table.isDedicated,
    builder: (column) => column,
  );

  GeneratedColumn<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseBranch => $composableBuilder(
    column: $table.baseBranch,
    builder: (column) => column,
  );

  GeneratedColumn<String> get baseCommit => $composableBuilder(
    column: $table.baseCommit,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastAgent => $composableBuilder(column: $table.lastAgent, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AgentModel?, String> get lastAgentModel => $composableBuilder(
    column: $table.lastAgentModel,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get fastMode => $composableBuilder(column: $table.fastMode, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get projectionUpdatedAt => $composableBuilder(
    column: $table.projectionUpdatedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastActivityAt => $composableBuilder(
    column: $table.lastActivityAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastSeenAt => $composableBuilder(
    column: $table.lastSeenAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastUserMessageAt => $composableBuilder(
    column: $table.lastUserMessageAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pluginId => $composableBuilder(column: $table.pluginId, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get catalogTitle => $composableBuilder(
    column: $table.catalogTitle,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SessionApprovalMode?, String> get approvalOverride => $composableBuilder(
    column: $table.approvalOverride,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pinOrder => $composableBuilder(column: $table.pinOrder, builder: (column) => column);

  GeneratedColumn<String> get forkedFromTitle => $composableBuilder(
    column: $table.forkedFromTitle,
    builder: (column) => column,
  );

  $$ProjectsTableTableAnnotationComposer get projectId {
    final $$ProjectsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.projectId,
      referencedTable: $db.projectsTable,
      getReferencedColumn: (t) => t.projectId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ProjectsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.projectsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableAnnotationComposer get parentSessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.parentSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableAnnotationComposer get forkedFromSessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forkedFromSessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$ScheduledTasksTableTableAnnotationComposer get scheduledTaskId {
    final $$ScheduledTasksTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.scheduledTaskId,
      referencedTable: $db.scheduledTasksTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTasksTableTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduledTasksTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$HarnessAccountsTableTableAnnotationComposer get accountId {
    final $$HarnessAccountsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> scheduledTasksTableRefs<T extends Object>(
    Expression<T> Function($$ScheduledTasksTableTableAnnotationComposer a) f,
  ) {
    final $$ScheduledTasksTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.scheduledTasksTable,
      getReferencedColumn: (t) => t.targetSessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTasksTableTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduledTasksTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionContinuationTableRefs<T extends Object>(
    Expression<T> Function($$SessionContinuationTableTableAnnotationComposer a) f,
  ) {
    final $$SessionContinuationTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionContinuationTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionContinuationTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionContinuationTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sideChatExchangesTableRefs<T extends Object>(
    Expression<T> Function($$SideChatExchangesTableTableAnnotationComposer a) f,
  ) {
    final $$SideChatExchangesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sideChatExchangesTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SideChatExchangesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sideChatExchangesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> scheduledTaskRunsTableRefs<T extends Object>(
    Expression<T> Function($$ScheduledTaskRunsTableTableAnnotationComposer a) f,
  ) {
    final $$ScheduledTaskRunsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.scheduledTaskRunsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTaskRunsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduledTaskRunsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionRunningTurnsTableRefs<T extends Object>(
    Expression<T> Function($$SessionRunningTurnsTableTableAnnotationComposer a) f,
  ) {
    final $$SessionRunningTurnsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionRunningTurnsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionRunningTurnsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionRunningTurnsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionInterruptionsTableRefs<T extends Object>(
    Expression<T> Function($$SessionInterruptionsTableTableAnnotationComposer a) f,
  ) {
    final $$SessionInterruptionsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionInterruptionsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionInterruptionsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionInterruptionsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> agentPagesTableRefs<T extends Object>(
    Expression<T> Function($$AgentPagesTableTableAnnotationComposer a) f,
  ) {
    final $$AgentPagesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.agentPagesTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$AgentPagesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.agentPagesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sessionWakeUpsTableRefs<T extends Object>(
    Expression<T> Function($$SessionWakeUpsTableTableAnnotationComposer a) f,
  ) {
    final $$SessionWakeUpsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionWakeUpsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionWakeUpsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionWakeUpsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriToolSessionRecordsTableRefs<T extends Object>(
    Expression<T> Function(
      $$SesoriToolSessionRecordsTableTableAnnotationComposer a,
    )
    f,
  ) {
    final $$SesoriToolSessionRecordsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sesoriToolSessionRecordsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriToolSessionRecordsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriToolSessionRecordsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriAgentsTableRefs<T extends Object>(
    Expression<T> Function($$SesoriAgentsTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriAgentsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> waitingPromptsTableRefs<T extends Object>(
    Expression<T> Function($$WaitingPromptsTableTableAnnotationComposer a) f,
  ) {
    final $$WaitingPromptsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.waitingPromptsTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$WaitingPromptsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.waitingPromptsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SessionTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionTableTable,
          SessionDto,
          $$SessionTableTableFilterComposer,
          $$SessionTableTableOrderingComposer,
          $$SessionTableTableAnnotationComposer,
          $$SessionTableTableCreateCompanionBuilder,
          $$SessionTableTableUpdateCompanionBuilder,
          (SessionDto, $$SessionTableTableReferences),
          SessionDto,
          PrefetchHooks Function({
            bool projectId,
            bool parentSessionId,
            bool forkedFromSessionId,
            bool scheduledTaskId,
            bool accountId,
            bool scheduledTasksTableRefs,
            bool sessionContinuationTableRefs,
            bool sideChatExchangesTableRefs,
            bool scheduledTaskRunsTableRefs,
            bool sessionRunningTurnsTableRefs,
            bool sessionInterruptionsTableRefs,
            bool agentPagesTableRefs,
            bool sessionWakeUpsTableRefs,
            bool sesoriToolSessionRecordsTableRefs,
            bool sesoriAgentsTableRefs,
            bool waitingPromptsTableRefs,
          })
        > {
  $$SessionTableTableTableManager(_$AppDatabase db, $SessionTableTable table)
    : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SessionTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SessionTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> backendSessionId = const Value.absent(),
                Value<String> projectId = const Value.absent(),
                Value<String?> parentSessionId = const Value.absent(),
                Value<String> directory = const Value.absent(),
                Value<String?> worktreePath = const Value.absent(),
                Value<String?> branchName = const Value.absent(),
                Value<bool> isDedicated = const Value.absent(),
                Value<int?> archivedAt = const Value.absent(),
                Value<String?> baseBranch = const Value.absent(),
                Value<String?> baseCommit = const Value.absent(),
                Value<String?> lastAgent = const Value.absent(),
                Value<AgentModel?> lastAgentModel = const Value.absent(),
                Value<bool> fastMode = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
                Value<int> projectionUpdatedAt = const Value.absent(),
                Value<int?> lastActivityAt = const Value.absent(),
                Value<int?> lastSeenAt = const Value.absent(),
                Value<int?> lastUserMessageAt = const Value.absent(),
                Value<String> pluginId = const Value.absent(),
                Value<String?> title = const Value.absent(),
                Value<String?> catalogTitle = const Value.absent(),
                Value<SessionApprovalMode?> approvalOverride = const Value.absent(),
                Value<int?> pinOrder = const Value.absent(),
                Value<String?> forkedFromSessionId = const Value.absent(),
                Value<String?> forkedFromTitle = const Value.absent(),
                Value<String?> scheduledTaskId = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
              }) => SessionTableCompanion(
                sessionId: sessionId,
                backendSessionId: backendSessionId,
                projectId: projectId,
                parentSessionId: parentSessionId,
                directory: directory,
                worktreePath: worktreePath,
                branchName: branchName,
                isDedicated: isDedicated,
                archivedAt: archivedAt,
                baseBranch: baseBranch,
                baseCommit: baseCommit,
                lastAgent: lastAgent,
                lastAgentModel: lastAgentModel,
                fastMode: fastMode,
                createdAt: createdAt,
                updatedAt: updatedAt,
                projectionUpdatedAt: projectionUpdatedAt,
                lastActivityAt: lastActivityAt,
                lastSeenAt: lastSeenAt,
                lastUserMessageAt: lastUserMessageAt,
                pluginId: pluginId,
                title: title,
                catalogTitle: catalogTitle,
                approvalOverride: approvalOverride,
                pinOrder: pinOrder,
                forkedFromSessionId: forkedFromSessionId,
                forkedFromTitle: forkedFromTitle,
                scheduledTaskId: scheduledTaskId,
                accountId: accountId,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String backendSessionId,
                required String projectId,
                Value<String?> parentSessionId = const Value.absent(),
                required String directory,
                Value<String?> worktreePath = const Value.absent(),
                Value<String?> branchName = const Value.absent(),
                required bool isDedicated,
                Value<int?> archivedAt = const Value.absent(),
                Value<String?> baseBranch = const Value.absent(),
                Value<String?> baseCommit = const Value.absent(),
                Value<String?> lastAgent = const Value.absent(),
                Value<AgentModel?> lastAgentModel = const Value.absent(),
                Value<bool> fastMode = const Value.absent(),
                required int createdAt,
                required int updatedAt,
                required int projectionUpdatedAt,
                Value<int?> lastActivityAt = const Value.absent(),
                Value<int?> lastSeenAt = const Value.absent(),
                Value<int?> lastUserMessageAt = const Value.absent(),
                required String pluginId,
                Value<String?> title = const Value.absent(),
                Value<String?> catalogTitle = const Value.absent(),
                Value<SessionApprovalMode?> approvalOverride = const Value.absent(),
                Value<int?> pinOrder = const Value.absent(),
                Value<String?> forkedFromSessionId = const Value.absent(),
                Value<String?> forkedFromTitle = const Value.absent(),
                Value<String?> scheduledTaskId = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
              }) => SessionTableCompanion.insert(
                sessionId: sessionId,
                backendSessionId: backendSessionId,
                projectId: projectId,
                parentSessionId: parentSessionId,
                directory: directory,
                worktreePath: worktreePath,
                branchName: branchName,
                isDedicated: isDedicated,
                archivedAt: archivedAt,
                baseBranch: baseBranch,
                baseCommit: baseCommit,
                lastAgent: lastAgent,
                lastAgentModel: lastAgentModel,
                fastMode: fastMode,
                createdAt: createdAt,
                updatedAt: updatedAt,
                projectionUpdatedAt: projectionUpdatedAt,
                lastActivityAt: lastActivityAt,
                lastSeenAt: lastSeenAt,
                lastUserMessageAt: lastUserMessageAt,
                pluginId: pluginId,
                title: title,
                catalogTitle: catalogTitle,
                approvalOverride: approvalOverride,
                pinOrder: pinOrder,
                forkedFromSessionId: forkedFromSessionId,
                forkedFromTitle: forkedFromTitle,
                scheduledTaskId: scheduledTaskId,
                accountId: accountId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionTableTable, SessionDto>(table),
                  $$SessionTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                projectId = false,
                parentSessionId = false,
                forkedFromSessionId = false,
                scheduledTaskId = false,
                accountId = false,
                scheduledTasksTableRefs = false,
                sessionContinuationTableRefs = false,
                sideChatExchangesTableRefs = false,
                scheduledTaskRunsTableRefs = false,
                sessionRunningTurnsTableRefs = false,
                sessionInterruptionsTableRefs = false,
                agentPagesTableRefs = false,
                sessionWakeUpsTableRefs = false,
                sesoriToolSessionRecordsTableRefs = false,
                sesoriAgentsTableRefs = false,
                waitingPromptsTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (scheduledTasksTableRefs) db.scheduledTasksTable,
                    if (sessionContinuationTableRefs) db.sessionContinuationTable,
                    if (sideChatExchangesTableRefs) db.sideChatExchangesTable,
                    if (scheduledTaskRunsTableRefs) db.scheduledTaskRunsTable,
                    if (sessionRunningTurnsTableRefs) db.sessionRunningTurnsTable,
                    if (sessionInterruptionsTableRefs) db.sessionInterruptionsTable,
                    if (agentPagesTableRefs) db.agentPagesTable,
                    if (sessionWakeUpsTableRefs) db.sessionWakeUpsTable,
                    if (sesoriToolSessionRecordsTableRefs) db.sesoriToolSessionRecordsTable,
                    if (sesoriAgentsTableRefs) db.sesoriAgentsTable,
                    if (waitingPromptsTableRefs) db.waitingPromptsTable,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (projectId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.projectId,
                            referencedTable: $$SessionTableTableReferences._projectIdTable(db),
                            referencedColumn: $$SessionTableTableReferences._projectIdTable(db).projectId,
                          ) as T;
                        }
                        if (parentSessionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.parentSessionId,
                            referencedTable: $$SessionTableTableReferences._parentSessionIdTable(db),
                            referencedColumn: $$SessionTableTableReferences._parentSessionIdTable(db).sessionId,
                          ) as T;
                        }
                        if (forkedFromSessionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.forkedFromSessionId,
                            referencedTable: $$SessionTableTableReferences._forkedFromSessionIdTable(db),
                            referencedColumn: $$SessionTableTableReferences._forkedFromSessionIdTable(db).sessionId,
                          ) as T;
                        }
                        if (scheduledTaskId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.scheduledTaskId,
                            referencedTable: $$SessionTableTableReferences._scheduledTaskIdTable(db),
                            referencedColumn: $$SessionTableTableReferences._scheduledTaskIdTable(db).id,
                          ) as T;
                        }
                        if (accountId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.accountId,
                            referencedTable: $$SessionTableTableReferences._accountIdTable(db),
                            referencedColumn: $$SessionTableTableReferences._accountIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (scheduledTasksTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          ScheduledTaskDto,
                          $ScheduledTasksTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._scheduledTasksTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).scheduledTasksTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'target_session_id',
                          typedResults: items,
                        ),
                      if (sessionContinuationTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          SessionContinuationDto,
                          $SessionContinuationTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._sessionContinuationTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sessionContinuationTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (sideChatExchangesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          SideChatExchangeDto,
                          $SideChatExchangesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._sideChatExchangesTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sideChatExchangesTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (scheduledTaskRunsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          ScheduledTaskRunDto,
                          $ScheduledTaskRunsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._scheduledTaskRunsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).scheduledTaskRunsTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (sessionRunningTurnsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          SessionRunningTurnDto,
                          $SessionRunningTurnsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._sessionRunningTurnsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sessionRunningTurnsTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (sessionInterruptionsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          SessionInterruptionDto,
                          $SessionInterruptionsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._sessionInterruptionsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sessionInterruptionsTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (agentPagesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          AgentPageDto,
                          $AgentPagesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._agentPagesTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).agentPagesTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (sessionWakeUpsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          SessionWakeUpDto,
                          $SessionWakeUpsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._sessionWakeUpsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sessionWakeUpsTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (sesoriToolSessionRecordsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          SesoriToolSessionRecordDto,
                          $SesoriToolSessionRecordsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._sesoriToolSessionRecordsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriToolSessionRecordsTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (sesoriAgentsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          SesoriAgentDto,
                          $SesoriAgentsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._sesoriAgentsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriAgentsTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                      if (waitingPromptsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SessionDto,
                          $SessionTableTable,
                          WaitingPromptDto,
                          $WaitingPromptsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SessionTableTableReferences._waitingPromptsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SessionTableTableReferences(
                            db,
                            table,
                            p0,
                          ).waitingPromptsTableRefs,
                          currentColumn: 'session_id',
                          referencedColumn: 'session_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SessionTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionTableTable,
      SessionDto,
      $$SessionTableTableFilterComposer,
      $$SessionTableTableOrderingComposer,
      $$SessionTableTableAnnotationComposer,
      $$SessionTableTableCreateCompanionBuilder,
      $$SessionTableTableUpdateCompanionBuilder,
      (SessionDto, $$SessionTableTableReferences),
      SessionDto,
      PrefetchHooks Function({
        bool projectId,
        bool parentSessionId,
        bool forkedFromSessionId,
        bool scheduledTaskId,
        bool accountId,
        bool scheduledTasksTableRefs,
        bool sessionContinuationTableRefs,
        bool sideChatExchangesTableRefs,
        bool scheduledTaskRunsTableRefs,
        bool sessionRunningTurnsTableRefs,
        bool sessionInterruptionsTableRefs,
        bool agentPagesTableRefs,
        bool sessionWakeUpsTableRefs,
        bool sesoriToolSessionRecordsTableRefs,
        bool sesoriAgentsTableRefs,
        bool waitingPromptsTableRefs,
      })
    >;
typedef $$DeletedSessionsTableTableCreateCompanionBuilder = DeletedSessionsTableCompanion Function({
  Value<String> ownerIdentity,
  required String backendSessionId,
  required String pluginId,
  required int deletedAt,
});
typedef $$DeletedSessionsTableTableUpdateCompanionBuilder = DeletedSessionsTableCompanion Function({
  Value<String> ownerIdentity,
  Value<String> backendSessionId,
  Value<String> pluginId,
  Value<int> deletedAt,
});

class $$DeletedSessionsTableTableFilterComposer extends Composer<_$AppDatabase, $DeletedSessionsTableTable> {
  $$DeletedSessionsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get ownerIdentity => $composableBuilder(
    column: $table.ownerIdentity,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get backendSessionId => $composableBuilder(
    column: $table.backendSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$DeletedSessionsTableTableOrderingComposer extends Composer<_$AppDatabase, $DeletedSessionsTableTable> {
  $$DeletedSessionsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get ownerIdentity => $composableBuilder(
    column: $table.ownerIdentity,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get backendSessionId => $composableBuilder(
    column: $table.backendSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get deletedAt => $composableBuilder(
    column: $table.deletedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$DeletedSessionsTableTableAnnotationComposer extends Composer<_$AppDatabase, $DeletedSessionsTableTable> {
  $$DeletedSessionsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get ownerIdentity => $composableBuilder(
    column: $table.ownerIdentity,
    builder: (column) => column,
  );

  GeneratedColumn<String> get backendSessionId => $composableBuilder(
    column: $table.backendSessionId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get pluginId => $composableBuilder(column: $table.pluginId, builder: (column) => column);

  GeneratedColumn<int> get deletedAt => $composableBuilder(column: $table.deletedAt, builder: (column) => column);
}

class $$DeletedSessionsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $DeletedSessionsTableTable,
          DeletedSessionDto,
          $$DeletedSessionsTableTableFilterComposer,
          $$DeletedSessionsTableTableOrderingComposer,
          $$DeletedSessionsTableTableAnnotationComposer,
          $$DeletedSessionsTableTableCreateCompanionBuilder,
          $$DeletedSessionsTableTableUpdateCompanionBuilder,
          (
            DeletedSessionDto,
            BaseReferences<_$AppDatabase, $DeletedSessionsTableTable, DeletedSessionDto>,
          ),
          DeletedSessionDto,
          PrefetchHooks Function()
        > {
  $$DeletedSessionsTableTableTableManager(
    _$AppDatabase db,
    $DeletedSessionsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$DeletedSessionsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$DeletedSessionsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$DeletedSessionsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> ownerIdentity = const Value.absent(),
                Value<String> backendSessionId = const Value.absent(),
                Value<String> pluginId = const Value.absent(),
                Value<int> deletedAt = const Value.absent(),
              }) => DeletedSessionsTableCompanion(
                ownerIdentity: ownerIdentity,
                backendSessionId: backendSessionId,
                pluginId: pluginId,
                deletedAt: deletedAt,
              ),
          createCompanionCallback:
              ({
                Value<String> ownerIdentity = const Value.absent(),
                required String backendSessionId,
                required String pluginId,
                required int deletedAt,
              }) => DeletedSessionsTableCompanion.insert(
                ownerIdentity: ownerIdentity,
                backendSessionId: backendSessionId,
                pluginId: pluginId,
                deletedAt: deletedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$DeletedSessionsTableTable, DeletedSessionDto>(
                    table,
                  ),
                  BaseReferences<_$AppDatabase, $DeletedSessionsTableTable, DeletedSessionDto>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$DeletedSessionsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $DeletedSessionsTableTable,
      DeletedSessionDto,
      $$DeletedSessionsTableTableFilterComposer,
      $$DeletedSessionsTableTableOrderingComposer,
      $$DeletedSessionsTableTableAnnotationComposer,
      $$DeletedSessionsTableTableCreateCompanionBuilder,
      $$DeletedSessionsTableTableUpdateCompanionBuilder,
      (
        DeletedSessionDto,
        BaseReferences<_$AppDatabase, $DeletedSessionsTableTable, DeletedSessionDto>,
      ),
      DeletedSessionDto,
      PrefetchHooks Function()
    >;
typedef $$CatalogHydrationsTableTableCreateCompanionBuilder = CatalogHydrationsTableCompanion Function({
  required String pluginId,
  required int projectionVersion,
  required int completedAt,
});
typedef $$CatalogHydrationsTableTableUpdateCompanionBuilder = CatalogHydrationsTableCompanion Function({
  Value<String> pluginId,
  Value<int> projectionVersion,
  Value<int> completedAt,
});

class $$CatalogHydrationsTableTableFilterComposer extends Composer<_$AppDatabase, $CatalogHydrationsTableTable> {
  $$CatalogHydrationsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get projectionVersion => $composableBuilder(
    column: $table.projectionVersion,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$CatalogHydrationsTableTableOrderingComposer extends Composer<_$AppDatabase, $CatalogHydrationsTableTable> {
  $$CatalogHydrationsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get projectionVersion => $composableBuilder(
    column: $table.projectionVersion,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$CatalogHydrationsTableTableAnnotationComposer extends Composer<_$AppDatabase, $CatalogHydrationsTableTable> {
  $$CatalogHydrationsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get pluginId => $composableBuilder(column: $table.pluginId, builder: (column) => column);

  GeneratedColumn<int> get projectionVersion => $composableBuilder(
    column: $table.projectionVersion,
    builder: (column) => column,
  );

  GeneratedColumn<int> get completedAt => $composableBuilder(
    column: $table.completedAt,
    builder: (column) => column,
  );
}

class $$CatalogHydrationsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $CatalogHydrationsTableTable,
          CatalogHydrationDto,
          $$CatalogHydrationsTableTableFilterComposer,
          $$CatalogHydrationsTableTableOrderingComposer,
          $$CatalogHydrationsTableTableAnnotationComposer,
          $$CatalogHydrationsTableTableCreateCompanionBuilder,
          $$CatalogHydrationsTableTableUpdateCompanionBuilder,
          (
            CatalogHydrationDto,
            BaseReferences<_$AppDatabase, $CatalogHydrationsTableTable, CatalogHydrationDto>,
          ),
          CatalogHydrationDto,
          PrefetchHooks Function()
        > {
  $$CatalogHydrationsTableTableTableManager(
    _$AppDatabase db,
    $CatalogHydrationsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$CatalogHydrationsTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$CatalogHydrationsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$CatalogHydrationsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> pluginId = const Value.absent(),
                Value<int> projectionVersion = const Value.absent(),
                Value<int> completedAt = const Value.absent(),
              }) => CatalogHydrationsTableCompanion(
                pluginId: pluginId,
                projectionVersion: projectionVersion,
                completedAt: completedAt,
              ),
          createCompanionCallback:
              ({
                required String pluginId,
                required int projectionVersion,
                required int completedAt,
              }) => CatalogHydrationsTableCompanion.insert(
                pluginId: pluginId,
                projectionVersion: projectionVersion,
                completedAt: completedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$CatalogHydrationsTableTable, CatalogHydrationDto>(table),
                  BaseReferences<_$AppDatabase, $CatalogHydrationsTableTable, CatalogHydrationDto>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$CatalogHydrationsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $CatalogHydrationsTableTable,
      CatalogHydrationDto,
      $$CatalogHydrationsTableTableFilterComposer,
      $$CatalogHydrationsTableTableOrderingComposer,
      $$CatalogHydrationsTableTableAnnotationComposer,
      $$CatalogHydrationsTableTableCreateCompanionBuilder,
      $$CatalogHydrationsTableTableUpdateCompanionBuilder,
      (
        CatalogHydrationDto,
        BaseReferences<_$AppDatabase, $CatalogHydrationsTableTable, CatalogHydrationDto>,
      ),
      CatalogHydrationDto,
      PrefetchHooks Function()
    >;
typedef $$SessionOptionsCacheTableTableCreateCompanionBuilder = SessionOptionsCacheTableCompanion Function({
  required String pluginId,
  required PluginSessionOptionsScope scope,
  required String ownerId,
  Value<String?> projectId,
  Value<String?> capturedProjectPath,
  required int revision,
  required int capturedAt,
  required String agentsJson,
  required String providersJson,
  required String commandsJson,
});
typedef $$SessionOptionsCacheTableTableUpdateCompanionBuilder = SessionOptionsCacheTableCompanion Function({
  Value<String> pluginId,
  Value<PluginSessionOptionsScope> scope,
  Value<String> ownerId,
  Value<String?> projectId,
  Value<String?> capturedProjectPath,
  Value<int> revision,
  Value<int> capturedAt,
  Value<String> agentsJson,
  Value<String> providersJson,
  Value<String> commandsJson,
});

class $$SessionOptionsCacheTableTableFilterComposer extends Composer<_$AppDatabase, $SessionOptionsCacheTableTable> {
  $$SessionOptionsCacheTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PluginSessionOptionsScope, PluginSessionOptionsScope, String> get scope =>
      $composableBuilder(
        column: $table.scope,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get capturedProjectPath => $composableBuilder(
    column: $table.capturedProjectPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get agentsJson => $composableBuilder(
    column: $table.agentsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get providersJson => $composableBuilder(
    column: $table.providersJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get commandsJson => $composableBuilder(
    column: $table.commandsJson,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SessionOptionsCacheTableTableOrderingComposer extends Composer<_$AppDatabase, $SessionOptionsCacheTableTable> {
  $$SessionOptionsCacheTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scope => $composableBuilder(
    column: $table.scope,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerId => $composableBuilder(
    column: $table.ownerId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get capturedProjectPath => $composableBuilder(
    column: $table.capturedProjectPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get agentsJson => $composableBuilder(
    column: $table.agentsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get providersJson => $composableBuilder(
    column: $table.providersJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandsJson => $composableBuilder(
    column: $table.commandsJson,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SessionOptionsCacheTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionOptionsCacheTableTable> {
  $$SessionOptionsCacheTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get pluginId => $composableBuilder(column: $table.pluginId, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PluginSessionOptionsScope, String> get scope =>
      $composableBuilder(column: $table.scope, builder: (column) => column);

  GeneratedColumn<String> get ownerId => $composableBuilder(column: $table.ownerId, builder: (column) => column);

  GeneratedColumn<String> get projectId => $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get capturedProjectPath => $composableBuilder(
    column: $table.capturedProjectPath,
    builder: (column) => column,
  );

  GeneratedColumn<int> get revision => $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<int> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get agentsJson => $composableBuilder(
    column: $table.agentsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get providersJson => $composableBuilder(
    column: $table.providersJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get commandsJson => $composableBuilder(
    column: $table.commandsJson,
    builder: (column) => column,
  );
}

class $$SessionOptionsCacheTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionOptionsCacheTableTable,
          SessionOptionsCacheTableData,
          $$SessionOptionsCacheTableTableFilterComposer,
          $$SessionOptionsCacheTableTableOrderingComposer,
          $$SessionOptionsCacheTableTableAnnotationComposer,
          $$SessionOptionsCacheTableTableCreateCompanionBuilder,
          $$SessionOptionsCacheTableTableUpdateCompanionBuilder,
          (
            SessionOptionsCacheTableData,
            BaseReferences<_$AppDatabase, $SessionOptionsCacheTableTable, SessionOptionsCacheTableData>,
          ),
          SessionOptionsCacheTableData,
          PrefetchHooks Function()
        > {
  $$SessionOptionsCacheTableTableTableManager(
    _$AppDatabase db,
    $SessionOptionsCacheTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionOptionsCacheTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SessionOptionsCacheTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SessionOptionsCacheTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> pluginId = const Value.absent(),
                Value<PluginSessionOptionsScope> scope = const Value.absent(),
                Value<String> ownerId = const Value.absent(),
                Value<String?> projectId = const Value.absent(),
                Value<String?> capturedProjectPath = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<int> capturedAt = const Value.absent(),
                Value<String> agentsJson = const Value.absent(),
                Value<String> providersJson = const Value.absent(),
                Value<String> commandsJson = const Value.absent(),
              }) => SessionOptionsCacheTableCompanion(
                pluginId: pluginId,
                scope: scope,
                ownerId: ownerId,
                projectId: projectId,
                capturedProjectPath: capturedProjectPath,
                revision: revision,
                capturedAt: capturedAt,
                agentsJson: agentsJson,
                providersJson: providersJson,
                commandsJson: commandsJson,
              ),
          createCompanionCallback:
              ({
                required String pluginId,
                required PluginSessionOptionsScope scope,
                required String ownerId,
                Value<String?> projectId = const Value.absent(),
                Value<String?> capturedProjectPath = const Value.absent(),
                required int revision,
                required int capturedAt,
                required String agentsJson,
                required String providersJson,
                required String commandsJson,
              }) => SessionOptionsCacheTableCompanion.insert(
                pluginId: pluginId,
                scope: scope,
                ownerId: ownerId,
                projectId: projectId,
                capturedProjectPath: capturedProjectPath,
                revision: revision,
                capturedAt: capturedAt,
                agentsJson: agentsJson,
                providersJson: providersJson,
                commandsJson: commandsJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionOptionsCacheTableTable, SessionOptionsCacheTableData>(table),
                  BaseReferences<_$AppDatabase, $SessionOptionsCacheTableTable, SessionOptionsCacheTableData>(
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

typedef $$SessionOptionsCacheTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionOptionsCacheTableTable,
      SessionOptionsCacheTableData,
      $$SessionOptionsCacheTableTableFilterComposer,
      $$SessionOptionsCacheTableTableOrderingComposer,
      $$SessionOptionsCacheTableTableAnnotationComposer,
      $$SessionOptionsCacheTableTableCreateCompanionBuilder,
      $$SessionOptionsCacheTableTableUpdateCompanionBuilder,
      (
        SessionOptionsCacheTableData,
        BaseReferences<_$AppDatabase, $SessionOptionsCacheTableTable, SessionOptionsCacheTableData>,
      ),
      SessionOptionsCacheTableData,
      PrefetchHooks Function()
    >;
typedef $$NewSessionDefaultsTableTableCreateCompanionBuilder = NewSessionDefaultsTableCompanion Function({
  required String pluginId,
  Value<String?> agent,
  Value<AgentModel?> agentModel,
  Value<bool> fastMode,
  Value<String?> accountId,
});
typedef $$NewSessionDefaultsTableTableUpdateCompanionBuilder = NewSessionDefaultsTableCompanion Function({
  Value<String> pluginId,
  Value<String?> agent,
  Value<AgentModel?> agentModel,
  Value<bool> fastMode,
  Value<String?> accountId,
});

final class $$NewSessionDefaultsTableTableReferences
    extends BaseReferences<_$AppDatabase, $NewSessionDefaultsTableTable, NewSessionDefaultsTableData> {
  $$NewSessionDefaultsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $HarnessAccountsTableTable _accountIdTable(_$AppDatabase db) => db.harnessAccountsTable.createAlias(
    'new_session_defaults_table__account_id__harness_accounts__id',
  );

  $$HarnessAccountsTableTableProcessedTableManager? get accountId {
    final $_column = $_itemColumn<String>('account_id');
    if ($_column == null) return null;
    final manager = $$HarnessAccountsTableTableTableManager(
      $_db,
      $_db.harnessAccountsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_accountIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$NewSessionDefaultsTableTableFilterComposer extends Composer<_$AppDatabase, $NewSessionDefaultsTableTable> {
  $$NewSessionDefaultsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get agent => $composableBuilder(
    column: $table.agent,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<AgentModel?, AgentModel, String> get agentModel => $composableBuilder(
    column: $table.agentModel,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<bool> get fastMode => $composableBuilder(
    column: $table.fastMode,
    builder: (column) => ColumnFilters(column),
  );

  $$HarnessAccountsTableTableFilterComposer get accountId {
    final $$HarnessAccountsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableFilterComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NewSessionDefaultsTableTableOrderingComposer extends Composer<_$AppDatabase, $NewSessionDefaultsTableTable> {
  $$NewSessionDefaultsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get agent => $composableBuilder(
    column: $table.agent,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get agentModel => $composableBuilder(
    column: $table.agentModel,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get fastMode => $composableBuilder(
    column: $table.fastMode,
    builder: (column) => ColumnOrderings(column),
  );

  $$HarnessAccountsTableTableOrderingComposer get accountId {
    final $$HarnessAccountsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableOrderingComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NewSessionDefaultsTableTableAnnotationComposer extends Composer<_$AppDatabase, $NewSessionDefaultsTableTable> {
  $$NewSessionDefaultsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get pluginId => $composableBuilder(column: $table.pluginId, builder: (column) => column);

  GeneratedColumn<String> get agent => $composableBuilder(column: $table.agent, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AgentModel?, String> get agentModel => $composableBuilder(
    column: $table.agentModel,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get fastMode => $composableBuilder(column: $table.fastMode, builder: (column) => column);

  $$HarnessAccountsTableTableAnnotationComposer get accountId {
    final $$HarnessAccountsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.accountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$NewSessionDefaultsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $NewSessionDefaultsTableTable,
          NewSessionDefaultsTableData,
          $$NewSessionDefaultsTableTableFilterComposer,
          $$NewSessionDefaultsTableTableOrderingComposer,
          $$NewSessionDefaultsTableTableAnnotationComposer,
          $$NewSessionDefaultsTableTableCreateCompanionBuilder,
          $$NewSessionDefaultsTableTableUpdateCompanionBuilder,
          (
            NewSessionDefaultsTableData,
            $$NewSessionDefaultsTableTableReferences,
          ),
          NewSessionDefaultsTableData,
          PrefetchHooks Function({bool accountId})
        > {
  $$NewSessionDefaultsTableTableTableManager(
    _$AppDatabase db,
    $NewSessionDefaultsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$NewSessionDefaultsTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$NewSessionDefaultsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$NewSessionDefaultsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> pluginId = const Value.absent(),
                Value<String?> agent = const Value.absent(),
                Value<AgentModel?> agentModel = const Value.absent(),
                Value<bool> fastMode = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
              }) => NewSessionDefaultsTableCompanion(
                pluginId: pluginId,
                agent: agent,
                agentModel: agentModel,
                fastMode: fastMode,
                accountId: accountId,
              ),
          createCompanionCallback:
              ({
                required String pluginId,
                Value<String?> agent = const Value.absent(),
                Value<AgentModel?> agentModel = const Value.absent(),
                Value<bool> fastMode = const Value.absent(),
                Value<String?> accountId = const Value.absent(),
              }) => NewSessionDefaultsTableCompanion.insert(
                pluginId: pluginId,
                agent: agent,
                agentModel: agentModel,
                fastMode: fastMode,
                accountId: accountId,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$NewSessionDefaultsTableTable, NewSessionDefaultsTableData>(table),
                  $$NewSessionDefaultsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({accountId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (accountId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.accountId,
                        referencedTable: $$NewSessionDefaultsTableTableReferences._accountIdTable(db),
                        referencedColumn: $$NewSessionDefaultsTableTableReferences._accountIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$NewSessionDefaultsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $NewSessionDefaultsTableTable,
      NewSessionDefaultsTableData,
      $$NewSessionDefaultsTableTableFilterComposer,
      $$NewSessionDefaultsTableTableOrderingComposer,
      $$NewSessionDefaultsTableTableAnnotationComposer,
      $$NewSessionDefaultsTableTableCreateCompanionBuilder,
      $$NewSessionDefaultsTableTableUpdateCompanionBuilder,
      (NewSessionDefaultsTableData, $$NewSessionDefaultsTableTableReferences),
      NewSessionDefaultsTableData,
      PrefetchHooks Function({bool accountId})
    >;
typedef $$AcceptedPromptsTableTableCreateCompanionBuilder = AcceptedPromptsTableCompanion Function({
  required String sessionId,
  required String promptId,
  required int acceptedAt,
});
typedef $$AcceptedPromptsTableTableUpdateCompanionBuilder = AcceptedPromptsTableCompanion Function({
  Value<String> sessionId,
  Value<String> promptId,
  Value<int> acceptedAt,
});

class $$AcceptedPromptsTableTableFilterComposer extends Composer<_$AppDatabase, $AcceptedPromptsTableTable> {
  $$AcceptedPromptsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get promptId => $composableBuilder(
    column: $table.promptId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get acceptedAt => $composableBuilder(
    column: $table.acceptedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$AcceptedPromptsTableTableOrderingComposer extends Composer<_$AppDatabase, $AcceptedPromptsTableTable> {
  $$AcceptedPromptsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get sessionId => $composableBuilder(
    column: $table.sessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get promptId => $composableBuilder(
    column: $table.promptId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get acceptedAt => $composableBuilder(
    column: $table.acceptedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$AcceptedPromptsTableTableAnnotationComposer extends Composer<_$AppDatabase, $AcceptedPromptsTableTable> {
  $$AcceptedPromptsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get sessionId => $composableBuilder(column: $table.sessionId, builder: (column) => column);

  GeneratedColumn<String> get promptId => $composableBuilder(column: $table.promptId, builder: (column) => column);

  GeneratedColumn<int> get acceptedAt => $composableBuilder(
    column: $table.acceptedAt,
    builder: (column) => column,
  );
}

class $$AcceptedPromptsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AcceptedPromptsTableTable,
          AcceptedPromptsTableData,
          $$AcceptedPromptsTableTableFilterComposer,
          $$AcceptedPromptsTableTableOrderingComposer,
          $$AcceptedPromptsTableTableAnnotationComposer,
          $$AcceptedPromptsTableTableCreateCompanionBuilder,
          $$AcceptedPromptsTableTableUpdateCompanionBuilder,
          (
            AcceptedPromptsTableData,
            BaseReferences<_$AppDatabase, $AcceptedPromptsTableTable, AcceptedPromptsTableData>,
          ),
          AcceptedPromptsTableData,
          PrefetchHooks Function()
        > {
  $$AcceptedPromptsTableTableTableManager(
    _$AppDatabase db,
    $AcceptedPromptsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AcceptedPromptsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AcceptedPromptsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$AcceptedPromptsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> promptId = const Value.absent(),
                Value<int> acceptedAt = const Value.absent(),
              }) => AcceptedPromptsTableCompanion(
                sessionId: sessionId,
                promptId: promptId,
                acceptedAt: acceptedAt,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String promptId,
                required int acceptedAt,
              }) => AcceptedPromptsTableCompanion.insert(
                sessionId: sessionId,
                promptId: promptId,
                acceptedAt: acceptedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AcceptedPromptsTableTable, AcceptedPromptsTableData>(table),
                  BaseReferences<_$AppDatabase, $AcceptedPromptsTableTable, AcceptedPromptsTableData>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$AcceptedPromptsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AcceptedPromptsTableTable,
      AcceptedPromptsTableData,
      $$AcceptedPromptsTableTableFilterComposer,
      $$AcceptedPromptsTableTableOrderingComposer,
      $$AcceptedPromptsTableTableAnnotationComposer,
      $$AcceptedPromptsTableTableCreateCompanionBuilder,
      $$AcceptedPromptsTableTableUpdateCompanionBuilder,
      (
        AcceptedPromptsTableData,
        BaseReferences<_$AppDatabase, $AcceptedPromptsTableTable, AcceptedPromptsTableData>,
      ),
      AcceptedPromptsTableData,
      PrefetchHooks Function()
    >;
typedef $$SessionContinuationTableTableCreateCompanionBuilder = SessionContinuationTableCompanion Function({
  required String sessionId,
  required bool enabled,
  required String outcomeJson,
});
typedef $$SessionContinuationTableTableUpdateCompanionBuilder = SessionContinuationTableCompanion Function({
  Value<String> sessionId,
  Value<bool> enabled,
  Value<String> outcomeJson,
});

final class $$SessionContinuationTableTableReferences
    extends BaseReferences<_$AppDatabase, $SessionContinuationTableTable, SessionContinuationDto> {
  $$SessionContinuationTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'session_continuations__session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SessionContinuationTableTableFilterComposer extends Composer<_$AppDatabase, $SessionContinuationTableTable> {
  $$SessionContinuationTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionContinuationTableTableOrderingComposer extends Composer<_$AppDatabase, $SessionContinuationTableTable> {
  $$SessionContinuationTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionContinuationTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionContinuationTableTable> {
  $$SessionContinuationTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<bool> get enabled => $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => column,
  );

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionContinuationTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionContinuationTableTable,
          SessionContinuationDto,
          $$SessionContinuationTableTableFilterComposer,
          $$SessionContinuationTableTableOrderingComposer,
          $$SessionContinuationTableTableAnnotationComposer,
          $$SessionContinuationTableTableCreateCompanionBuilder,
          $$SessionContinuationTableTableUpdateCompanionBuilder,
          (SessionContinuationDto, $$SessionContinuationTableTableReferences),
          SessionContinuationDto,
          PrefetchHooks Function({bool sessionId})
        > {
  $$SessionContinuationTableTableTableManager(
    _$AppDatabase db,
    $SessionContinuationTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionContinuationTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SessionContinuationTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SessionContinuationTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<String> outcomeJson = const Value.absent(),
              }) => SessionContinuationTableCompanion(
                sessionId: sessionId,
                enabled: enabled,
                outcomeJson: outcomeJson,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required bool enabled,
                required String outcomeJson,
              }) => SessionContinuationTableCompanion.insert(
                sessionId: sessionId,
                enabled: enabled,
                outcomeJson: outcomeJson,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionContinuationTableTable, SessionContinuationDto>(table),
                  $$SessionContinuationTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$SessionContinuationTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$SessionContinuationTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SessionContinuationTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionContinuationTableTable,
      SessionContinuationDto,
      $$SessionContinuationTableTableFilterComposer,
      $$SessionContinuationTableTableOrderingComposer,
      $$SessionContinuationTableTableAnnotationComposer,
      $$SessionContinuationTableTableCreateCompanionBuilder,
      $$SessionContinuationTableTableUpdateCompanionBuilder,
      (SessionContinuationDto, $$SessionContinuationTableTableReferences),
      SessionContinuationDto,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$SideChatExchangesTableTableCreateCompanionBuilder = SideChatExchangesTableCompanion Function({
  required String id,
  required String sessionId,
  required String sideChatId,
  required String question,
  required String answer,
  Value<String?> answerNotice,
  required int askedAt,
  required int answeredAt,
});
typedef $$SideChatExchangesTableTableUpdateCompanionBuilder = SideChatExchangesTableCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<String> sideChatId,
  Value<String> question,
  Value<String> answer,
  Value<String?> answerNotice,
  Value<int> askedAt,
  Value<int> answeredAt,
});

final class $$SideChatExchangesTableTableReferences
    extends BaseReferences<_$AppDatabase, $SideChatExchangesTableTable, SideChatExchangeDto> {
  $$SideChatExchangesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'side_chat_exchanges__session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SideChatExchangesTableTableFilterComposer extends Composer<_$AppDatabase, $SideChatExchangesTableTable> {
  $$SideChatExchangesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get sideChatId => $composableBuilder(
    column: $table.sideChatId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get answerNotice => $composableBuilder(
    column: $table.answerNotice,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get askedAt => $composableBuilder(
    column: $table.askedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SideChatExchangesTableTableOrderingComposer extends Composer<_$AppDatabase, $SideChatExchangesTableTable> {
  $$SideChatExchangesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get sideChatId => $composableBuilder(
    column: $table.sideChatId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answer => $composableBuilder(
    column: $table.answer,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get answerNotice => $composableBuilder(
    column: $table.answerNotice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get askedAt => $composableBuilder(
    column: $table.askedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SideChatExchangesTableTableAnnotationComposer extends Composer<_$AppDatabase, $SideChatExchangesTableTable> {
  $$SideChatExchangesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get sideChatId => $composableBuilder(
    column: $table.sideChatId,
    builder: (column) => column,
  );

  GeneratedColumn<String> get question => $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<String> get answer => $composableBuilder(column: $table.answer, builder: (column) => column);

  GeneratedColumn<String> get answerNotice => $composableBuilder(
    column: $table.answerNotice,
    builder: (column) => column,
  );

  GeneratedColumn<int> get askedAt => $composableBuilder(column: $table.askedAt, builder: (column) => column);

  GeneratedColumn<int> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => column,
  );

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SideChatExchangesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SideChatExchangesTableTable,
          SideChatExchangeDto,
          $$SideChatExchangesTableTableFilterComposer,
          $$SideChatExchangesTableTableOrderingComposer,
          $$SideChatExchangesTableTableAnnotationComposer,
          $$SideChatExchangesTableTableCreateCompanionBuilder,
          $$SideChatExchangesTableTableUpdateCompanionBuilder,
          (SideChatExchangeDto, $$SideChatExchangesTableTableReferences),
          SideChatExchangeDto,
          PrefetchHooks Function({bool sessionId})
        > {
  $$SideChatExchangesTableTableTableManager(
    _$AppDatabase db,
    $SideChatExchangesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SideChatExchangesTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SideChatExchangesTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SideChatExchangesTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> sideChatId = const Value.absent(),
                Value<String> question = const Value.absent(),
                Value<String> answer = const Value.absent(),
                Value<String?> answerNotice = const Value.absent(),
                Value<int> askedAt = const Value.absent(),
                Value<int> answeredAt = const Value.absent(),
              }) => SideChatExchangesTableCompanion(
                id: id,
                sessionId: sessionId,
                sideChatId: sideChatId,
                question: question,
                answer: answer,
                answerNotice: answerNotice,
                askedAt: askedAt,
                answeredAt: answeredAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String sideChatId,
                required String question,
                required String answer,
                Value<String?> answerNotice = const Value.absent(),
                required int askedAt,
                required int answeredAt,
              }) => SideChatExchangesTableCompanion.insert(
                id: id,
                sessionId: sessionId,
                sideChatId: sideChatId,
                question: question,
                answer: answer,
                answerNotice: answerNotice,
                askedAt: askedAt,
                answeredAt: answeredAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SideChatExchangesTableTable, SideChatExchangeDto>(table),
                  $$SideChatExchangesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$SideChatExchangesTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$SideChatExchangesTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SideChatExchangesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SideChatExchangesTableTable,
      SideChatExchangeDto,
      $$SideChatExchangesTableTableFilterComposer,
      $$SideChatExchangesTableTableOrderingComposer,
      $$SideChatExchangesTableTableAnnotationComposer,
      $$SideChatExchangesTableTableCreateCompanionBuilder,
      $$SideChatExchangesTableTableUpdateCompanionBuilder,
      (SideChatExchangeDto, $$SideChatExchangesTableTableReferences),
      SideChatExchangeDto,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$ScheduledTaskRunsTableTableCreateCompanionBuilder = ScheduledTaskRunsTableCompanion Function({
  required String id,
  required String taskId,
  Value<String?> sessionId,
  required int scheduledFor,
  required int scheduledForOffsetMinutes,
  required int firedAt,
  required ScheduledTaskRunOutcomeKind outcome,
  Value<TaskRunFailureReason?> reason,
  Value<String?> attemptJson,
  required bool late,
  Value<int?> userPromptedAt,
  Value<int?> compactRequestedAt,
});
typedef $$ScheduledTaskRunsTableTableUpdateCompanionBuilder = ScheduledTaskRunsTableCompanion Function({
  Value<String> id,
  Value<String> taskId,
  Value<String?> sessionId,
  Value<int> scheduledFor,
  Value<int> scheduledForOffsetMinutes,
  Value<int> firedAt,
  Value<ScheduledTaskRunOutcomeKind> outcome,
  Value<TaskRunFailureReason?> reason,
  Value<String?> attemptJson,
  Value<bool> late,
  Value<int?> userPromptedAt,
  Value<int?> compactRequestedAt,
});

final class $$ScheduledTaskRunsTableTableReferences
    extends BaseReferences<_$AppDatabase, $ScheduledTaskRunsTableTable, ScheduledTaskRunDto> {
  $$ScheduledTaskRunsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $ScheduledTasksTableTable _taskIdTable(_$AppDatabase db) =>
      db.scheduledTasksTable.createAlias('scheduled_task_runs__task_id__scheduled_tasks__id');

  $$ScheduledTasksTableTableProcessedTableManager get taskId {
    final $_column = $_itemColumn<String>('task_id')!;

    final manager = $$ScheduledTasksTableTableTableManager(
      $_db,
      $_db.scheduledTasksTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_taskIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'scheduled_task_runs__session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager? get sessionId {
    final $_column = $_itemColumn<String>('session_id');
    if ($_column == null) return null;
    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$ScheduledTaskRunsTableTableFilterComposer extends Composer<_$AppDatabase, $ScheduledTaskRunsTableTable> {
  $$ScheduledTaskRunsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduledFor => $composableBuilder(
    column: $table.scheduledFor,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get scheduledForOffsetMinutes => $composableBuilder(
    column: $table.scheduledForOffsetMinutes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get firedAt => $composableBuilder(
    column: $table.firedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<ScheduledTaskRunOutcomeKind, ScheduledTaskRunOutcomeKind, String> get outcome =>
      $composableBuilder(
        column: $table.outcome,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<TaskRunFailureReason?, TaskRunFailureReason, String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get attemptJson => $composableBuilder(
    column: $table.attemptJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get late => $composableBuilder(
    column: $table.late,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get userPromptedAt => $composableBuilder(
    column: $table.userPromptedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get compactRequestedAt => $composableBuilder(
    column: $table.compactRequestedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$ScheduledTasksTableTableFilterComposer get taskId {
    final $$ScheduledTasksTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.scheduledTasksTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTasksTableTableFilterComposer(
            $db: $db,
            $table: $db.scheduledTasksTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledTaskRunsTableTableOrderingComposer extends Composer<_$AppDatabase, $ScheduledTaskRunsTableTable> {
  $$ScheduledTaskRunsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledFor => $composableBuilder(
    column: $table.scheduledFor,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get scheduledForOffsetMinutes => $composableBuilder(
    column: $table.scheduledForOffsetMinutes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get firedAt => $composableBuilder(
    column: $table.firedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcome => $composableBuilder(
    column: $table.outcome,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reason => $composableBuilder(
    column: $table.reason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get attemptJson => $composableBuilder(
    column: $table.attemptJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get late => $composableBuilder(
    column: $table.late,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get userPromptedAt => $composableBuilder(
    column: $table.userPromptedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get compactRequestedAt => $composableBuilder(
    column: $table.compactRequestedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$ScheduledTasksTableTableOrderingComposer get taskId {
    final $$ScheduledTasksTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.scheduledTasksTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTasksTableTableOrderingComposer(
            $db: $db,
            $table: $db.scheduledTasksTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledTaskRunsTableTableAnnotationComposer extends Composer<_$AppDatabase, $ScheduledTaskRunsTableTable> {
  $$ScheduledTaskRunsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get scheduledFor => $composableBuilder(
    column: $table.scheduledFor,
    builder: (column) => column,
  );

  GeneratedColumn<int> get scheduledForOffsetMinutes => $composableBuilder(
    column: $table.scheduledForOffsetMinutes,
    builder: (column) => column,
  );

  GeneratedColumn<int> get firedAt => $composableBuilder(column: $table.firedAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<ScheduledTaskRunOutcomeKind, String> get outcome =>
      $composableBuilder(column: $table.outcome, builder: (column) => column);

  GeneratedColumnWithTypeConverter<TaskRunFailureReason?, String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);

  GeneratedColumn<String> get attemptJson => $composableBuilder(
    column: $table.attemptJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get late => $composableBuilder(column: $table.late, builder: (column) => column);

  GeneratedColumn<int> get userPromptedAt => $composableBuilder(
    column: $table.userPromptedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get compactRequestedAt => $composableBuilder(
    column: $table.compactRequestedAt,
    builder: (column) => column,
  );

  $$ScheduledTasksTableTableAnnotationComposer get taskId {
    final $$ScheduledTasksTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.taskId,
      referencedTable: $db.scheduledTasksTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$ScheduledTasksTableTableAnnotationComposer(
            $db: $db,
            $table: $db.scheduledTasksTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$ScheduledTaskRunsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $ScheduledTaskRunsTableTable,
          ScheduledTaskRunDto,
          $$ScheduledTaskRunsTableTableFilterComposer,
          $$ScheduledTaskRunsTableTableOrderingComposer,
          $$ScheduledTaskRunsTableTableAnnotationComposer,
          $$ScheduledTaskRunsTableTableCreateCompanionBuilder,
          $$ScheduledTaskRunsTableTableUpdateCompanionBuilder,
          (ScheduledTaskRunDto, $$ScheduledTaskRunsTableTableReferences),
          ScheduledTaskRunDto,
          PrefetchHooks Function({bool taskId, bool sessionId})
        > {
  $$ScheduledTaskRunsTableTableTableManager(
    _$AppDatabase db,
    $ScheduledTaskRunsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$ScheduledTaskRunsTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$ScheduledTaskRunsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$ScheduledTaskRunsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> taskId = const Value.absent(),
                Value<String?> sessionId = const Value.absent(),
                Value<int> scheduledFor = const Value.absent(),
                Value<int> scheduledForOffsetMinutes = const Value.absent(),
                Value<int> firedAt = const Value.absent(),
                Value<ScheduledTaskRunOutcomeKind> outcome = const Value.absent(),
                Value<TaskRunFailureReason?> reason = const Value.absent(),
                Value<String?> attemptJson = const Value.absent(),
                Value<bool> late = const Value.absent(),
                Value<int?> userPromptedAt = const Value.absent(),
                Value<int?> compactRequestedAt = const Value.absent(),
              }) => ScheduledTaskRunsTableCompanion(
                id: id,
                taskId: taskId,
                sessionId: sessionId,
                scheduledFor: scheduledFor,
                scheduledForOffsetMinutes: scheduledForOffsetMinutes,
                firedAt: firedAt,
                outcome: outcome,
                reason: reason,
                attemptJson: attemptJson,
                late: late,
                userPromptedAt: userPromptedAt,
                compactRequestedAt: compactRequestedAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String taskId,
                Value<String?> sessionId = const Value.absent(),
                required int scheduledFor,
                required int scheduledForOffsetMinutes,
                required int firedAt,
                required ScheduledTaskRunOutcomeKind outcome,
                Value<TaskRunFailureReason?> reason = const Value.absent(),
                Value<String?> attemptJson = const Value.absent(),
                required bool late,
                Value<int?> userPromptedAt = const Value.absent(),
                Value<int?> compactRequestedAt = const Value.absent(),
              }) => ScheduledTaskRunsTableCompanion.insert(
                id: id,
                taskId: taskId,
                sessionId: sessionId,
                scheduledFor: scheduledFor,
                scheduledForOffsetMinutes: scheduledForOffsetMinutes,
                firedAt: firedAt,
                outcome: outcome,
                reason: reason,
                attemptJson: attemptJson,
                late: late,
                userPromptedAt: userPromptedAt,
                compactRequestedAt: compactRequestedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$ScheduledTaskRunsTableTable, ScheduledTaskRunDto>(table),
                  $$ScheduledTaskRunsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({taskId = false, sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (taskId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.taskId,
                        referencedTable: $$ScheduledTaskRunsTableTableReferences._taskIdTable(db),
                        referencedColumn: $$ScheduledTaskRunsTableTableReferences._taskIdTable(db).id,
                      ) as T;
                    }
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$ScheduledTaskRunsTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$ScheduledTaskRunsTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$ScheduledTaskRunsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $ScheduledTaskRunsTableTable,
      ScheduledTaskRunDto,
      $$ScheduledTaskRunsTableTableFilterComposer,
      $$ScheduledTaskRunsTableTableOrderingComposer,
      $$ScheduledTaskRunsTableTableAnnotationComposer,
      $$ScheduledTaskRunsTableTableCreateCompanionBuilder,
      $$ScheduledTaskRunsTableTableUpdateCompanionBuilder,
      (ScheduledTaskRunDto, $$ScheduledTaskRunsTableTableReferences),
      ScheduledTaskRunDto,
      PrefetchHooks Function({bool taskId, bool sessionId})
    >;
typedef $$SessionRunningTurnsTableTableCreateCompanionBuilder = SessionRunningTurnsTableCompanion Function({
  required String sessionId,
  required int startedAt,
});
typedef $$SessionRunningTurnsTableTableUpdateCompanionBuilder = SessionRunningTurnsTableCompanion Function({
  Value<String> sessionId,
  Value<int> startedAt,
});

final class $$SessionRunningTurnsTableTableReferences
    extends BaseReferences<_$AppDatabase, $SessionRunningTurnsTableTable, SessionRunningTurnDto> {
  $$SessionRunningTurnsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'session_running_turns__session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SessionRunningTurnsTableTableFilterComposer extends Composer<_$AppDatabase, $SessionRunningTurnsTableTable> {
  $$SessionRunningTurnsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionRunningTurnsTableTableOrderingComposer extends Composer<_$AppDatabase, $SessionRunningTurnsTableTable> {
  $$SessionRunningTurnsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get startedAt => $composableBuilder(
    column: $table.startedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionRunningTurnsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionRunningTurnsTableTable> {
  $$SessionRunningTurnsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get startedAt => $composableBuilder(column: $table.startedAt, builder: (column) => column);

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionRunningTurnsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionRunningTurnsTableTable,
          SessionRunningTurnDto,
          $$SessionRunningTurnsTableTableFilterComposer,
          $$SessionRunningTurnsTableTableOrderingComposer,
          $$SessionRunningTurnsTableTableAnnotationComposer,
          $$SessionRunningTurnsTableTableCreateCompanionBuilder,
          $$SessionRunningTurnsTableTableUpdateCompanionBuilder,
          (SessionRunningTurnDto, $$SessionRunningTurnsTableTableReferences),
          SessionRunningTurnDto,
          PrefetchHooks Function({bool sessionId})
        > {
  $$SessionRunningTurnsTableTableTableManager(
    _$AppDatabase db,
    $SessionRunningTurnsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionRunningTurnsTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SessionRunningTurnsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SessionRunningTurnsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<int> startedAt = const Value.absent(),
              }) => SessionRunningTurnsTableCompanion(
                sessionId: sessionId,
                startedAt: startedAt,
              ),
          createCompanionCallback: ({required String sessionId, required int startedAt}) =>
              SessionRunningTurnsTableCompanion.insert(
                sessionId: sessionId,
                startedAt: startedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionRunningTurnsTableTable, SessionRunningTurnDto>(table),
                  $$SessionRunningTurnsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$SessionRunningTurnsTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$SessionRunningTurnsTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SessionRunningTurnsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionRunningTurnsTableTable,
      SessionRunningTurnDto,
      $$SessionRunningTurnsTableTableFilterComposer,
      $$SessionRunningTurnsTableTableOrderingComposer,
      $$SessionRunningTurnsTableTableAnnotationComposer,
      $$SessionRunningTurnsTableTableCreateCompanionBuilder,
      $$SessionRunningTurnsTableTableUpdateCompanionBuilder,
      (SessionRunningTurnDto, $$SessionRunningTurnsTableTableReferences),
      SessionRunningTurnDto,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$SessionInterruptionsTableTableCreateCompanionBuilder = SessionInterruptionsTableCompanion Function({
  required String sessionId,
  required String afterMessageId,
  required bool acknowledged,
});
typedef $$SessionInterruptionsTableTableUpdateCompanionBuilder = SessionInterruptionsTableCompanion Function({
  Value<String> sessionId,
  Value<String> afterMessageId,
  Value<bool> acknowledged,
});

final class $$SessionInterruptionsTableTableReferences
    extends BaseReferences<_$AppDatabase, $SessionInterruptionsTableTable, SessionInterruptionDto> {
  $$SessionInterruptionsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'session_interruptions__session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SessionInterruptionsTableTableFilterComposer extends Composer<_$AppDatabase, $SessionInterruptionsTableTable> {
  $$SessionInterruptionsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get afterMessageId => $composableBuilder(
    column: $table.afterMessageId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get acknowledged => $composableBuilder(
    column: $table.acknowledged,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionInterruptionsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SessionInterruptionsTableTable> {
  $$SessionInterruptionsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get afterMessageId => $composableBuilder(
    column: $table.afterMessageId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get acknowledged => $composableBuilder(
    column: $table.acknowledged,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionInterruptionsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SessionInterruptionsTableTable> {
  $$SessionInterruptionsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get afterMessageId => $composableBuilder(
    column: $table.afterMessageId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get acknowledged => $composableBuilder(
    column: $table.acknowledged,
    builder: (column) => column,
  );

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionInterruptionsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionInterruptionsTableTable,
          SessionInterruptionDto,
          $$SessionInterruptionsTableTableFilterComposer,
          $$SessionInterruptionsTableTableOrderingComposer,
          $$SessionInterruptionsTableTableAnnotationComposer,
          $$SessionInterruptionsTableTableCreateCompanionBuilder,
          $$SessionInterruptionsTableTableUpdateCompanionBuilder,
          (SessionInterruptionDto, $$SessionInterruptionsTableTableReferences),
          SessionInterruptionDto,
          PrefetchHooks Function({bool sessionId})
        > {
  $$SessionInterruptionsTableTableTableManager(
    _$AppDatabase db,
    $SessionInterruptionsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionInterruptionsTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SessionInterruptionsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SessionInterruptionsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> afterMessageId = const Value.absent(),
                Value<bool> acknowledged = const Value.absent(),
              }) => SessionInterruptionsTableCompanion(
                sessionId: sessionId,
                afterMessageId: afterMessageId,
                acknowledged: acknowledged,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String afterMessageId,
                required bool acknowledged,
              }) => SessionInterruptionsTableCompanion.insert(
                sessionId: sessionId,
                afterMessageId: afterMessageId,
                acknowledged: acknowledged,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionInterruptionsTableTable, SessionInterruptionDto>(table),
                  $$SessionInterruptionsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$SessionInterruptionsTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$SessionInterruptionsTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SessionInterruptionsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionInterruptionsTableTable,
      SessionInterruptionDto,
      $$SessionInterruptionsTableTableFilterComposer,
      $$SessionInterruptionsTableTableOrderingComposer,
      $$SessionInterruptionsTableTableAnnotationComposer,
      $$SessionInterruptionsTableTableCreateCompanionBuilder,
      $$SessionInterruptionsTableTableUpdateCompanionBuilder,
      (SessionInterruptionDto, $$SessionInterruptionsTableTableReferences),
      SessionInterruptionDto,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$AgentPagesTableTableCreateCompanionBuilder = AgentPagesTableCompanion Function({
  required String id,
  required String sessionId,
  required String rootSessionId,
  required PendingPage pageJson,
  required AgentPageStatus status,
  Value<String?> outcomeJson,
  required int createdAt,
  Value<int?> settledAt,
});
typedef $$AgentPagesTableTableUpdateCompanionBuilder = AgentPagesTableCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<String> rootSessionId,
  Value<PendingPage> pageJson,
  Value<AgentPageStatus> status,
  Value<String?> outcomeJson,
  Value<int> createdAt,
  Value<int?> settledAt,
});

final class $$AgentPagesTableTableReferences
    extends BaseReferences<_$AppDatabase, $AgentPagesTableTable, AgentPageDto> {
  $$AgentPagesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) =>
      db.sessionTable.createAlias('agent_pages__session_id__sessions_table__session_id');

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$AgentPagesTableTableFilterComposer extends Composer<_$AppDatabase, $AgentPagesTableTable> {
  $$AgentPagesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get rootSessionId => $composableBuilder(
    column: $table.rootSessionId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PendingPage, PendingPage, String> get pageJson => $composableBuilder(
    column: $table.pageJson,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<AgentPageStatus, AgentPageStatus, String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get settledAt => $composableBuilder(
    column: $table.settledAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AgentPagesTableTableOrderingComposer extends Composer<_$AppDatabase, $AgentPagesTableTable> {
  $$AgentPagesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get rootSessionId => $composableBuilder(
    column: $table.rootSessionId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageJson => $composableBuilder(
    column: $table.pageJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get settledAt => $composableBuilder(
    column: $table.settledAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AgentPagesTableTableAnnotationComposer extends Composer<_$AppDatabase, $AgentPagesTableTable> {
  $$AgentPagesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get rootSessionId => $composableBuilder(
    column: $table.rootSessionId,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<PendingPage, String> get pageJson =>
      $composableBuilder(column: $table.pageJson, builder: (column) => column);

  GeneratedColumnWithTypeConverter<AgentPageStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get settledAt => $composableBuilder(column: $table.settledAt, builder: (column) => column);

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$AgentPagesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $AgentPagesTableTable,
          AgentPageDto,
          $$AgentPagesTableTableFilterComposer,
          $$AgentPagesTableTableOrderingComposer,
          $$AgentPagesTableTableAnnotationComposer,
          $$AgentPagesTableTableCreateCompanionBuilder,
          $$AgentPagesTableTableUpdateCompanionBuilder,
          (AgentPageDto, $$AgentPagesTableTableReferences),
          AgentPageDto,
          PrefetchHooks Function({bool sessionId})
        > {
  $$AgentPagesTableTableTableManager(
    _$AppDatabase db,
    $AgentPagesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$AgentPagesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$AgentPagesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$AgentPagesTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> rootSessionId = const Value.absent(),
                Value<PendingPage> pageJson = const Value.absent(),
                Value<AgentPageStatus> status = const Value.absent(),
                Value<String?> outcomeJson = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> settledAt = const Value.absent(),
              }) => AgentPagesTableCompanion(
                id: id,
                sessionId: sessionId,
                rootSessionId: rootSessionId,
                pageJson: pageJson,
                status: status,
                outcomeJson: outcomeJson,
                createdAt: createdAt,
                settledAt: settledAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String rootSessionId,
                required PendingPage pageJson,
                required AgentPageStatus status,
                Value<String?> outcomeJson = const Value.absent(),
                required int createdAt,
                Value<int?> settledAt = const Value.absent(),
              }) => AgentPagesTableCompanion.insert(
                id: id,
                sessionId: sessionId,
                rootSessionId: rootSessionId,
                pageJson: pageJson,
                status: status,
                outcomeJson: outcomeJson,
                createdAt: createdAt,
                settledAt: settledAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$AgentPagesTableTable, AgentPageDto>(table),
                  $$AgentPagesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$AgentPagesTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$AgentPagesTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$AgentPagesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $AgentPagesTableTable,
      AgentPageDto,
      $$AgentPagesTableTableFilterComposer,
      $$AgentPagesTableTableOrderingComposer,
      $$AgentPagesTableTableAnnotationComposer,
      $$AgentPagesTableTableCreateCompanionBuilder,
      $$AgentPagesTableTableUpdateCompanionBuilder,
      (AgentPageDto, $$AgentPagesTableTableReferences),
      AgentPageDto,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$SessionWakeUpsTableTableCreateCompanionBuilder = SessionWakeUpsTableCompanion Function({
  required String id,
  required String sessionId,
  required String label,
  required String prompt,
  Value<String?> command,
  Value<SessionWakeUpCommandApproval?> commandApproval,
  required String scheduleJson,
  required int nextDueAt,
  required int createdAt,
});
typedef $$SessionWakeUpsTableTableUpdateCompanionBuilder = SessionWakeUpsTableCompanion Function({
  Value<String> id,
  Value<String> sessionId,
  Value<String> label,
  Value<String> prompt,
  Value<String?> command,
  Value<SessionWakeUpCommandApproval?> commandApproval,
  Value<String> scheduleJson,
  Value<int> nextDueAt,
  Value<int> createdAt,
});

final class $$SessionWakeUpsTableTableReferences
    extends BaseReferences<_$AppDatabase, $SessionWakeUpsTableTable, SessionWakeUpDto> {
  $$SessionWakeUpsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) =>
      db.sessionTable.createAlias('session_wake_ups__session_id__sessions_table__session_id');

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SessionWakeUpsTableTableFilterComposer extends Composer<_$AppDatabase, $SessionWakeUpsTableTable> {
  $$SessionWakeUpsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get prompt => $composableBuilder(
    column: $table.prompt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get command => $composableBuilder(
    column: $table.command,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SessionWakeUpCommandApproval?, SessionWakeUpCommandApproval, String>
  get commandApproval => $composableBuilder(
    column: $table.commandApproval,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get scheduleJson => $composableBuilder(
    column: $table.scheduleJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextDueAt => $composableBuilder(
    column: $table.nextDueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionWakeUpsTableTableOrderingComposer extends Composer<_$AppDatabase, $SessionWakeUpsTableTable> {
  $$SessionWakeUpsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get prompt => $composableBuilder(
    column: $table.prompt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get command => $composableBuilder(
    column: $table.command,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get commandApproval => $composableBuilder(
    column: $table.commandApproval,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get scheduleJson => $composableBuilder(
    column: $table.scheduleJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextDueAt => $composableBuilder(
    column: $table.nextDueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionWakeUpsTableTableAnnotationComposer extends Composer<_$AppDatabase, $SessionWakeUpsTableTable> {
  $$SessionWakeUpsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get label => $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get prompt => $composableBuilder(column: $table.prompt, builder: (column) => column);

  GeneratedColumn<String> get command => $composableBuilder(column: $table.command, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SessionWakeUpCommandApproval?, String> get commandApproval => $composableBuilder(
    column: $table.commandApproval,
    builder: (column) => column,
  );

  GeneratedColumn<String> get scheduleJson => $composableBuilder(
    column: $table.scheduleJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get nextDueAt => $composableBuilder(column: $table.nextDueAt, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SessionWakeUpsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SessionWakeUpsTableTable,
          SessionWakeUpDto,
          $$SessionWakeUpsTableTableFilterComposer,
          $$SessionWakeUpsTableTableOrderingComposer,
          $$SessionWakeUpsTableTableAnnotationComposer,
          $$SessionWakeUpsTableTableCreateCompanionBuilder,
          $$SessionWakeUpsTableTableUpdateCompanionBuilder,
          (SessionWakeUpDto, $$SessionWakeUpsTableTableReferences),
          SessionWakeUpDto,
          PrefetchHooks Function({bool sessionId})
        > {
  $$SessionWakeUpsTableTableTableManager(
    _$AppDatabase db,
    $SessionWakeUpsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SessionWakeUpsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SessionWakeUpsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SessionWakeUpsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> label = const Value.absent(),
                Value<String> prompt = const Value.absent(),
                Value<String?> command = const Value.absent(),
                Value<SessionWakeUpCommandApproval?> commandApproval = const Value.absent(),
                Value<String> scheduleJson = const Value.absent(),
                Value<int> nextDueAt = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => SessionWakeUpsTableCompanion(
                id: id,
                sessionId: sessionId,
                label: label,
                prompt: prompt,
                command: command,
                commandApproval: commandApproval,
                scheduleJson: scheduleJson,
                nextDueAt: nextDueAt,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String sessionId,
                required String label,
                required String prompt,
                Value<String?> command = const Value.absent(),
                Value<SessionWakeUpCommandApproval?> commandApproval = const Value.absent(),
                required String scheduleJson,
                required int nextDueAt,
                required int createdAt,
              }) => SessionWakeUpsTableCompanion.insert(
                id: id,
                sessionId: sessionId,
                label: label,
                prompt: prompt,
                command: command,
                commandApproval: commandApproval,
                scheduleJson: scheduleJson,
                nextDueAt: nextDueAt,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SessionWakeUpsTableTable, SessionWakeUpDto>(
                    table,
                  ),
                  $$SessionWakeUpsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$SessionWakeUpsTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$SessionWakeUpsTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SessionWakeUpsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SessionWakeUpsTableTable,
      SessionWakeUpDto,
      $$SessionWakeUpsTableTableFilterComposer,
      $$SessionWakeUpsTableTableOrderingComposer,
      $$SessionWakeUpsTableTableAnnotationComposer,
      $$SessionWakeUpsTableTableCreateCompanionBuilder,
      $$SessionWakeUpsTableTableUpdateCompanionBuilder,
      (SessionWakeUpDto, $$SessionWakeUpsTableTableReferences),
      SessionWakeUpDto,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$SesoriToolSessionRecordsTableTableCreateCompanionBuilder = SesoriToolSessionRecordsTableCompanion Function({
  required String groupId,
  required String sessionId,
  required String recordKey,
  required String valueJson,
  required int updatedAt,
});
typedef $$SesoriToolSessionRecordsTableTableUpdateCompanionBuilder = SesoriToolSessionRecordsTableCompanion Function({
  Value<String> groupId,
  Value<String> sessionId,
  Value<String> recordKey,
  Value<String> valueJson,
  Value<int> updatedAt,
});

final class $$SesoriToolSessionRecordsTableTableReferences
    extends BaseReferences<_$AppDatabase, $SesoriToolSessionRecordsTableTable, SesoriToolSessionRecordDto> {
  $$SesoriToolSessionRecordsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) => db.sessionTable.createAlias(
    'sesori_tool_session_records__session_id__sessions_table__session_id',
  );

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SesoriToolSessionRecordsTableTableFilterComposer
    extends Composer<_$AppDatabase, $SesoriToolSessionRecordsTableTable> {
  $$SesoriToolSessionRecordsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordKey => $composableBuilder(
    column: $table.recordKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriToolSessionRecordsTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SesoriToolSessionRecordsTableTable> {
  $$SesoriToolSessionRecordsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordKey => $composableBuilder(
    column: $table.recordKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriToolSessionRecordsTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SesoriToolSessionRecordsTableTable> {
  $$SesoriToolSessionRecordsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get groupId => $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get recordKey => $composableBuilder(column: $table.recordKey, builder: (column) => column);

  GeneratedColumn<String> get valueJson => $composableBuilder(column: $table.valueJson, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriToolSessionRecordsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesoriToolSessionRecordsTableTable,
          SesoriToolSessionRecordDto,
          $$SesoriToolSessionRecordsTableTableFilterComposer,
          $$SesoriToolSessionRecordsTableTableOrderingComposer,
          $$SesoriToolSessionRecordsTableTableAnnotationComposer,
          $$SesoriToolSessionRecordsTableTableCreateCompanionBuilder,
          $$SesoriToolSessionRecordsTableTableUpdateCompanionBuilder,
          (
            SesoriToolSessionRecordDto,
            $$SesoriToolSessionRecordsTableTableReferences,
          ),
          SesoriToolSessionRecordDto,
          PrefetchHooks Function({bool sessionId})
        > {
  $$SesoriToolSessionRecordsTableTableTableManager(
    _$AppDatabase db,
    $SesoriToolSessionRecordsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SesoriToolSessionRecordsTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SesoriToolSessionRecordsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SesoriToolSessionRecordsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> groupId = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> recordKey = const Value.absent(),
                Value<String> valueJson = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => SesoriToolSessionRecordsTableCompanion(
                groupId: groupId,
                sessionId: sessionId,
                recordKey: recordKey,
                valueJson: valueJson,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                required String groupId,
                required String sessionId,
                required String recordKey,
                required String valueJson,
                required int updatedAt,
              }) => SesoriToolSessionRecordsTableCompanion.insert(
                groupId: groupId,
                sessionId: sessionId,
                recordKey: recordKey,
                valueJson: valueJson,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesoriToolSessionRecordsTableTable, SesoriToolSessionRecordDto>(table),
                  $$SesoriToolSessionRecordsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$SesoriToolSessionRecordsTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$SesoriToolSessionRecordsTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SesoriToolSessionRecordsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesoriToolSessionRecordsTableTable,
      SesoriToolSessionRecordDto,
      $$SesoriToolSessionRecordsTableTableFilterComposer,
      $$SesoriToolSessionRecordsTableTableOrderingComposer,
      $$SesoriToolSessionRecordsTableTableAnnotationComposer,
      $$SesoriToolSessionRecordsTableTableCreateCompanionBuilder,
      $$SesoriToolSessionRecordsTableTableUpdateCompanionBuilder,
      (
        SesoriToolSessionRecordDto,
        $$SesoriToolSessionRecordsTableTableReferences,
      ),
      SesoriToolSessionRecordDto,
      PrefetchHooks Function({bool sessionId})
    >;
typedef $$SesoriToolRecordsTableTableCreateCompanionBuilder = SesoriToolRecordsTableCompanion Function({
  required String groupId,
  required String recordKey,
  required String valueJson,
  required int updatedAt,
});
typedef $$SesoriToolRecordsTableTableUpdateCompanionBuilder = SesoriToolRecordsTableCompanion Function({
  Value<String> groupId,
  Value<String> recordKey,
  Value<String> valueJson,
  Value<int> updatedAt,
});

class $$SesoriToolRecordsTableTableFilterComposer extends Composer<_$AppDatabase, $SesoriToolRecordsTableTable> {
  $$SesoriToolRecordsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get recordKey => $composableBuilder(
    column: $table.recordKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$SesoriToolRecordsTableTableOrderingComposer extends Composer<_$AppDatabase, $SesoriToolRecordsTableTable> {
  $$SesoriToolRecordsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get groupId => $composableBuilder(
    column: $table.groupId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get recordKey => $composableBuilder(
    column: $table.recordKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get valueJson => $composableBuilder(
    column: $table.valueJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$SesoriToolRecordsTableTableAnnotationComposer extends Composer<_$AppDatabase, $SesoriToolRecordsTableTable> {
  $$SesoriToolRecordsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get groupId => $composableBuilder(column: $table.groupId, builder: (column) => column);

  GeneratedColumn<String> get recordKey => $composableBuilder(column: $table.recordKey, builder: (column) => column);

  GeneratedColumn<String> get valueJson => $composableBuilder(column: $table.valueJson, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);
}

class $$SesoriToolRecordsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesoriToolRecordsTableTable,
          SesoriToolRecordDto,
          $$SesoriToolRecordsTableTableFilterComposer,
          $$SesoriToolRecordsTableTableOrderingComposer,
          $$SesoriToolRecordsTableTableAnnotationComposer,
          $$SesoriToolRecordsTableTableCreateCompanionBuilder,
          $$SesoriToolRecordsTableTableUpdateCompanionBuilder,
          (
            SesoriToolRecordDto,
            BaseReferences<_$AppDatabase, $SesoriToolRecordsTableTable, SesoriToolRecordDto>,
          ),
          SesoriToolRecordDto,
          PrefetchHooks Function()
        > {
  $$SesoriToolRecordsTableTableTableManager(
    _$AppDatabase db,
    $SesoriToolRecordsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SesoriToolRecordsTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SesoriToolRecordsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SesoriToolRecordsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> groupId = const Value.absent(),
                Value<String> recordKey = const Value.absent(),
                Value<String> valueJson = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => SesoriToolRecordsTableCompanion(
                groupId: groupId,
                recordKey: recordKey,
                valueJson: valueJson,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                required String groupId,
                required String recordKey,
                required String valueJson,
                required int updatedAt,
              }) => SesoriToolRecordsTableCompanion.insert(
                groupId: groupId,
                recordKey: recordKey,
                valueJson: valueJson,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesoriToolRecordsTableTable, SesoriToolRecordDto>(table),
                  BaseReferences<_$AppDatabase, $SesoriToolRecordsTableTable, SesoriToolRecordDto>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$SesoriToolRecordsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesoriToolRecordsTableTable,
      SesoriToolRecordDto,
      $$SesoriToolRecordsTableTableFilterComposer,
      $$SesoriToolRecordsTableTableOrderingComposer,
      $$SesoriToolRecordsTableTableAnnotationComposer,
      $$SesoriToolRecordsTableTableCreateCompanionBuilder,
      $$SesoriToolRecordsTableTableUpdateCompanionBuilder,
      (
        SesoriToolRecordDto,
        BaseReferences<_$AppDatabase, $SesoriToolRecordsTableTable, SesoriToolRecordDto>,
      ),
      SesoriToolRecordDto,
      PrefetchHooks Function()
    >;
typedef $$SesoriProfilesTableTableCreateCompanionBuilder = SesoriProfilesTableCompanion Function({
  required String id,
  required String name,
  required String orchestratorPluginId,
  Value<String?> orchestratorAccountId,
  required int createdAt,
  Value<int?> archivedAt,
});
typedef $$SesoriProfilesTableTableUpdateCompanionBuilder = SesoriProfilesTableCompanion Function({
  Value<String> id,
  Value<String> name,
  Value<String> orchestratorPluginId,
  Value<String?> orchestratorAccountId,
  Value<int> createdAt,
  Value<int?> archivedAt,
});

final class $$SesoriProfilesTableTableReferences
    extends BaseReferences<_$AppDatabase, $SesoriProfilesTableTable, SesoriProfileDto> {
  $$SesoriProfilesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $HarnessAccountsTableTable _orchestratorAccountIdTable(
    _$AppDatabase db,
  ) => db.harnessAccountsTable.createAlias(
    'sesori_profiles__orchestrator_account_id__harness_accounts__id',
  );

  $$HarnessAccountsTableTableProcessedTableManager? get orchestratorAccountId {
    final $_column = $_itemColumn<String>('orchestrator_account_id');
    if ($_column == null) return null;
    final manager = $$HarnessAccountsTableTableTableManager(
      $_db,
      $_db.harnessAccountsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(
      _orchestratorAccountIdTable($_db),
    );
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SesoriAgentsTableTable, List<SesoriAgentDto>> _sesoriAgentsTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sesoriAgentsTable,
    aliasName: 'sesori_profiles__id__sesori_agents__profile_id',
  );

  $$SesoriAgentsTableTableProcessedTableManager get sesoriAgentsTableRefs {
    final manager = $$SesoriAgentsTableTableTableManager(
      $_db,
      $_db.sesoriAgentsTable,
    ).filter((f) => f.profileId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sesoriAgentsTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriQuestionPagesTableTable, List<SesoriQuestionPageDto>>
  _sesoriQuestionPagesTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sesoriQuestionPagesTable,
    aliasName: 'sesori_profiles__id__sesori_question_pages__profile_id',
  );

  $$SesoriQuestionPagesTableTableProcessedTableManager get sesoriQuestionPagesTableRefs {
    final manager = $$SesoriQuestionPagesTableTableTableManager(
      $_db,
      $_db.sesoriQuestionPagesTable,
    ).filter((f) => f.profileId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sesoriQuestionPagesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriTodosTableTable, List<SesoriTodoDto>> _sesoriTodosTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sesoriTodosTable,
    aliasName: 'sesori_profiles__id__sesori_todos__profile_id',
  );

  $$SesoriTodosTableTableProcessedTableManager get sesoriTodosTableRefs {
    final manager = $$SesoriTodosTableTableTableManager(
      $_db,
      $_db.sesoriTodosTable,
    ).filter((f) => f.profileId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sesoriTodosTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriDutiesTableTable, List<SesoriDutyDto>> _sesoriDutiesTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sesoriDutiesTable,
    aliasName: 'sesori_profiles__id__sesori_duties__profile_id',
  );

  $$SesoriDutiesTableTableProcessedTableManager get sesoriDutiesTableRefs {
    final manager = $$SesoriDutiesTableTableTableManager(
      $_db,
      $_db.sesoriDutiesTable,
    ).filter((f) => f.profileId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sesoriDutiesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SesoriProfilesTableTableFilterComposer extends Composer<_$AppDatabase, $SesoriProfilesTableTable> {
  $$SesoriProfilesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get orchestratorPluginId => $composableBuilder(
    column: $table.orchestratorPluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$HarnessAccountsTableTableFilterComposer get orchestratorAccountId {
    final $$HarnessAccountsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orchestratorAccountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableFilterComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> sesoriAgentsTableRefs(
    Expression<bool> Function($$SesoriAgentsTableTableFilterComposer f) f,
  ) {
    final $$SesoriAgentsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriQuestionPagesTableRefs(
    Expression<bool> Function($$SesoriQuestionPagesTableTableFilterComposer f) f,
  ) {
    final $$SesoriQuestionPagesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriQuestionPagesTable,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriQuestionPagesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriQuestionPagesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriTodosTableRefs(
    Expression<bool> Function($$SesoriTodosTableTableFilterComposer f) f,
  ) {
    final $$SesoriTodosTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriTodosTable,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriTodosTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriTodosTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriDutiesTableRefs(
    Expression<bool> Function($$SesoriDutiesTableTableFilterComposer f) f,
  ) {
    final $$SesoriDutiesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriDutiesTable,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriDutiesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriDutiesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SesoriProfilesTableTableOrderingComposer extends Composer<_$AppDatabase, $SesoriProfilesTableTable> {
  $$SesoriProfilesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get orchestratorPluginId => $composableBuilder(
    column: $table.orchestratorPluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$HarnessAccountsTableTableOrderingComposer get orchestratorAccountId {
    final $$HarnessAccountsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orchestratorAccountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableOrderingComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriProfilesTableTableAnnotationComposer extends Composer<_$AppDatabase, $SesoriProfilesTableTable> {
  $$SesoriProfilesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get orchestratorPluginId => $composableBuilder(
    column: $table.orchestratorPluginId,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get archivedAt => $composableBuilder(
    column: $table.archivedAt,
    builder: (column) => column,
  );

  $$HarnessAccountsTableTableAnnotationComposer get orchestratorAccountId {
    final $$HarnessAccountsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.orchestratorAccountId,
      referencedTable: $db.harnessAccountsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$HarnessAccountsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.harnessAccountsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> sesoriAgentsTableRefs<T extends Object>(
    Expression<T> Function($$SesoriAgentsTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriAgentsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriQuestionPagesTableRefs<T extends Object>(
    Expression<T> Function($$SesoriQuestionPagesTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriQuestionPagesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriQuestionPagesTable,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriQuestionPagesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriQuestionPagesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriTodosTableRefs<T extends Object>(
    Expression<T> Function($$SesoriTodosTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriTodosTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriTodosTable,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriTodosTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriTodosTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriDutiesTableRefs<T extends Object>(
    Expression<T> Function($$SesoriDutiesTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriDutiesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriDutiesTable,
      getReferencedColumn: (t) => t.profileId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriDutiesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriDutiesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SesoriProfilesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesoriProfilesTableTable,
          SesoriProfileDto,
          $$SesoriProfilesTableTableFilterComposer,
          $$SesoriProfilesTableTableOrderingComposer,
          $$SesoriProfilesTableTableAnnotationComposer,
          $$SesoriProfilesTableTableCreateCompanionBuilder,
          $$SesoriProfilesTableTableUpdateCompanionBuilder,
          (SesoriProfileDto, $$SesoriProfilesTableTableReferences),
          SesoriProfileDto,
          PrefetchHooks Function({
            bool orchestratorAccountId,
            bool sesoriAgentsTableRefs,
            bool sesoriQuestionPagesTableRefs,
            bool sesoriTodosTableRefs,
            bool sesoriDutiesTableRefs,
          })
        > {
  $$SesoriProfilesTableTableTableManager(
    _$AppDatabase db,
    $SesoriProfilesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SesoriProfilesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SesoriProfilesTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SesoriProfilesTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String> orchestratorPluginId = const Value.absent(),
                Value<String?> orchestratorAccountId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> archivedAt = const Value.absent(),
              }) => SesoriProfilesTableCompanion(
                id: id,
                name: name,
                orchestratorPluginId: orchestratorPluginId,
                orchestratorAccountId: orchestratorAccountId,
                createdAt: createdAt,
                archivedAt: archivedAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String name,
                required String orchestratorPluginId,
                Value<String?> orchestratorAccountId = const Value.absent(),
                required int createdAt,
                Value<int?> archivedAt = const Value.absent(),
              }) => SesoriProfilesTableCompanion.insert(
                id: id,
                name: name,
                orchestratorPluginId: orchestratorPluginId,
                orchestratorAccountId: orchestratorAccountId,
                createdAt: createdAt,
                archivedAt: archivedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesoriProfilesTableTable, SesoriProfileDto>(
                    table,
                  ),
                  $$SesoriProfilesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                orchestratorAccountId = false,
                sesoriAgentsTableRefs = false,
                sesoriQuestionPagesTableRefs = false,
                sesoriTodosTableRefs = false,
                sesoriDutiesTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sesoriAgentsTableRefs) db.sesoriAgentsTable,
                    if (sesoriQuestionPagesTableRefs) db.sesoriQuestionPagesTable,
                    if (sesoriTodosTableRefs) db.sesoriTodosTable,
                    if (sesoriDutiesTableRefs) db.sesoriDutiesTable,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (orchestratorAccountId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.orchestratorAccountId,
                            referencedTable: $$SesoriProfilesTableTableReferences._orchestratorAccountIdTable(db),
                            referencedColumn: $$SesoriProfilesTableTableReferences._orchestratorAccountIdTable(db).id,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sesoriAgentsTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SesoriProfileDto,
                          $SesoriProfilesTableTable,
                          SesoriAgentDto,
                          $SesoriAgentsTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SesoriProfilesTableTableReferences._sesoriAgentsTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SesoriProfilesTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriAgentsTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'profile_id',
                          typedResults: items,
                        ),
                      if (sesoriQuestionPagesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SesoriProfileDto,
                          $SesoriProfilesTableTable,
                          SesoriQuestionPageDto,
                          $SesoriQuestionPagesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SesoriProfilesTableTableReferences._sesoriQuestionPagesTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SesoriProfilesTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriQuestionPagesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'profile_id',
                          typedResults: items,
                        ),
                      if (sesoriTodosTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SesoriProfileDto,
                          $SesoriProfilesTableTable,
                          SesoriTodoDto,
                          $SesoriTodosTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SesoriProfilesTableTableReferences._sesoriTodosTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SesoriProfilesTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriTodosTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'profile_id',
                          typedResults: items,
                        ),
                      if (sesoriDutiesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SesoriProfileDto,
                          $SesoriProfilesTableTable,
                          SesoriDutyDto,
                          $SesoriDutiesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SesoriProfilesTableTableReferences._sesoriDutiesTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SesoriProfilesTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriDutiesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'profile_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SesoriProfilesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesoriProfilesTableTable,
      SesoriProfileDto,
      $$SesoriProfilesTableTableFilterComposer,
      $$SesoriProfilesTableTableOrderingComposer,
      $$SesoriProfilesTableTableAnnotationComposer,
      $$SesoriProfilesTableTableCreateCompanionBuilder,
      $$SesoriProfilesTableTableUpdateCompanionBuilder,
      (SesoriProfileDto, $$SesoriProfilesTableTableReferences),
      SesoriProfileDto,
      PrefetchHooks Function({
        bool orchestratorAccountId,
        bool sesoriAgentsTableRefs,
        bool sesoriQuestionPagesTableRefs,
        bool sesoriTodosTableRefs,
        bool sesoriDutiesTableRefs,
      })
    >;
typedef $$SesoriAgentsTableTableCreateCompanionBuilder = SesoriAgentsTableCompanion Function({
  required String id,
  required String profileId,
  required SesoriAgentKind kind,
  required String name,
  Value<String?> label,
  required String sessionId,
  required String pluginId,
  Value<int> sessionNumber,
  Value<int?> pausedAt,
  Value<String?> pauseReason,
  Value<SesoriAgentPauserKind?> pausedBy,
  required int createdAt,
  Value<SesoriOpeningNoticeKind?> pendingOpeningNotice,
  Value<int?> unreachableToldAt,
  Value<int?> retiredAt,
});
typedef $$SesoriAgentsTableTableUpdateCompanionBuilder = SesoriAgentsTableCompanion Function({
  Value<String> id,
  Value<String> profileId,
  Value<SesoriAgentKind> kind,
  Value<String> name,
  Value<String?> label,
  Value<String> sessionId,
  Value<String> pluginId,
  Value<int> sessionNumber,
  Value<int?> pausedAt,
  Value<String?> pauseReason,
  Value<SesoriAgentPauserKind?> pausedBy,
  Value<int> createdAt,
  Value<SesoriOpeningNoticeKind?> pendingOpeningNotice,
  Value<int?> unreachableToldAt,
  Value<int?> retiredAt,
});

final class $$SesoriAgentsTableTableReferences
    extends BaseReferences<_$AppDatabase, $SesoriAgentsTableTable, SesoriAgentDto> {
  $$SesoriAgentsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SesoriProfilesTableTable _profileIdTable(_$AppDatabase db) =>
      db.sesoriProfilesTable.createAlias('sesori_agents__profile_id__sesori_profiles__id');

  $$SesoriProfilesTableTableProcessedTableManager get profileId {
    final $_column = $_itemColumn<String>('profile_id')!;

    final manager = $$SesoriProfilesTableTableTableManager(
      $_db,
      $_db.sesoriProfilesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_profileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) =>
      db.sessionTable.createAlias('sesori_agents__session_id__sessions_table__session_id');

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static MultiTypedResultKey<$SesoriQuestionPagesTableTable, List<SesoriQuestionPageDto>>
  _sesoriQuestionPagesTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sesoriQuestionPagesTable,
    aliasName: 'sesori_agents__id__sesori_question_pages__for_agent_id',
  );

  $$SesoriQuestionPagesTableTableProcessedTableManager get sesoriQuestionPagesTableRefs {
    final manager = $$SesoriQuestionPagesTableTableTableManager(
      $_db,
      $_db.sesoriQuestionPagesTable,
    ).filter((f) => f.forAgentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sesoriQuestionPagesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriTodosTableTable, List<SesoriTodoDto>> _sesoriTodosTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sesoriTodosTable,
    aliasName: 'sesori_agents__id__sesori_todos__for_agent_id',
  );

  $$SesoriTodosTableTableProcessedTableManager get sesoriTodosTableRefs {
    final manager = $$SesoriTodosTableTableTableManager(
      $_db,
      $_db.sesoriTodosTable,
    ).filter((f) => f.forAgentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sesoriTodosTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriDutiesTableTable, List<SesoriDutyDto>> _sesoriDutiesTableRefsTable(
    _$AppDatabase db,
  ) => MultiTypedResultKey.fromTable(
    db.sesoriDutiesTable,
    aliasName: 'sesori_agents__id__sesori_duties__owner_agent_id',
  );

  $$SesoriDutiesTableTableProcessedTableManager get sesoriDutiesTableRefs {
    final manager = $$SesoriDutiesTableTableTableManager(
      $_db,
      $_db.sesoriDutiesTable,
    ).filter((f) => f.ownerAgentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sesoriDutiesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }

  static MultiTypedResultKey<$SesoriAgentWorktreesTableTable, List<SesoriAgentWorktreeDto>>
  _sesoriAgentWorktreesTableRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.sesoriAgentWorktreesTable,
    aliasName: 'sesori_agents__id__sesori_agent_worktrees__agent_id',
  );

  $$SesoriAgentWorktreesTableTableProcessedTableManager get sesoriAgentWorktreesTableRefs {
    final manager = $$SesoriAgentWorktreesTableTableTableManager(
      $_db,
      $_db.sesoriAgentWorktreesTable,
    ).filter((f) => f.agentId.id.sqlEquals($_itemColumn<String>('id')!));

    final cache = $_typedResult.readTableOrNull(
      _sesoriAgentWorktreesTableRefsTable($_db),
    );
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$SesoriAgentsTableTableFilterComposer extends Composer<_$AppDatabase, $SesoriAgentsTableTable> {
  $$SesoriAgentsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriAgentKind, SesoriAgentKind, String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get sessionNumber => $composableBuilder(
    column: $table.sessionNumber,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get pausedAt => $composableBuilder(
    column: $table.pausedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get pauseReason => $composableBuilder(
    column: $table.pauseReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriAgentPauserKind?, SesoriAgentPauserKind, String> get pausedBy =>
      $composableBuilder(
        column: $table.pausedBy,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriOpeningNoticeKind?, SesoriOpeningNoticeKind, String> get pendingOpeningNotice =>
      $composableBuilder(
        column: $table.pendingOpeningNotice,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<int> get unreachableToldAt => $composableBuilder(
    column: $table.unreachableToldAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get retiredAt => $composableBuilder(
    column: $table.retiredAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SesoriProfilesTableTableFilterComposer get profileId {
    final $$SesoriProfilesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<bool> sesoriQuestionPagesTableRefs(
    Expression<bool> Function($$SesoriQuestionPagesTableTableFilterComposer f) f,
  ) {
    final $$SesoriQuestionPagesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriQuestionPagesTable,
      getReferencedColumn: (t) => t.forAgentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriQuestionPagesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriQuestionPagesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriTodosTableRefs(
    Expression<bool> Function($$SesoriTodosTableTableFilterComposer f) f,
  ) {
    final $$SesoriTodosTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriTodosTable,
      getReferencedColumn: (t) => t.forAgentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriTodosTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriTodosTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriDutiesTableRefs(
    Expression<bool> Function($$SesoriDutiesTableTableFilterComposer f) f,
  ) {
    final $$SesoriDutiesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriDutiesTable,
      getReferencedColumn: (t) => t.ownerAgentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriDutiesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriDutiesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<bool> sesoriAgentWorktreesTableRefs(
    Expression<bool> Function($$SesoriAgentWorktreesTableTableFilterComposer f) f,
  ) {
    final $$SesoriAgentWorktreesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriAgentWorktreesTable,
      getReferencedColumn: (t) => t.agentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentWorktreesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriAgentWorktreesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SesoriAgentsTableTableOrderingComposer extends Composer<_$AppDatabase, $SesoriAgentsTableTable> {
  $$SesoriAgentsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get kind => $composableBuilder(
    column: $table.kind,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get label => $composableBuilder(
    column: $table.label,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pluginId => $composableBuilder(
    column: $table.pluginId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get sessionNumber => $composableBuilder(
    column: $table.sessionNumber,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get pausedAt => $composableBuilder(
    column: $table.pausedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pauseReason => $composableBuilder(
    column: $table.pauseReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pausedBy => $composableBuilder(
    column: $table.pausedBy,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pendingOpeningNotice => $composableBuilder(
    column: $table.pendingOpeningNotice,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get unreachableToldAt => $composableBuilder(
    column: $table.unreachableToldAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get retiredAt => $composableBuilder(
    column: $table.retiredAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SesoriProfilesTableTableOrderingComposer get profileId {
    final $$SesoriProfilesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableOrderingComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriAgentsTableTableAnnotationComposer extends Composer<_$AppDatabase, $SesoriAgentsTableTable> {
  $$SesoriAgentsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SesoriAgentKind, String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get label => $composableBuilder(column: $table.label, builder: (column) => column);

  GeneratedColumn<String> get pluginId => $composableBuilder(column: $table.pluginId, builder: (column) => column);

  GeneratedColumn<int> get sessionNumber => $composableBuilder(
    column: $table.sessionNumber,
    builder: (column) => column,
  );

  GeneratedColumn<int> get pausedAt => $composableBuilder(column: $table.pausedAt, builder: (column) => column);

  GeneratedColumn<String> get pauseReason => $composableBuilder(
    column: $table.pauseReason,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SesoriAgentPauserKind?, String> get pausedBy =>
      $composableBuilder(column: $table.pausedBy, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SesoriOpeningNoticeKind?, String> get pendingOpeningNotice => $composableBuilder(
    column: $table.pendingOpeningNotice,
    builder: (column) => column,
  );

  GeneratedColumn<int> get unreachableToldAt => $composableBuilder(
    column: $table.unreachableToldAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get retiredAt => $composableBuilder(column: $table.retiredAt, builder: (column) => column);

  $$SesoriProfilesTableTableAnnotationComposer get profileId {
    final $$SesoriProfilesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  Expression<T> sesoriQuestionPagesTableRefs<T extends Object>(
    Expression<T> Function($$SesoriQuestionPagesTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriQuestionPagesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriQuestionPagesTable,
      getReferencedColumn: (t) => t.forAgentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriQuestionPagesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriQuestionPagesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriTodosTableRefs<T extends Object>(
    Expression<T> Function($$SesoriTodosTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriTodosTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriTodosTable,
      getReferencedColumn: (t) => t.forAgentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriTodosTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriTodosTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriDutiesTableRefs<T extends Object>(
    Expression<T> Function($$SesoriDutiesTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriDutiesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriDutiesTable,
      getReferencedColumn: (t) => t.ownerAgentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriDutiesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriDutiesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }

  Expression<T> sesoriAgentWorktreesTableRefs<T extends Object>(
    Expression<T> Function($$SesoriAgentWorktreesTableTableAnnotationComposer a) f,
  ) {
    final $$SesoriAgentWorktreesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.id,
      referencedTable: $db.sesoriAgentWorktreesTable,
      getReferencedColumn: (t) => t.agentId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentWorktreesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriAgentWorktreesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$SesoriAgentsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesoriAgentsTableTable,
          SesoriAgentDto,
          $$SesoriAgentsTableTableFilterComposer,
          $$SesoriAgentsTableTableOrderingComposer,
          $$SesoriAgentsTableTableAnnotationComposer,
          $$SesoriAgentsTableTableCreateCompanionBuilder,
          $$SesoriAgentsTableTableUpdateCompanionBuilder,
          (SesoriAgentDto, $$SesoriAgentsTableTableReferences),
          SesoriAgentDto,
          PrefetchHooks Function({
            bool profileId,
            bool sessionId,
            bool sesoriQuestionPagesTableRefs,
            bool sesoriTodosTableRefs,
            bool sesoriDutiesTableRefs,
            bool sesoriAgentWorktreesTableRefs,
          })
        > {
  $$SesoriAgentsTableTableTableManager(
    _$AppDatabase db,
    $SesoriAgentsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SesoriAgentsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SesoriAgentsTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SesoriAgentsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> profileId = const Value.absent(),
                Value<SesoriAgentKind> kind = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> label = const Value.absent(),
                Value<String> sessionId = const Value.absent(),
                Value<String> pluginId = const Value.absent(),
                Value<int> sessionNumber = const Value.absent(),
                Value<int?> pausedAt = const Value.absent(),
                Value<String?> pauseReason = const Value.absent(),
                Value<SesoriAgentPauserKind?> pausedBy = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<SesoriOpeningNoticeKind?> pendingOpeningNotice = const Value.absent(),
                Value<int?> unreachableToldAt = const Value.absent(),
                Value<int?> retiredAt = const Value.absent(),
              }) => SesoriAgentsTableCompanion(
                id: id,
                profileId: profileId,
                kind: kind,
                name: name,
                label: label,
                sessionId: sessionId,
                pluginId: pluginId,
                sessionNumber: sessionNumber,
                pausedAt: pausedAt,
                pauseReason: pauseReason,
                pausedBy: pausedBy,
                createdAt: createdAt,
                pendingOpeningNotice: pendingOpeningNotice,
                unreachableToldAt: unreachableToldAt,
                retiredAt: retiredAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String profileId,
                required SesoriAgentKind kind,
                required String name,
                Value<String?> label = const Value.absent(),
                required String sessionId,
                required String pluginId,
                Value<int> sessionNumber = const Value.absent(),
                Value<int?> pausedAt = const Value.absent(),
                Value<String?> pauseReason = const Value.absent(),
                Value<SesoriAgentPauserKind?> pausedBy = const Value.absent(),
                required int createdAt,
                Value<SesoriOpeningNoticeKind?> pendingOpeningNotice = const Value.absent(),
                Value<int?> unreachableToldAt = const Value.absent(),
                Value<int?> retiredAt = const Value.absent(),
              }) => SesoriAgentsTableCompanion.insert(
                id: id,
                profileId: profileId,
                kind: kind,
                name: name,
                label: label,
                sessionId: sessionId,
                pluginId: pluginId,
                sessionNumber: sessionNumber,
                pausedAt: pausedAt,
                pauseReason: pauseReason,
                pausedBy: pausedBy,
                createdAt: createdAt,
                pendingOpeningNotice: pendingOpeningNotice,
                unreachableToldAt: unreachableToldAt,
                retiredAt: retiredAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesoriAgentsTableTable, SesoriAgentDto>(table),
                  $$SesoriAgentsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback:
              ({
                profileId = false,
                sessionId = false,
                sesoriQuestionPagesTableRefs = false,
                sesoriTodosTableRefs = false,
                sesoriDutiesTableRefs = false,
                sesoriAgentWorktreesTableRefs = false,
              }) {
                return PrefetchHooks(
                  db: db,
                  explicitlyWatchedTables: [
                    if (sesoriQuestionPagesTableRefs) db.sesoriQuestionPagesTable,
                    if (sesoriTodosTableRefs) db.sesoriTodosTable,
                    if (sesoriDutiesTableRefs) db.sesoriDutiesTable,
                    if (sesoriAgentWorktreesTableRefs) db.sesoriAgentWorktreesTable,
                  ],
                  addJoins:
                      <
                        T extends TableManagerState<
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic,
                          dynamic
                        >
                      >(state) {
                        if (profileId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.profileId,
                            referencedTable: $$SesoriAgentsTableTableReferences._profileIdTable(db),
                            referencedColumn: $$SesoriAgentsTableTableReferences._profileIdTable(db).id,
                          ) as T;
                        }
                        if (sessionId) {
                          state = state.withJoin(
                            currentTable: table,
                            currentColumn: table.sessionId,
                            referencedTable: $$SesoriAgentsTableTableReferences._sessionIdTable(db),
                            referencedColumn: $$SesoriAgentsTableTableReferences._sessionIdTable(db).sessionId,
                          ) as T;
                        }

                        return state;
                      },
                  getPrefetchedDataCallback: (items) async {
                    return [
                      if (sesoriQuestionPagesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SesoriAgentDto,
                          $SesoriAgentsTableTable,
                          SesoriQuestionPageDto,
                          $SesoriQuestionPagesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SesoriAgentsTableTableReferences._sesoriQuestionPagesTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SesoriAgentsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriQuestionPagesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'for_agent_id',
                          typedResults: items,
                        ),
                      if (sesoriTodosTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SesoriAgentDto,
                          $SesoriAgentsTableTable,
                          SesoriTodoDto,
                          $SesoriTodosTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SesoriAgentsTableTableReferences._sesoriTodosTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SesoriAgentsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriTodosTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'for_agent_id',
                          typedResults: items,
                        ),
                      if (sesoriDutiesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SesoriAgentDto,
                          $SesoriAgentsTableTable,
                          SesoriDutyDto,
                          $SesoriDutiesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SesoriAgentsTableTableReferences._sesoriDutiesTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SesoriAgentsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriDutiesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'owner_agent_id',
                          typedResults: items,
                        ),
                      if (sesoriAgentWorktreesTableRefs)
                        await $_getPrefetchedDataByColumns<
                          SesoriAgentDto,
                          $SesoriAgentsTableTable,
                          SesoriAgentWorktreeDto,
                          $SesoriAgentWorktreesTableTable
                        >(
                          currentTable: table,
                          referencedTable: $$SesoriAgentsTableTableReferences._sesoriAgentWorktreesTableRefsTable(db),
                          managerFromTypedResult: (p0) => $$SesoriAgentsTableTableReferences(
                            db,
                            table,
                            p0,
                          ).sesoriAgentWorktreesTableRefs,
                          currentColumn: 'id',
                          referencedColumn: 'agent_id',
                          typedResults: items,
                        ),
                    ];
                  },
                );
              },
        ),
      );
}

typedef $$SesoriAgentsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesoriAgentsTableTable,
      SesoriAgentDto,
      $$SesoriAgentsTableTableFilterComposer,
      $$SesoriAgentsTableTableOrderingComposer,
      $$SesoriAgentsTableTableAnnotationComposer,
      $$SesoriAgentsTableTableCreateCompanionBuilder,
      $$SesoriAgentsTableTableUpdateCompanionBuilder,
      (SesoriAgentDto, $$SesoriAgentsTableTableReferences),
      SesoriAgentDto,
      PrefetchHooks Function({
        bool profileId,
        bool sessionId,
        bool sesoriQuestionPagesTableRefs,
        bool sesoriTodosTableRefs,
        bool sesoriDutiesTableRefs,
        bool sesoriAgentWorktreesTableRefs,
      })
    >;
typedef $$SesoriQuestionPagesTableTableCreateCompanionBuilder = SesoriQuestionPagesTableCompanion Function({
  required String id,
  required String profileId,
  required PendingPage pageJson,
  required SesoriInboxPriority priority,
  Value<String?> forAgentId,
  required SesoriQuestionPageStatus status,
  Value<String?> outcomeJson,
  required int createdAt,
  Value<int?> openedAt,
  Value<int?> settledAt,
  Value<int?> notifiedAt,
  Value<int?> updatedAt,
  Value<int> revision,
  Value<String?> actionJson,
  Value<int?> readAt,
  Value<int?> snoozedUntil,
  Value<SesoriOpeningPage?> opening,
});
typedef $$SesoriQuestionPagesTableTableUpdateCompanionBuilder = SesoriQuestionPagesTableCompanion Function({
  Value<String> id,
  Value<String> profileId,
  Value<PendingPage> pageJson,
  Value<SesoriInboxPriority> priority,
  Value<String?> forAgentId,
  Value<SesoriQuestionPageStatus> status,
  Value<String?> outcomeJson,
  Value<int> createdAt,
  Value<int?> openedAt,
  Value<int?> settledAt,
  Value<int?> notifiedAt,
  Value<int?> updatedAt,
  Value<int> revision,
  Value<String?> actionJson,
  Value<int?> readAt,
  Value<int?> snoozedUntil,
  Value<SesoriOpeningPage?> opening,
});

final class $$SesoriQuestionPagesTableTableReferences
    extends BaseReferences<_$AppDatabase, $SesoriQuestionPagesTableTable, SesoriQuestionPageDto> {
  $$SesoriQuestionPagesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SesoriProfilesTableTable _profileIdTable(_$AppDatabase db) =>
      db.sesoriProfilesTable.createAlias('sesori_question_pages__profile_id__sesori_profiles__id');

  $$SesoriProfilesTableTableProcessedTableManager get profileId {
    final $_column = $_itemColumn<String>('profile_id')!;

    final manager = $$SesoriProfilesTableTableTableManager(
      $_db,
      $_db.sesoriProfilesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_profileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SesoriAgentsTableTable _forAgentIdTable(_$AppDatabase db) =>
      db.sesoriAgentsTable.createAlias('sesori_question_pages__for_agent_id__sesori_agents__id');

  $$SesoriAgentsTableTableProcessedTableManager? get forAgentId {
    final $_column = $_itemColumn<String>('for_agent_id');
    if ($_column == null) return null;
    final manager = $$SesoriAgentsTableTableTableManager(
      $_db,
      $_db.sesoriAgentsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_forAgentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SesoriQuestionPagesTableTableFilterComposer extends Composer<_$AppDatabase, $SesoriQuestionPagesTableTable> {
  $$SesoriQuestionPagesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<PendingPage, PendingPage, String> get pageJson => $composableBuilder(
    column: $table.pageJson,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriInboxPriority, SesoriInboxPriority, String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriQuestionPageStatus, SesoriQuestionPageStatus, String> get status =>
      $composableBuilder(
        column: $table.status,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnFilters<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get settledAt => $composableBuilder(
    column: $table.settledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get actionJson => $composableBuilder(
    column: $table.actionJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriOpeningPage?, SesoriOpeningPage, String> get opening => $composableBuilder(
    column: $table.opening,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$SesoriProfilesTableTableFilterComposer get profileId {
    final $$SesoriProfilesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableFilterComposer get forAgentId {
    final $$SesoriAgentsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriQuestionPagesTableTableOrderingComposer extends Composer<_$AppDatabase, $SesoriQuestionPagesTableTable> {
  $$SesoriQuestionPagesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get pageJson => $composableBuilder(
    column: $table.pageJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get openedAt => $composableBuilder(
    column: $table.openedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get settledAt => $composableBuilder(
    column: $table.settledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get revision => $composableBuilder(
    column: $table.revision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get actionJson => $composableBuilder(
    column: $table.actionJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get opening => $composableBuilder(
    column: $table.opening,
    builder: (column) => ColumnOrderings(column),
  );

  $$SesoriProfilesTableTableOrderingComposer get profileId {
    final $$SesoriProfilesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableOrderingComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableOrderingComposer get forAgentId {
    final $$SesoriAgentsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableOrderingComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriQuestionPagesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SesoriQuestionPagesTableTable> {
  $$SesoriQuestionPagesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumnWithTypeConverter<PendingPage, String> get pageJson =>
      $composableBuilder(column: $table.pageJson, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SesoriInboxPriority, String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SesoriQuestionPageStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get outcomeJson => $composableBuilder(
    column: $table.outcomeJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get openedAt => $composableBuilder(column: $table.openedAt, builder: (column) => column);

  GeneratedColumn<int> get settledAt => $composableBuilder(column: $table.settledAt, builder: (column) => column);

  GeneratedColumn<int> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get revision => $composableBuilder(column: $table.revision, builder: (column) => column);

  GeneratedColumn<String> get actionJson => $composableBuilder(
    column: $table.actionJson,
    builder: (column) => column,
  );

  GeneratedColumn<int> get readAt => $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<int> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SesoriOpeningPage?, String> get opening =>
      $composableBuilder(column: $table.opening, builder: (column) => column);

  $$SesoriProfilesTableTableAnnotationComposer get profileId {
    final $$SesoriProfilesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableAnnotationComposer get forAgentId {
    final $$SesoriAgentsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriQuestionPagesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesoriQuestionPagesTableTable,
          SesoriQuestionPageDto,
          $$SesoriQuestionPagesTableTableFilterComposer,
          $$SesoriQuestionPagesTableTableOrderingComposer,
          $$SesoriQuestionPagesTableTableAnnotationComposer,
          $$SesoriQuestionPagesTableTableCreateCompanionBuilder,
          $$SesoriQuestionPagesTableTableUpdateCompanionBuilder,
          (SesoriQuestionPageDto, $$SesoriQuestionPagesTableTableReferences),
          SesoriQuestionPageDto,
          PrefetchHooks Function({bool profileId, bool forAgentId})
        > {
  $$SesoriQuestionPagesTableTableTableManager(
    _$AppDatabase db,
    $SesoriQuestionPagesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SesoriQuestionPagesTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SesoriQuestionPagesTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SesoriQuestionPagesTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> profileId = const Value.absent(),
                Value<PendingPage> pageJson = const Value.absent(),
                Value<SesoriInboxPriority> priority = const Value.absent(),
                Value<String?> forAgentId = const Value.absent(),
                Value<SesoriQuestionPageStatus> status = const Value.absent(),
                Value<String?> outcomeJson = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> openedAt = const Value.absent(),
                Value<int?> settledAt = const Value.absent(),
                Value<int?> notifiedAt = const Value.absent(),
                Value<int?> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String?> actionJson = const Value.absent(),
                Value<int?> readAt = const Value.absent(),
                Value<int?> snoozedUntil = const Value.absent(),
                Value<SesoriOpeningPage?> opening = const Value.absent(),
              }) => SesoriQuestionPagesTableCompanion(
                id: id,
                profileId: profileId,
                pageJson: pageJson,
                priority: priority,
                forAgentId: forAgentId,
                status: status,
                outcomeJson: outcomeJson,
                createdAt: createdAt,
                openedAt: openedAt,
                settledAt: settledAt,
                notifiedAt: notifiedAt,
                updatedAt: updatedAt,
                revision: revision,
                actionJson: actionJson,
                readAt: readAt,
                snoozedUntil: snoozedUntil,
                opening: opening,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String profileId,
                required PendingPage pageJson,
                required SesoriInboxPriority priority,
                Value<String?> forAgentId = const Value.absent(),
                required SesoriQuestionPageStatus status,
                Value<String?> outcomeJson = const Value.absent(),
                required int createdAt,
                Value<int?> openedAt = const Value.absent(),
                Value<int?> settledAt = const Value.absent(),
                Value<int?> notifiedAt = const Value.absent(),
                Value<int?> updatedAt = const Value.absent(),
                Value<int> revision = const Value.absent(),
                Value<String?> actionJson = const Value.absent(),
                Value<int?> readAt = const Value.absent(),
                Value<int?> snoozedUntil = const Value.absent(),
                Value<SesoriOpeningPage?> opening = const Value.absent(),
              }) => SesoriQuestionPagesTableCompanion.insert(
                id: id,
                profileId: profileId,
                pageJson: pageJson,
                priority: priority,
                forAgentId: forAgentId,
                status: status,
                outcomeJson: outcomeJson,
                createdAt: createdAt,
                openedAt: openedAt,
                settledAt: settledAt,
                notifiedAt: notifiedAt,
                updatedAt: updatedAt,
                revision: revision,
                actionJson: actionJson,
                readAt: readAt,
                snoozedUntil: snoozedUntil,
                opening: opening,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesoriQuestionPagesTableTable, SesoriQuestionPageDto>(table),
                  $$SesoriQuestionPagesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({profileId = false, forAgentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (profileId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.profileId,
                        referencedTable: $$SesoriQuestionPagesTableTableReferences._profileIdTable(db),
                        referencedColumn: $$SesoriQuestionPagesTableTableReferences._profileIdTable(db).id,
                      ) as T;
                    }
                    if (forAgentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.forAgentId,
                        referencedTable: $$SesoriQuestionPagesTableTableReferences._forAgentIdTable(db),
                        referencedColumn: $$SesoriQuestionPagesTableTableReferences._forAgentIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SesoriQuestionPagesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesoriQuestionPagesTableTable,
      SesoriQuestionPageDto,
      $$SesoriQuestionPagesTableTableFilterComposer,
      $$SesoriQuestionPagesTableTableOrderingComposer,
      $$SesoriQuestionPagesTableTableAnnotationComposer,
      $$SesoriQuestionPagesTableTableCreateCompanionBuilder,
      $$SesoriQuestionPagesTableTableUpdateCompanionBuilder,
      (SesoriQuestionPageDto, $$SesoriQuestionPagesTableTableReferences),
      SesoriQuestionPageDto,
      PrefetchHooks Function({bool profileId, bool forAgentId})
    >;
typedef $$SesoriTodosTableTableCreateCompanionBuilder = SesoriTodosTableCompanion Function({
  required String id,
  required String profileId,
  required String title,
  required String details,
  Value<String?> summary,
  required SesoriInboxPriority priority,
  Value<String?> forAgentId,
  required SesoriTodoStatus status,
  Value<String?> note,
  required int createdAt,
  Value<int?> settledAt,
  Value<int?> notifiedAt,
  Value<int?> updatedAt,
  Value<String?> question,
  Value<int?> askedAt,
  Value<int?> questionRevision,
  Value<int?> questionNotifiedAt,
  Value<int?> answeredAt,
  Value<String?> reply,
  Value<String?> withdrawReason,
  Value<String?> mcpServerKey,
  Value<String?> mcpServerName,
  Value<SesoriInboxIssueReport?> issueReport,
  Value<SesoriInboxTodoNotification?> notification,
  Value<SesoriInboxApproval?> approval,
  Value<int?> readAt,
  Value<int?> snoozedUntil,
});
typedef $$SesoriTodosTableTableUpdateCompanionBuilder = SesoriTodosTableCompanion Function({
  Value<String> id,
  Value<String> profileId,
  Value<String> title,
  Value<String> details,
  Value<String?> summary,
  Value<SesoriInboxPriority> priority,
  Value<String?> forAgentId,
  Value<SesoriTodoStatus> status,
  Value<String?> note,
  Value<int> createdAt,
  Value<int?> settledAt,
  Value<int?> notifiedAt,
  Value<int?> updatedAt,
  Value<String?> question,
  Value<int?> askedAt,
  Value<int?> questionRevision,
  Value<int?> questionNotifiedAt,
  Value<int?> answeredAt,
  Value<String?> reply,
  Value<String?> withdrawReason,
  Value<String?> mcpServerKey,
  Value<String?> mcpServerName,
  Value<SesoriInboxIssueReport?> issueReport,
  Value<SesoriInboxTodoNotification?> notification,
  Value<SesoriInboxApproval?> approval,
  Value<int?> readAt,
  Value<int?> snoozedUntil,
});

final class $$SesoriTodosTableTableReferences
    extends BaseReferences<_$AppDatabase, $SesoriTodosTableTable, SesoriTodoDto> {
  $$SesoriTodosTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SesoriProfilesTableTable _profileIdTable(_$AppDatabase db) =>
      db.sesoriProfilesTable.createAlias('sesori_todos__profile_id__sesori_profiles__id');

  $$SesoriProfilesTableTableProcessedTableManager get profileId {
    final $_column = $_itemColumn<String>('profile_id')!;

    final manager = $$SesoriProfilesTableTableTableManager(
      $_db,
      $_db.sesoriProfilesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_profileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SesoriAgentsTableTable _forAgentIdTable(_$AppDatabase db) =>
      db.sesoriAgentsTable.createAlias('sesori_todos__for_agent_id__sesori_agents__id');

  $$SesoriAgentsTableTableProcessedTableManager? get forAgentId {
    final $_column = $_itemColumn<String>('for_agent_id');
    if ($_column == null) return null;
    final manager = $$SesoriAgentsTableTableTableManager(
      $_db,
      $_db.sesoriAgentsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_forAgentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SesoriTodosTableTableFilterComposer extends Composer<_$AppDatabase, $SesoriTodosTableTable> {
  $$SesoriTodosTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriInboxPriority, SesoriInboxPriority, String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriTodoStatus, SesoriTodoStatus, String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get settledAt => $composableBuilder(
    column: $table.settledAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get askedAt => $composableBuilder(
    column: $table.askedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get questionRevision => $composableBuilder(
    column: $table.questionRevision,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get questionNotifiedAt => $composableBuilder(
    column: $table.questionNotifiedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get reply => $composableBuilder(
    column: $table.reply,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get withdrawReason => $composableBuilder(
    column: $table.withdrawReason,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mcpServerKey => $composableBuilder(
    column: $table.mcpServerKey,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get mcpServerName => $composableBuilder(
    column: $table.mcpServerName,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<SesoriInboxIssueReport?, SesoriInboxIssueReport, String> get issueReport =>
      $composableBuilder(
        column: $table.issueReport,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<SesoriInboxTodoNotification?, SesoriInboxTodoNotification, String> get notification =>
      $composableBuilder(
        column: $table.notification,
        builder: (column) => ColumnWithTypeConverterFilters(column),
      );

  ColumnWithTypeConverterFilters<SesoriInboxApproval?, SesoriInboxApproval, String> get approval => $composableBuilder(
    column: $table.approval,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnFilters(column),
  );

  $$SesoriProfilesTableTableFilterComposer get profileId {
    final $$SesoriProfilesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableFilterComposer get forAgentId {
    final $$SesoriAgentsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriTodosTableTableOrderingComposer extends Composer<_$AppDatabase, $SesoriTodosTableTable> {
  $$SesoriTodosTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get details => $composableBuilder(
    column: $table.details,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get summary => $composableBuilder(
    column: $table.summary,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get priority => $composableBuilder(
    column: $table.priority,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get settledAt => $composableBuilder(
    column: $table.settledAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get question => $composableBuilder(
    column: $table.question,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get askedAt => $composableBuilder(
    column: $table.askedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get questionRevision => $composableBuilder(
    column: $table.questionRevision,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get questionNotifiedAt => $composableBuilder(
    column: $table.questionNotifiedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get reply => $composableBuilder(
    column: $table.reply,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get withdrawReason => $composableBuilder(
    column: $table.withdrawReason,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mcpServerKey => $composableBuilder(
    column: $table.mcpServerKey,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get mcpServerName => $composableBuilder(
    column: $table.mcpServerName,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get issueReport => $composableBuilder(
    column: $table.issueReport,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get notification => $composableBuilder(
    column: $table.notification,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get approval => $composableBuilder(
    column: $table.approval,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get readAt => $composableBuilder(
    column: $table.readAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => ColumnOrderings(column),
  );

  $$SesoriProfilesTableTableOrderingComposer get profileId {
    final $$SesoriProfilesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableOrderingComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableOrderingComposer get forAgentId {
    final $$SesoriAgentsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableOrderingComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriTodosTableTableAnnotationComposer extends Composer<_$AppDatabase, $SesoriTodosTableTable> {
  $$SesoriTodosTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get details => $composableBuilder(column: $table.details, builder: (column) => column);

  GeneratedColumn<String> get summary => $composableBuilder(column: $table.summary, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SesoriInboxPriority, String> get priority =>
      $composableBuilder(column: $table.priority, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SesoriTodoStatus, String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get note => $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get settledAt => $composableBuilder(column: $table.settledAt, builder: (column) => column);

  GeneratedColumn<int> get notifiedAt => $composableBuilder(
    column: $table.notifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<String> get question => $composableBuilder(column: $table.question, builder: (column) => column);

  GeneratedColumn<int> get askedAt => $composableBuilder(column: $table.askedAt, builder: (column) => column);

  GeneratedColumn<int> get questionRevision => $composableBuilder(
    column: $table.questionRevision,
    builder: (column) => column,
  );

  GeneratedColumn<int> get questionNotifiedAt => $composableBuilder(
    column: $table.questionNotifiedAt,
    builder: (column) => column,
  );

  GeneratedColumn<int> get answeredAt => $composableBuilder(
    column: $table.answeredAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get reply => $composableBuilder(column: $table.reply, builder: (column) => column);

  GeneratedColumn<String> get withdrawReason => $composableBuilder(
    column: $table.withdrawReason,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mcpServerKey => $composableBuilder(
    column: $table.mcpServerKey,
    builder: (column) => column,
  );

  GeneratedColumn<String> get mcpServerName => $composableBuilder(
    column: $table.mcpServerName,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SesoriInboxIssueReport?, String> get issueReport => $composableBuilder(
    column: $table.issueReport,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SesoriInboxTodoNotification?, String> get notification => $composableBuilder(
    column: $table.notification,
    builder: (column) => column,
  );

  GeneratedColumnWithTypeConverter<SesoriInboxApproval?, String> get approval =>
      $composableBuilder(column: $table.approval, builder: (column) => column);

  GeneratedColumn<int> get readAt => $composableBuilder(column: $table.readAt, builder: (column) => column);

  GeneratedColumn<int> get snoozedUntil => $composableBuilder(
    column: $table.snoozedUntil,
    builder: (column) => column,
  );

  $$SesoriProfilesTableTableAnnotationComposer get profileId {
    final $$SesoriProfilesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableAnnotationComposer get forAgentId {
    final $$SesoriAgentsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.forAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriTodosTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesoriTodosTableTable,
          SesoriTodoDto,
          $$SesoriTodosTableTableFilterComposer,
          $$SesoriTodosTableTableOrderingComposer,
          $$SesoriTodosTableTableAnnotationComposer,
          $$SesoriTodosTableTableCreateCompanionBuilder,
          $$SesoriTodosTableTableUpdateCompanionBuilder,
          (SesoriTodoDto, $$SesoriTodosTableTableReferences),
          SesoriTodoDto,
          PrefetchHooks Function({bool profileId, bool forAgentId})
        > {
  $$SesoriTodosTableTableTableManager(
    _$AppDatabase db,
    $SesoriTodosTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SesoriTodosTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SesoriTodosTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SesoriTodosTableTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> profileId = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> details = const Value.absent(),
                Value<String?> summary = const Value.absent(),
                Value<SesoriInboxPriority> priority = const Value.absent(),
                Value<String?> forAgentId = const Value.absent(),
                Value<SesoriTodoStatus> status = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int?> settledAt = const Value.absent(),
                Value<int?> notifiedAt = const Value.absent(),
                Value<int?> updatedAt = const Value.absent(),
                Value<String?> question = const Value.absent(),
                Value<int?> askedAt = const Value.absent(),
                Value<int?> questionRevision = const Value.absent(),
                Value<int?> questionNotifiedAt = const Value.absent(),
                Value<int?> answeredAt = const Value.absent(),
                Value<String?> reply = const Value.absent(),
                Value<String?> withdrawReason = const Value.absent(),
                Value<String?> mcpServerKey = const Value.absent(),
                Value<String?> mcpServerName = const Value.absent(),
                Value<SesoriInboxIssueReport?> issueReport = const Value.absent(),
                Value<SesoriInboxTodoNotification?> notification = const Value.absent(),
                Value<SesoriInboxApproval?> approval = const Value.absent(),
                Value<int?> readAt = const Value.absent(),
                Value<int?> snoozedUntil = const Value.absent(),
              }) => SesoriTodosTableCompanion(
                id: id,
                profileId: profileId,
                title: title,
                details: details,
                summary: summary,
                priority: priority,
                forAgentId: forAgentId,
                status: status,
                note: note,
                createdAt: createdAt,
                settledAt: settledAt,
                notifiedAt: notifiedAt,
                updatedAt: updatedAt,
                question: question,
                askedAt: askedAt,
                questionRevision: questionRevision,
                questionNotifiedAt: questionNotifiedAt,
                answeredAt: answeredAt,
                reply: reply,
                withdrawReason: withdrawReason,
                mcpServerKey: mcpServerKey,
                mcpServerName: mcpServerName,
                issueReport: issueReport,
                notification: notification,
                approval: approval,
                readAt: readAt,
                snoozedUntil: snoozedUntil,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String profileId,
                required String title,
                required String details,
                Value<String?> summary = const Value.absent(),
                required SesoriInboxPriority priority,
                Value<String?> forAgentId = const Value.absent(),
                required SesoriTodoStatus status,
                Value<String?> note = const Value.absent(),
                required int createdAt,
                Value<int?> settledAt = const Value.absent(),
                Value<int?> notifiedAt = const Value.absent(),
                Value<int?> updatedAt = const Value.absent(),
                Value<String?> question = const Value.absent(),
                Value<int?> askedAt = const Value.absent(),
                Value<int?> questionRevision = const Value.absent(),
                Value<int?> questionNotifiedAt = const Value.absent(),
                Value<int?> answeredAt = const Value.absent(),
                Value<String?> reply = const Value.absent(),
                Value<String?> withdrawReason = const Value.absent(),
                Value<String?> mcpServerKey = const Value.absent(),
                Value<String?> mcpServerName = const Value.absent(),
                Value<SesoriInboxIssueReport?> issueReport = const Value.absent(),
                Value<SesoriInboxTodoNotification?> notification = const Value.absent(),
                Value<SesoriInboxApproval?> approval = const Value.absent(),
                Value<int?> readAt = const Value.absent(),
                Value<int?> snoozedUntil = const Value.absent(),
              }) => SesoriTodosTableCompanion.insert(
                id: id,
                profileId: profileId,
                title: title,
                details: details,
                summary: summary,
                priority: priority,
                forAgentId: forAgentId,
                status: status,
                note: note,
                createdAt: createdAt,
                settledAt: settledAt,
                notifiedAt: notifiedAt,
                updatedAt: updatedAt,
                question: question,
                askedAt: askedAt,
                questionRevision: questionRevision,
                questionNotifiedAt: questionNotifiedAt,
                answeredAt: answeredAt,
                reply: reply,
                withdrawReason: withdrawReason,
                mcpServerKey: mcpServerKey,
                mcpServerName: mcpServerName,
                issueReport: issueReport,
                notification: notification,
                approval: approval,
                readAt: readAt,
                snoozedUntil: snoozedUntil,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesoriTodosTableTable, SesoriTodoDto>(table),
                  $$SesoriTodosTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({profileId = false, forAgentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (profileId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.profileId,
                        referencedTable: $$SesoriTodosTableTableReferences._profileIdTable(db),
                        referencedColumn: $$SesoriTodosTableTableReferences._profileIdTable(db).id,
                      ) as T;
                    }
                    if (forAgentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.forAgentId,
                        referencedTable: $$SesoriTodosTableTableReferences._forAgentIdTable(db),
                        referencedColumn: $$SesoriTodosTableTableReferences._forAgentIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SesoriTodosTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesoriTodosTableTable,
      SesoriTodoDto,
      $$SesoriTodosTableTableFilterComposer,
      $$SesoriTodosTableTableOrderingComposer,
      $$SesoriTodosTableTableAnnotationComposer,
      $$SesoriTodosTableTableCreateCompanionBuilder,
      $$SesoriTodosTableTableUpdateCompanionBuilder,
      (SesoriTodoDto, $$SesoriTodosTableTableReferences),
      SesoriTodoDto,
      PrefetchHooks Function({bool profileId, bool forAgentId})
    >;
typedef $$SesoriDutiesTableTableCreateCompanionBuilder = SesoriDutiesTableCompanion Function({
  required String id,
  required String profileId,
  Value<String?> ownerAgentId,
  required String name,
  Value<String?> category,
  Value<String> projectsJson,
  required String cadenceJson,
  required String workTemplateJson,
  required bool enabled,
  Value<int?> nextDueAt,
  required bool needsReassignment,
  Value<String?> secretId,
  Value<String?> secretTodoId,
  Value<bool> secretDenied,
  required int createdAt,
  required int updatedAt,
});
typedef $$SesoriDutiesTableTableUpdateCompanionBuilder = SesoriDutiesTableCompanion Function({
  Value<String> id,
  Value<String> profileId,
  Value<String?> ownerAgentId,
  Value<String> name,
  Value<String?> category,
  Value<String> projectsJson,
  Value<String> cadenceJson,
  Value<String> workTemplateJson,
  Value<bool> enabled,
  Value<int?> nextDueAt,
  Value<bool> needsReassignment,
  Value<String?> secretId,
  Value<String?> secretTodoId,
  Value<bool> secretDenied,
  Value<int> createdAt,
  Value<int> updatedAt,
});

final class $$SesoriDutiesTableTableReferences
    extends BaseReferences<_$AppDatabase, $SesoriDutiesTableTable, SesoriDutyDto> {
  $$SesoriDutiesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SesoriProfilesTableTable _profileIdTable(_$AppDatabase db) =>
      db.sesoriProfilesTable.createAlias('sesori_duties__profile_id__sesori_profiles__id');

  $$SesoriProfilesTableTableProcessedTableManager get profileId {
    final $_column = $_itemColumn<String>('profile_id')!;

    final manager = $$SesoriProfilesTableTableTableManager(
      $_db,
      $_db.sesoriProfilesTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_profileIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }

  static $SesoriAgentsTableTable _ownerAgentIdTable(_$AppDatabase db) =>
      db.sesoriAgentsTable.createAlias('sesori_duties__owner_agent_id__sesori_agents__id');

  $$SesoriAgentsTableTableProcessedTableManager? get ownerAgentId {
    final $_column = $_itemColumn<String>('owner_agent_id');
    if ($_column == null) return null;
    final manager = $$SesoriAgentsTableTableTableManager(
      $_db,
      $_db.sesoriAgentsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_ownerAgentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SesoriDutiesTableTableFilterComposer extends Composer<_$AppDatabase, $SesoriDutiesTableTable> {
  $$SesoriDutiesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectsJson => $composableBuilder(
    column: $table.projectsJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get cadenceJson => $composableBuilder(
    column: $table.cadenceJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get workTemplateJson => $composableBuilder(
    column: $table.workTemplateJson,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get nextDueAt => $composableBuilder(
    column: $table.nextDueAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get needsReassignment => $composableBuilder(
    column: $table.needsReassignment,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get secretId => $composableBuilder(
    column: $table.secretId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get secretTodoId => $composableBuilder(
    column: $table.secretTodoId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get secretDenied => $composableBuilder(
    column: $table.secretDenied,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SesoriProfilesTableTableFilterComposer get profileId {
    final $$SesoriProfilesTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableFilterComposer get ownerAgentId {
    final $$SesoriAgentsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriDutiesTableTableOrderingComposer extends Composer<_$AppDatabase, $SesoriDutiesTableTable> {
  $$SesoriDutiesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectsJson => $composableBuilder(
    column: $table.projectsJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get cadenceJson => $composableBuilder(
    column: $table.cadenceJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get workTemplateJson => $composableBuilder(
    column: $table.workTemplateJson,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get enabled => $composableBuilder(
    column: $table.enabled,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get nextDueAt => $composableBuilder(
    column: $table.nextDueAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get needsReassignment => $composableBuilder(
    column: $table.needsReassignment,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get secretId => $composableBuilder(
    column: $table.secretId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get secretTodoId => $composableBuilder(
    column: $table.secretTodoId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get secretDenied => $composableBuilder(
    column: $table.secretDenied,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SesoriProfilesTableTableOrderingComposer get profileId {
    final $$SesoriProfilesTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableOrderingComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableOrderingComposer get ownerAgentId {
    final $$SesoriAgentsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableOrderingComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriDutiesTableTableAnnotationComposer extends Composer<_$AppDatabase, $SesoriDutiesTableTable> {
  $$SesoriDutiesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name => $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category => $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get projectsJson => $composableBuilder(
    column: $table.projectsJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get cadenceJson => $composableBuilder(
    column: $table.cadenceJson,
    builder: (column) => column,
  );

  GeneratedColumn<String> get workTemplateJson => $composableBuilder(
    column: $table.workTemplateJson,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get enabled => $composableBuilder(column: $table.enabled, builder: (column) => column);

  GeneratedColumn<int> get nextDueAt => $composableBuilder(column: $table.nextDueAt, builder: (column) => column);

  GeneratedColumn<bool> get needsReassignment => $composableBuilder(
    column: $table.needsReassignment,
    builder: (column) => column,
  );

  GeneratedColumn<String> get secretId => $composableBuilder(column: $table.secretId, builder: (column) => column);

  GeneratedColumn<String> get secretTodoId => $composableBuilder(
    column: $table.secretTodoId,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get secretDenied => $composableBuilder(
    column: $table.secretDenied,
    builder: (column) => column,
  );

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get updatedAt => $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  $$SesoriProfilesTableTableAnnotationComposer get profileId {
    final $$SesoriProfilesTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.profileId,
      referencedTable: $db.sesoriProfilesTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriProfilesTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriProfilesTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }

  $$SesoriAgentsTableTableAnnotationComposer get ownerAgentId {
    final $$SesoriAgentsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.ownerAgentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriDutiesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesoriDutiesTableTable,
          SesoriDutyDto,
          $$SesoriDutiesTableTableFilterComposer,
          $$SesoriDutiesTableTableOrderingComposer,
          $$SesoriDutiesTableTableAnnotationComposer,
          $$SesoriDutiesTableTableCreateCompanionBuilder,
          $$SesoriDutiesTableTableUpdateCompanionBuilder,
          (SesoriDutyDto, $$SesoriDutiesTableTableReferences),
          SesoriDutyDto,
          PrefetchHooks Function({bool profileId, bool ownerAgentId})
        > {
  $$SesoriDutiesTableTableTableManager(
    _$AppDatabase db,
    $SesoriDutiesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SesoriDutiesTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$SesoriDutiesTableTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () => $$SesoriDutiesTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> profileId = const Value.absent(),
                Value<String?> ownerAgentId = const Value.absent(),
                Value<String> name = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<String> projectsJson = const Value.absent(),
                Value<String> cadenceJson = const Value.absent(),
                Value<String> workTemplateJson = const Value.absent(),
                Value<bool> enabled = const Value.absent(),
                Value<int?> nextDueAt = const Value.absent(),
                Value<bool> needsReassignment = const Value.absent(),
                Value<String?> secretId = const Value.absent(),
                Value<String?> secretTodoId = const Value.absent(),
                Value<bool> secretDenied = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<int> updatedAt = const Value.absent(),
              }) => SesoriDutiesTableCompanion(
                id: id,
                profileId: profileId,
                ownerAgentId: ownerAgentId,
                name: name,
                category: category,
                projectsJson: projectsJson,
                cadenceJson: cadenceJson,
                workTemplateJson: workTemplateJson,
                enabled: enabled,
                nextDueAt: nextDueAt,
                needsReassignment: needsReassignment,
                secretId: secretId,
                secretTodoId: secretTodoId,
                secretDenied: secretDenied,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String profileId,
                Value<String?> ownerAgentId = const Value.absent(),
                required String name,
                Value<String?> category = const Value.absent(),
                Value<String> projectsJson = const Value.absent(),
                required String cadenceJson,
                required String workTemplateJson,
                required bool enabled,
                Value<int?> nextDueAt = const Value.absent(),
                required bool needsReassignment,
                Value<String?> secretId = const Value.absent(),
                Value<String?> secretTodoId = const Value.absent(),
                Value<bool> secretDenied = const Value.absent(),
                required int createdAt,
                required int updatedAt,
              }) => SesoriDutiesTableCompanion.insert(
                id: id,
                profileId: profileId,
                ownerAgentId: ownerAgentId,
                name: name,
                category: category,
                projectsJson: projectsJson,
                cadenceJson: cadenceJson,
                workTemplateJson: workTemplateJson,
                enabled: enabled,
                nextDueAt: nextDueAt,
                needsReassignment: needsReassignment,
                secretId: secretId,
                secretTodoId: secretTodoId,
                secretDenied: secretDenied,
                createdAt: createdAt,
                updatedAt: updatedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesoriDutiesTableTable, SesoriDutyDto>(table),
                  $$SesoriDutiesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({profileId = false, ownerAgentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (profileId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.profileId,
                        referencedTable: $$SesoriDutiesTableTableReferences._profileIdTable(db),
                        referencedColumn: $$SesoriDutiesTableTableReferences._profileIdTable(db).id,
                      ) as T;
                    }
                    if (ownerAgentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.ownerAgentId,
                        referencedTable: $$SesoriDutiesTableTableReferences._ownerAgentIdTable(db),
                        referencedColumn: $$SesoriDutiesTableTableReferences._ownerAgentIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SesoriDutiesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesoriDutiesTableTable,
      SesoriDutyDto,
      $$SesoriDutiesTableTableFilterComposer,
      $$SesoriDutiesTableTableOrderingComposer,
      $$SesoriDutiesTableTableAnnotationComposer,
      $$SesoriDutiesTableTableCreateCompanionBuilder,
      $$SesoriDutiesTableTableUpdateCompanionBuilder,
      (SesoriDutyDto, $$SesoriDutiesTableTableReferences),
      SesoriDutyDto,
      PrefetchHooks Function({bool profileId, bool ownerAgentId})
    >;
typedef $$SesoriAgentWorktreesTableTableCreateCompanionBuilder = SesoriAgentWorktreesTableCompanion Function({
  required String id,
  required String agentId,
  required String projectId,
  required String path,
  required String branch,
  required int createdAt,
});
typedef $$SesoriAgentWorktreesTableTableUpdateCompanionBuilder = SesoriAgentWorktreesTableCompanion Function({
  Value<String> id,
  Value<String> agentId,
  Value<String> projectId,
  Value<String> path,
  Value<String> branch,
  Value<int> createdAt,
});

final class $$SesoriAgentWorktreesTableTableReferences
    extends BaseReferences<_$AppDatabase, $SesoriAgentWorktreesTableTable, SesoriAgentWorktreeDto> {
  $$SesoriAgentWorktreesTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SesoriAgentsTableTable _agentIdTable(_$AppDatabase db) =>
      db.sesoriAgentsTable.createAlias('sesori_agent_worktrees__agent_id__sesori_agents__id');

  $$SesoriAgentsTableTableProcessedTableManager get agentId {
    final $_column = $_itemColumn<String>('agent_id')!;

    final manager = $$SesoriAgentsTableTableTableManager(
      $_db,
      $_db.sesoriAgentsTable,
    ).filter((f) => f.id.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_agentIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$SesoriAgentWorktreesTableTableFilterComposer extends Composer<_$AppDatabase, $SesoriAgentWorktreesTableTable> {
  $$SesoriAgentWorktreesTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get branch => $composableBuilder(
    column: $table.branch,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  $$SesoriAgentsTableTableFilterComposer get agentId {
    final $$SesoriAgentsTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.agentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableFilterComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriAgentWorktreesTableTableOrderingComposer
    extends Composer<_$AppDatabase, $SesoriAgentWorktreesTableTable> {
  $$SesoriAgentWorktreesTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get projectId => $composableBuilder(
    column: $table.projectId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get path => $composableBuilder(
    column: $table.path,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get branch => $composableBuilder(
    column: $table.branch,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  $$SesoriAgentsTableTableOrderingComposer get agentId {
    final $$SesoriAgentsTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.agentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableOrderingComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriAgentWorktreesTableTableAnnotationComposer
    extends Composer<_$AppDatabase, $SesoriAgentWorktreesTableTable> {
  $$SesoriAgentWorktreesTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get projectId => $composableBuilder(column: $table.projectId, builder: (column) => column);

  GeneratedColumn<String> get path => $composableBuilder(column: $table.path, builder: (column) => column);

  GeneratedColumn<String> get branch => $composableBuilder(column: $table.branch, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  $$SesoriAgentsTableTableAnnotationComposer get agentId {
    final $$SesoriAgentsTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.agentId,
      referencedTable: $db.sesoriAgentsTable,
      getReferencedColumn: (t) => t.id,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SesoriAgentsTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sesoriAgentsTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$SesoriAgentWorktreesTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $SesoriAgentWorktreesTableTable,
          SesoriAgentWorktreeDto,
          $$SesoriAgentWorktreesTableTableFilterComposer,
          $$SesoriAgentWorktreesTableTableOrderingComposer,
          $$SesoriAgentWorktreesTableTableAnnotationComposer,
          $$SesoriAgentWorktreesTableTableCreateCompanionBuilder,
          $$SesoriAgentWorktreesTableTableUpdateCompanionBuilder,
          (SesoriAgentWorktreeDto, $$SesoriAgentWorktreesTableTableReferences),
          SesoriAgentWorktreeDto,
          PrefetchHooks Function({bool agentId})
        > {
  $$SesoriAgentWorktreesTableTableTableManager(
    _$AppDatabase db,
    $SesoriAgentWorktreesTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$SesoriAgentWorktreesTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$SesoriAgentWorktreesTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$SesoriAgentWorktreesTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> agentId = const Value.absent(),
                Value<String> projectId = const Value.absent(),
                Value<String> path = const Value.absent(),
                Value<String> branch = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
              }) => SesoriAgentWorktreesTableCompanion(
                id: id,
                agentId: agentId,
                projectId: projectId,
                path: path,
                branch: branch,
                createdAt: createdAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String agentId,
                required String projectId,
                required String path,
                required String branch,
                required int createdAt,
              }) => SesoriAgentWorktreesTableCompanion.insert(
                id: id,
                agentId: agentId,
                projectId: projectId,
                path: path,
                branch: branch,
                createdAt: createdAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$SesoriAgentWorktreesTableTable, SesoriAgentWorktreeDto>(table),
                  $$SesoriAgentWorktreesTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({agentId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (agentId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.agentId,
                        referencedTable: $$SesoriAgentWorktreesTableTableReferences._agentIdTable(db),
                        referencedColumn: $$SesoriAgentWorktreesTableTableReferences._agentIdTable(db).id,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$SesoriAgentWorktreesTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $SesoriAgentWorktreesTableTable,
      SesoriAgentWorktreeDto,
      $$SesoriAgentWorktreesTableTableFilterComposer,
      $$SesoriAgentWorktreesTableTableOrderingComposer,
      $$SesoriAgentWorktreesTableTableAnnotationComposer,
      $$SesoriAgentWorktreesTableTableCreateCompanionBuilder,
      $$SesoriAgentWorktreesTableTableUpdateCompanionBuilder,
      (SesoriAgentWorktreeDto, $$SesoriAgentWorktreesTableTableReferences),
      SesoriAgentWorktreeDto,
      PrefetchHooks Function({bool agentId})
    >;
typedef $$PersistentSecretsTableTableCreateCompanionBuilder = PersistentSecretsTableCompanion Function({
  required String id,
  required String title,
  required String form,
  required Set<String> receiverSessionIds,
  required int receivedAt,
  required bool alwaysAllowed,
  Value<int?> lastUsedAt,
});
typedef $$PersistentSecretsTableTableUpdateCompanionBuilder = PersistentSecretsTableCompanion Function({
  Value<String> id,
  Value<String> title,
  Value<String> form,
  Value<Set<String>> receiverSessionIds,
  Value<int> receivedAt,
  Value<bool> alwaysAllowed,
  Value<int?> lastUsedAt,
});

class $$PersistentSecretsTableTableFilterComposer extends Composer<_$AppDatabase, $PersistentSecretsTableTable> {
  $$PersistentSecretsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get form => $composableBuilder(
    column: $table.form,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<Set<String>, Set<String>, String> get receiverSessionIds => $composableBuilder(
    column: $table.receiverSessionIds,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnFilters<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get alwaysAllowed => $composableBuilder(
    column: $table.alwaysAllowed,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnFilters(column),
  );
}

class $$PersistentSecretsTableTableOrderingComposer extends Composer<_$AppDatabase, $PersistentSecretsTableTable> {
  $$PersistentSecretsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get title => $composableBuilder(
    column: $table.title,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get form => $composableBuilder(
    column: $table.form,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get receiverSessionIds => $composableBuilder(
    column: $table.receiverSessionIds,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get alwaysAllowed => $composableBuilder(
    column: $table.alwaysAllowed,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$PersistentSecretsTableTableAnnotationComposer extends Composer<_$AppDatabase, $PersistentSecretsTableTable> {
  $$PersistentSecretsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id => $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get title => $composableBuilder(column: $table.title, builder: (column) => column);

  GeneratedColumn<String> get form => $composableBuilder(column: $table.form, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Set<String>, String> get receiverSessionIds => $composableBuilder(
    column: $table.receiverSessionIds,
    builder: (column) => column,
  );

  GeneratedColumn<int> get receivedAt => $composableBuilder(
    column: $table.receivedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get alwaysAllowed => $composableBuilder(
    column: $table.alwaysAllowed,
    builder: (column) => column,
  );

  GeneratedColumn<int> get lastUsedAt => $composableBuilder(
    column: $table.lastUsedAt,
    builder: (column) => column,
  );
}

class $$PersistentSecretsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $PersistentSecretsTableTable,
          PersistentSecretDto,
          $$PersistentSecretsTableTableFilterComposer,
          $$PersistentSecretsTableTableOrderingComposer,
          $$PersistentSecretsTableTableAnnotationComposer,
          $$PersistentSecretsTableTableCreateCompanionBuilder,
          $$PersistentSecretsTableTableUpdateCompanionBuilder,
          (
            PersistentSecretDto,
            BaseReferences<_$AppDatabase, $PersistentSecretsTableTable, PersistentSecretDto>,
          ),
          PersistentSecretDto,
          PrefetchHooks Function()
        > {
  $$PersistentSecretsTableTableTableManager(
    _$AppDatabase db,
    $PersistentSecretsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$PersistentSecretsTableTableFilterComposer(
            $db: db,
            $table: table,
          ),
          createOrderingComposer: () => $$PersistentSecretsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$PersistentSecretsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> title = const Value.absent(),
                Value<String> form = const Value.absent(),
                Value<Set<String>> receiverSessionIds = const Value.absent(),
                Value<int> receivedAt = const Value.absent(),
                Value<bool> alwaysAllowed = const Value.absent(),
                Value<int?> lastUsedAt = const Value.absent(),
              }) => PersistentSecretsTableCompanion(
                id: id,
                title: title,
                form: form,
                receiverSessionIds: receiverSessionIds,
                receivedAt: receivedAt,
                alwaysAllowed: alwaysAllowed,
                lastUsedAt: lastUsedAt,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String title,
                required String form,
                required Set<String> receiverSessionIds,
                required int receivedAt,
                required bool alwaysAllowed,
                Value<int?> lastUsedAt = const Value.absent(),
              }) => PersistentSecretsTableCompanion.insert(
                id: id,
                title: title,
                form: form,
                receiverSessionIds: receiverSessionIds,
                receivedAt: receivedAt,
                alwaysAllowed: alwaysAllowed,
                lastUsedAt: lastUsedAt,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$PersistentSecretsTableTable, PersistentSecretDto>(table),
                  BaseReferences<_$AppDatabase, $PersistentSecretsTableTable, PersistentSecretDto>(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: null,
        ),
      );
}

typedef $$PersistentSecretsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $PersistentSecretsTableTable,
      PersistentSecretDto,
      $$PersistentSecretsTableTableFilterComposer,
      $$PersistentSecretsTableTableOrderingComposer,
      $$PersistentSecretsTableTableAnnotationComposer,
      $$PersistentSecretsTableTableCreateCompanionBuilder,
      $$PersistentSecretsTableTableUpdateCompanionBuilder,
      (
        PersistentSecretDto,
        BaseReferences<_$AppDatabase, $PersistentSecretsTableTable, PersistentSecretDto>,
      ),
      PersistentSecretDto,
      PrefetchHooks Function()
    >;
typedef $$WaitingPromptsTableTableCreateCompanionBuilder = WaitingPromptsTableCompanion Function({
  required String sessionId,
  required String promptId,
  required int createdAt,
  required WaitingPromptState state,
  required SendPromptRequest requestJson,
  Value<int> rowid,
});
typedef $$WaitingPromptsTableTableUpdateCompanionBuilder = WaitingPromptsTableCompanion Function({
  Value<String> sessionId,
  Value<String> promptId,
  Value<int> createdAt,
  Value<WaitingPromptState> state,
  Value<SendPromptRequest> requestJson,
  Value<int> rowid,
});

final class $$WaitingPromptsTableTableReferences
    extends BaseReferences<_$AppDatabase, $WaitingPromptsTableTable, WaitingPromptDto> {
  $$WaitingPromptsTableTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $SessionTableTable _sessionIdTable(_$AppDatabase db) =>
      db.sessionTable.createAlias('waiting_prompts__session_id__sessions_table__session_id');

  $$SessionTableTableProcessedTableManager get sessionId {
    final $_column = $_itemColumn<String>('session_id')!;

    final manager = $$SessionTableTableTableManager(
      $_db,
      $_db.sessionTable,
    ).filter((f) => f.sessionId.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_sessionIdTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$WaitingPromptsTableTableFilterComposer extends Composer<_$AppDatabase, $WaitingPromptsTableTable> {
  $$WaitingPromptsTableTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get promptId => $composableBuilder(
    column: $table.promptId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnWithTypeConverterFilters<WaitingPromptState, WaitingPromptState, String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  ColumnWithTypeConverterFilters<SendPromptRequest, SendPromptRequest, String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => ColumnWithTypeConverterFilters(column),
  );

  $$SessionTableTableFilterComposer get sessionId {
    final $$SessionTableTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableFilterComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaitingPromptsTableTableOrderingComposer extends Composer<_$AppDatabase, $WaitingPromptsTableTable> {
  $$WaitingPromptsTableTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get promptId => $composableBuilder(
    column: $table.promptId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get state => $composableBuilder(
    column: $table.state,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => ColumnOrderings(column),
  );

  $$SessionTableTableOrderingComposer get sessionId {
    final $$SessionTableTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableOrderingComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaitingPromptsTableTableAnnotationComposer extends Composer<_$AppDatabase, $WaitingPromptsTableTable> {
  $$WaitingPromptsTableTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get promptId => $composableBuilder(column: $table.promptId, builder: (column) => column);

  GeneratedColumn<int> get createdAt => $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumnWithTypeConverter<WaitingPromptState, String> get state =>
      $composableBuilder(column: $table.state, builder: (column) => column);

  GeneratedColumnWithTypeConverter<SendPromptRequest, String> get requestJson => $composableBuilder(
    column: $table.requestJson,
    builder: (column) => column,
  );

  $$SessionTableTableAnnotationComposer get sessionId {
    final $$SessionTableTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.sessionId,
      referencedTable: $db.sessionTable,
      getReferencedColumn: (t) => t.sessionId,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$SessionTableTableAnnotationComposer(
            $db: $db,
            $table: $db.sessionTable,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer: $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$WaitingPromptsTableTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $WaitingPromptsTableTable,
          WaitingPromptDto,
          $$WaitingPromptsTableTableFilterComposer,
          $$WaitingPromptsTableTableOrderingComposer,
          $$WaitingPromptsTableTableAnnotationComposer,
          $$WaitingPromptsTableTableCreateCompanionBuilder,
          $$WaitingPromptsTableTableUpdateCompanionBuilder,
          (WaitingPromptDto, $$WaitingPromptsTableTableReferences),
          WaitingPromptDto,
          PrefetchHooks Function({bool sessionId})
        > {
  $$WaitingPromptsTableTableTableManager(
    _$AppDatabase db,
    $WaitingPromptsTableTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () => $$WaitingPromptsTableTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () => $$WaitingPromptsTableTableOrderingComposer(
            $db: db,
            $table: table,
          ),
          createComputedFieldComposer: () => $$WaitingPromptsTableTableAnnotationComposer(
            $db: db,
            $table: table,
          ),
          updateCompanionCallback:
              ({
                Value<String> sessionId = const Value.absent(),
                Value<String> promptId = const Value.absent(),
                Value<int> createdAt = const Value.absent(),
                Value<WaitingPromptState> state = const Value.absent(),
                Value<SendPromptRequest> requestJson = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => WaitingPromptsTableCompanion(
                sessionId: sessionId,
                promptId: promptId,
                createdAt: createdAt,
                state: state,
                requestJson: requestJson,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String sessionId,
                required String promptId,
                required int createdAt,
                required WaitingPromptState state,
                required SendPromptRequest requestJson,
                Value<int> rowid = const Value.absent(),
              }) => WaitingPromptsTableCompanion.insert(
                sessionId: sessionId,
                promptId: promptId,
                createdAt: createdAt,
                state: state,
                requestJson: requestJson,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$WaitingPromptsTableTable, WaitingPromptDto>(
                    table,
                  ),
                  $$WaitingPromptsTableTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({sessionId = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (sessionId) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.sessionId,
                        referencedTable: $$WaitingPromptsTableTableReferences._sessionIdTable(db),
                        referencedColumn: $$WaitingPromptsTableTableReferences._sessionIdTable(db).sessionId,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$WaitingPromptsTableTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $WaitingPromptsTableTable,
      WaitingPromptDto,
      $$WaitingPromptsTableTableFilterComposer,
      $$WaitingPromptsTableTableOrderingComposer,
      $$WaitingPromptsTableTableAnnotationComposer,
      $$WaitingPromptsTableTableCreateCompanionBuilder,
      $$WaitingPromptsTableTableUpdateCompanionBuilder,
      (WaitingPromptDto, $$WaitingPromptsTableTableReferences),
      WaitingPromptDto,
      PrefetchHooks Function({bool sessionId})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$ProjectsTableTableTableManager get projectsTable => $$ProjectsTableTableTableManager(_db, _db.projectsTable);
  $$HarnessAccountsTableTableTableManager get harnessAccountsTable =>
      $$HarnessAccountsTableTableTableManager(_db, _db.harnessAccountsTable);
  $$ScheduledTasksTableTableTableManager get scheduledTasksTable =>
      $$ScheduledTasksTableTableTableManager(_db, _db.scheduledTasksTable);
  $$SessionTableTableTableManager get sessionTable => $$SessionTableTableTableManager(_db, _db.sessionTable);
  $$DeletedSessionsTableTableTableManager get deletedSessionsTable =>
      $$DeletedSessionsTableTableTableManager(_db, _db.deletedSessionsTable);
  $$CatalogHydrationsTableTableTableManager get catalogHydrationsTable => $$CatalogHydrationsTableTableTableManager(
    _db,
    _db.catalogHydrationsTable,
  );
  $$SessionOptionsCacheTableTableTableManager get sessionOptionsCacheTable =>
      $$SessionOptionsCacheTableTableTableManager(
        _db,
        _db.sessionOptionsCacheTable,
      );
  $$NewSessionDefaultsTableTableTableManager get newSessionDefaultsTable => $$NewSessionDefaultsTableTableTableManager(
    _db,
    _db.newSessionDefaultsTable,
  );
  $$AcceptedPromptsTableTableTableManager get acceptedPromptsTable =>
      $$AcceptedPromptsTableTableTableManager(_db, _db.acceptedPromptsTable);
  $$SessionContinuationTableTableTableManager get sessionContinuationTable =>
      $$SessionContinuationTableTableTableManager(
        _db,
        _db.sessionContinuationTable,
      );
  $$SideChatExchangesTableTableTableManager get sideChatExchangesTable => $$SideChatExchangesTableTableTableManager(
    _db,
    _db.sideChatExchangesTable,
  );
  $$ScheduledTaskRunsTableTableTableManager get scheduledTaskRunsTable => $$ScheduledTaskRunsTableTableTableManager(
    _db,
    _db.scheduledTaskRunsTable,
  );
  $$SessionRunningTurnsTableTableTableManager get sessionRunningTurnsTable =>
      $$SessionRunningTurnsTableTableTableManager(
        _db,
        _db.sessionRunningTurnsTable,
      );
  $$SessionInterruptionsTableTableTableManager get sessionInterruptionsTable =>
      $$SessionInterruptionsTableTableTableManager(
        _db,
        _db.sessionInterruptionsTable,
      );
  $$AgentPagesTableTableTableManager get agentPagesTable =>
      $$AgentPagesTableTableTableManager(_db, _db.agentPagesTable);
  $$SessionWakeUpsTableTableTableManager get sessionWakeUpsTable =>
      $$SessionWakeUpsTableTableTableManager(_db, _db.sessionWakeUpsTable);
  $$SesoriToolSessionRecordsTableTableTableManager get sesoriToolSessionRecordsTable =>
      $$SesoriToolSessionRecordsTableTableTableManager(
        _db,
        _db.sesoriToolSessionRecordsTable,
      );
  $$SesoriToolRecordsTableTableTableManager get sesoriToolRecordsTable => $$SesoriToolRecordsTableTableTableManager(
    _db,
    _db.sesoriToolRecordsTable,
  );
  $$SesoriProfilesTableTableTableManager get sesoriProfilesTable =>
      $$SesoriProfilesTableTableTableManager(_db, _db.sesoriProfilesTable);
  $$SesoriAgentsTableTableTableManager get sesoriAgentsTable =>
      $$SesoriAgentsTableTableTableManager(_db, _db.sesoriAgentsTable);
  $$SesoriQuestionPagesTableTableTableManager get sesoriQuestionPagesTable =>
      $$SesoriQuestionPagesTableTableTableManager(
        _db,
        _db.sesoriQuestionPagesTable,
      );
  $$SesoriTodosTableTableTableManager get sesoriTodosTable =>
      $$SesoriTodosTableTableTableManager(_db, _db.sesoriTodosTable);
  $$SesoriDutiesTableTableTableManager get sesoriDutiesTable =>
      $$SesoriDutiesTableTableTableManager(_db, _db.sesoriDutiesTable);
  $$SesoriAgentWorktreesTableTableTableManager get sesoriAgentWorktreesTable =>
      $$SesoriAgentWorktreesTableTableTableManager(
        _db,
        _db.sesoriAgentWorktreesTable,
      );
  $$PersistentSecretsTableTableTableManager get persistentSecretsTable => $$PersistentSecretsTableTableTableManager(
    _db,
    _db.persistentSecretsTable,
  );
  $$WaitingPromptsTableTableTableManager get waitingPromptsTable =>
      $$WaitingPromptsTableTableTableManager(_db, _db.waitingPromptsTable);
}
