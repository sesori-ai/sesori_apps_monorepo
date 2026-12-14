import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v50 to v51 keeps every session and new-session default on the computer's login", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(50);
    schema.rawDatabase.execute(
      "INSERT INTO projects_table (project_id, path, hidden, created_at, updated_at, projection_updated_at) "
      "VALUES (?, ?, ?, ?, ?, ?)",
      ["p1", "/projects/one", 0, 100, 200, 150],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sessions_table (session_id, backend_session_id, project_id, directory, is_dedicated, "
      "created_at, updated_at, projection_updated_at, plugin_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
      ["s1", "backend-s1", "p1", "/projects/one", 0, 100, 200, 150, "claude"],
    );
    schema.rawDatabase.execute(
      "INSERT INTO new_session_defaults_table (plugin_id, agent, fast_mode) VALUES (?, ?, ?)",
      ["claude", "build", 0],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 51, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final sessions = await database.customSelect("SELECT account_id FROM sessions_table").get();
    expect([for (final row in sessions) row.read<String?>("account_id")], [null]);
    final defaults = await database.customSelect("SELECT account_id FROM new_session_defaults_table").get();
    expect([for (final row in defaults) row.read<String?>("account_id")], [null]);
    final accounts = await database.customSelect("SELECT id FROM harness_accounts").get();
    expect(accounts, isEmpty);
  });
}
