import "package:drift/drift.dart";

import "../converters/session_ids_converter.dart";

/// What the bridge knows of each persistent secret besides its value, which
/// only the operating system's secret store holds, under the same id.
@DataClassName("PersistentSecretDto")
class PersistentSecretsTable() extends Table {
  @override
  String get tableName => "persistent_secrets";

  TextColumn get id => text()();

  /// Its name, as the user sees it.
  TextColumn get title => text()();

  /// What it is for; null when neither the agent nor the user wrote it.
  TextColumn get note => text().nullable()();

  /// The [PageSecretForm] name.
  TextColumn get form => text()();

  /// The sessions its answer notice went to, the only ones that may use it.
  TextColumn get receiverSessionIds => text().map(const SessionIdsConverter())();

  /// UTC milliseconds.
  IntColumn get receivedAt => integer()();
  BoolColumn get alwaysAllowed => boolean()();

  /// UTC milliseconds; null before its first run.
  IntColumn get lastUsedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get withoutRowId => true;
}
