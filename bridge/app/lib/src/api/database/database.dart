import "dart:io";

import "package:drift/drift.dart";
import "package:drift/native.dart";
import "package:path/path.dart" as path;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart"
    show normalizeProjectDirectory, resolveUserHomeDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../foundation/data_directory_hardening.dart";
import "../models/added_mcp_sign_in.dart";
import "converters/agent_model_converter.dart";
import "converters/issue_report_converter.dart";
import "converters/pending_page_converter.dart";
import "converters/send_prompt_request_converter.dart";
import "converters/text_lines_converter.dart";
import "converters/todo_approval_converter.dart";
import "converters/todo_notification_converter.dart";
import "daos/catalog_hydrations_dao.dart";
import "daos/projects_dao.dart";
import "daos/session_dao.dart";
import "database.steps.dart";
import "database_error_interceptor.dart";
import "tables/accepted_prompts_table.dart";
import "tables/added_mcp_server_agents_table.dart";
import "tables/added_mcp_servers_table.dart";
import "tables/added_mcp_sign_ins_table.dart";
import "tables/added_mcp_tool_settings_table.dart";
import "tables/agent_pages_table.dart";
import "tables/catalog_hydrations_table.dart";
import "tables/deleted_sessions_table.dart";
import "tables/harness_accounts_table.dart";
import "tables/new_session_defaults_table.dart";
import "tables/one_off_tasks_table.dart";
import "tables/persistent_secrets_table.dart";
import "tables/projects_table.dart";
import "tables/scheduled_task_runs_table.dart";
import "tables/scheduled_tasks_table.dart";
import "tables/sesori_agent_worktrees_table.dart";
import "tables/sesori_agents_table.dart";
import "tables/sesori_duties_table.dart";
import "tables/sesori_profiles_table.dart";
import "tables/sesori_question_pages_table.dart";
import "tables/sesori_todos_table.dart";
import "tables/sesori_tool_records_table.dart";
import "tables/sesori_tool_session_records_table.dart";
import "tables/session_continuation_table.dart";
import "tables/session_interruptions_table.dart";
import "tables/session_options_cache_table.dart";
import "tables/session_running_turns_table.dart";
import "tables/session_stopped_commands_table.dart";
import "tables/session_table.dart";
import "tables/session_wake_ups_table.dart";
import "tables/side_chat_exchanges_table.dart";
import "tables/waiting_prompts_table.dart";

part "database.g.dart";

/// Central Drift database for the bridge CLI.
///
/// New tables and DAOs should be registered here as the persistence layer grows.
@DriftDatabase(
  tables: [
    ProjectsTable,
    SessionTable,
    DeletedSessionsTable,
    CatalogHydrationsTable,
    SessionOptionsCacheTable,
    NewSessionDefaultsTable,
    AcceptedPromptsTable,
    SessionContinuationTable,
    SideChatExchangesTable,
    ScheduledTasksTable,
    ScheduledTaskRunsTable,
    SessionRunningTurnsTable,
    SessionInterruptionsTable,
    SessionStoppedCommandsTable,
    AgentPagesTable,
    SessionWakeUpsTable,
    SesoriToolSessionRecordsTable,
    SesoriToolRecordsTable,
    SesoriProfilesTable,
    SesoriAgentsTable,
    SesoriQuestionPagesTable,
    SesoriTodosTable,
    SesoriDutiesTable,
    SesoriAgentWorktreesTable,
    HarnessAccountsTable,
    PersistentSecretsTable,
    WaitingPromptsTable,
    AddedMcpServersTable,
    AddedMcpServerAgentsTable,
    AddedMcpToolSettingsTable,
    AddedMcpSignInsTable,
    OneOffTasksTable,
  ],
  daos: [ProjectsDao, SessionDao, CatalogHydrationsDao],
)
class AppDatabase(super.e) extends _$AppDatabase {
  static const fileName = "sesori.db";
  static const currentSchemaVersion = 72;
  static const _readPoolSize = 4;

  @override
  int get schemaVersion => currentSchemaVersion;

