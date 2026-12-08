import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart";

import "sesori_agents_table.dart";
import "sesori_profiles_table.dart";

enum SesoriTodoStatus() {
  open,
  done,
  cantDo,
}

/// The To-dos Sesori filed for the user, per profile: things only the user
/// can do, which they mark done or can't do.
@DataClassName("SesoriTodoDto")
@TableIndex(name: "idx_sesori_todos_profile_status", columns: {#profileId, #status})
class SesoriTodosTable() extends Table {
  @override
  String get tableName => "sesori_todos";

  TextColumn get id => text()();
  TextColumn get profileId => text().references(SesoriProfilesTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();

  /// Markdown.
  TextColumn get details => text()();
  TextColumn get priority => textEnum<SesoriInboxPriority>()();

  /// The agent the To-do is for, as a display tag; the outcome goes to Sesori.
  TextColumn get forAgentId => text().nullable().references(SesoriAgentsTable, #id, onDelete: KeyAction.setNull)();
  TextColumn get status => textEnum<SesoriTodoStatus>()();

  /// The user's note; required for can't do.
  TextColumn get note => text().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// UTC milliseconds; set exactly when the To-do is no longer open.
  IntColumn get settledAt => integer().nullable()();

  /// When Sesori was told the outcome, in UTC milliseconds.
  IntColumn get notifiedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK ((status = 'open') = (settled_at IS NULL))",
    "CHECK (status != 'cantDo' OR note IS NOT NULL)",
  ];

  @override
  bool get withoutRowId => true;
}
