import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v67 to v68 keeps pages and To-dos, never returned or announced again", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(67);
    schema.rawDatabase
      ..execute(
        "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) "
        "VALUES ('profile-1', 'Default', 'codex', 100)",
      )
      ..execute(
        "INSERT INTO sesori_question_pages (id, profile_id, page_json, priority, status, created_at, snoozed_until) "
        "VALUES ('page-1', 'profile-1', '{}', 'normal', 'pending', 200, 900)",
      )
      ..execute(
        "INSERT INTO sesori_todos (id, profile_id, title, details, priority, status, created_at, snoozed_until) "
        "VALUES ('todo-1', 'profile-1', 'Pay', 'The bill.', 'normal', 'open', 300, 900)",
      );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 68, options: const ValidationOptions(validateDropped: true));

    for (final (table, id) in [("sesori_question_pages", "page-1"), ("sesori_todos", "todo-1")]) {
      final row = await database
          .customSelect("SELECT id, snoozed_until, returned_at, announced_at FROM $table")
          .getSingle();
      expect(row.data, {"id": id, "snoozed_until": 900, "returned_at": null, "announced_at": null});
    }
  });
}
