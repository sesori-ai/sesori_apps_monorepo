import "dart:async";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/repositories/sesori_profile_repository.dart";
import "package:sesori_bridge/src/repositories/session_unseen_calculator.dart";
import "package:sesori_bridge/src/routing/get_sesori_handler.dart";
import "package:sesori_bridge/src/routing/post_sesori_setup_handler.dart";
import "package:sesori_bridge/src/runtime/plugin_runtime.dart";
import "package:sesori_bridge/src/services/sesori_setup_service.dart";
import "package:sesori_bridge/src/services/session_creation_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/plugin_lifecycle_test_support.dart";
import "../../helpers/plugin_runtime_test_support.dart";
import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";
import "../routing/routing_test_helpers.dart";

void main() {
  late AppDatabase db;
  late TestPluginRuntime runtime;
  late SesoriProfileRepository profiles;
  late SesoriAgentRepository agents;
  late _SessionCreation creation;
  late _Notices notices;
  late SesoriSetupService service;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final plugin = FakeBridgePlugin();
    final lifecycle = await createSinglePluginLifecycleService(plugin: plugin);
    runtime = runtimeForLifecycleService(service: lifecycle) as TestPluginRuntime;
    runtime.sesoriToolsPluginIds.add(plugin.id);
    final sessions = singlePluginSessionRepository(
      plugin: plugin,
      sessionDao: db.sessionDao,
      projectsDao: db.projectsDao,
      unseenCalculator: const SessionUnseenCalculator(),
      runtime: runtime,
    );
    profiles = await loadTestSesoriProfiles(database: db);
    agents = await loadTestSesoriAgents(database: db);
    creation = _SessionCreation(db: db, profiles: profiles);
    notices = _Notices();
    service = SesoriSetupService(
      profiles: profiles,
      agents: agents,
      sessions: sessions,
      sessionCreation: creation,
      notices: notices,
      plugins: lifecycle,
    );
  });

  group("SesoriSetupService", () {
    test("before setup, lists no profile and the harnesses that serve Sesori's tools", () async {
      expect(
        await service.state(),
        const SesoriState(
          profiles: [],
          eligibleHarnesses: [SesoriEligibleHarness(pluginId: "fake", name: "fake", available: true)],
        ),
      );

      runtime.sesoriToolsPluginIds.clear();
      expect((await service.state()).eligibleHarnesses, isEmpty);
    });

    test("writes the profile first, then registers the orchestrator in YOLO and sends the brief", () async {
      await service.setUp(profileName: "  Work ", pluginId: "fake");

      expect(creation.sawProfileFirst, isTrue);
      final orchestrator = await agents.agentForSession(sessionId: "orchestrator");
      expect(orchestrator?.role, SesoriAgentRole.orchestrator);
      expect(orchestrator?.pluginId, "fake");
      expect(agents.isPivotSession(sessionId: "orchestrator"), isTrue);
      expect((await db.sessionDao.getSession(sessionId: "orchestrator"))?.approvalOverride, SessionApprovalMode.yolo);

      final (:sessionId, :notice, :timing) = notices.delivered.single;
      expect(sessionId, "orchestrator");
      expect(timing, SessionNoticeTiming.afterTurn);
      expect(notice.summary, "Sesori now runs on fake");
      expect(notice.detail, const SesoriNotice.harnessSet(pluginId: "fake", harnessName: "fake"));

      final [profile] = (await service.state()).profiles;
      expect(profile.name, "Work");
      expect(profile.openCount, 0);
      expect(profile.orchestratorMissing, isFalse);
    });

    test("reports the orchestrator missing when its session could not be made", () async {
      creation.failure = StateError("harness refused");

      await expectLater(service.setUp(profileName: "Work", pluginId: "fake"), throwsStateError);

      expect(profiles.hasProfiles, isTrue);
      expect((await service.state()).profiles.single.orchestratorMissing, isTrue);
      expect(notices.delivered, isEmpty);
    });

    test("refuses a second setup, a blank name, and a harness that cannot serve it", () async {
      Future<SesoriSetupRefusal?> refusal({required String profileName, required String pluginId}) async {
        try {
          await service.setUp(profileName: profileName, pluginId: pluginId);
          return null;
        } on SesoriSetupRefusedException catch (error) {
          return error.reason;
        }
      }

      expect(await refusal(profileName: " ", pluginId: "fake"), SesoriSetupRefusal.blankName);
      expect(await refusal(profileName: "Work", pluginId: "codex"), SesoriSetupRefusal.harnessNotEligible);
      runtime.emitRuntimeState(pluginId: "fake", state: const PluginRuntimeDisabled());
      await Future<void>.delayed(Duration.zero);
      expect(await refusal(profileName: "Work", pluginId: "fake"), SesoriSetupRefusal.harnessUnavailable);
      expect(profiles.hasProfiles, isFalse);

      runtime.emitRuntimeState(pluginId: "fake", state: const PluginRuntimeActive());
      await Future<void>.delayed(Duration.zero);
      expect(await refusal(profileName: "Work", pluginId: "fake"), isNull);
      expect(await refusal(profileName: "Home", pluginId: "fake"), SesoriSetupRefusal.alreadySetUp);
    });

    test("refuses a harness that turns out not to carry the tools once started, before storing anything", () async {
      final gate = Completer<void>();
      runtime.useGate = gate.future;
      final setup = service.setUp(profileName: "Work", pluginId: "fake");
      await pumpEventQueue();
      runtime.sesoriToolsPluginIds.clear();
      gate.complete();

      await expectLater(
        setup,
        throwsA(
          isA<SesoriSetupRefusedException>().having(
            (error) => error.reason,
            "reason",
            SesoriSetupRefusal.harnessNotEligible,
          ),
        ),
      );
      expect(profiles.hasProfiles, isFalse);
    });
  });

  group("SesoriSetupService recovery", () {
    test("at start, gives a profile whose setup failed after writing it its orchestrator", () async {
      creation.failure = StateError("harness refused");
      await expectLater(service.setUp(profileName: "Work", pluginId: "fake"), throwsStateError);
      creation.failure = null;

      await service.ensureOrchestrators();

      final [profile] = (await service.state()).profiles;
      expect(profile.orchestratorMissing, isFalse);
      expect((await agents.agentForSession(sessionId: "orchestrator"))?.profileId, profile.id);
      expect((await db.sessionDao.getSession(sessionId: "orchestrator"))?.approvalOverride, SessionApprovalMode.yolo);
      final (:sessionId, :notice, :timing) = notices.delivered.single;
      expect((sessionId, timing), ("orchestrator", SessionNoticeTiming.afterTurn));
      expect(notice.summary, "Sesori restarted on fake");
      expect(notice.detail, const SesoriNotice.sesoriRestarted(pluginId: "fake", harnessName: "fake"));
    });

    test("replaces a deleted orchestrator in the same profile and forgets its session", () async {
      await service.setUp(profileName: "Work", pluginId: "fake");
      final profileId = (await service.state()).profiles.single.id;
      // Deleting the session row takes its roster row with it.
      await db.customStatement("DELETE FROM sessions_table WHERE session_id = ?", ["orchestrator"]);
      creation.nextSessionId = "orchestrator-2";

      await service.recoverAfterDeletion(sessionId: "orchestrator");

      expect(agents.isPivotSession(sessionId: "orchestrator"), isFalse);
      expect(agents.roleOfSession(sessionId: "orchestrator-2"), SesoriAgentRole.orchestrator);
      expect((await agents.agentForSession(sessionId: "orchestrator-2"))?.profileId, profileId);
      expect((await service.state()).profiles.single.orchestratorMissing, isFalse);
      expect(
        notices.delivered.map((delivered) => (delivered.sessionId, delivered.notice.detail)),
        [
          ("orchestrator", const SesoriNotice.harnessSet(pluginId: "fake", harnessName: "fake")),
          ("orchestrator-2", const SesoriNotice.sesoriRestarted(pluginId: "fake", harnessName: "fake")),
        ],
      );
    });

    test("leaves other sessions' deletions, archived profiles and unavailable harnesses alone", () async {
      await service.setUp(profileName: "Work", pluginId: "fake");
      await service.recoverAfterDeletion(sessionId: "not-sesori");
      expect(creation.created, 1);

      await db.customStatement("DELETE FROM sessions_table WHERE session_id = ?", ["orchestrator"]);
      creation.nextSessionId = "orchestrator-2";
      runtime.emitRuntimeState(pluginId: "fake", state: const PluginRuntimeDisabled());
      await Future<void>.delayed(Duration.zero);
      await service.recoverAfterDeletion(sessionId: "orchestrator");
      expect(creation.created, 1);
      expect((await service.state()).profiles.single.orchestratorMissing, isTrue);

      runtime.emitRuntimeState(pluginId: "fake", state: const PluginRuntimeActive());
      await Future<void>.delayed(Duration.zero);
      await db.customStatement("UPDATE sesori_profiles SET archived_at = 1");
      await service.ensureOrchestrators();
      expect(creation.created, 1);
    });
  });

  group("Sesori routes", () {
    test("GET /sesori returns the state", () async {
      final handler = GetSesoriHandler(setup: service);

      expect(handler.canHandle(makeRequest("GET", "/sesori")), isTrue);
      expect(await handler.handle(request: makeRequest("GET", "/sesori")), await service.state());
    });

    test("POST /sesori/setup returns the new state, and 409 once set up", () async {
      final handler = PostSesoriSetupHandler(setup: service);
      const body = SesoriSetupRequest(profileName: "Work", pluginId: "fake");

      expect(handler.canHandle(makeRequest("POST", "/sesori/setup")), isTrue);
      final state = await handler.handle(request: makeRequest("POST", "/sesori/setup"), body: body);
      expect(state.profiles.single.name, "Work");

      await expectLater(
        handler.handle(request: makeRequest("POST", "/sesori/setup"), body: body),
        throwsA(isA<RelayResponse>().having((response) => response.status, "status", 409)),
      );
    });

    test("POST /sesori/setup answers 400 for a harness that cannot run Sesori", () async {
      await expectLater(
        PostSesoriSetupHandler(setup: service).handle(
          request: makeRequest("POST", "/sesori/setup"),
          body: const SesoriSetupRequest(profileName: "Work", pluginId: "codex"),
        ),
        throwsA(isA<RelayResponse>().having((response) => response.status, "status", 400)),
      );
    });
  });
}

/// Stores the orchestrator's session as the real service does: the session
/// row and what [register] records, in one transaction.
class _SessionCreation({required final AppDatabase db, required final SesoriProfileRepository profiles})
    implements SessionCreationService {
  Object? failure;
  bool? sawProfileFirst;
  String nextSessionId = "orchestrator";
  int created = 0;

  @override
  Future<Session> createSesoriSession({
    required String pluginId,
    required Future<void> Function({required String sessionId}) register,
  }) async {
    sawProfileFirst = profiles.hasProfiles;
    if (failure case final failure?) throw failure;
    created++;
    final sessionId = nextSessionId;
    await db.transaction(() async {
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: pluginId,
        projectId: "/scratch",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await register(sessionId: sessionId);
    });
    return Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: null,
      id: sessionId,
      pluginId: pluginId,
      projectID: "/scratch",
      directory: "/scratch/orchestrator",
      parentID: null,
      title: null,
      time: null,
      promptDefaults: null,
      lastUserActivityAt: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> delivered = [];

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required SessionNotice notice,
    required SessionNoticeTiming timing,
    required Future<bool> Function()? claim,
  }) async {
    delivered.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
