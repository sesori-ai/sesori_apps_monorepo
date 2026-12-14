import "package:sesori_bridge/src/api/database/tables/projects_table.dart";
import "package:sesori_bridge/src/api/database/tables/session_table.dart";
import "package:sesori_bridge/src/repositories/mappers/project_catalog_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/session_catalog_mapper.dart";
import "package:sesori_bridge/src/repositories/mappers/stored_session_mapper.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("ProjectCatalogMapper maps durable summary fields", () {
    const mapper = ProjectCatalogMapper();
    const base = ProjectDto(
      projectId: "project-1",
      path: "/projects/repository",
      displayName: null,
      createdAt: 10,
      updatedAt: 20,
      projectionUpdatedAt: 20,
      baseBranch: null,
    );

    expect(
      mapper.mapSummary(
        row: base,
        hasUnseenChanges: true,
        directoryMissing: true,
        kind: ProjectKind.scratch,
        sessionCount: 4,
      ),
      const ProjectSummary(
        id: "project-1",
        name: "repository",
        path: "/projects/repository",
        time: ProjectTime(created: 10, updated: 20),
        hasUnseenChanges: true,
        directoryMissing: true,
        kind: ProjectKind.scratch,
        sessionCount: 4,
      ),
    );
    expect(
      mapper
          .mapSummary(
            row: base.copyWith(displayName: "Renamed"),
            hasUnseenChanges: false,
            directoryMissing: false,
            kind: ProjectKind.folder,
            sessionCount: 0,
          )
          .name,
      "Renamed",
    );
  });

  test("ProjectCatalogMapper maps selected-project capabilities", () {
    const mapper = ProjectCatalogMapper();
    const base = ProjectDto(
      projectId: "project-1",
      path: "/projects/repository",
      displayName: null,
      createdAt: 10,
      updatedAt: 20,
      projectionUpdatedAt: 20,
      baseBranch: null,
    );

    expect(
      mapper
          .mapProject(
            row: base,
            hasUnseenChanges: false,
            directoryMissing: false,
            supportsDedicatedWorktrees: true,
          )
          .name,
      "repository",
    );
  });

  test("SessionCatalogMapper maps stable identity and projection metadata", () {
    const mapper = SessionCatalogMapper();
    const row = SessionDto(
      accountId: null,
      fastMode: false,
      sessionId: "sesori-id",
      backendSessionId: "backend-id",
      projectId: "project-1",
      parentSessionId: "parent-id",
      directory: "/projects/one",
      worktreePath: "/worktrees/one",
      branchName: "feature",
      isDedicated: true,
      archivedAt: null,
      baseBranch: "main",
      baseCommit: "abc",
      lastAgent: "build",
      lastAgentModel: AgentModel(providerID: "anthropic", modelID: "claude", variant: null),
      createdAt: 10,
      updatedAt: 20,
      projectionUpdatedAt: 20,
      lastActivityAt: 20,
      lastSeenAt: 15,
      lastUserMessageAt: 12,
      pluginId: "codex",
      title: null,
      catalogTitle: "Observed title",
      approvalOverride: null,
      pinOrder: null,
      forkedFromSessionId: null,
      forkedFromTitle: null,
      scheduledTaskId: null,
    );

    final session = mapper.map(row: row, unseen: true);

    expect(session.id, "sesori-id");
    expect(session.pluginId, "codex");
    expect(session.parentID, "parent-id");
    expect(session.title, "Observed title");
    expect(session.promptDefaults?.agent, "build");
    expect(session.branchName, "feature");
    expect(session.hasWorktree, isTrue);
    expect(session.unseen, isTrue);
    expect(session.lastUserActivityAt, 12);

    // A session in the project folder, a "No project" session and a detached
    // worktree store no branch, so none is reported, whatever branch was last
    // seen live.
    expect(mapper.map(row: row.copyWith(branchName: null), unseen: true).branchName, isNull);
  });

  test("SessionCatalogMapper reports live activity newer than the backend's updated time", () {
    const mapper = SessionCatalogMapper();
    const base = SessionDto(
      accountId: null,
      fastMode: false,
      sessionId: "sesori-id",
      backendSessionId: "backend-id",
      projectId: "project-1",
      parentSessionId: null,
      directory: "/projects/one",
      worktreePath: null,
      branchName: null,
      isDedicated: false,
      archivedAt: null,
      baseBranch: null,
      baseCommit: null,
      lastAgent: null,
      lastAgentModel: null,
      createdAt: 10,
      updatedAt: 20,
      projectionUpdatedAt: 20,
      lastActivityAt: null,
      lastSeenAt: null,
      lastUserMessageAt: null,
      pluginId: "claude",
      title: null,
      catalogTitle: null,
      approvalOverride: null,
      pinOrder: null,
      forkedFromSessionId: null,
      forkedFromTitle: null,
      scheduledTaskId: null,
    );

    Session mapped(SessionDto row) => mapper.map(row: row, unseen: false);

    // A plugin that never emits an activity-bearing `session.updated` leaves
    // `updated_at` at the last imported transcript time; the live user-message
    // marker is what keeps the session's recency honest.
    expect(mapped(base).time?.updated, 20);
    expect(mapped(base.copyWith(lastUserMessageAt: 70)).time?.updated, 70);

    // The backend's own time still wins when it is the newest one known.
    expect(mapped(base.copyWith(lastUserMessageAt: 8)).time?.updated, 20);

    // "Mark as Unread" synthesizes `last_activity_at` from the current clock to
    // satisfy the unseen formula, so it must never reach the displayed time.
    expect(mapped(base.copyWith(lastActivityAt: 9999)).time?.updated, 20);
  });

  test("StoredSessionMapper projects the fields repository consumers need", () {
    const row = SessionDto(
      accountId: null,
      fastMode: false,
      sessionId: "sesori-id",
      backendSessionId: "backend-id",
      projectId: "project-1",
      parentSessionId: "parent-id",
      directory: "/projects/one",
      worktreePath: "/worktrees/one",
      branchName: "feature",
      isDedicated: true,
      archivedAt: 30,
      baseBranch: "main",
      baseCommit: "abc",
      lastAgent: "build",
      lastAgentModel: AgentModel(providerID: "anthropic", modelID: "claude", variant: "high"),
      createdAt: 10,
      updatedAt: 20,
      projectionUpdatedAt: 21,
      lastActivityAt: 22,
      lastSeenAt: 23,
      lastUserMessageAt: 24,
      pluginId: "codex",
      title: "Override",
      catalogTitle: "Observed",
      approvalOverride: null,
      pinOrder: null,
      forkedFromSessionId: null,
      forkedFromTitle: null,
      scheduledTaskId: null,
    );

    final stored = row.toStoredSession();

    expect(stored.id, row.sessionId);
    expect(stored.backendSessionId, row.backendSessionId);
    expect(stored.pluginId, row.pluginId);
    expect(stored.projectId, row.projectId);
    expect(stored.directory, row.directory);
    expect(stored.worktreePath, row.worktreePath);
    expect(stored.branchName, row.branchName);
    expect(stored.isDedicated, row.isDedicated);
    expect(stored.archivedAt, row.archivedAt);
    expect(stored.baseBranch, row.baseBranch);
    expect(stored.baseCommit, row.baseCommit);
  });
}
