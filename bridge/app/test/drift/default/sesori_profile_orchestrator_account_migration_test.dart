import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v53 to v54 keeps an existing profile's orchestrator on the computer's own login", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(53);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 54, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database.customSelect("SELECT id, orchestrator_account_id FROM sesori_profiles").get();
    expect(
      [for (final row in rows) (row.read<String>("id"), row.read<String?>("orchestrator_account_id"))],
      [
        ("profile-1", null),
      ],
    );
  });
}
