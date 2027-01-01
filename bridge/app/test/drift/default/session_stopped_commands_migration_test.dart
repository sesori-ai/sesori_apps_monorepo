import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v71 to v72 adds stopped commands that go with their session", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(71);
    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 72, options: const ValidationOptions(validateDropped: true));

    await database.customStatement("PRAGMA foreign_keys = ON");
    await expectLater(
      database.customStatement("INSERT INTO session_stopped_commands (session_id) VALUES ('missing')"),
      throwsA(anything),
    );
  });
}
