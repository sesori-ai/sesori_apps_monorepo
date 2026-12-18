import "package:drift/drift.dart";

import "sesori_agents_table.dart";
import "sesori_profiles_table.dart";

/// The duties of each profile: reminders that add a work item to their
/// owner's list when they fire. The cadence and the item to add are JSON of
/// their bridge models.
@DataClassName("SesoriDutyDto")
@TableIndex(name: "idx_sesori_duties_next_due", columns: {#nextDueAt})
@TableIndex(name: "idx_sesori_duties_profile", columns: {#profileId, #createdAt})
class SesoriDutiesTable() extends Table {
  @override
  String get tableName => "sesori_duties";

  TextColumn get id => text()();
  TextColumn get profileId => text().references(SesoriProfilesTable, #id, onDelete: KeyAction.cascade)();

  /// The agent that owns the duty, or null when the profile's orchestrator
  /// does. A deleted agent's duties go back to the orchestrator.
  TextColumn get ownerAgentId => text().nullable().references(SesoriAgentsTable, #id, onDelete: KeyAction.setNull)();
  TextColumn get name => text()();

  /// The generic kind of work the duty is, such as Maintenance or SEO, if
  /// the orchestrator gave one.
  TextColumn get category => text().nullable()();

  /// A JSON list of the project folders the duty targets; possibly empty.
  TextColumn get projectsJson => text().withDefault(const Constant("[]"))();
  TextColumn get cadenceJson => text()();
  TextColumn get workTemplateJson => text()();
  BoolColumn get enabled => boolean()();

  /// UTC milliseconds of the next fire. Null while disabled, or once a
  /// one-off duty has fired.
  IntColumn get nextDueAt => integer().nullable()();

  /// Set on a duty that came from a pre-pivot task, until Sesori was told to
  /// give it an owner.
  BoolColumn get needsReassignment => boolean()();

  /// The id of the persistent secret a script duty's script runs with;
  /// never its value.
  TextColumn get secretId => text().nullable()();

  /// The open approval To-do asking the user for a run with [secretId].
  TextColumn get secretTodoId => text().nullable()();

  /// Set once the user denied a run with [secretId], until its script or
  /// secret changes.
  BoolColumn get secretDenied => boolean().withDefault(const Constant(false))();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// UTC milliseconds of the last edit; a fire leaves it alone.
  IntColumn get updatedAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get withoutRowId => true;
}
