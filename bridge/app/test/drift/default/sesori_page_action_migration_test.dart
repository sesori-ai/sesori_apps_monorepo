import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v43 to v44 keeps every question page as Sesori's, with no action", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(43);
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
    await verifier.migrateAndValidate(database, 44, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT id, action_json FROM sesori_question_pages").get();
    expect([for (final row in rows) row.read<String>("id")], ["page-1"]);
    expect([for (final row in rows) row.read<String?>("action_json")], [null]);
  });
}
