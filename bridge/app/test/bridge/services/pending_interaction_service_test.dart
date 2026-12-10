import "dart:async";

import "package:sesori_bridge/src/repositories/bridge_settings_repository.dart";
import "package:sesori_bridge/src/repositories/external_action_repository.dart";
import "package:sesori_bridge/src/repositories/form_repository.dart";
import "package:sesori_bridge/src/repositories/models/sesori_agent.dart";
import "package:sesori_bridge/src/repositories/models/session_operation.dart";
import "package:sesori_bridge/src/repositories/models/stored_session.dart";
import "package:sesori_bridge/src/repositories/permission_repository.dart";
import "package:sesori_bridge/src/repositories/question_repository.dart";
import "package:sesori_bridge/src/repositories/session_repository.dart";
import "package:sesori_bridge/src/services/archived_session_validator.dart";
import "package:sesori_bridge/src/services/pending_interaction_service.dart";
import "package:sesori_bridge/src/services/permission_auto_approval_service.dart";
import "package:sesori_bridge/src/services/session_operation_dispatcher.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/in_memory_bridge_settings_api.dart";
import "../../helpers/sesori_roster_test_support.dart";

void main() {
  group("PendingInteractionService", () {
    late _FamilyRepository sessionRepository;
    late _PermissionRepository permissionRepository;
    late _QuestionRepository questionRepository;
    late SessionOperationDispatcher dispatcher;
    late PendingInteractionService service;
    late PermissionAutoApprovalService autoApproval;
    late BridgeSettingsRepository settingsRepository;
    late Map<String, SesoriAgentRole> pivotRoles;

    setUp(() async {
      pivotRoles = {};
      sessionRepository = _FamilyRepository({
        "session-one": (rootSessionId: "root-one", pluginId: "legacy"),
        "session-two": (rootSessionId: "root-two", pluginId: "legacy"),
      });
      permissionRepository = _PermissionRepository();
      questionRepository = _QuestionRepository();
      settingsRepository = BridgeSettingsRepository(
        defaultEditorApi: null,
        api: InMemoryBridgeSettingsApi(config: '{"yolo":true,"pullRequestRefreshIntervalSeconds":30}'),
      );
      await settingsRepository.loadSettings();
      dispatcher = SessionOperationDispatcher(sessionRepository: sessionRepository);
      service = PendingInteractionService(
        formRepository: _FormRepository(),
        externalActionRepository: _ExternalActionRepository(),
        permissionRepository: permissionRepository,
        questionRepository: questionRepository,
        dispatcher: dispatcher,
        archivedSessionValidator: ArchivedSessionValidator(sessionRepository: sessionRepository),
      );
      autoApproval = PermissionAutoApprovalService(
        sessionRepository: sessionRepository,
        permissionRepository: permissionRepository,
        pendingInteractionService: service,
        bridgeSettingsRepository: settingsRepository,
        sesoriAgents: FakeSesoriAgents(roles: pivotRoles),
      );
    });

    tearDown(() async {
      autoApproval.dispose();
      await dispatcher.dispose();
      service.dispose();
      await settingsRepository.dispose();
    });

    test("keeps first permission and question responses authoritative", () async {
      final permissionGate = Completer<void>();
      final permissionStarted = Completer<void>();
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        if (permissionRepository.calls.isEmpty) {
          permissionStarted.complete();
          await permissionGate.future;
        }
        permissionRepository.calls.add(reply);
      };

      final automatic = autoApproval.approve(requestId: "permission", sessionId: "session-one");
      await permissionStarted.future;
      final rejection = service.replyToPermission(
        requestId: "permission",
        sessionId: "session-one",
        reply: PermissionReply.reject,
      );
      await Future<void>.delayed(Duration.zero);
      expect(permissionRepository.calls, isEmpty);
      permissionGate.complete();
      await Future.wait([automatic, rejection]);
      expect(permissionRepository.calls, [PermissionReply.once, PermissionReply.reject]);

      final questionGate = Completer<void>();
      final questionStarted = Completer<void>();
      questionRepository.onReply = ({required questionId, required sessionId, required answers}) async {
        questionRepository.calls.add("answer");
        questionStarted.complete();
        await questionGate.future;
      };
      final answer = service.replyToQuestion(
        questionId: "question",
        sessionId: "session-one",
        answers: const [
          ReplyAnswer(values: ["yes"]),
        ],
      );
      await questionStarted.future;
      final reject = service.rejectQuestion(questionId: "question", sessionId: "session-one");
      await Future<void>.delayed(Duration.zero);
      expect(questionRepository.calls, ["answer"]);
      questionGate.complete();
      await Future.wait([answer, reject]);
      expect(questionRepository.calls, ["answer", "reject:session-one"]);

      dispatcher.beginShutdown();
      await expectLater(
        autoApproval.approve(requestId: "closed", sessionId: "session-one"),
        throwsStateError,
      );
      expect(permissionRepository.calls, hasLength(2));
    });

    test("stops an in-progress pending scan after yolo is disabled", () async {
      sessionRepository.activitySummaries = const [
        ProjectActivitySummary(
          id: "project",
          activeSessions: [
            ActiveSession(
              sending: null,
              id: "session-one",
              awaitingInput: true,
              lastUserActivityAt: null,
              updatedAt: null,
            ),
          ],
        ),
      ];
      permissionRepository.pendingPermissions = const [
        PendingPermission(
          id: "first",
          sessionID: "session-one",
          displaySessionId: null,
          tool: "tool",
          description: "first",
        ),
        PendingPermission(
          id: "second",
          sessionID: "session-one",
          displaySessionId: null,
          tool: "tool",
          description: "second",
        ),
      ];
      final firstStarted = Completer<void>();
      final firstGate = Completer<void>();
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        permissionRepository.requestIds.add(requestId);
        if (requestId == "first") {
          firstStarted.complete();
          await firstGate.future;
        }
      };

      final scan = autoApproval.approvePending();
      await firstStarted.future;
      await settingsRepository.updateYolo(enabled: false);
      firstGate.complete();
      await scan;

      expect(permissionRepository.requestIds, ["first"]);
    });

    test("a resolved snapshot approves each permission and hides the approved ones", () async {
      const permission = PendingPermission(
        id: "first",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "first",
      );
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        permissionRepository.requestIds.add(requestId);
      };

      final unresolved = await autoApproval.resolveSnapshot(permissions: const [permission]);

      expect(unresolved, isEmpty);
      expect(permissionRepository.requestIds, ["first"]);
    });

    test("a snapshot permission whose approval fails stays visible", () async {
      const failing = PendingPermission(
        id: "failing",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "failing",
      );
      const working = PendingPermission(
        id: "working",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "working",
      );
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        if (requestId == "failing") throw StateError("backend rejected the reply");
        permissionRepository.requestIds.add(requestId);
      };

      final unresolved = await autoApproval.resolveSnapshot(permissions: const [failing, working]);

      expect(unresolved.map((permission) => permission.id), ["failing"]);
      expect(permissionRepository.requestIds, ["working"]);
    });

    test("a snapshot permission whose approval failed gets its reply when a later retry approves it", () async {
      const permission = PendingPermission(
        id: "first",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "first",
      );
      var failures = 1;
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        if (failures-- > 0) throw StateError("backend rejected the reply");
        permissionRepository.requestIds.add(requestId);
      };

      expect(await autoApproval.resolveSnapshot(permissions: const [permission]), [permission]);
      expect(await autoApproval.approve(requestId: "first", sessionId: "session-one"), YoloApproval.approved);

      expect(permissionRepository.requestIds, ["first"]);
      expect(autoApproval.consumeReply(requestId: "first", sessionId: "session-one"), isFalse);
    });

    test("a reply to the bridge's own approval of a request no client listed stays hidden", () async {
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        permissionRepository.requestIds.add(requestId);
      };

      expect(await autoApproval.approve(requestId: "first", sessionId: "session-one"), YoloApproval.approved);

      expect(autoApproval.consumeReply(requestId: "first", sessionId: "session-one"), isTrue);
    });

    test("disabling yolo mid-snapshot keeps the remaining permissions visible", () async {
      const first = PendingPermission(
        id: "first",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "first",
      );
      const second = PendingPermission(
        id: "second",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "second",
      );
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        permissionRepository.requestIds.add(requestId);
        await settingsRepository.updateYolo(enabled: false);
      };

      final unresolved = await autoApproval.resolveSnapshot(permissions: const [first, second]);

      expect(permissionRepository.requestIds, ["first"]);
      expect(unresolved.map((permission) => permission.id), ["second"]);
    });

    test("a snapshot permission stays visible when yolo is switched off between its two checks", () async {
      const permission = PendingPermission(
        id: "first",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "first",
      );
      var resolves = 0;
      // The first read is the snapshot's own check; the second is approve()'s.
      sessionRepository.onResolveApprovalOverride = () async {
        if (++resolves == 2) await settingsRepository.updateYolo(enabled: false);
      };

      final unresolved = await autoApproval.resolveSnapshot(permissions: const [permission]);

      expect(resolves, 2);
      expect(permissionRepository.requestIds, isEmpty);
      expect(unresolved, [permission]);
    });

    test("a snapshot permission another approval is still answering stays visible", () async {
      const permission = PendingPermission(
        id: "first",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "first",
      );
      final started = Completer<void>();
      final gate = Completer<void>();
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        permissionRepository.requestIds.add(requestId);
        started.complete();
        await gate.future;
      };
      final approving = autoApproval.approve(requestId: "first", sessionId: "session-one");
      await started.future;

      final unresolved = await autoApproval.resolveSnapshot(permissions: const [permission]);
      gate.complete();
      await approving;

      expect(unresolved, [permission]);
      expect(permissionRepository.requestIds, ["first"]);
      // The approval succeeded, but the client lists the request: its reply
      // must reach the client.
      expect(autoApproval.consumeReply(requestId: "first", sessionId: "session-one"), isFalse);
    });

    test("a snapshot permission that settles while another one is approved is left out", () async {
      const first = PendingPermission(
        id: "first",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "first",
      );
      const second = PendingPermission(
        id: "second",
        // Another family, so its reply is not queued behind "first".
        sessionID: "session-two",
        displaySessionId: null,
        tool: "tool",
        description: "second",
      );
      final started = {"first": Completer<void>(), "second": Completer<void>()};
      final gates = {"first": Completer<void>(), "second": Completer<void>()};
      permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
        permissionRepository.requestIds.add(requestId);
        final start = started[requestId];
        if (start != null && !start.isCompleted) start.complete();
        await gates[requestId]?.future;
      };
      final approvingFirst = autoApproval.approve(requestId: "first", sessionId: "session-one");
      await started["first"]?.future;

      // The snapshot keeps "first" (in flight) and then waits on "second".
      final snapshot = autoApproval.resolveSnapshot(permissions: const [first, second]);
      await started["second"]?.future;

      // "first" settles while the snapshot is still being built. No client
      // listed it yet, so its reply stays hidden.
      gates["first"]?.complete();
      expect(await approvingFirst, YoloApproval.approved);
      expect(autoApproval.consumeReply(requestId: "first", sessionId: "session-one"), isTrue);

      gates["second"]?.complete();
      expect(await snapshot, isEmpty);
      expect(autoApproval.consumeReply(requestId: "second", sessionId: "session-two"), isTrue);

      // "first" was not recorded as listed: a later approval's reply is hidden.
      expect(await autoApproval.approve(requestId: "first", sessionId: "session-one"), YoloApproval.approved);
      expect(autoApproval.consumeReply(requestId: "first", sessionId: "session-one"), isTrue);
    });

    test("the snapshot passes through untouched when yolo is off", () async {
      await settingsRepository.updateYolo(enabled: false);
      const permission = PendingPermission(
        id: "first",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "first",
      );

      final unresolved = await autoApproval.resolveSnapshot(permissions: const [permission]);

      expect(unresolved, [permission]);
      expect(permissionRepository.requestIds, isEmpty);
    });

    group("per-session approval override", () {
      const first = PendingPermission(
        id: "first",
        sessionID: "session-one",
        displaySessionId: null,
        tool: "tool",
        description: "first",
      );
      const second = PendingPermission(
        id: "second",
        sessionID: "session-two",
        displaySessionId: null,
        tool: "tool",
        description: "second",
      );

      setUp(() {
        sessionRepository.activitySummaries = const [
          ProjectActivitySummary(
            id: "project",
            activeSessions: [
              ActiveSession(
                sending: null,
                id: "session-one",
                awaitingInput: true,
                lastUserActivityAt: null,
                updatedAt: null,
              ),
              ActiveSession(
                sending: null,
                id: "session-two",
                awaitingInput: true,
                lastUserActivityAt: null,
                updatedAt: null,
              ),
            ],
          ),
        ];
        permissionRepository.pendingPermissions = const [first, second];
        permissionRepository.onReply = ({required requestId, required sessionId, required reply}) async {
          permissionRepository.requestIds.add(requestId);
        };
      });

      test("the session's override wins over the bridge setting", () async {
        expect(await autoApproval.isYolo(sessionId: "session-one"), isTrue);
        sessionRepository.approvalOverrides["session-one"] = SessionApprovalMode.ask;
        expect(await autoApproval.isYolo(sessionId: "session-one"), isFalse);

        await settingsRepository.updateYolo(enabled: false);
        expect(await autoApproval.isYolo(sessionId: "session-two"), isFalse);
        sessionRepository.approvalOverrides["session-two"] = SessionApprovalMode.yolo;
        expect(await autoApproval.isYolo(sessionId: "session-two"), isTrue);
      });

      test("an asking session under bridge YOLO is not approved", () async {
        sessionRepository.approvalOverrides["session-two"] = SessionApprovalMode.ask;

        await autoApproval.approvePending();
        await autoApproval.approve(requestId: "live", sessionId: "session-two");

        expect(permissionRepository.requestIds, ["first"]);
        expect(await autoApproval.resolveSnapshot(permissions: const [second]), [second]);
      });

      test("a YOLO session is approved while the bridge setting is off", () async {
        await settingsRepository.updateYolo(enabled: false);
        sessionRepository.approvalOverrides["session-two"] = SessionApprovalMode.yolo;

        await autoApproval.approvePending();

        expect(permissionRepository.requestIds, ["second"]);
        expect(await autoApproval.resolveSnapshot(permissions: const [first]), [first]);
      });

      test("the sweep still reaches an archived root, whose row can carry a sub-agent's request", () async {
        sessionRepository
          ..activitySummaries = const [
            ProjectActivitySummary(
              id: "project",
              activeSessions: [
                ActiveSession(
                  sending: null,
                  id: "session-one",
                  awaitingInput: true,
                  lastUserActivityAt: null,
                  updatedAt: null,
                ),
              ],
            ),
          ]
          ..archivedSessionIds.add("session-one");
        permissionRepository.pendingPermissions = const [first];

        await autoApproval.approvePending();

        expect(permissionRepository.requestIds, ["first"]);
      });

      test("an orchestrator's or agent's session runs in YOLO whatever its stored override", () async {
        await settingsRepository.updateYolo(enabled: false);
        sessionRepository.approvalOverrides["session-two"] = SessionApprovalMode.ask;
        pivotRoles["session-two"] = SesoriAgentRole.agent;

        expect(await autoApproval.isYolo(sessionId: "session-two"), isTrue);
        await autoApproval.approvePending();

        expect(permissionRepository.requestIds, ["second"]);
        expect(await autoApproval.resolveSnapshot(permissions: const [first]), [first]);
      });

      test("with no session in YOLO the sweep reads nothing", () async {
        await settingsRepository.updateYolo(enabled: false);
        sessionRepository.approvalOverrides["session-one"] = SessionApprovalMode.ask;

        await autoApproval.approvePending();

        expect(sessionRepository.activitySummaryReads, isZero);
        expect(permissionRepository.requestIds, isEmpty);
      });
    });
  });
}

