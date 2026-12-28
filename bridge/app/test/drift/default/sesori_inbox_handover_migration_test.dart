import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v63 to v64 keeps what the user acted on before the update as settled", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(63);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_question_pages (id, profile_id, page_json, priority, status, outcome_json, created_at, settled_at) "
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
      ["page-1", "profile-1", "{}", "normal", "answered", "{}", 200, 300],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_todos (id, profile_id, title, details, priority, status, created_at, settled_at) "
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
      ["todo-1", "profile-1", "Sign", "The contract", "normal", "done", 200, 300],
    );
    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);

    await verifier.migrateAndValidate(database, 64, options: const ValidationOptions(validateDropped: true));

    for (final (table, status) in [("sesori_question_pages", "answered"), ("sesori_todos", "done")]) {
      final row = await database
          .customSelect("SELECT status, settled_at, handed_over_at, result FROM $table")
          .getSingle();
      expect(row.data, {"status": status, "settled_at": 300, "handed_over_at": null, "result": null});
    }
  });

  test("v64 to v65 keeps a page With Sesori, with nothing sent back on it", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(64);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_question_pages (id, profile_id, page_json, priority, status, outcome_json, created_at, "
      "settled_at, handed_over_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
      ["page-1", "profile-1", "{}", "normal", "answered", "{}", 200, 300, 300],
    );
    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);

    await verifier.migrateAndValidate(database, 65, options: const ValidationOptions(validateDropped: true));

    final row = await database
        .customSelect("SELECT status, handed_over_at, sent_parts, refine_note FROM sesori_question_pages")
        .getSingle();
    expect(row.data, {"status": "answered", "handed_over_at": 300, "sent_parts": null, "refine_note": null});
  });
}
