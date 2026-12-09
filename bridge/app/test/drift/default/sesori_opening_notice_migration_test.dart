import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v40 to v41 keeps every agent and leaves none waiting for an opening notice", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(40);
    schema.rawDatabase.execute(
      "INSERT INTO projects_table (project_id, path, hidden, created_at, updated_at, projection_updated_at) "
      "VALUES (?, ?, ?, ?, ?, ?)",
      ["p1", "/projects/one", 0, 100, 200, 150],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sessions_table (session_id, backend_session_id, project_id, directory, is_dedicated, "
      "created_at, updated_at, projection_updated_at, plugin_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
      ["s1", "backend-s1", "p1", "/projects/one", 0, 100, 200, 150, "codex"],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_agents (id, profile_id, kind, name, session_id, plugin_id, created_at) "
      "VALUES (?, ?, ?, ?, ?, ?, ?)",
      ["agent-1", "profile-1", "agent", "Scout", "s1", "codex", 100],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 41, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT id, pending_opening_notice FROM sesori_agents").get();
    expect(rows, hasLength(1));
    expect(rows.single.read<String>("id"), "agent-1");
    expect(rows.single.read<String?>("pending_opening_notice"), isNull);
  });
}
