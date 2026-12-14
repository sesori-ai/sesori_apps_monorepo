import "package:drift/drift.dart";

import "harness_accounts_table.dart";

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
  /// one stays on it; null for the computer's own login, as after that
  /// account is removed.
  TextColumn get orchestratorAccountId =>
      text().nullable().references(HarnessAccountsTable, #id, onDelete: KeyAction.setNull)();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// UTC milliseconds; null while the profile is in use.
  IntColumn get archivedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get withoutRowId => true;
}
