import "package:drift/drift.dart";

import "../converters/agent_model_converter.dart";
import "harness_accounts_table.dart";

class NewSessionDefaultsTable() extends Table {
  @override
  String get tableName => "new_session_defaults_table";

  TextColumn get pluginId => text()();
  TextColumn get agent => text().nullable()();
  TextColumn get agentModel => text().nullable().map(const AgentModelConverter())();
  BoolColumn get fastMode => boolean().withDefault(const Constant(false))();

  /// The account last picked for a session started from the app. Null for the
  /// computer's own login, which is also where removing the account returns it.
  TextColumn get accountId => text().nullable().references(HarnessAccountsTable, #id, onDelete: KeyAction.setNull)();

  @override
  bool get withoutRowId => true;

  @override
  Set<Column> get primaryKey => {pluginId};

  @override
  List<String> get customConstraints => const ["CHECK (plugin_id <> '')"];
}
