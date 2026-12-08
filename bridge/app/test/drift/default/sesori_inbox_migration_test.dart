import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v36 to v37 adds the empty question page and To-do tables and keeps existing profiles", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(36);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 37, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    for (final table in ["sesori_question_pages", "sesori_todos"]) {
      final rows = await database.customSelect("SELECT COUNT(*) AS c FROM $table").getSingle();
      expect(rows.read<int>("c"), 0, reason: table);
    }
    final profiles = await database.customSelect("SELECT COUNT(*) AS c FROM sesori_profiles").getSingle();
    expect(profiles.read<int>("c"), 1);
  });
}
