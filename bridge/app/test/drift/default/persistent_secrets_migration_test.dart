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

  test("v68 to v69 keeps each secret's permission, without times or former names", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(68);
    for (final (id, alwaysAllowed) in [("sec-1", 1), ("sec-2", 0)]) {
      schema.rawDatabase.execute(
        "INSERT INTO persistent_secrets (id, title, form, receiver_session_ids, received_at, always_allowed) "
        "VALUES (?, 'API key', 'key', 'ses-a', 1, ?)",
        [id, alwaysAllowed],
      );
    }

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 69, options: const ValidationOptions(validateDropped: true));

    final rows = await database
        .customSelect(
          "SELECT id, always_allowed, time_permissions_json, former_names FROM persistent_secrets ORDER BY id",
        )
        .get();
    expect(
      [for (final row in rows) row.data],
      [
        {"id": "sec-1", "always_allowed": 1, "time_permissions_json": null, "former_names": ""},
        {"id": "sec-2", "always_allowed": 0, "time_permissions_json": null, "former_names": ""},
      ],
    );
  });
}