  /// Never bind what a user wrote in a migration: if the database closes midway,
  /// the error still quotes the values, and it ends up in logs.
  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => await m.createAll(),
    onUpgrade: stepByStep(
      from1To2: (m, schema) async {
        await m.addColumn(schema.projectsTable, schema.projectsTable.baseBranch);
        await m.addColumn(schema.projectsTable, schema.projectsTable.worktreeCounter);
        await m.createTable(schema.sessionWorktreesTable);
      },
      from2To3: (m, schema) async {
        await customStatement("""
            CREATE TABLE sessions_table (
              session_id TEXT NOT NULL,
              project_id TEXT NOT NULL,
              worktree_path TEXT NULL,
              branch_name TEXT NULL,
              is_dedicated INTEGER NOT NULL CHECK (is_dedicated IN (0, 1)),
              archived_at INTEGER NULL,
              base_branch TEXT NULL,
              base_commit TEXT NULL,
              created_at INTEGER NOT NULL,
              PRIMARY KEY (session_id)
            ) WITHOUT ROWID
          """);

        await customStatement("""
            INSERT INTO sessions_table (
              session_id,
              project_id,
              worktree_path,
              branch_name,
              is_dedicated,
              archived_at,
              base_branch,
              base_commit,
              created_at
            )
            SELECT
              session_id,
              project_id,
              worktree_path,
              branch_name,
              1 AS is_dedicated,
              NULL AS archived_at,
              NULL AS base_branch,
              NULL AS base_commit,
              CAST(strftime('%s', 'now') AS INTEGER) * 1000 AS created_at
            FROM session_worktrees_table
          """);

        await customStatement("DROP TABLE session_worktrees_table");
      },
      from3To4: (m, schema) async {
        await m.createTable(schema.pullRequestsTable);
      },
      from4To5: (m, schema) async {
        // Seed placeholder projects before recreating the sessions table with
        // an FK. Existing orphan sessions must be preserved, not deleted.
        await m.database.customStatement(
          'INSERT OR IGNORE INTO projects_table '
          '(project_id, hidden, base_branch, worktree_counter) '
          'SELECT DISTINCT project_id, 0, NULL, 0 FROM sessions_table '
          'WHERE project_id NOT IN '
          '(SELECT project_id FROM projects_table)',
        );

        // Drift recreates the table to add the FK while preserving the
        // WITHOUT ROWID table shape.
        await m.alterTable(TableMigration(schema.sessionsTable));

        // Migrations run inside a transaction, so foreign_keys cannot be
        // toggled mid-flight. Validate the final graph explicitly instead.
        final violations = await m.database.customSelect('PRAGMA foreign_key_check').get();
        if (violations.isNotEmpty) {
          throw StateError(
            'Migration v4→v5 failed: ${violations.length} FK violations '
            'remain after orphan cleanup. Rows: '
            '${violations.map((row) => row.data).toList()}',
          );
        }
      },
      from5To6: (m, schema) async {
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.lastAgent);
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.lastAgentModel);
      },
      from6To7: (m, schema) async {
        // Unseen-changes tracking. All three columns are nullable and default
        // to NULL, which the unseen calculator treats as 0 — so every existing
        // session is baseline-"seen" (unseen = activity > max(userMessage,
        // seen) == 0 > 0 == false) until new activity arrives.
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.lastActivityAt);
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.lastSeenAt);
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.lastUserMessageAt);
      },
      from7To8: (m, schema) async {
        // Bridge-owned project metadata for derive-style plugins. Every project
        // id ever persisted has been the project's directory path, so `path`
        // backfills straight from it; `openedAt` is backfilled with the
        // migration wall-clock time (the best "recorded at" we have for rows
        // that predate the column).
        await m.alterTable(
          TableMigration(
            schema.projectsTable,
            newColumns: [
              schema.projectsTable.path,
              schema.projectsTable.displayName,
              schema.projectsTable.openedAt,
            ],
            columnTransformer: {
              schema.projectsTable.path: schema.projectsTable.projectId,
              schema.projectsTable.openedAt: Constant<int>(DateTime.now().millisecondsSinceEpoch),
            },
          ),
        );
        // Backfill every pre-existing session row to opencode — the only
        // plugin shipped before pluginId existed. This migration is the single
        // place the persistence layer is allowed to know opencode's id; the
        // column itself has no default and every insert stamps the active
        // plugin's id explicitly.
        await m.alterTable(
          TableMigration(
            schema.sessionsTable,
            newColumns: [schema.sessionsTable.pluginId],
            columnTransformer: {
              schema.sessionsTable.pluginId: const Constant<String>("opencode"),
            },
          ),
        );
      },
      from8To9: (m, schema) async {
        await m.alterTable(
          TableMigration(
            schema.projectsTable,
            newColumns: [
              schema.projectsTable.createdAt,
              schema.projectsTable.updatedAt,
            ],
            columnTransformer: {
              schema.projectsTable.createdAt: const CustomExpression<int>('opened_at'),
              schema.projectsTable.updatedAt: const CustomExpression<int>('opened_at'),
            },
          ),
        );
      },
      from9To10: (m, schema) async {
        // Bridge-owned title for derived-plugin sessions (their backends don't
        // persist renames). Existing rows have no bridge-known title.
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.title);
        // Tombstones stop backends without deletion from resurrecting sessions.
        await m.createTable(schema.deletedSessionsTable);
      },
      from10To11: (m, schema) async {
        await m.alterTable(
          TableMigration(
            schema.projectsTable,
            newColumns: [schema.projectsTable.projectionUpdatedAt],
            columnTransformer: {
              schema.projectsTable.projectionUpdatedAt: schema.projectsTable.updatedAt,
            },
          ),
        );

        final createdAt = schema.sessionsTable.createdAt;
        final updatedAt = FunctionCallExpression<int>("MAX", [
          coalesce([schema.sessionsTable.lastActivityAt, createdAt]),
          createdAt,
        ]);
        await m.alterTable(
          TableMigration(
            schema.sessionsTable,
            newColumns: [
              schema.sessionsTable.backendSessionId,
              schema.sessionsTable.parentSessionId,
              schema.sessionsTable.directory,
              schema.sessionsTable.updatedAt,
              schema.sessionsTable.projectionUpdatedAt,
              schema.sessionsTable.catalogTitle,
            ],
            columnTransformer: {
              schema.sessionsTable.backendSessionId: schema.sessionsTable.sessionId,
              schema.sessionsTable.directory: coalesce([
                schema.sessionsTable.worktreePath,
                const CustomExpression<String>(
                  "(SELECT path FROM projects_table WHERE project_id = sessions_table.project_id)",
                ),
              ]),
              schema.sessionsTable.updatedAt: updatedAt,
              schema.sessionsTable.projectionUpdatedAt: updatedAt,
            },
          ),
        );

        await m.alterTable(
          TableMigration(
            schema.deletedSessionsTable,
            newColumns: [schema.deletedSessionsTable.backendSessionId],
            columnTransformer: {
              schema.deletedSessionsTable.backendSessionId: const CustomExpression<String>("session_id"),
            },
          ),
        );

        await m.createTable(schema.catalogHydrationsTable);
        await m.createIndex(schema.idxProjectsPath);
        await m.createIndex(schema.idxProjectsUpdated);
        await m.createIndex(schema.idxSessionsPluginBackend);
        await m.createIndex(schema.idxSessionsRoots);
        await m.createIndex(schema.idxSessionsChildren);
        await m.createIndex(schema.idxSessionsArchive);

        final violations = await m.database.customSelect("PRAGMA foreign_key_check").get();
        if (violations.isNotEmpty) {
          throw StateError("Migration v10->v11 left foreign key violations: ${violations.map((row) => row.data)}");
        }
      },
      from11To12: (m, schema) async {
        await m.createTable(schema.sessionOptionsCacheTable);
      },
      from12To13: (m, schema) async {
        await m.addColumn(schema.projectsTable, schema.projectsTable.prCacheGithubLogin);
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.currentBranchName);
        await m.addColumn(
          schema.sessionsTable,
          schema.sessionsTable.currentGithubRepositoryIdentity,
        );

        // Pull-request rows are an ephemeral cache. The previous table has no
        // repository or authenticated-login evidence that can be backfilled
        // honestly, so rebuild it empty with the scoped key instead of exposing
        // ambiguous rows under the new contract.
        await customStatement("DROP TABLE pull_requests_table");
        await m.createTable(schema.pullRequestsTable);
        await m.createIndex(schema.idxPullRequestsScope);

        final violations = await m.database.customSelect("PRAGMA foreign_key_check").get();
        if (violations.isNotEmpty) {
          throw StateError("Migration v12->v13 left foreign key violations: ${violations.map((row) => row.data)}");
        }
      },
      from13To14: (m, schema) async {
        await m.createTable(schema.newSessionDefaultsTable);
      },
      from14To15: (m, schema) async {
        // The options cache stored the capture's completeness, which nothing
        // read back; a row whose stored value no longer named a known variant
        // could not be decoded and blocked discovery. Rebuild the table
        // without that column, copying every remaining column by name in SQL
        // so the migration never deserializes the removed value.
        await m.alterTable(TableMigration(schema.sessionOptionsCacheTable));
      },
      from15To16: (m, schema) async {
        await m.createTable(schema.acceptedPromptsTable);
      },
      from16To17: (m, schema) async {
        // Fast mode did not exist before v17, so false is the honest backfill.
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.fastMode);
        await m.addColumn(schema.newSessionDefaultsTable, schema.newSessionDefaultsTable.fastMode);
      },
      from17To18: (m, schema) async {
        await m.createTable(schema.sessionContinuations);
      },
      from18To19: (m, schema) async {
        // No session had an override before v19; null follows the bridge
        // YOLO setting, which is what every session did.
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.approvalOverride);
      },
      from19To20: (m, schema) async {
        // Issue #1834: older bridges saved discovered projects hidden, and
        // scans keep stored visibility. Show every hidden project except
        // temporary and home dot-directory folders, which scans hide by
        // default. The bridge cannot tell those rows from a user's Remove, so
        // a removed project reappears once and can be removed again.
        final hiddenRows = await customSelect("SELECT project_id, path FROM projects_table WHERE hidden = 1").get();
        for (final row in hiddenRows) {
          if (_keepHiddenInV20(projectPath: row.read<String>("path"))) continue;
          await customStatement("UPDATE projects_table SET hidden = 0 WHERE project_id = ?", [
            row.read<String>("project_id"),
          ]);
        }
      },
      from20To21: (m, schema) async {
        // Pull request tracking is gone. Dropping its cache table drops its
        // scope index too; no table references it. The rebuilds copy every
        // remaining column by name and leave out only the PR scope columns.
        // Drift runs each rebuild with foreign keys off, so dropping the old
        // tables cascades nothing; the check below proves the graph is whole.
        await customStatement("DROP TABLE pull_requests_table");
        await m.alterTable(TableMigration(schema.projectsTable));
        await m.alterTable(TableMigration(schema.sessionsTable));

        final violations = await m.database.customSelect("PRAGMA foreign_key_check").get();
        if (violations.isNotEmpty) {
          throw StateError("Migration v20->v21 left foreign key violations: ${violations.map((row) => row.data)}");
        }
      },
      from21To22: (m, schema) async {
        // Session pages order archived sessions by archived_at, so no query
        // reads the updated_at archive index any more.
        await customStatement("DROP INDEX idx_sessions_archive");
      },
      from22To23: (m, schema) async {
        // Projects are read by id, visibility and recency only, so no query
        // reads the path index any more.
        await customStatement("DROP INDEX idx_projects_path");
      },
      from23To24: (m, schema) async {
        // No session was pinned before v24, so false is the honest backfill.
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.pinned);
      },
      from24To25: (m, schema) async {
        await m.createTable(schema.sideChatExchanges);
        await m.createIndex(schema.idxSideChatExchangesSession);
      },
      from25To26: (m, schema) async {
        // No task existed before v26, so every session starts without one.
        await m.createTable(schema.scheduledTasks);
        await m.createIndex(schema.idxScheduledTasksNextDue);
        await m.createTable(schema.scheduledTaskRuns);
        await m.createIndex(schema.idxScheduledTaskRunsTask);
        await m.createIndex(schema.idxScheduledTaskRunsSession);
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.scheduledTaskId);
      },
      from26To27: (m, schema) async {
        // No session was forked before v27, so null is the honest backfill.
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.forkedFromSessionId);
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.forkedFromTitle);
        await m.createIndex(schema.idxSessionsForkedFrom);
      },
      from27To28: (m, schema) async {
        // No bridge recorded running turns before v28, so both start empty.
        await m.createTable(schema.sessionRunningTurns);
        await m.createTable(schema.sessionInterruptions);
      },
      from28To29: (m, schema) async {
        // A pin becomes a place in the pinned group. Each pin starts at its
        // session's displayed time, so the group keeps the newest-first order
        // it showed.
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.pinOrder);
        await customStatement(
          "UPDATE sessions_table "
          "SET pin_order = max(updated_at, coalesce(last_user_message_at, 0)) "
          "WHERE pinned = 1",
        );
        await m.dropColumn(schema.sessionsTable, "pinned");
      },
      from29To30: (m, schema) async {
        // Earlier failed runs never recorded what they tried to use, so they
        // keep no attempt.
        await m.addColumn(schema.scheduledTaskRuns, schema.scheduledTaskRuns.attemptJson);
      },
      from30To31: (m, schema) async {
        // No agent sent a page before v31, so the table starts empty.
        await m.createTable(schema.agentPages);
        await m.createIndex(schema.idxAgentPagesStatusRoot);
      },
      from31To32: (m, schema) async {
        // No agent set a wake-up before v32, so the table starts empty.
        await m.createTable(schema.sessionWakeUps);
        await m.createIndex(schema.idxSessionWakeUpsNextDue);
        await m.createIndex(schema.idxSessionWakeUpsSession);
      },
      from32To33: (m, schema) async {
        // New nullable columns: existing wake-ups run no command.
        await m.addColumn(schema.sessionWakeUps, schema.sessionWakeUps.command);
        await m.addColumn(schema.sessionWakeUps, schema.sessionWakeUps.commandApproval);
      },
      from33To34: (m, schema) async {
        // A new nullable column: existing tasks run no command.
        await m.addColumn(schema.scheduledTasks, schema.scheduledTasks.command);
      },
      from34To35: (m, schema) async {
        // No tool group stored a record before v35, so both tables start empty.
        await m.createTable(schema.sesoriToolSessionRecords);
        await m.createIndex(schema.idxSesoriToolSessionRecordsSession);
        await m.createTable(schema.sesoriToolRecords);
      },
      from35To36: (m, schema) async {
        // Nobody set Sesori up before v36, so both tables start empty.
        await m.createTable(schema.sesoriProfiles);
        await m.createTable(schema.sesoriAgents);
        await m.createIndex(schema.idxSesoriAgentsSession);
        await m.createIndex(schema.idxSesoriAgentsOneOrchestrator);
      },
      from36To37: (m, schema) async {
        // Nobody filed a question page or To-do before v37, so both tables start empty.
        await m.createTable(schema.sesoriQuestionPages);
        await m.createIndex(schema.idxSesoriQuestionPagesProfileStatus);
        await m.createTable(schema.sesoriTodos);
        await m.createIndex(schema.idxSesoriTodosProfileStatus);
      },
      from37To38: (m, schema) async {
        // Nobody had a duty before v38, so the table starts empty.
        await m.createTable(schema.sesoriDuties);
        await m.createIndex(schema.idxSesoriDutiesNextDue);
        await m.createIndex(schema.idxSesoriDutiesProfile);
      },
      from38To39: (m, schema) async {
        // No page was changed before v39, so every page starts at revision 0
        // with no update stamp. The withdrawn and rejected statuses need no
        // change, as the status is free text.
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.updatedAt);
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.revision);
      },
      from39To40: (m, schema) async {
        // Every To-do so far was filed without a summary, never updated, asked
        // about or withdrawn, so the new columns start null. The table is
        // rebuilt for its new checks; the withdrawn status needs no change, as
        // the status is free text.
        final todos = schema.sesoriTodos;
        await m.alterTable(
          TableMigration(
            todos,
            newColumns: [
              todos.summary,
              todos.updatedAt,
              todos.question,
              todos.askedAt,
              todos.questionRevision,
              todos.questionNotifiedAt,
              todos.answeredAt,
              todos.reply,
              todos.withdrawReason,
            ],
          ),
        );
      },
      from40To41: (m, schema) async {
        // Every agent so far was sent its opening notice or lost it to a
        // restart, which nothing recorded, so none waits for one.
        await m.addColumn(schema.sesoriAgents, schema.sesoriAgents.pendingOpeningNotice);
      },
      from41To42: (m, schema) async {
        // Sesori already relabelled its duties to categories, so each label
        // carries over as the category, and a duty without one stays without.
        // Every duty starts with no project.
        await m.renameColumn(schema.sesoriDuties, "label", schema.sesoriDuties.category);
        await m.addColumn(schema.sesoriDuties, schema.sesoriDuties.projectsJson);
      },
      from42To43: (m, schema) async {
        // No agent was retired before this version, so every row stays on the
        // roster.
        await m.addColumn(schema.sesoriAgents, schema.sesoriAgents.retiredAt);
      },
      from43To44: (m, schema) async {
        // The bridge filed no page of its own before this version.
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.actionJson);
      },
      from44To45: (m, schema) async {
        // Folder-less OpenCode calls used to open the server's working
        // directory, which OpenCode then listed as a project: the user's home,
        // or "/" when the desktop app started it. Drop those rows only when
        // nothing uses them: no session, scheduled task or duty (duties keep
        // project folders), so someone who works in their home keeps it.
        final unused = await customSelect(
          "SELECT project_id, path FROM projects_table p "
          "WHERE NOT EXISTS (SELECT 1 FROM sessions_table s WHERE s.project_id = p.project_id) "
          "AND NOT EXISTS (SELECT 1 FROM scheduled_tasks t WHERE t.project_id = p.project_id) "
          "AND NOT EXISTS (SELECT 1 FROM sesori_duties d, json_each(d.projects_json) j "
          "WHERE j.value IN (p.project_id, p.path))",
        ).get();
        final userHomeDirectory = resolveUserHomeDirectory(environment: Platform.environment);
        final strayDirectories = {
          normalizeProjectDirectory(directory: "/"),
          if (userHomeDirectory != null) normalizeProjectDirectory(directory: userHomeDirectory),
        };
        for (final row in unused) {
          if (!strayDirectories.contains(normalizeProjectDirectory(directory: row.read<String>("path")))) continue;
          await customStatement("DELETE FROM projects_table WHERE project_id = ?", [row.read<String>("project_id")]);
        }
      },
      from45To46: (m, schema) async {
        // Only pause_self could pause an agent before this version, so every
        // paused agent paused itself.
        await m.addColumn(schema.sesoriAgents, schema.sesoriAgents.pausedBy);
        await customStatement("UPDATE sesori_agents SET paused_by = 'self' WHERE paused_at IS NOT NULL");
      },
      from46To47: (m, schema) async {
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.mcpServerKey);
      },
      from47To48: (m, schema) async {
        // No agent worktree was recorded before v48, so the table starts empty.
        await m.createTable(schema.sesoriAgentWorktrees);
        await m.createIndex(schema.idxSesoriAgentWorktreesPath);
        await m.createIndex(schema.idxSesoriAgentWorktreesAgent);
      },
      from48To49: (m, schema) async {
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.issueReport);
      },
      from49To50: (m, schema) async {
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.notification);
      },
      from50To51: (m, schema) async {
        // No account existed before v51, so every session and default stays on
        // the computer's login (null).
        await m.createTable(schema.harnessAccounts);
        await m.addColumn(schema.sessionsTable, schema.sessionsTable.accountId);
        await m.addColumn(schema.newSessionDefaultsTable, schema.newSessionDefaultsTable.accountId);
      },
      from51To52: (m, schema) async {
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.approval);
      },
      from52To53: (m, schema) async {
        // No display name was kept before v53, so older sign-in To-dos show the server's key.
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.mcpServerName);
      },
      from53To54: (m, schema) async {
        // Profiles from before v54 keep their orchestrator on the computer's own login.
        await m.addColumn(schema.sesoriProfiles, schema.sesoriProfiles.orchestratorAccountId);
      },
      from54To55: (m, schema) async {
        await m.createTable(schema.persistentSecrets);
      },
      from55To56: (m, schema) async {
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.readAt);
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.snoozedUntil);
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.readAt);
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.snoozedUntil);
        // Everything filed before v56 reads as read, so the unread badge does not flood on upgrade. Open
        // approvals stay unread: nothing marks them read, and the badge counted them before.
        final now = DateTime.now().millisecondsSinceEpoch;
        await customStatement("UPDATE sesori_question_pages SET read_at = ?", [now]);
        await customStatement("UPDATE sesori_todos SET read_at = ? WHERE approval IS NULL", [now]);
      },
      from56To57: (m, schema) async {
        // Every agent so far is on its first session as far as anyone knows.
        await m.addColumn(schema.sesoriAgents, schema.sesoriAgents.sessionNumber);
      },
      from57To58: (m, schema) async {
        // No duty has a secret yet.
        await m.addColumn(schema.sesoriDuties, schema.sesoriDuties.secretId);
        await m.addColumn(schema.sesoriDuties, schema.sesoriDuties.secretTodoId);
        await m.addColumn(schema.sesoriDuties, schema.sesoriDuties.secretDenied);
      },
      from58To59: (m, schema) async {
        // No page filed before v59 is one of the first run's one-tap pages.
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.opening);
      },
      from59To60: (m, schema) async {
        await m.createTable(schema.waitingPrompts);
      },
      from60To61: (m, schema) async {
        // Sesori was told about no unreachable agent before v61.
        await m.addColumn(schema.sesoriAgents, schema.sesoriAgents.unreachableToldAt);
      },
      from61To62: (m, schema) async {
        // Every read known before v62: the current one, and a page's first opening.
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.lastReadAt);
        await customStatement("UPDATE sesori_question_pages SET last_read_at = COALESCE(read_at, opened_at)");
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.lastReadAt);
        await customStatement("UPDATE sesori_todos SET last_read_at = read_at");
      },
      from62To63: (m, schema) async {
        await m.addColumn(schema.persistentSecrets, schema.persistentSecrets.note);
      },
      from63To64: (m, schema) async {
        // Every item settled before v64 counts as handled, so both stay null.
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.handedOverAt);
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.result);
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.handedOverAt);
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.result);
      },
      from64To65: (m, schema) async {
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.sentParts);
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.refineNote);
      },
      from65To66: (m, schema) async {
        await m.createTable(schema.addedMcpServers);
        await m.createTable(schema.addedMcpServerAgents);
        await m.createTable(schema.addedMcpToolSettings);
        await m.createIndex(schema.idxAddedMcpServersName);
        await m.createIndex(schema.idxAddedMcpServerAgentsAgent);
      },
      from66To67: (m, schema) async {
        await m.addColumn(schema.addedMcpServers, schema.addedMcpServers.purpose);
      },
      from67To68: (m, schema) async {
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.returnedAt);
        await m.addColumn(schema.sesoriQuestionPages, schema.sesoriQuestionPages.announcedAt);
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.returnedAt);
        await m.addColumn(schema.sesoriTodos, schema.sesoriTodos.announcedAt);
      },
      from68To69: (m, schema) async {
        // Every secret keeps its permission, without times or former names.
        await m.addColumn(schema.persistentSecrets, schema.persistentSecrets.timePermissionsJson);
        await m.addColumn(schema.persistentSecrets, schema.persistentSecrets.formerNames);
      },
      from69To70: (m, schema) async {
        await m.createTable(schema.addedMcpSignIns);
      },
      // Becomes 71 to 72 when this is rebased onto #3982, which also takes 71
      // and merges first.
      from70To71: (m, schema) async {
        await m.createTable(schema.oneOffTasks);
      },
      from71To72: (m, schema) async {
        await m.createTable(schema.sessionStoppedCommands);
      },
    ),
    beforeOpen: (details) async {
      await customStatement("PRAGMA foreign_keys = ON");
    },
  );

  /// Frozen copy of the v1.9.1 scan rule, so this migration keeps its meaning
  /// when the scan rule changes later.
  static bool _keepHiddenInV20({required String projectPath}) {
    final projectDirectory = normalizeProjectDirectory(directory: projectPath);
    final temporaryDirectory = normalizeProjectDirectory(directory: Directory.systemTemp.path);
    for (final directory in ["/tmp", "/private/tmp", temporaryDirectory]) {
      if (path.equals(directory, projectDirectory) || path.isWithin(directory, projectDirectory)) return true;
    }
    final userHomeDirectory = resolveUserHomeDirectory(environment: Platform.environment);
    if (userHomeDirectory == null) return false;
    final homeDirectory = normalizeProjectDirectory(directory: userHomeDirectory);
    if (!path.isWithin(homeDirectory, projectDirectory)) return false;
    return path.split(path.relative(projectDirectory, from: homeDirectory)).first.startsWith(".");
  }

  static AppDatabase create({required String dataDirectory}) {
    final directory = createHardenedDirectory(directoryPath: dataDirectory);
    return openFile(
      file: createHardenedFile(filePath: path.join(directory.path, fileName)),
    );
  }

  static AppDatabase openFile({required File file}) {
    return AppDatabase(
      NativeDatabase.createInBackground(
        file,
        setup: (database) => database.execute("PRAGMA journal_mode = WAL"),
        readPool: _readPoolSize,
      ).interceptWith(DatabaseErrorInterceptor()),
    );
  }
}
