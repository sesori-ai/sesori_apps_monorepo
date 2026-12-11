import "dart:io";

import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show resolveUserHomeDirectory;
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v43 to v44 drops home and root projects without sessions, and keeps the rest", () async {
    final home = resolveUserHomeDirectory(environment: Platform.environment);
    if (home == null) fail("test host has no user home directory");
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(43);
    final projects = {
      "home-unused": home,
      "root-unused": "/",
      "home-used": home,
      "ordinary-unused": "/projects/one",
    };
    for (final MapEntry(key: id, value: path) in projects.entries) {
      schema.rawDatabase.execute(
        "INSERT INTO projects_table (project_id, path, hidden, created_at, updated_at, projection_updated_at) "
        "VALUES (?, ?, ?, ?, ?, ?)",
        [id, path, 0, 100, 200, 150],
      );
    }
    schema.rawDatabase.execute(
      "INSERT INTO sessions_table (session_id, backend_session_id, project_id, directory, is_dedicated, "
      "created_at, updated_at, projection_updated_at, plugin_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
      ["s1", "backend-s1", "home-used", home, 0, 100, 200, 150, "opencode"],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 44, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT project_id FROM projects_table ORDER BY project_id").get();
    expect([for (final row in rows) row.read<String>("project_id")], ["home-used", "ordinary-unused"]);
  });
}
