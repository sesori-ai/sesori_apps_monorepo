import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v41 to v42 keeps each duty's label as its category and gives it no projects", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(41);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    for (final (id, label) in [("duty-1", "Maintenance"), ("duty-2", null)]) {
      schema.rawDatabase.execute(
        "INSERT INTO sesori_duties (id, profile_id, owner_agent_id, name, label, cadence_json, work_template_json, "
        "enabled, next_due_at, needs_reassignment, created_at, updated_at) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
        [id, "profile-1", null, id, label, "{}", "{}", 1, null, 0, 100, 100],
      );
    }

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 42, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT id, category, projects_json FROM sesori_duties ORDER BY id").get();
    expect([for (final row in rows) row.read<String?>("category")], ["Maintenance", null]);
    expect([for (final row in rows) row.read<String>("projects_json")], ["[]", "[]"]);
  });
}
