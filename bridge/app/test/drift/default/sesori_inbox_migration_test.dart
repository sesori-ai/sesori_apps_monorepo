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

  test("v38 to v39 adds the updated stamp and revision to question pages and keeps the pages", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(38);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_question_pages (id, profile_id, page_json, priority, status, created_at) "
      "VALUES (?, ?, ?, ?, ?, ?)",
      ["question-page-1", "profile-1", "{}", "normal", "pending", 200],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 39, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final page = await database
        .customSelect("SELECT status, updated_at, revision FROM sesori_question_pages")
        .getSingle();
    expect(page.read<String>("status"), "pending");
    expect(page.read<int?>("updated_at"), isNull);
    expect(page.read<int>("revision"), 0);
  });

  test("v39 to v40 adds the To-do summary, update, question and withdraw columns and keeps the To-dos", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(39);
    schema.rawDatabase.execute(
      "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
      ["profile-1", "Work", "codex", 100],
    );
    schema.rawDatabase.execute(
      "INSERT INTO sesori_todos (id, profile_id, title, details, priority, status, created_at) "
      "VALUES (?, ?, ?, ?, ?, ?, ?)",
      ["todo-1", "profile-1", "Sign", "The contract", "normal", "open", 200],
    );

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 40, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    final todo = await database
        .customSelect(
          "SELECT status, details, summary, updated_at, question, asked_at, question_notified_at, answered_at, "
          "reply, withdraw_reason FROM sesori_todos",
        )
        .getSingle();
    expect((todo.read<String>("status"), todo.read<String>("details")), ("open", "The contract"));
    for (final column in [
      "summary",
      "updated_at",
      "question",
      "asked_at",
      "question_notified_at",
      "answered_at",
      "reply",
      "withdraw_reason",
    ]) {
      expect(todo.data[column], isNull, reason: column);
    }
  });
}
