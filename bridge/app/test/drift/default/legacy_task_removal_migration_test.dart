import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:test/test.dart";

import "generated/schema.dart";

void main() {
  test("v39 to v40 deletes every 1.x task and command duty, keeping the ones to tell for each active profile", () async {
    final verifier = SchemaVerifier(GeneratedHelper());
    final schema = await verifier.schemaAt(39);
    final raw = schema.rawDatabase;
    for (final (id, archivedAt) in [("main", null), ("work", null), ("old", 50)]) {
      raw.execute(
        "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at, archived_at) VALUES (?, ?, ?, ?, ?)",
        [id, id, "codex", 1, archivedAt],
      );
    }
    for (final (id, completedAt) in [("daily", null), ("done", 40), ("kept", null)]) {
      raw.execute(
        "INSERT INTO scheduled_tasks (id, name, prompt_json, project_id, plugin_id, fast_mode, dedicated_worktree, "
        "schedule_json, time_zone, missed_run_policy, run_mode, auto_compact, approval_mode, enabled, completed_at, "
        "created_at, updated_at) VALUES (?, ?, '{}', 'p', 'codex', 0, 0, ?, 'Europe/Bucharest', 'skip', "
        "'newSession', 0, 'approveAll', 1, ?, 1, 1)",
        [id, "Task $id", '{"type":"daily"}', completedAt],
      );
    }
    raw.execute(
      "INSERT INTO scheduled_task_runs (id, task_id, scheduled_for, scheduled_for_offset_minutes, fired_at, outcome, "
      "late) VALUES ('run-1', 'daily', 1, 0, 1, 'started', 0)",
    );
    raw.execute(
      "INSERT INTO sesori_duties (id, profile_id, name, cadence_json, work_template_json, enabled, needs_reassignment, "
      "created_at, updated_at) VALUES ('duty-1', 'main', 'Adopted', '{}', '{\"command\":null}', 1, 1, 1, 1)",
    );
    // A duty of the same name survives on main, so main is not told about
    // "Task kept"; work, which has no such duty, is.
    raw.execute(
      "INSERT INTO sesori_duties (id, profile_id, name, cadence_json, work_template_json, enabled, needs_reassignment, "
      "created_at, updated_at) VALUES ('duty-2', 'main', 'Task kept', '{}', '{}', 1, 1, 1, 1)",
    );
    // Duties with a command were adopted from 1.x tasks: all go, and each joins
    // its profile's notice unless the profile is archived or the task is
    // already listed under its name.
    const cadence = '{"kind":"scheduled","schedule":{"type":"weekly"},"timeZone":"Europe/London"}';
    const template = '{"name":"x","command":{"command":"make","workingDirectory":"/w"}}';
    for (final (id, profileId, name) in [
      ("cmd-1", "main", "Nightly build"),
      ("cmd-2", "work", "Task daily"),
      ("cmd-3", "old", "Archived build"),
    ]) {
      raw.execute(
        "INSERT INTO sesori_duties (id, profile_id, name, cadence_json, work_template_json, enabled, "
        "needs_reassignment, created_at, updated_at) VALUES (?, ?, ?, ?, ?, 1, 1, 1, 1)",
        [id, profileId, name, cadence, template],
      );
    }

    final database = AppDatabase(schema.newConnection());
    addTearDown(database.close);
    await verifier.migrateAndValidate(database, 40, options: const ValidationOptions(validateDropped: true));

    // Raw reads, so later versions adding columns do not break this test.
    Future<int> count(String table) async =>
        (await database.customSelect("SELECT COUNT(*) AS c FROM $table").getSingle()).read<int>("c");
    expect(await count("scheduled_tasks"), 0);
    expect(await count("scheduled_task_runs"), 0);
    expect(await count("sesori_duties"), 2);
    final removals = await database
        .customSelect(
          "SELECT profile_id, task_id, name, schedule_json, time_zone FROM legacy_task_removals "
          "ORDER BY profile_id, task_id",
        )
        .get();
    expect(
      [
        for (final row in removals)
          (
            row.read<String>("profile_id"),
            row.read<String>("task_id"),
            row.read<String>("name"),
            row.read<String>("schedule_json"),
            row.read<String>("time_zone"),
          ),
      ],
      [
        ("main", "cmd-1", "Nightly build", '{"type":"weekly"}', "Europe/London"),
        ("main", "daily", "Task daily", '{"type":"daily"}', "Europe/Bucharest"),
        ("work", "daily", "Task daily", '{"type":"daily"}', "Europe/Bucharest"),
        ("work", "kept", "Task kept", '{"type":"daily"}', "Europe/Bucharest"),
      ],
    );
  });
}
