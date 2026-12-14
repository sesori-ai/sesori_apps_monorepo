import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v52 to v53 keeps an MCP sign-in To-do's key with no display name", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(52);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_todos (id, profile_id, title, details, priority, status, created_at, mcp_server_key) "
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
      ["todo-1", "profile-1", "Sign in", "Details", "normal", "open", 100, "acme-issues"],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 53, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT mcp_server_key, mcp_server_name FROM sesori_todos").get();
    expect(
      [for (final row in rows) (row.read<String?>("mcp_server_key"), row.read<String?>("mcp_server_name"))],
      [
        ("acme-issues", null),
      ],
    );
  });
}
