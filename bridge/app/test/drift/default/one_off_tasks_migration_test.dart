import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v70 to v71 adds the empty one-off tasks table and keeps the roster", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(70);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Main", "codex", 100],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 71, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final tasks = await database.customSelect("SELECT COUNT(*) AS c FROM one_off_tasks").getSingle();
    expect(tasks.read<int>("c"), 0);
    final profiles = await database.customSelect("SELECT COUNT(*) AS c FROM sesori_profiles").getSingle();
    expect(profiles.read<int>("c"), 1);
  });
}
