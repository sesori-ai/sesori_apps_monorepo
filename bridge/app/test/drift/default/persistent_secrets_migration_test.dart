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
}
