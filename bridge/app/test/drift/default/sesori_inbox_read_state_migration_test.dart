import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v55 to v56 marks every page and To-do read, except approvals, and snoozes nothing", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(55);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_question_pages (id, profile_id, page_json, priority, status, created_at) "
      "VALUES (?, ?, ?, ?, ?, ?)",
      ["question-page-1", "profile-1", "{}", "normal", "pending", 200],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_todos (id, profile_id, title, details, priority, status, created_at) "
      "VALUES (?, ?, ?, ?, ?, ?, ?)",
      ["todo-1", "profile-1", "Sign", "The contract", "normal", "open", 200],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_todos (id, profile_id, title, details, priority, status, created_at, approval) "
      "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
      ["todo-approval", "profile-1", "Run", "A command", "high", "open", 200, "{}"],
    );

    final before = DateTime.now().millisecondsSinceEpoch;
    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 56, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final rows = await database
        .customSelect(
          "SELECT id, read_at, snoozed_until FROM sesori_question_pages "
          "UNION ALL SELECT id, read_at, snoozed_until FROM sesori_todos ORDER BY id",
        )
        .get();
    expect(
      [
        for (final row in rows)
          (
            row.read<String>("id"),
            switch (row.read<int?>("read_at")) {
              final readAt? => readAt >= before,
              null => null,
            },
            row.read<int?>("snoozed_until"),
          ),
      ],
      [
        ("question-page-1", true, null),
        ("todo-1", true, null),
        ("todo-approval", null, null),
      ],
    );
  });

  test("v61 to v62 takes the last read time from the read state, or from a page's opening", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(61);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    for (final (id, openedAt, readAt) in [
      ("page-new", null, null),
      ("page-changed", 250, null),
      ("page-read", 250, 300),
    ]) {
      schema.rawDatabase.execute(
        "INSERT INTO sesori_question_pages (id, profile_id, page_json, priority, status, created_at, opened_at, read_at) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        [id, "profile-1", "{}", "normal", "pending", 200, openedAt, readAt],
      );
    }
    for (final (id, readAt) in [("todo-new", null), ("todo-read", 300)]) {
      schema.rawDatabase.execute(
        "INSERT INTO sesori_todos (id, profile_id, title, details, priority, status, created_at, read_at) "
        "VALUES (?, ?, ?, ?, ?, ?, ?, ?)",
        [id, "profile-1", "Sign", "The contract", "normal", "open", 200, readAt],
      );
    }

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 62, options: const ValidationOptions(validateDropped: true));

    final rows = await database
        .customSelect(
          "SELECT id, last_read_at FROM sesori_question_pages "
          "UNION ALL SELECT id, last_read_at FROM sesori_todos ORDER BY id",
        )
        .get();
    expect(
      [for (final row in rows) (row.read<String>("id"), row.read<int?>("last_read_at"))],
      [("page-changed", 250), ("page-new", null), ("page-read", 300), ("todo-new", null), ("todo-read", 300)],
    );
  });
}
