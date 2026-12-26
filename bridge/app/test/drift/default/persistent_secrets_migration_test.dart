import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v54 to v55 adds an empty persistent secrets table", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(54);

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 55, options: const ValidationOptions(validateDropped: true));

    // A raw read, so later versions adding columns do not break this test.
    expect(await database.customSelect("SELECT id FROM persistent_secrets").get(), isEmpty);
  });

  test("v62 to v63 keeps a secret's title as its name, without a note", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(62);
    schema.rawDatabase.execute(
      "INSERT INTO persistent_secrets (id, title, form, receiver_session_ids, received_at, always_allowed) "
      "VALUES ('sec-1', 'API key', 'key', '[]', 1, 0)",
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 63, options: const ValidationOptions(validateDropped: true));

    final row = await database.customSelect("SELECT title, note FROM persistent_secrets").getSingle();
    expect(row.data, {"title": "API key", "note": null});
  });
}
