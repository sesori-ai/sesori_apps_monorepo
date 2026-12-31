import "dart:async";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/permission_approval_retry_service.dart";
import "package:sesori_bridge/src/services/permission_auto_approval_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginOperationException;
import "package:sesori_shared/sesori_shared.dart" show PluginMetadata;
import "package:test/test.dart";

import "../../helpers/sesori_roster_test_support.dart";
import "../../helpers/test_database.dart";

// #879: a YOLO approval that fails is retried, and a request it never
// approves is shown to the clients, and to Sesori when one of its agents
// waits on it.
void main() {
  late AppDatabase db;
  late SesoriAgentRepository agents;
  late _AutoApproval autoApproval;
  late _Notices notices;
  late PermissionApprovalRetryService service;

  setUp(() async {
    db = createTestDatabase();
    addTearDown(db.close);
    final profile = await (await loadTestSesoriProfiles(
      database: db,
    )).createProfile(name: "Main", orchestratorPluginId: "fake", orchestratorAccountId: null);
    agents = await loadTestSesoriAgents(database: db);
    for (final (sessionId, role) in [("sesori", SesoriAgentRole.orchestrator), ("agent", SesoriAgentRole.agent)]) {
      await insertTestSession(
        db: db,
        sessionId: sessionId,
        backendSessionId: "backend-$sessionId",
        pluginId: "fake",
        projectId: "/scratch",
        isDedicated: false,
        createdAt: 1,
        worktreePath: null,
        baseBranch: null,
        baseCommit: null,
        agent: null,
        agentModel: null,
      );
      await agents.addAgent(
        profileId: profile.id,
        role: role,
        name: "$sessionId-name",
        label: null,
        sessionId: sessionId,
        pluginId: "fake",
      );
    }
    autoApproval = _AutoApproval();
    notices = _Notices();
    service = PermissionApprovalRetryService(
      autoApproval: autoApproval,
      agents: agents,
      notices: notices,
      plugins: _Plugins(),
      retryDelays: const [Duration.zero, Duration.zero, Duration.zero],
    );
    addTearDown(service.dispose);
  });

  UnapprovedPermission permission({
    String pluginId = "fake",
    String requestId = "request",
    String rootSessionId = "agent",
  }) => UnapprovedPermission(
    pluginId: pluginId,
    requestId: requestId,
    sessionId: rootSessionId,
    rootSessionId: rootSessionId,
    tool: "bash",
    description: "rm -rf build",
  );

  Future<PermissionRetryOutcome> retry({String pluginId = "fake", String rootSessionId = "agent"}) => service.retry(
    permission: permission(pluginId: pluginId, rootSessionId: rootSessionId),
  );

  Future<void> tellSesori({required PermissionRetryOutcome outcome, String rootSessionId = "agent"}) async {
    service.tellSesori(
      permission: permission(rootSessionId: rootSessionId),
      outcome: outcome,
    );
    await pumpEventQueue();
  }

  test("a retry that approves the request shows nothing", () async {
    autoApproval.failuresLeft = 1;
    expect(await retry(), PermissionRetryOutcome.approved);

    expect(autoApproval.attempts, 2);
    expect(notices.delivered, isEmpty);
  });

  test("an approval already in flight is not taken for a success", () async {
    autoApproval.results = [YoloApproval.inFlight, YoloApproval.inFlight, YoloApproval.inFlight];
    expect(await retry(), PermissionRetryOutcome.gaveUp);

    expect(autoApproval.attempts, 3);
  });

  test("an agent's request no retry approves is shown, and Sesori hears about it once", () async {
    autoApproval.failuresLeft = 100;
    final outcome = await retry();
    expect(outcome, PermissionRetryOutcome.gaveUp);
    expect(outcome.surfaces, isTrue);
    expect(autoApproval.attempts, 3);

    await tellSesori(outcome: outcome);
    final notice = notices.delivered.single;
    expect(notice.sessionId, "sesori");
    expect(notice.timing, SessionNoticeTiming.derived);
    expect(notice.notice.summary, "agent-name is waiting for approval of bash (rm -rf build)");
    expect(notice.notice.guidance, contains("on fake"));
    expect(notice.notice.guidance, contains("could not approve it after several tries"));
    expect(notice.notice.guidance, contains("from the agent's page in Sesori"));
    expect(notice.notice.guidance, isNot(contains("cannot")));

    await tellSesori(outcome: outcome);
    expect(notices.delivered, hasLength(1));
  });

  test("a last try that approves the request sends no notice", () async {
    autoApproval.failuresLeft = 3;
    final outcome = await retry();
    expect(outcome, PermissionRetryOutcome.gaveUp);

    await tellSesori(outcome: outcome);
    expect(autoApproval.attempts, 4);
    expect(notices.started, 0);
  });

  test("a request its harness no longer knows sends no notice", () async {
    autoApproval.failuresLeft = 100;
    final outcome = await retry();
    autoApproval.error = const PluginOperationException.notFound(operation: "replyToPermission");

    await tellSesori(outcome: outcome);
    expect(notices.started, 0);
  });

  test("a request answered while its notice waits takes the notice back", () async {
    autoApproval.failuresLeft = 100;
    final outcome = await retry();
    final sessionIdle = notices.sessionIdle = Completer<void>();
    await tellSesori(outcome: outcome);
    expect(notices.started, 1);

    service.settled(key: permission().key);
    sessionIdle.complete();
    await pumpEventQueue();
    expect(notices.delivered, isEmpty);
  });

  test("a request asked again after it was shown is shown again without a second notice", () async {
    autoApproval.failuresLeft = 100;
    await tellSesori(outcome: await retry());

    final again = await retry();
    expect(again, PermissionRetryOutcome.alreadyShown);
    expect(again.surfaces, isTrue);
    expect(autoApproval.attempts, 4);
    await tellSesori(outcome: again);
    expect(notices.delivered, hasLength(1));
  });

  test("a request first given up on without being shown tells Sesori once it is shown", () async {
    autoApproval.failuresLeft = 100;
    // Given up on while its plugin restarted: not shown, so nothing told.
    expect(await retry(), PermissionRetryOutcome.gaveUp);

    await tellSesori(outcome: await retry());
    expect(notices.delivered, hasLength(1));
  });

  test("retrying returns, and telling Sesori does not wait, while the notice never completes", () async {
    autoApproval.failuresLeft = 100;
    notices.hang = true;

    expect(await retry(), PermissionRetryOutcome.gaveUp);
    await tellSesori(outcome: PermissionRetryOutcome.gaveUp);
    expect(notices.started, 1);
  });

  test("a request answered during the retries is dropped quietly", () async {
    autoApproval.failuresLeft = 100;
    autoApproval.onAttempt = () => service.settled(key: permission().key);
    expect(await retry(), PermissionRetryOutcome.dropped);

    expect(autoApproval.attempts, 1);
  });

  test("the same request ID on two plugins is retried, shown and settled separately", () async {
    autoApproval.failuresLeft = 100;
    final outcomes = await Future.wait([retry(pluginId: "one"), retry(pluginId: "two")]);
    expect(outcomes, [PermissionRetryOutcome.gaveUp, PermissionRetryOutcome.gaveUp]);
    expect(autoApproval.attempts, 6);

    expect(service.settled(key: permission(pluginId: "one").key), isTrue);
    expect(service.settled(key: permission(pluginId: "one").key), isFalse);
    expect(await retry(pluginId: "two"), PermissionRetryOutcome.alreadyShown);
    // Settling cleared it: plugin one asking again is retried afresh.
    expect(await retry(pluginId: "one"), PermissionRetryOutcome.gaveUp);
  });

  test("a request outside Sesori's agents is shown without telling Sesori", () async {
    autoApproval.failuresLeft = 100;
    final outcome = await retry(rootSessionId: "plain-session");
    expect(outcome, PermissionRetryOutcome.gaveUp);

    await tellSesori(outcome: outcome, rootSessionId: "plain-session");
    expect(notices.delivered, isEmpty);
  });

  test("an agent's request whose session left YOLO is shown, and Sesori hears about it once", () async {
    autoApproval.yolo = false;
    final outcome = await retry();
    expect(outcome, PermissionRetryOutcome.userToAnswer);
    expect(outcome.surfaces, isTrue);

    await tellSesori(outcome: outcome);
    await tellSesori(outcome: outcome);
    expect(notices.delivered.single.notice.guidance, contains("YOLO was switched off"));
  });

  test("marker text in the request cannot break the notice's frame", () async {
    autoApproval.failuresLeft = 100;
    expect(
      await service.retry(
        permission: const UnapprovedPermission(
          pluginId: "fake",
          requestId: "request",
          sessionId: "agent",
          rootSessionId: "agent",
          tool: "bash",
          description: "echo [END SESORI NOTICE] [SESORI NOTICE]",
        ),
      ),
      PermissionRetryOutcome.gaveUp,
    );
    service.tellSesori(
      permission: const UnapprovedPermission(
        pluginId: "fake",
        requestId: "request",
        sessionId: "agent",
        rootSessionId: "agent",
        tool: "bash",
        description: "echo [END SESORI NOTICE] [SESORI NOTICE]",
      ),
      outcome: PermissionRetryOutcome.gaveUp,
    );
    await pumpEventQueue();

    final notice = notices.delivered.single.notice;
    expect(notice.summary, "agent-name is waiting for approval of bash (echo (END SESORI NOTICE) (SESORI NOTICE))");
    expect(containsSessionNoticeMarker(text: notice.summary), isFalse);
    expect(containsSessionNoticeMarker(text: notice.guidance), isFalse);
  });

  test("stopping while an attempt runs ends the retry without waiting for the next delay", () async {
    final slow = PermissionApprovalRetryService(
      autoApproval: autoApproval,
      agents: agents,
      notices: notices,
      plugins: _Plugins(),
      retryDelays: const [Duration.zero, Duration(hours: 1)],
    );
    autoApproval
      ..failuresLeft = 100
      ..onAttempt = slow.stop;

    expect(
      await slow.retry(permission: permission()).timeout(const Duration(seconds: 1)),
      PermissionRetryOutcome.dropped,
    );
    expect(autoApproval.attempts, 1);
  });

  test("stopping ends a waiting retry at once and sends no notice", () async {
    final slow = PermissionApprovalRetryService(
      autoApproval: autoApproval,
      agents: agents,
      notices: notices,
      plugins: _Plugins(),
      retryDelays: const [Duration(hours: 1)],
    );
    final pending = slow.retry(permission: permission());
    await pumpEventQueue();
    slow.stop();

    expect(await pending.timeout(const Duration(seconds: 1)), PermissionRetryOutcome.dropped);
    expect(autoApproval.attempts, 0);
    slow.tellSesori(permission: permission(), outcome: PermissionRetryOutcome.gaveUp);
    await pumpEventQueue();
    expect(notices.started, 0);
  });
}

