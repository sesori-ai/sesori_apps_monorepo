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
import "package:sesori_bridge/src/services/legacy_task_adoption_service.dart";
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
  late _LegacyTasks legacyTasks;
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
    legacyTasks = _LegacyTasks(notices: notices);
    service = SesoriSetupService(
      profiles: profiles,
      agents: agents,
      sessions: sessions,
      sessionCreation: creation,
      notices: notices,
      plugins: lifecycle,
      legacyTasks: legacyTasks,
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
      final stored = await db.sessionDao.getSession(sessionId: "orchestrator");
      expect(profile.orchestrator?.sessionId, "orchestrator");
      expect(profile.orchestrator?.projectId, stored?.projectId);
    });

    test(
      "adopts the tasks from before into the new profile, then asks Sesori to reassign them after the brief",
      () async {
        await service.setUp(profileName: "Main", pluginId: "fake");
        await pumpEventQueue();

        final [profile] = (await service.state()).profiles;
        expect(legacyTasks.calls, [
          (call: "adopt ${profile.id}", briefsSent: 0),
          (call: "resumePending", briefsSent: 1),
        ]);
      },
    );

    test("adopts only at setup, not when a lost orchestrator is recreated", () async {
      expect(legacyTasks.calls, isEmpty);
      creation.failure = StateError("harness refused");
      await expectLater(service.setUp(profileName: "Work", pluginId: "fake"), throwsStateError);
      creation.failure = null;
      await service.ensureOrchestrators();

      final [profile] = (await service.state()).profiles;
      expect(legacyTasks.calls, [(call: "adopt ${profile.id}", briefsSent: 0)]);
    });

    test("reports the orchestrator missing when its session could not be made", () async {
      creation.failure = StateError("harness refused");

      await expectLater(service.setUp(profileName: "Work", pluginId: "fake"), throwsStateError);

      expect(profiles.hasProfiles, isTrue);
      expect((await service.state()).profiles.single.orchestrator, isNull);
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
      expect(profile.orchestrator?.sessionId, "orchestrator");
      expect((await agents.agentForSession(sessionId: "orchestrator"))?.profileId, profile.id);
      expect((await db.sessionDao.getSession(sessionId: "orchestrator"))?.approvalOverride, SessionApprovalMode.yolo);
      final (:sessionId, :notice, :timing) = notices.delivered.single;
      expect((sessionId, timing), ("orchestrator", SessionNoticeTiming.afterTurn));
      expect(notice.summary, "Sesori restarted on fake");
      expect(notice.detail, const SesoriNotice.sesoriRestarted(pluginId: "fake", harnessName: "fake"));
    });

    test("leaves archived profiles and harnesses that cannot start or carry the tools alone", () async {
      creation.failure = StateError("harness refused");
      await expectLater(service.setUp(profileName: "Work", pluginId: "fake"), throwsStateError);
      creation.failure = null;

      runtime.emitRuntimeState(pluginId: "fake", state: const PluginRuntimeDisabled());
      await pumpEventQueue();
      await service.ensureOrchestrators();
      expect(await agents.orchestratorsByProfile(), isEmpty);

      runtime.emitRuntimeState(pluginId: "fake", state: const PluginRuntimeActive());
      await pumpEventQueue();
      final gate = Completer<void>();
      runtime.useGate = gate.future;
      final recovery = service.ensureOrchestrators();
      await pumpEventQueue();
      runtime.sesoriToolsPluginIds.clear();
      gate.complete();
      await recovery;
      expect(await agents.orchestratorsByProfile(), isEmpty);

      runtime.sesoriToolsPluginIds.add("fake");
      await db.customStatement("UPDATE sesori_profiles SET archived_at = 1");
      await service.ensureOrchestrators();
      expect(await agents.orchestratorsByProfile(), isEmpty);
      expect(notices.delivered, isEmpty);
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

  @override
  Future<Session> createSesoriSession({
    required String pluginId,
    required String? projectId,
    required PromptModel? model,
    required Future<void> Function({required String sessionId}) register,
  }) async {
    sawProfileFirst = profiles.hasProfiles;
    if (failure case final failure?) throw failure;
    await db.transaction(() async {
      await insertTestSession(
        db: db,
        sessionId: "orchestrator",
        backendSessionId: "backend-orchestrator",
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
      await register(sessionId: "orchestrator");
    });
    return Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: null,
      id: "orchestrator",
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
    required SessionNoticeTiming timing,
    required FutureOr<SessionNotice?> Function() build,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build() ?? fail("the brief was not built");
    delivered.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Records each call and how many notices were delivered by then.
class _LegacyTasks({required final _Notices _notices}) implements LegacyTaskAdoptionService {
  final List<({String call, int briefsSent})> calls = [];

  @override
  Future<void> adopt({required String profileId}) async {
    calls.add((call: "adopt $profileId", briefsSent: _notices.delivered.length));
  }

  @override
  Future<void> resumePending() async {
    calls.add((call: "resumePending", briefsSent: _notices.delivered.length));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
