import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v57 to v58 gives every duty no secret, no waiting approval and no denial", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(57);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_duties (id, profile_id, owner_agent_id, name, category, projects_json, cadence_json, "
      "work_template_json, enabled, next_due_at, needs_reassignment, created_at, updated_at) "
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
      ["duty-1", "profile-1", null, "Price watch", null, "[]", "{}", "{}", 1, null, 0, 100, 100],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 58, options: const ValidationOptions(validateDropped: true));

    // A raw read, so later versions adding columns do not break this test.
    final row = await database
        .customSelect("SELECT secret_id, secret_todo_id, secret_denied FROM sesori_duties")
        .getSingle();
    expect(row.read<String?>("secret_id"), isNull);
    expect(row.read<String?>("secret_todo_id"), isNull);
    expect(row.read<bool>("secret_denied"), isFalse);
  });
}
