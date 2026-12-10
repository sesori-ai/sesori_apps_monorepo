import "dart:async";

import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_notice.dart";
import "package:sesori_bridge/src/repositories/sesori_agent_repository.dart";
import "package:sesori_bridge/src/services/permission_approval_retry_service.dart";
import "package:sesori_bridge/src/services/permission_auto_approval_service.dart";
import "package:sesori_bridge/src/services/plugin_lifecycle_service.dart";
import "package:sesori_bridge/src/services/session_notice_service.dart";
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
    )).createProfile(name: "Main", orchestratorPluginId: "fake");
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

  Future<PermissionRetryOutcome> retry({String requestId = "request", String rootSessionId = "agent"}) => service.retry(
    permission: UnapprovedPermission(
      requestId: requestId,
      sessionId: rootSessionId,
      rootSessionId: rootSessionId,
      tool: "bash",
      description: "rm -rf build",
    ),
  );

  test("a retry that approves the request shows nothing", () async {
    autoApproval.failuresLeft = 1;
    expect(await retry(), PermissionRetryOutcome.approved);

    expect(autoApproval.attempts, 2);
    expect(notices.delivered, isEmpty);
  });

  test("an agent's request no retry approves is shown once and Sesori hears about it once", () async {
    autoApproval.failuresLeft = 100;
    final outcome = await retry();
    expect(outcome, PermissionRetryOutcome.gaveUp);
    expect(outcome.surfaces, isTrue);

    expect(autoApproval.attempts, 3);
    final notice = notices.delivered.single;
    expect(notice.sessionId, "sesori");
    expect(notice.timing, SessionNoticeTiming.derived);
    expect(notice.notice.summary, "agent-name is waiting for approval of bash (rm -rf build)");
    expect(notice.notice.guidance, contains("on fake"));

    expect(await retry(), PermissionRetryOutcome.dropped);
    expect(autoApproval.attempts, 3);
    expect(notices.delivered, hasLength(1));
  });

  test("a request answered during the retries is dropped quietly", () async {
    autoApproval.failuresLeft = 100;
    autoApproval.onAttempt = () => service.settled(requestId: "request");
    expect(await retry(), PermissionRetryOutcome.dropped);

    expect(autoApproval.attempts, 1);
    expect(notices.delivered, isEmpty);
  });

  test("a request outside Sesori's agents is shown without telling Sesori", () async {
    autoApproval.failuresLeft = 100;
    expect(await retry(rootSessionId: "plain-session"), PermissionRetryOutcome.gaveUp);

    expect(notices.delivered, isEmpty);
  });

  test("a request whose session left YOLO is shown without telling Sesori", () async {
    autoApproval.yolo = false;
    final outcome = await retry();
    expect(outcome, PermissionRetryOutcome.userToAnswer);
    expect(outcome.surfaces, isTrue);

    expect(autoApproval.attempts, 0);
    expect(notices.delivered, isEmpty);
  });
}

class _AutoApproval() implements PermissionAutoApprovalService {
  int failuresLeft = 0;
  int attempts = 0;
  bool yolo = true;
  void Function()? onAttempt;

  @override
  Future<bool> isYolo({required String sessionId}) async => yolo;

  @override
  Future<void> approve({required String requestId, required String sessionId}) async {
    attempts++;
    onAttempt?.call();
    if (failuresLeft > 0) {
      failuresLeft--;
      throw StateError("backend unreachable");
    }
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

  @override
  Future<SessionNoticeOutcome> deliver({
    required String sessionId,
    required FutureOr<SessionNotice?> Function() build,
    required SessionNoticeTiming timing,
    required Future<void> Function()? onSent,
  }) async {
    final notice = await build() ?? fail("A stuck request always has a notice to send");
    delivered.add((sessionId: sessionId, notice: notice, timing: timing));
    return SessionNoticeOutcome.sent;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
