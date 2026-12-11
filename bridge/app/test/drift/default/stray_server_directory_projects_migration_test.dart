import "dart:convert";
import "dart:io";

import "package:drift_dev/api/migrations_native.dart";
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show resolveUserHomeDirectory;
import "package:sqlite3/sqlite3.dart" as sqlite;
import "package:test/test.dart";

import "generated/schema.dart";

/// Seeds [projects] at v43, lets [seed] add what uses them, migrates to v44,
/// and returns the project ids left.
Future<List<String>> _projectsAfterMigration({
  required Map<String, String> projects,
  required void Function(sqlite.Database database) seed,
}) async {
  final verifier = SchemaVerifier(GeneratedHelper());
  final schema = await verifier.schemaAt(43);
  for (final MapEntry(key: id, value: path) in projects.entries) {
    schema.rawDatabase.execute(
      "INSERT INTO projects_table (project_id, path, hidden, created_at, updated_at, projection_updated_at) "
      "VALUES (?, ?, ?, ?, ?, ?)",
      [id, path, 0, 100, 200, 150],
    );
  }
  seed(schema.rawDatabase);

  final database = AppDatabase(schema.newConnection());
  addTearDown(database.close);
  await verifier.migrateAndValidate(database, 44, options: const ValidationOptions(validateDropped: true));

  // Raw reads, so later versions adding columns do not break this test.
  final rows = await database.customSelect("SELECT project_id FROM projects_table ORDER BY project_id").get();
  return [for (final row in rows) row.read<String>("project_id")];
}

void main() {
  final home = resolveUserHomeDirectory(environment: Platform.environment);
  if (home == null) throw StateError("test host has no user home directory");

  test("v43 to v44 drops home and root projects nothing uses, and keeps the rest", () async {
    final remaining = await _projectsAfterMigration(
      projects: {
        "home-unused": home,
        "root-unused": "/",
        "home-session": home,
        "home-task": home,
        "ordinary-unused": "/projects/one",
      },
      seed: (database) {
        database.execute(
          "INSERT INTO sessions_table (session_id, backend_session_id, project_id, directory, is_dedicated, "
          "created_at, updated_at, projection_updated_at, plugin_id) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)",
          ["s1", "backend-s1", "home-session", home, 0, 100, 200, 150, "opencode"],
        );
        database.execute(
          "INSERT INTO scheduled_tasks (id, name, prompt_json, project_id, plugin_id, fast_mode, dedicated_worktree, "
          "schedule_json, time_zone, missed_run_policy, run_mode, auto_compact, approval_mode, enabled, "
          "created_at, updated_at) "
          "VALUES ('t1', 'n', '{}', 'home-task', 'opencode', 0, 0, '{}', 'UTC', 'runWhenBack', 'newSession', 0, "
          "'ask', 1, 1, 1)",
        );
      },
    );
    expect(remaining, ["home-session", "home-task", "ordinary-unused"]);
  });

  test("v43 to v44 keeps a root project a duty targets", () async {
    final remaining = await _projectsAfterMigration(
      projects: {"root-duty": "/"},
      seed: (database) {
        database.execute(
          "INSERT INTO sesori_profiles (id, name, orchestrator_plugin_id, created_at) VALUES (?, ?, ?, ?)",
          ["profile-1", "Work", "opencode", 100],
        );
        database.execute(
          "INSERT INTO sesori_duties (id, profile_id, name, projects_json, cadence_json, work_template_json, "
          "enabled, needs_reassignment, created_at, updated_at) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
          [
            "d1",
            "profile-1",
            "d1",
            jsonEncode(["/"]),
            "{}",
            "{}",
            1,
            0,
            100,
            100,
          ],
        );
      },
    );
    expect(remaining, ["root-duty"]);
  });
}