class _FormRepository() implements FormRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _ExternalActionRepository() implements ExternalActionRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FamilyRepository(final Map<String, SessionFamilyScope> scopes) implements SessionRepository {
  List<ProjectActivitySummary> activitySummaries = const [];
  int activitySummaryReads = 0;
  final Map<String, SessionApprovalMode> approvalOverrides = {};

  @override
  Future<SessionApprovalMode?> resolveApprovalOverride({
    required String sessionId,
    required bool Function({required String sessionId}) alwaysYolo,
  }) async {
    await onResolveApprovalOverride?.call();
    return approvalOverrides[sessionId];
  }

  Future<void> Function()? onResolveApprovalOverride;

  @override
  Future<bool> hasYoloApprovalOverride() async => approvalOverrides.containsValue(SessionApprovalMode.yolo);

  @override
  Future<SessionFamilyScope> resolveSessionFamily({
    required String sessionId,
    required SessionOperation operation,
  }) async => scopes[sessionId] ?? fail("no family scope for $sessionId");

  @override
  Future<StoredSession?> getStoredSession({required String sessionId}) async => null;

  final Set<String> archivedSessionIds = {};

  @override
  Future<List<ProjectActivitySummary>> getProjectActivitySummaries({bool includeArchived = false}) async {
    activitySummaryReads++;
    return [
      for (final summary in activitySummaries)
        ProjectActivitySummary(
          id: summary.id,
          activeSessions: [
            for (final session in summary.activeSessions)
              if (includeArchived || !archivedSessionIds.contains(session.id)) session,
          ],
        ),
    ];
  }

  @override
  Future<List<Session>> getChildSessions({required String sessionId}) async => const [];

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _PermissionRepository() implements PermissionRepository {
  final List<PermissionReply> calls = [];
  final List<String> requestIds = [];
  List<PendingPermission> pendingPermissions = const [];
  Future<void> Function({required String requestId, required String sessionId, required PermissionReply reply})?
  onReply;

  @override
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PermissionReply reply,
  }) async {
    await onReply?.call(requestId: requestId, sessionId: sessionId, reply: reply);
  }

  @override
  Future<List<PendingPermission>> getPendingPermissions({required String sessionId}) async => pendingPermissions;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _QuestionRepository() implements QuestionRepository {
  final List<String> calls = [];
  Future<void> Function({required String questionId, required String sessionId, required List<ReplyAnswer> answers})?
  onReply;

  @override
  Future<void> replyToQuestion({
    required String questionId,
    required String sessionId,
    required List<ReplyAnswer> answers,
  }) async {
    await onReply?.call(questionId: questionId, sessionId: sessionId, answers: answers);
  }

  @override
  Future<void> rejectQuestion({required String questionId, required String sessionId}) async {
    calls.add("reject:$sessionId");
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