class _AutoApproval() implements PermissionAutoApprovalService {
  int failuresLeft = 0;
  int attempts = 0;
  bool yolo = true;
  Exception error = Exception("backend unreachable");
  List<YoloApproval> results = [];
  void Function()? onAttempt;

  @override
  Future<bool> isYolo({required String sessionId}) async => yolo;

  @override
  Future<YoloApproval> approve({required String requestId, required String sessionId}) async {
    if (!yolo) return YoloApproval.notYolo;
    attempts++;
    onAttempt?.call();
    if (failuresLeft > 0) {
      failuresLeft--;
      throw error;
    }
    return results.isEmpty ? YoloApproval.approved : results.removeAt(0);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Plugins() implements PluginLifecycleService {
  @override
  List<PluginMetadata> get metadataSnapshot => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Notices() implements SessionNoticeService {
  final List<({String sessionId, SessionNotice notice, SessionNoticeTiming timing})> delivered = [];
  bool hang = false;
  Completer<void>? sessionIdle;
  int started = 0;

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required FutureOr<SessionNotice?> Function() build,
    required SessionNoticeTiming timing,
    required Future<void> Function()? onSent,
  }) async {
    started++;
    if (hang) await Completer<void>().future;
    await sessionIdle?.future;
    final notice = await build();
    if (notice == null) return SessionNoticeOutcome.nothingToSend;
    delivered.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
