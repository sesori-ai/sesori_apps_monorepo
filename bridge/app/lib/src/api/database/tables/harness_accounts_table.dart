import "package:drift/drift.dart";

/// The accounts the user added for a harness beside the computer's own login.
/// Only the name the user sees lives here; each sign-in secret stays with its
/// plugin. Removing a row returns every session and new-session default on it
/// to the computer's login.
@DataClassName("HarnessAccountDto")
@TableIndex(name: "idx_harness_accounts_plugin", columns: {#pluginId, #createdAt})
class HarnessAccountsTable() extends Table {
  @override
  String get tableName => "harness_accounts";

  TextColumn get id => text()();
  TextColumn get pluginId => text()();
  TextColumn get label => text()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get withoutRowId => true;

  @override
  List<String> get customConstraints => const ["CHECK (plugin_id <> '')", "CHECK (label <> '')"];
}
