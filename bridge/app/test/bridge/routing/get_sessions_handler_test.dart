import "dart:convert";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/tables/session_table.dart";
import "package:sesori_bridge/src/repositories/hidden_session_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/routing/get_sessions_handler.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/session_continuation_test_support.dart";
import "../../helpers/test_database.dart";
import "routing_test_helpers.dart";

void main() {
  group("GetSessionsHandler", () {
    late FakeBridgePlugin plugin;
    late FakeSessionDao sessionDao;
    late FakeSessionRepository sessionRepository;
    late AppDatabase db;
    late GetSessionsHandler handler;
    late HiddenSessionRepository hidden;

    setUp(() {
      hidden = HiddenSessionRepository();
      plugin = FakeBridgePlugin();
      sessionDao = FakeSessionDao();
      db = createTestDatabase();
      sessionRepository = FakeSessionRepository(
        plugin: plugin,
        sessionDao: sessionDao,
        persistenceDatabase: db,
      );
      handler = GetSessionsHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionRepository: sessionRepository,
        hidden: hidden,
      );
    });

    tearDown(() async {
      await plugin.close();
      await db.close();
    });

    test("canHandle POST /sessions", () {
      expect(handler.canHandle(makeRequest("POST", "/sessions")), isTrue);
    });

    test("does not handle GET /sessions", () {
      expect(handler.canHandle(makeRequest("GET", "/sessions")), isFalse);
    });

    test("does not handle GET /session/:id/message", () {
      expect(handler.canHandle(makeRequest("GET", "/session/abc/message")), isFalse);
    });

    test("throws 400 when projectId is empty", () async {
      await expectLater(
        () => handler.handle(
          request: makeRequest("POST", "/sessions"),
          body: const SessionListRequest(projectId: "", start: null, limit: null),
        ),
        throwsA(isA<RelayResponse>().having((r) => r.status, "status", equals(400))),
      );
    });

    test("returns 404 for an unknown project without creating state or calling the plugin", () async {
      final realRepository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final realHandler = GetSessionsHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionRepository: realRepository,
        hidden: HiddenSessionRepository(),
      );

      final response = await realHandler.routeForTest(
        makeRequest(
          "POST",
          "/sessions",
          body: jsonEncode(const SessionListRequest(projectId: "/unknown", start: null, limit: null).toJson()),
        ),
      );

      expect(response.status, equals(404));
      expect(await db.projectsDao.getProject(projectId: "/unknown"), isNull);
      expect(plugin.lastGetSessionsWorktree, isNull);
    });

    test("forwards projectId to plugin.getSessions", () async {
      await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/home/user/proj", start: null, limit: null),
      );
      expect(plugin.lastGetSessionsWorktree, equals("/home/user/proj"));
    });

    test("forwards start and limit from body as ints", () async {
      await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: 5, limit: 20),
      );
      expect(sessionRepository.lastGetSessionsArgs, equals((projectId: "/tmp", start: 5, limit: 20)));
    });

    test("persists the project and sessions after a successful repository fetch", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "project-1",
          directory: "/tmp/project-1",
          parentID: null,
          title: "one",
          time: PluginSessionTime(created: 1, updated: 1, archived: null),
        ),
        const PluginSession(
          id: "s2",
          projectID: "project-1",
          directory: "/tmp/project-1",
          parentID: null,
          title: "two",
          time: PluginSessionTime(created: 2, updated: 2, archived: null),
        ),
        const PluginSession(
          id: "s3",
          projectID: "project-1",
          directory: "/tmp/project-1",
          parentID: null,
          title: "three",
          time: PluginSessionTime(created: 3, updated: 3, archived: null),
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "project-1", start: 2, limit: 3),
      );

      final projects = await db.select(db.projectsTable).get();
      expect(projects, hasLength(1));
      expect(projects.single.projectId, equals("project-1"));
      expect(sessionRepository.getSessionsCallCount, equals(1));
      expect(sessionRepository.lastGetSessionsArgs, equals((projectId: "project-1", start: 2, limit: 3)));
      expect(result.items.map((session) => session.id), equals(["s1", "s2", "s3"]));
    });

    test("leaves out the sessions the bridge runs for itself", () async {
      plugin.sessionsResult = [
        for (final id in ["s1", "hidden"])
          PluginSession(
            id: id,
            projectID: "project-1",
            directory: "/tmp/project-1",
            parentID: null,
            title: id,
            time: const PluginSessionTime(created: 1, updated: 1, archived: null),
          ),
      ];
      hidden.hide(sessionId: "hidden");

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "project-1", start: null, limit: null),
      );

      expect(result.items.map((session) => session.id), equals(["s1"]));
    });

    test("does not swallow mandatory session publication failure", () async {
      final failure = StateError("session publication failed");
      sessionRepository.publicationError = failure;

      await expectLater(
        () => handler.handle(
          request: makeRequest("POST", "/sessions"),
          body: const SessionListRequest(projectId: "project-1", start: null, limit: null),
        ),
        throwsA(same(failure)),
      );
      expect(plugin.lastGetSessionsWorktree, "project-1");
    });

    test("persists sessions after successful fetch", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "project-1",
          directory: "/tmp/project-1",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 10, updated: 10, archived: null),
        ),
        const PluginSession(
          id: "s2",
          projectID: "project-1",
          directory: "/tmp/project-1",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 11, updated: 11, archived: null),
        ),
        const PluginSession(
          id: "s3",
          projectID: "project-1",
          directory: "/tmp/project-1",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 12, updated: 12, archived: null),
        ),
      ];

      await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "project-1", start: null, limit: null),
      );

      final rows = await db.select(db.sessionTable).get();
      expect(rows.map((row) => row.sessionId).toList()..sort(), equals(["s1", "s2", "s3"]));
    });

    test("start and limit are null when absent from body", () async {
      await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );
      expect(sessionRepository.lastGetSessionsArgs, equals((projectId: "/tmp", start: null, limit: null)));
    });

    test("returns typed SessionListResponse", () async {
      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );
      expect(result, isA<SessionListResponse>());
    });

    test("maps PluginSession id, projectID, directory, and title", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: "My session",
          time: null,
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      final session = result.items.first;
      expect(session.id, equals("s1"));
      expect(session.projectID, equals("p1"));
      expect(session.directory, equals("/tmp"));
      expect(session.title, equals("My session"));
    });

    test("maps PluginSessionTime when present", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: null),
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      final time = result.items.first.time;
      expect(time?.created, equals(100));
      expect(time?.updated, equals(200));
      expect(time?.archived, isNull);
    });

    test("time is null when absent", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: null,
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      final session = result.items.first;
      expect(session.time, isNull);
    });

    test("overrides time.archived with DB archivedAt when present", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: 300),
        ),
      ];

      sessionDao.setSession(
        const SessionDto(
          accountId: null,
          fastMode: false,
          pluginId: "opencode",
          sessionId: "s1",
          backendSessionId: "s1",
          projectId: "p1",
          parentSessionId: null,
          directory: "/tmp",
          worktreePath: null,
          branchName: null,
          isDedicated: false,
          archivedAt: 999,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          createdAt: 100,
          updatedAt: 200,
          projectionUpdatedAt: 200,
          lastActivityAt: null,
          lastSeenAt: null,
          lastUserMessageAt: null,
          title: null,
          catalogTitle: null,
          approvalOverride: null,
          pinOrder: null,
          forkedFromSessionId: null,
          forkedFromTitle: null,
          scheduledTaskId: null,
        ),
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      final time = result.items.first.time;
      expect(time?.created, equals(100));
      expect(time?.updated, equals(200));
      expect(time?.archived, equals(999));
    });

    test("keeps plugin time.archived when no DB record exists", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: 300),
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      final time = result.items.first.time;
      expect(time?.created, equals(100));
      expect(time?.updated, equals(200));
      expect(time?.archived, equals(300));
    });

    test("sets time.archived to null when DB has null archivedAt", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: 300),
        ),
      ];

      sessionDao.setSession(
        const SessionDto(
          accountId: null,
          fastMode: false,
          pluginId: "opencode",
          sessionId: "s1",
          backendSessionId: "s1",
          projectId: "p1",
          parentSessionId: null,
          directory: "/tmp",
          worktreePath: null,
          branchName: null,
          isDedicated: false,
          archivedAt: null,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          createdAt: 100,
          updatedAt: 200,
          projectionUpdatedAt: 200,
          lastActivityAt: null,
          lastSeenAt: null,
          lastUserMessageAt: null,
          title: null,
          catalogTitle: null,
          approvalOverride: null,
          pinOrder: null,
          forkedFromSessionId: null,
          forkedFromTitle: null,
          scheduledTaskId: null,
        ),
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      final time = result.items.first.time;
      expect(time?.created, equals(100));
      expect(time?.updated, equals(200));
      expect(time?.archived, isNull);
    });

    test("handles multiple sessions with mixed DB/plugin archive status", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: 300),
        ),
        const PluginSession(
          id: "s2",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: 400),
        ),
        const PluginSession(
          id: "s3",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: 500),
        ),
      ];

      sessionDao.setSession(
        const SessionDto(
          accountId: null,
          fastMode: false,
          pluginId: "opencode",
          sessionId: "s1",
          backendSessionId: "s1",
          projectId: "p1",
          parentSessionId: null,
          directory: "/tmp",
          worktreePath: null,
          branchName: null,
          isDedicated: false,
          archivedAt: 999,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          createdAt: 100,
          updatedAt: 200,
          projectionUpdatedAt: 200,
          lastActivityAt: null,
          lastSeenAt: null,
          lastUserMessageAt: null,
          title: null,
          catalogTitle: null,
          approvalOverride: null,
          pinOrder: null,
          forkedFromSessionId: null,
          forkedFromTitle: null,
          scheduledTaskId: null,
        ),
      );
      sessionDao.setSession(
        const SessionDto(
          accountId: null,
          fastMode: false,
          pluginId: "opencode",
          sessionId: "s2",
          backendSessionId: "s2",
          projectId: "p1",
          parentSessionId: null,
          directory: "/tmp",
          worktreePath: null,
          branchName: null,
          isDedicated: false,
          archivedAt: null,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          createdAt: 100,
          updatedAt: 200,
          projectionUpdatedAt: 200,
          lastActivityAt: null,
          lastSeenAt: null,
          lastUserMessageAt: null,
          title: null,
          catalogTitle: null,
          approvalOverride: null,
          pinOrder: null,
          forkedFromSessionId: null,
          forkedFromTitle: null,
          scheduledTaskId: null,
        ),
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      expect(result.items.length, equals(3));
      expect(result.items[0].time?.archived, equals(999));
      expect(result.items[1].time?.archived, isNull);
      expect(result.items[2].time?.archived, equals(500));
    });

    test("hasWorktree is true when DB record has worktreePath", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: null),
        ),
      ];

      sessionDao.setSession(
        const SessionDto(
          accountId: null,
          fastMode: false,
          pluginId: "opencode",
          sessionId: "s1",
          backendSessionId: "s1",
          projectId: "p1",
          parentSessionId: null,
          directory: "/repo/.worktrees/session-001",
          worktreePath: "/repo/.worktrees/session-001",
          branchName: "session-001",
          isDedicated: true,
          archivedAt: null,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          createdAt: 100,
          updatedAt: 200,
          projectionUpdatedAt: 200,
          lastActivityAt: null,
          lastSeenAt: null,
          lastUserMessageAt: null,
          title: null,
          catalogTitle: null,
          approvalOverride: null,
          pinOrder: null,
          forkedFromSessionId: null,
          forkedFromTitle: null,
          scheduledTaskId: null,
        ),
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      expect(result.items.first.hasWorktree, isTrue);
    });

    test("hasWorktree is false when DB record has null worktreePath", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: PluginSessionTime(created: 100, updated: 200, archived: null),
        ),
      ];

      sessionDao.setSession(
        const SessionDto(
          accountId: null,
          fastMode: false,
          pluginId: "opencode",
          sessionId: "s1",
          backendSessionId: "s1",
          projectId: "p1",
          parentSessionId: null,
          directory: "/tmp",
          worktreePath: null,
          branchName: null,
          isDedicated: false,
          archivedAt: null,
          baseBranch: null,
          baseCommit: null,
          lastAgent: null,
          lastAgentModel: null,
          createdAt: 100,
          updatedAt: 200,
          projectionUpdatedAt: 200,
          lastActivityAt: null,
          lastSeenAt: null,
          lastUserMessageAt: null,
          title: null,
          catalogTitle: null,
          approvalOverride: null,
          pinOrder: null,
          forkedFromSessionId: null,
          forkedFromTitle: null,
          scheduledTaskId: null,
        ),
      );

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      expect(result.items.first.hasWorktree, isFalse);
    });

    test("hasWorktree is false when no DB record exists", () async {
      plugin.sessionsResult = [
        const PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: null,
          time: null,
        ),
      ];

      final result = await handler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "/tmp", start: null, limit: null),
      );

      expect(result.items.first.hasWorktree, isFalse);
    });

    test("reads catalog fields while preserving stored worktree metadata", () async {
      final realRepository = singlePluginSessionRepository(
        plugin: plugin,
        sessionDao: db.sessionDao,
        projectsDao: db.projectsDao,
        unseenCalculator: const SessionUnseenCalculator(),
      );
      final realHandler = GetSessionsHandler(
        sessionViews: const PassThroughSessionViews(),
        sessionRepository: realRepository,
        hidden: HiddenSessionRepository(),
      );
      await db.projectsDao.insertProjectsIfMissing(projectIds: ["p1"]);
      await db.sessionDao.insertSession(
        fastMode: false,
        pluginId: "fake",
        sessionId: "s1",
        backendSessionId: "s1",
        projectId: "p1",
        isDedicated: true,
        createdAt: 10,
        worktreePath: "/tmp/worktree",
        baseBranch: null,
        baseCommit: null,

        lastAgent: null,
        lastAgentModel: null,
      );
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp/project",
          parentID: null,
          title: "replacement payload",
          time: PluginSessionTime(created: 100, updated: 200, archived: null),
        ),
      ];
      await db.sessionDao.updateObservedSessionProjection(
        sessionId: "s1",
        directory: "/tmp/project",
        catalogTitle: "replacement payload",
        updateCatalogTitle: true,
        updatedAt: 200,
        projectionUpdatedAt: 200,
      );

      final result = await realHandler.handle(
        request: makeRequest("POST", "/sessions"),
        body: const SessionListRequest(projectId: "p1", start: null, limit: null),
      );

      expect(result.items, hasLength(1));
      expect(result.items.single.title, equals("replacement payload"));
      expect(result.items.single.time?.created, 10);
      expect(result.items.single.time?.updated, 200);
      expect(result.items.single.hasWorktree, isTrue);
      final stored = await db.sessionDao.getSession(sessionId: "s1");
      expect(stored?.pluginId, "fake");
      expect(stored?.backendSessionId, "s1");
      expect(stored?.directory, "/tmp/project");
      expect(stored?.catalogTitle, "replacement payload");
      expect(stored?.createdAt, 10);
      expect(stored?.updatedAt, 200);
      expect(stored?.projectionUpdatedAt, 200);
      expect(stored?.worktreePath, "/tmp/worktree");
      expect(stored?.isDedicated, isTrue);
      expect(plugin.lastGetSessionsWorktree, isNull);
    });

    test("answers waitForPrData from released apps at once", () async {
      plugin.sessionsResult = const [
        PluginSession(
          id: "s1",
          projectID: "p1",
          directory: "/tmp",
          parentID: null,
          title: "session one",
          time: null,
        ),
      ];

      // Apps up to v1.9.1 send waitForPrData: true on pull-to-refresh.
      final response = await handler
          .routeForTest(
            makeRequest(
              "POST",
              "/sessions",
              body: jsonEncode({"projectId": "p1", "start": null, "limit": null, "waitForPrData": true}),
            ),
          )
          .timeout(const Duration(seconds: 1));

      expect(response.status, equals(200));
      final items = SessionListResponse.fromJson(jsonDecodeMap(response.body ?? fail("missing body"))).items;
      expect(items.single.id, equals("s1"));
    });
  });
}
