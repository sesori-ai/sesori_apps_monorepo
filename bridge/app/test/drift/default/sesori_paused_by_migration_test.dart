import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v45 to v46 records that every paused agent paused itself", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(45);
    schema.rawDatabase.execute(
      "INSERT INTO projects_table (project_id, path, hidden, created_at, updated_at, projection_updated_at) "
      "VALUES (?, ?, ?, ?, ?, ?)",
      ["p1", "/projects/one", 0, 100, 200, 150],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    for (final (id, sessionId, pausedAt, reason) in [
      ("agent-paused", "s1", 300, "Blocked on review"),
      ("agent-running", "s2", null, null),
    ]) {
      schema.rawDatabase.execute(
        "INSERT INTO sessions_table (session_id, backend_session_id, project_id, directory, is_dedicated, "
        "created_at, updated_at, projection_updated_at, plugin_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
        [sessionId, "backend-$sessionId", "p1", "/projects/one", 0, 100, 200, 150, "codex"],
      );
      schema.rawDatabase.execute(
        "INSERT INTO sesori_agents (id, profile_id, kind, name, session_id, plugin_id, paused_at, pause_reason, "
        "created_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
        [id, "profile-1", "agent", id, sessionId, "codex", pausedAt, reason, 100],
      );
    }

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 46, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT paused_by FROM sesori_agents ORDER BY id").get();
    expect([for (final row in rows) row.read<String?>("paused_by")], ["self", null]);
    await expectLater(
      database.customStatement("UPDATE sesori_agents SET paused_by = 'user' WHERE id = 'agent-running'"),
      throwsA(anything),
    );
  });
}
