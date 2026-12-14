import "package:drift/drift.dart";

/// The Sesori profiles on this computer. Each is a separate Sesori with its
/// own orchestrator and agents.
@DataClassName("SesoriProfileDto")
class SesoriProfilesTable() extends Table {
  @override
  String get tableName => "sesori_profiles";

  TextColumn get id => text()();
  TextColumn get name => text()();

  /// The harness the profile's orchestrator runs on, so a lost orchestrator
  /// can be recreated on the same one.
  TextColumn get orchestratorPluginId => text()();

  /// The account of that harness the orchestrator runs on, so a recreated
  /// one stays on it; null for the computer's own login.
  TextColumn get orchestratorAccountId => text().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// UTC milliseconds; null while the profile is in use.
  IntColumn get archivedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get withoutRowId => true;
}
