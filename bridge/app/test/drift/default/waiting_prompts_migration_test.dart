import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  Future<List<(String, String)>> states({required AppDatabase database}) async => [
    for (final row in await database.customSelect("SELECT prompt_id, state FROM waiting_prompts").get())
      (row.read<String>("prompt_id"), row.read<String>("state")),
  ];

  test("v59 to v60 keeps the sessions and adds an empty table", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(59);
    schema.rawDatabase.execute(_insertSession);

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 60, options: const ValidationOptions(validateDropped: true));

    expect((await database.sessionDao.getSession(sessionId: "s1"))?.sessionId, "s1");
    expect(await states(database: database), isEmpty);
  });

  test("an older bridge refuses a v60 database and loses nothing in it", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(60);
    schema.rawDatabase.execute(_insertSession);
    schema.rawDatabase.execute(
      "INSERT INTO waiting_prompts (session_id, prompt_id, created_at, state, request_json) VALUES (?, ?, ?, ?, ?)",
      ["s1", "p1", 1, "unsent", "{}"],
    );

    // Drift does this for every newer version, not only for this one.
    final older = _BridgeBeforeWaitingPrompts(schema.newConnection());
    await expectLater(older.sessionDao.getSession(sessionId: "s1"), throwsStateError);
    expect(schema.rawDatabase.userVersion, 60);
    await older.close();

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 60);
    expect(await states(database: database), [("p1", "unsent")]);
  });
}

const _insertSession =
    "INSERT INTO projects_table (project_id, path, hidden, created_at, updated_at, projection_updated_at) "
    "VALUES ('p1', '/projects/one', 0, 1, 1, 1); "
    "INSERT INTO sessions_table (session_id, backend_session_id, project_id, directory, is_dedicated, "
    "created_at, updated_at, projection_updated_at, plugin_id) "
    "VALUES ('s1', 'backend-s1', 'p1', '/projects/one', 0, 1, 1, 1, 'codex');";

/// The bridge before the table: the same migrations, stopping at version 59.
class _BridgeBeforeWaitingPrompts(super.e) extends AppDatabase {
  @override
  int get schemaVersion => 59;
}
