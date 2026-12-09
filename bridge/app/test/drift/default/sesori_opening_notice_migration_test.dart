import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v40 to v41 keeps every agent, leaves none waiting, and refuses a waiting orchestrator", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(40);
    schema.rawDatabase.execute(
      "INSERT INTO projects_table (project_id, path, hidden, created_at, updated_at, projection_updated_at) "
      "VALUES (?, ?, ?, ?, ?, ?)",
      ["p1", "/projects/one", 0, 100, 200, 150],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    for (final (id, kind, sessionId) in [("agent-1", "agent", "s1"), ("orchestrator-1", "orchestrator", "s2")]) {
      schema.rawDatabase.execute(
        "INSERT INTO sessions_table (session_id, backend_session_id, project_id, directory, is_dedicated, "
        "created_at, updated_at, projection_updated_at, plugin_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
        [sessionId, "backend-$sessionId", "p1", "/projects/one", 0, 100, 200, 150, "codex"],
      );
      schema.rawDatabase.execute(
        "INSERT INTO sesori_agents (id, profile_id, kind, name, session_id, plugin_id, created_at) "
        "VALUES (?, ?, ?, ?, ?, ?, ?)",
        [id, "profile-1", kind, id, sessionId, "codex", 100],
      );
    }

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 41, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT id, pending_opening_notice FROM sesori_agents ORDER BY id").get();
    expect([for (final row in rows) row.read<String>("id")], ["agent-1", "orchestrator-1"]);
    expect([for (final row in rows) row.read<String?>("pending_opening_notice")], [null, null]);

    await database.customStatement("UPDATE sesori_agents SET pending_opening_notice = 'started' WHERE id = 'agent-1'");
    await expectLater(
      database.customStatement(
        "UPDATE sesori_agents SET pending_opening_notice = 'started' WHERE id = 'orchestrator-1'",
      ),
      throwsA(anything),
    );
  });
}
