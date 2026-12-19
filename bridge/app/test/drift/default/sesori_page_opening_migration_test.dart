import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v58 to v59 leaves every filed page unmarked", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(58);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_question_pages (id, profile_id, page_json, priority, status, created_at) "
      "VALUES (?, ?, ?, ?, ?, ?)",
      ["page-1", "profile-1", "{}", "normal", "pending", 100],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 59, options: const ValidationOptions(validateDropped: true));

    // A raw read, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT id, opening FROM sesori_question_pages").get();
    expect([for (final row in rows) (row.read<String>("id"), row.read<String?>("opening"))], [("page-1", null)]);
  });
}
