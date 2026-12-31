import "dart:async";

import "package:mocktail/mocktail.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/permission_api.dart";
import "package:sesori_dart_core/src/api/session_api.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/connection_status.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/models/sse_event.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/server_connection_config.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_cubit.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_notice.dart";
import "package:sesori_dart_core/src/cubits/session_detail/session_detail_state.dart";
import "package:sesori_dart_core/src/foundation/models/composer/composer_draft.dart";
import "package:sesori_dart_core/src/foundation/models/product_analytics/product_analytics_event.dart";
import "package:sesori_dart_core/src/repositories/models/permission_reply_result.dart";
import "package:sesori_dart_core/src/repositories/permission_repository.dart";
import "package:sesori_dart_core/src/repositories/session_repository.dart";
import "package:sesori_dart_core/src/services/feedback_prompt_service.dart";
import "package:sesori_dart_core/src/services/product_analytics_service.dart";
import "package:sesori_dart_core/src/services/queued_prompt_take_back_service.dart";
import "package:sesori_dart_core/src/services/session_abort_service.dart";
import "package:sesori_dart_core/src/services/session_approval_service.dart";
import "package:sesori_dart_core/src/services/session_auto_continuation_service.dart";
import "package:sesori_dart_core/src/services/session_detail_load_service.dart";
import "package:sesori_dart_core/src/services/session_interaction_calculator.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../../helpers/test_helpers.dart";

void main() {
  const sessionId = "session-1";
  const connectedStatus = ConnectionStatus.connected(
    config: ServerConnectionConfig(relayUrl: "relay.example.com", authToken: "token", bridgeId: null),
    health: HealthResponse(healthy: true, version: "0.1.200", filesystemAccessDegraded: false),
  );

  setUpAll(() {
    registerAllFallbackValues();
    registerFallbackValue(NotificationCategory.aiInteraction);
    registerFallbackValue(PermissionReply.once);
  });

  group("SessionDetailCubit permission handling", () {
    late MockSessionRepository mockSourceRepository;
    late MockSessionApi mockSessionApi;
    late MockSessionRepository mockSessionRepository;
    late MockConnectionService mockConnectionService;
    late MockNotificationCanceller mockNotificationCanceller;
    late MockPermissionRepository mockPermissionRepository;
    late MockFailureReporter mockFailureReporter;
    late SessionDetailLoadService loadService;
    late SessionRepository promptDispatcher;
    late StreamController<SesoriSessionEvent> sessionEvents;
    late StreamController<SseEvent> globalEvents;
    late BehaviorSubject<ConnectionStatus> connectionStatus;

    setUp(() {
      mockSourceRepository = MockSessionRepository();
      mockSessionApi = MockSessionApi();
      mockSessionRepository = MockSessionRepository();
      mockConnectionService = MockConnectionService();
      mockNotificationCanceller = MockNotificationCanceller();
      mockPermissionRepository = MockPermissionRepository();
      mockFailureReporter = MockFailureReporter();
      loadService = SessionDetailLoadService(
        repository: mockSessionRepository,
        pluginRepository: stubbedPluginRepository(),
        sideChatRepository: MockSideChatRepository(),
        connectionService: mockConnectionService,
      );
      promptDispatcher = mockSessionRepository;
      sessionEvents = StreamController<SesoriSessionEvent>.broadcast();
      globalEvents = StreamController<SseEvent>.broadcast();
      connectionStatus = BehaviorSubject<ConnectionStatus>.seeded(connectedStatus);

      when(() => mockConnectionService.sessionEvents(sessionId)).thenAnswer((_) => sessionEvents.stream);
      when(() => mockConnectionService.events).thenAnswer((_) => globalEvents.stream);
      when(() => mockConnectionService.status).thenAnswer((_) => connectionStatus);
      when(() => mockConnectionService.currentStatus).thenAnswer((_) => connectionStatus.value);
      delegateSessionRepository(
        repository: mockSessionRepository,
        source: mockSourceRepository,
        optionsSource: mockSessionApi,
      );
      when(
        () => mockNotificationCanceller.cancelForSession(
          sessionId: any(named: "sessionId"),
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockFailureReporter.recordFailure(
          error: any(named: "error"),
          stackTrace: any(named: "stackTrace"),
          uniqueIdentifier: any(named: "uniqueIdentifier"),
          fatal: any(named: "fatal"),
          reason: any(named: "reason"),
          information: any(named: "information"),
        ),
      ).thenAnswer((_) async {});
      when(
        () => mockPermissionRepository.replyToPermission(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
          reply: any(named: "reply"),
        ),
      ).thenAnswer((_) async => ApiResponse.success(PermissionReplyResult.settled));
      when(
        () => mockSessionApi.listCommands(
          projectId: any(named: "projectId"),
          pluginId: any(named: "pluginId"),
        ),
      ).thenAnswer(
        (_) async => ApiResponse.success(const CommandListResponse(items: <CommandInfo>[])),
      );
      stubSessionRepositoryGetSession(repository: mockSessionRepository, sessionId: sessionId);

      _stubLoadApis(mockSourceRepository, optionsApi: mockSessionApi, sessionId: sessionId);
    });

    tearDown(() async {
      await sessionEvents.close();
      await globalEvents.close();
      await connectionStatus.close();
    });

    test("permission event adds to state and fires stream", () async {
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      const permission = SesoriPermissionAsked(
        requestID: "perm-123",
        sessionID: sessionId,
        displaySessionId: null,
        tool: "fs_write",
        description: "Allow writing file",
      );

      final permissionSeen = Completer<void>();
      final seenPermissions = <SesoriPermissionAsked>[];
      final sub = cubit.permissionStream.listen((permission) {
        seenPermissions.add(permission);
        permissionSeen.complete();
      });
      addTearDown(sub.cancel);

      sessionEvents.add(permission);
      await permissionSeen.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () => fail("Timed out waiting for permission stream delivery"),
      );

      final loaded = cubit.state as SessionDetailLoaded;
      expect(loaded.pendingPermissions, [permission]);
      expect(seenPermissions, [permission]);
    });

    test("duplicate permission IDs are ignored", () async {
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      const permission = SesoriPermissionAsked(
        requestID: "perm-123",
        sessionID: sessionId,
        displaySessionId: null,
        tool: "fs_write",
        description: "Allow writing file",
      );

      sessionEvents.add(permission);
      sessionEvents.add(permission);
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.pendingPermissions.isNotEmpty,
        description: "permission added",
      );

      final loaded = cubit.state as SessionDetailLoaded;
      expect(loaded.pendingPermissions, hasLength(1));
      expect(loaded.pendingPermissions.single.requestID, "perm-123");
    });

    test("replyToPermission optimistically removes and calls repository", () async {
      final completer = Completer<ApiResponse<PermissionReplyResult>>();
      when(
        () => mockPermissionRepository.replyToPermission(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
          reply: any(named: "reply"),
        ),
      ).thenAnswer((_) => completer.future);

      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      sessionEvents.add(
        const SesoriPermissionAsked(
          requestID: "perm-123",
          sessionID: "ses-456",
          displaySessionId: null,
          tool: "fs_write",
          description: "Allow writing file",
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.pendingPermissions.isNotEmpty,
        description: "permission added",
      );

      final resultFuture = cubit.replyToPermission(
        requestId: "perm-123",
        sessionId: "ses-456",
        reply: PermissionReply.once,
      );

      expect((cubit.state as SessionDetailLoaded).pendingPermissions, isEmpty);
      verify(
        () => mockPermissionRepository.replyToPermission(
          computer: any(named: "computer"),
          requestId: "perm-123",
          sessionId: "ses-456",
          reply: PermissionReply.once,
        ),
      ).called(1);
      verify(
        () => mockNotificationCanceller.cancelForSession(sessionId: "ses-456"),
      ).called(1);

      completer.complete(ApiResponse.success(PermissionReplyResult.settled));

      expect(await resultFuture, PermissionReplyResult.settled);
    });

    group("a card open while the app moves to another computer", () {
      late TwoComputers computers;
      late SessionDetailCubit cubit;

      setUp(() async {
        computers = TwoComputers();
        addTearDown(computers.dispose);
        // How a computer answers for a request it does not hold.
        for (final path in ["/permission/reply", "/question/reply", "/question/reject"]) {
          computers.answers["POST $path"] = () => (status: 404, body: const <String, dynamic>{});
        }
        when(() => computers.connection.sessionEvents(sessionId)).thenAnswer((_) => sessionEvents.stream);
        final replies = SessionRepository(api: SessionApi(client: computers.client));
        when(
          () => mockSessionRepository.replyToQuestion(
            computer: any(named: "computer"),
            requestId: "question",
            sessionId: sessionId,
            answers: const [],
          ),
        ).thenAnswer((call) {
          final computer = call.namedArguments[#computer];
          if (computer is! OnlyComputer) fail("no computer named");
          return replies.replyToQuestion(
            computer: computer,
            requestId: "question",
            sessionId: sessionId,
            answers: const [],
          );
        });
        when(
          () => mockSessionRepository.rejectQuestion(
            computer: any(named: "computer"),
            requestId: "question",
            sessionId: sessionId,
          ),
        ).thenAnswer((call) {
          final computer = call.namedArguments[#computer];
          if (computer is! OnlyComputer) fail("no computer named");
          return replies.rejectQuestion(computer: computer, requestId: "question", sessionId: sessionId);
        });
        cubit = _buildCubit(
          sessionId: sessionId,
          projectId: "project-1",
          connectionService: computers.connection,
          loadService: SessionDetailLoadService(
            repository: mockSessionRepository,
            pluginRepository: stubbedPluginRepository(),
            sideChatRepository: MockSideChatRepository(),
            connectionService: computers.connection,
          ),
          promptDispatcher: mockSessionRepository,
          notificationCanceller: mockNotificationCanceller,
          permissionRepository: PermissionRepository(api: PermissionApi(client: computers.client)),
          failureReporter: mockFailureReporter,
        );
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);
        sessionEvents
          ..add(
            const SesoriPermissionAsked(
              requestID: "perm",
              sessionID: sessionId,
              displaySessionId: null,
              tool: "fs_write",
              description: "Allow writing file",
            ),
          )
          ..add(
            const SesoriQuestionAsked(
              id: "question",
              sessionID: sessionId,
              displaySessionId: null,
              questions: [],
            ),
          );
        await awaitState(
          cubit: cubit,
          predicate: (state) =>
              state is SessionDetailLoaded && state.pendingPermissions.isNotEmpty && state.pendingQuestions.isNotEmpty,
          description: "cards added",
        );
        computers.switchToB();
        when(() => mockSessionRepository.getSession(sessionId: sessionId)).thenAnswer(
          (_) async => ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null)),
        );
      });

      for (final (name, answer) in <(String, Future<Object?> Function())>[
        (
          "Allow",
          () => cubit.replyToPermission(requestId: "perm", sessionId: sessionId, reply: PermissionReply.once),
        ),
        (
          "Don't allow",
          () => cubit.replyToPermission(requestId: "perm", sessionId: sessionId, reply: PermissionReply.reject),
        ),
        ("an answer", () => cubit.replyToQuestion(requestId: "question", sessionId: sessionId, answers: const [])),
        ("a rejection", () => cubit.rejectQuestion("question")),
      ]) {
        test("$name is not sent there, and the card stays open", () async {
          expect(await answer(), anyOf(isNull, isFalse));

          expect(computers.changes, {"a": isEmpty, "b": isEmpty});
          expect(
            cubit.state,
            isA<SessionDetailLoaded>()
                .having((state) => state.pendingPermissions.map((card) => card.requestID), "permissions", ["perm"])
                .having((state) => state.pendingQuestions.map((card) => card.id), "questions", ["question"]),
          );
        });
      }
    });

    test("replyToPermission handles API failure", () async {
      when(
        () => mockPermissionRepository.replyToPermission(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
          reply: any(named: "reply"),
        ),
      ).thenThrow(Exception("boom"));

      final feedbackPromptService = FakeFeedbackPromptService();
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
        feedbackPromptService: feedbackPromptService,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      clearInteractions(mockSourceRepository);
      clearInteractions(mockSessionApi);

      sessionEvents.add(
        const SesoriPermissionAsked(
          requestID: "perm-123",
          sessionID: "ses-456",
          displaySessionId: null,
          tool: "fs_write",
          description: "Allow writing file",
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.pendingPermissions.isNotEmpty,
        description: "permission added",
      );

      final result = await cubit.replyToPermission(
        requestId: "perm-123",
        sessionId: "ses-456",
        reply: PermissionReply.once,
      );

      expect(result, isNull);
      // The failure belongs to the screen's session, whose turn is waiting.
      expect(feedbackPromptService.failedSessions, [sessionId]);
      verify(
        () => mockSourceRepository.getMessages(
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).called(1);
      verify(() => mockSourceRepository.getPendingQuestions(sessionId: sessionId)).called(1);
      verify(
        () => mockSourceRepository.getChildren(
          computer: any(named: "computer"),
          sessionId: sessionId,
        ),
      ).called(1);
      verify(() => mockSourceRepository.getSessionStatuses()).called(1);
      verify(
        () => mockSessionApi.listAgents(
          projectId: any(named: "projectId"),
          pluginId: "plugin-1",
        ),
      ).called(1);
      verify(
        () => mockSessionApi.listProviders(
          projectId: any(named: "projectId"),
          pluginId: "plugin-1",
        ),
      ).called(1);
    });

    for (final (name, body, expected) in [
      (
        "with plain text",
        "The task changed since this was proposed, so nothing was applied.",
        PermissionReplyResult.settled,
      ),
      ("because nobody answered in time", '{"code":"unanswered"}', PermissionReplyResult.unanswered),
    ]) {
      test("a reply the bridge answers with 409 $name settles the request without a reload or failure", () async {
        final api = _MockPermissionApi();
        when(
          () => api.replyToPermission(
            computer: any(named: "computer"),
            requestId: any(named: "requestId"),
            sessionId: any(named: "sessionId"),
            reply: any(named: "reply"),
          ),
        ).thenAnswer(
          (_) async => ApiResponse<void>.error(
            ApiError.nonSuccessCode(
              errorCode: 409,
              rawErrorString: body,
            ),
          ),
        );
        final feedbackPromptService = FakeFeedbackPromptService();
        final cubit = _buildCubit(
          sessionId: sessionId,
          projectId: "project-1",
          connectionService: mockConnectionService,
          loadService: loadService,
          promptDispatcher: promptDispatcher,
          notificationCanceller: mockNotificationCanceller,
          permissionRepository: PermissionRepository(api: api),
          failureReporter: mockFailureReporter,
          feedbackPromptService: feedbackPromptService,
        );
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);
        clearInteractions(mockSourceRepository);

        sessionEvents.add(
          const SesoriPermissionAsked(
            requestID: "perm-123",
            sessionID: sessionId,
            displaySessionId: null,
            tool: "update_task",
            description: "Pause Daily digest",
          ),
        );
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.pendingPermissions.isNotEmpty,
          description: "permission added",
        );

        final result = await cubit.replyToPermission(
          requestId: "perm-123",
          sessionId: sessionId,
          reply: PermissionReply.once,
        );

        expect(result, expected);
        expect(
          cubit.state,
          isA<SessionDetailLoaded>().having((state) => state.pendingPermissions, "pendingPermissions", isEmpty),
        );
        expect(feedbackPromptService.failedSessions, isEmpty);
        verifyNever(
          () => mockSourceRepository.getMessages(
            sessionId: any(named: "sessionId"),
            limit: any(named: "limit"),
            before: any(named: "before"),
            storedOnly: any(named: "storedOnly"),
          ),
        );
      });
    }

    test("replyToPermission rejects a non-throwing error response without reporting success", () async {
      when(
        () => mockPermissionRepository.replyToPermission(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
          reply: any(named: "reply"),
        ),
      ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
      final analyticsService = stubbedProductAnalyticsService();
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
        productAnalyticsService: analyticsService,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      final success = await cubit.replyToPermission(
        requestId: "perm-123",
        sessionId: sessionId,
        reply: PermissionReply.always,
      );

      expect(success, isNull);
      verifyNever(
        () => analyticsService.logEvent(
          event: any(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      );
    });

    test("successful permission replies report only their bounded decisions", () async {
      final analyticsService = stubbedProductAnalyticsService();
      final feedbackPromptService = FakeFeedbackPromptService();
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
        productAnalyticsService: analyticsService,
        feedbackPromptService: feedbackPromptService,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      for (final reply in PermissionReply.values) {
        expect(
          await cubit.replyToPermission(
            requestId: "perm-${reply.name}",
            sessionId: sessionId,
            reply: reply,
          ),
          PermissionReplyResult.settled,
        );
      }

      final events = verify(
        () => analyticsService.logEvent(
          event: captureAny(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).captured.cast<ProductAnalyticsEvent>();
      expect(events, [
        const ProductAnalyticsEvent.sessionPermissionAnswered(
          decision: AnalyticsPermissionDecision.once,
        ),
        const ProductAnalyticsEvent.sessionPermissionAnswered(
          decision: AnalyticsPermissionDecision.always,
        ),
        const ProductAnalyticsEvent.sessionPermissionAnswered(
          decision: AnalyticsPermissionDecision.reject,
        ),
      ]);
      // Replies earn no rating points; only finished turns do.
      expect(feedbackPromptService.failedSessions, isEmpty);
    });

    test("successful question controls and abort report content-free outcomes", () async {
      when(
        () => mockSourceRepository.replyToQuestion(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
          answers: any(named: "answers"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));
      when(
        () => mockSourceRepository.rejectQuestion(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));
      when(
        () => mockSourceRepository.abortSession(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          subAgents: any(named: "subAgents"),
        ),
      ).thenAnswer((_) async => ApiResponse<bool>.success(false));
      final analyticsService = stubbedProductAnalyticsService();
      final feedbackPromptService = FakeFeedbackPromptService();
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
        productAnalyticsService: analyticsService,
        feedbackPromptService: feedbackPromptService,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      expect(
        await cubit.replyToQuestion(
          requestId: "question-1",
          sessionId: sessionId,
          answers: const <ReplyAnswer>[],
        ),
        isTrue,
      );
      expect(await cubit.rejectQuestion("question-2"), isTrue);
      await cubit.abort(subAgents: SessionAbortSubAgentPolicy.stop);

      final events = verify(
        () => analyticsService.logEvent(
          event: captureAny(named: "event"),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      ).captured.cast<ProductAnalyticsEvent>();
      expect(events, [
        const ProductAnalyticsEvent.sessionQuestionAnswered(),
        const ProductAnalyticsEvent.sessionQuestionRejected(),
        const ProductAnalyticsEvent.sessionAbortSucceeded(),
      ]);
      // Replies earn no rating points; the abort records the stopped session.
      expect(feedbackPromptService.failedSessions, isEmpty);
      expect(feedbackPromptService.stoppedSessions, [sessionId]);
    });

    test("non-loaded state buffers permission events and replays after loaded", () async {
      final messagesCompleter = Completer<ApiResponse<MessageWithPartsResponse>>();
      when(
        () => mockSourceRepository.getMessages(
          sessionId: sessionId,
          limit: any(named: "limit"),
          before: any(named: "before"),
          storedOnly: any(named: "storedOnly"),
        ),
      ).thenAnswer((_) => messagesCompleter.future);

      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
      );
      addTearDown(cubit.close);

      const permission = SesoriPermissionAsked(
        requestID: "perm-123",
        sessionID: sessionId,
        displaySessionId: null,
        tool: "fs_write",
        description: "Allow writing file",
      );
      sessionEvents.add(permission);
      await pumpEventQueue();

      expect(cubit.state, const SessionDetailState.loading(launchHandoff: null, seededComposer: null));

      messagesCompleter.complete(
        ApiResponse.success(
          MessageWithPartsResponse(
            messages: [_messageWithParts()],
            nextCursor: null,
            userMessagesBefore: null,
            promptBefore: null,
            replayedPromptDefaults: null,
            cannotContinueMessage: null,
          ),
        ),
      );
      await _awaitLoaded(cubit);

      // The buffered permission event should have been replayed after load
      expect((cubit.state as SessionDetailLoaded).pendingPermissions, [permission]);
    });

    test("child-session permission from initial load surfaces on the root", () async {
      when(() => mockSourceRepository.getPendingPermissions(sessionId: any(named: "sessionId"))).thenAnswer(
        (_) async => ApiResponse.success(
          const PendingPermissionResponse(
            data: [
              PendingPermission(
                id: "perm-child",
                sessionID: "child-1",
                displaySessionId: sessionId,
                tool: "bash",
                description: "Run ls",
                allowAlways: false,
              ),
            ],
          ),
        ),
      );

      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      final loaded = cubit.state as SessionDetailLoaded;
      expect(loaded.pendingPermissions.map((p) => p.requestID), ["perm-child"]);
      expect(loaded.pendingPermissions.single.allowAlways, isFalse);
      expect(loaded.pendingPermissions.single.displaySessionId, sessionId);
    });

    test("child-session permission surfaces on the root via the global stream", () async {
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      const childPermission = SesoriPermissionAsked(
        requestID: "perm-child",
        sessionID: "child-1",
        displaySessionId: sessionId,
        tool: "bash",
        description: "Run ls",
      );

      final permissionSeen = Completer<void>();
      final seen = <SesoriPermissionAsked>[];
      final sub = cubit.permissionStream.listen((permission) {
        seen.add(permission);
        permissionSeen.complete();
      });
      addTearDown(sub.cancel);

      globalEvents.add(SseEvent(data: childPermission));
      await permissionSeen.future.timeout(
        const Duration(seconds: 5),
        onTimeout: () => fail("Timed out waiting for child permission stream delivery"),
      );

      final loaded = cubit.state as SessionDetailLoaded;
      expect(loaded.pendingPermissions, [childPermission]);
      expect(seen, [childPermission]);

      // Replied for the same child request removes it from the root view.
      globalEvents.add(
        SseEvent(
          data: const SesoriPermissionReplied(
            requestID: "perm-child",
            sessionID: "child-1",
            displaySessionId: sessionId,
            reply: "once",
          ),
        ),
      );
      await awaitState(
        cubit: cubit,
        predicate: (state) => state is SessionDetailLoaded && state.pendingPermissions.isEmpty,
        description: "permission removed",
      );
      expect((cubit.state as SessionDetailLoaded).pendingPermissions, isEmpty);
    });

    test("permission for an unrelated session is ignored on the global stream", () async {
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      globalEvents.add(
        SseEvent(
          data: const SesoriPermissionAsked(
            requestID: "perm-x",
            sessionID: "other-child",
            displaySessionId: "other-root",
            tool: "bash",
            description: "Run ls",
          ),
        ),
      );
      const relevantPermission = SesoriPermissionAsked(
        requestID: "perm-control",
        sessionID: "child-1",
        displaySessionId: sessionId,
        tool: "bash",
        description: "Run pwd",
      );
      globalEvents.add(SseEvent(data: relevantPermission));
      await awaitState(
        cubit: cubit,
        predicate: (state) =>
            state is SessionDetailLoaded &&
            state.pendingPermissions.any((permission) => permission.requestID == relevantPermission.requestID),
        description: "relevant permission processed after unrelated permission",
      );

      expect((cubit.state as SessionDetailLoaded).pendingPermissions, [relevantPermission]);
    });

    test("cold-loaded external request retains its marker and cancellation owner", () async {
      final analytics = stubbedProductAnalyticsService();
      when(() => mockSourceRepository.getPendingQuestions(sessionId: any(named: "sessionId"))).thenAnswer(
        (_) async => ApiResponse.success(
          const PendingQuestionResponse(
            data: [
              PendingQuestion(
                id: "q-child",
                sessionID: "child-1",
                displaySessionId: sessionId,
                interactionKind: QuestionInteractionKind.externalAction,
                questions: [],
              ),
            ],
          ),
        ),
      );
      when(
        () => mockSourceRepository.rejectQuestion(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
        ),
      ).thenAnswer((_) async => ApiResponse<void>.success(null));

      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
        productAnalyticsService: analytics,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);

      // The child question surfaced on the root.
      expect((cubit.state as SessionDetailLoaded).pendingQuestions.map((q) => q.id), ["q-child"]);
      expect(
        (cubit.state as SessionDetailLoaded).pendingQuestions.single.interactionKind,
        QuestionInteractionKind.externalAction,
      );

      final ok = await cubit.rejectQuestion("q-child");

      expect(ok, isTrue);
      // Reject targets the owning child session, not the open root.
      verify(
        () => mockSourceRepository.rejectQuestion(
          computer: any(named: "computer"),
          requestId: "q-child",
          sessionId: "child-1",
        ),
      ).called(1);
      verifyNever(
        () => analytics.logEvent(
          event: const ProductAnalyticsEvent.sessionQuestionRejected(),
          occurredAtUtc: any(named: "occurredAtUtc"),
        ),
      );
    });

    test("archived sessions refuse prompts, permission replies, and question replies", () async {
      // Archiving is permanent, so the session is audit-only: the refusal lives
      // in the cubit, not in the widgets.
      stubSessionRepositoryGetSession(
        repository: mockSessionRepository,
        sessionId: sessionId,
        session: testSession(id: sessionId, archivedAt: DateTime.fromMillisecondsSinceEpoch(1700000001000)),
      );
      final cubit = _buildCubit(
        sessionId: sessionId,
        projectId: "project-1",
        connectionService: mockConnectionService,
        loadService: loadService,
        promptDispatcher: promptDispatcher,
        notificationCanceller: mockNotificationCanceller,
        permissionRepository: mockPermissionRepository,
        failureReporter: mockFailureReporter,
      );
      addTearDown(cubit.close);
      await _awaitLoaded(cubit);
      expect((cubit.state as SessionDetailLoaded).isArchived, isTrue);

      await cubit.sendMessage(
        text: "hello",
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      );
      expect(
        await cubit.replyToPermission(requestId: "perm-1", sessionId: sessionId, reply: PermissionReply.once),
        isFalse,
      );
      expect(
        await cubit.replyToQuestion(requestId: "q-1", sessionId: sessionId, answers: const []),
        isFalse,
      );
      expect(await cubit.rejectQuestion("q-1"), isFalse);

      // Nothing reached the wire, and the refused prompt was not queued either.
      verifyNever(
        () => mockSessionRepository.sendMessage(
          promptId: any(named: "promptId"),
          sessionId: any(named: "sessionId"),
          text: any(named: "text"),
          attachments: any(named: "attachments"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
          command: any(named: "command"),
          commandSource: any(named: "commandSource"),
          computer: any(named: "computer"),
        ),
      );
      verifyNever(
        () => mockPermissionRepository.replyToPermission(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
          reply: any(named: "reply"),
        ),
      );
      verifyNever(
        () => mockSourceRepository.replyToQuestion(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
          answers: any(named: "answers"),
        ),
      );
      verifyNever(
        () => mockSourceRepository.rejectQuestion(
          computer: any(named: "computer"),
          requestId: any(named: "requestId"),
          sessionId: any(named: "sessionId"),
        ),
      );
      expect((cubit.state as SessionDetailLoaded).queuedMessages, isEmpty);
    });

    group("auto-accepted edits", () {
      Future<SessionDetailCubit> loadedCubit({required bool editsAutoAccepted}) async {
        when(() => mockSourceRepository.getPendingPermissions(sessionId: any(named: "sessionId"))).thenAnswer(
          (_) async => ApiResponse.success(
            PendingPermissionResponse(data: const [], editsAutoAccepted: editsAutoAccepted),
          ),
        );
        final cubit = _buildCubit(
          sessionId: sessionId,
          projectId: "project-1",
          connectionService: mockConnectionService,
          loadService: loadService,
          promptDispatcher: promptDispatcher,
          notificationCanceller: mockNotificationCanceller,
          permissionRepository: mockPermissionRepository,
          failureReporter: mockFailureReporter,
        );
        addTearDown(cubit.close);
        await _awaitLoaded(cubit);
        return cubit;
      }

      bool editsAutoAcceptedOf(SessionDetailCubit cubit) => (cubit.state as SessionDetailLoaded).editsAutoAccepted;

      test("follows the snapshot and the bridge's events", () async {
        final cubit = await loadedCubit(editsAutoAccepted: true);
        expect(editsAutoAcceptedOf(cubit), isTrue);

        sessionEvents.add(const SesoriSessionEditsAutoAccepted(sessionID: sessionId, editsAutoAccepted: false));
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && !state.editsAutoAccepted,
          description: "edits ask again",
        );
        sessionEvents.add(const SesoriSessionEditsAutoAccepted(sessionID: sessionId, editsAutoAccepted: true));
        await awaitState(
          cubit: cubit,
          predicate: (state) => state is SessionDetailLoaded && state.editsAutoAccepted,
          description: "edits auto-accepted",
        );
      });

      test("turning it off hides it at once and asks the bridge", () async {
        final reply = Completer<ApiResponse<SuccessEmptyResponse>>();
        when(
          () => mockSessionRepository.stopAcceptingEdits(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).thenAnswer((_) => reply.future);
        final cubit = await loadedCubit(editsAutoAccepted: true);

        final stopping = cubit.stopAcceptingEdits();
        expect(editsAutoAcceptedOf(cubit), isFalse);
        reply.complete(ApiResponse.success(const SuccessEmptyResponse()));
        await stopping;

        expect(editsAutoAcceptedOf(cubit), isFalse);
        verify(
          () => mockSessionRepository.stopAcceptingEdits(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).called(1);
      });

      test("a turn-off the bridge refuses brings it back with a notice", () async {
        when(
          () => mockSessionRepository.stopAcceptingEdits(
            computer: any(named: "computer"),
            sessionId: sessionId,
          ),
        ).thenAnswer((_) async => ApiResponse.error(ApiError.generic()));
        final cubit = await loadedCubit(editsAutoAccepted: true);
        final notice = cubit.noticeStream.first;

        await cubit.stopAcceptingEdits();

        expect(await notice, isA<SessionDetailStopAcceptingEditsFailed>());
        expect(editsAutoAcceptedOf(cubit), isTrue);
      });
    });
  });
}

class _MockPermissionApi() extends Mock implements PermissionApi;

SessionDetailCubit _buildCubit({
  required String sessionId,
  required String projectId,
  required MockConnectionService connectionService,
  required SessionDetailLoadService loadService,
  required SessionRepository promptDispatcher,
  required MockNotificationCanceller notificationCanceller,
  required PermissionRepository permissionRepository,
  required MockFailureReporter failureReporter,
  ProductAnalyticsService? productAnalyticsService,
  FeedbackPromptService? feedbackPromptService,
}) {
  return SessionDetailCubit(
    connectionService,
    pluginManagementService: stubbedPluginManagementService(),
    interactionCalculator: const SessionInteractionCalculator(),
    loadService: loadService,
    sessionAbortService: SessionAbortService(repository: promptDispatcher),
    takeBackService: QueuedPromptTakeBackService(
      sessionRepository: promptDispatcher,
      composerDraftRepository: inMemoryComposerDraftRepository(),
    ),
    autoContinuationService: SessionAutoContinuationService(repository: promptDispatcher),
    approvalService: SessionApprovalService(repository: promptDispatcher),
    promptDispatcher: promptDispatcher,
    permissionRepository: permissionRepository,
    sessionViewingService: stubbedSessionViewingService(),
    lifecycleSource: FakeLifecycleSource(),
    composerDraftRepository: inMemoryComposerDraftRepository(),
    productAnalyticsService: productAnalyticsService ?? stubbedProductAnalyticsService(),
    feedbackPromptService: feedbackPromptService ?? FakeFeedbackPromptService(),
    sessionId: sessionId,
    projectId: projectId,
    notificationCanceller: notificationCanceller,
    failureReporter: failureReporter,
    bridgeSettingsService: stubbedBridgeSettingsService(),
    sseEventTracker: MockSseEventTracker(),
    fileReferenceOpenService: MockFileReferenceOpenService(),
    composerRestore: MockMessageComposerRestoreService(),
    agentsService: stubbedSesoriAgentsService(),
    sessionLaunchService: inMemorySessionLaunchService(launchRepository: inMemorySessionLaunchRepository()),
  );
}

void _stubLoadApis(
  MockSessionRepository sourceRepository, {
  required MockSessionApi optionsApi,
  required String sessionId,
}) {
  when(
    () => sourceRepository.getMessages(
      sessionId: any(named: "sessionId"),
      limit: any(named: "limit"),
      before: any(named: "before"),
      storedOnly: any(named: "storedOnly"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<MessageWithPartsResponse>>.value(
      ApiResponse.success(
        MessageWithPartsResponse(
          messages: [_messageWithParts()],
          nextCursor: null,
          userMessagesBefore: null,
          promptBefore: null,
          replayedPromptDefaults: null,
          cannotContinueMessage: null,
        ),
      ),
    ),
  );
  when(
    () => sourceRepository.getPendingQuestions(sessionId: any(named: "sessionId")),
  ).thenAnswer(
    (_) => Future<ApiResponse<PendingQuestionResponse>>.value(
      ApiResponse.success(const PendingQuestionResponse(data: <PendingQuestion>[])),
    ),
  );
  when(
    () => sourceRepository.getPendingPermissions(sessionId: any(named: "sessionId")),
  ).thenAnswer(
    (_) => Future<ApiResponse<PendingPermissionResponse>>.value(
      ApiResponse.success(const PendingPermissionResponse(data: <PendingPermission>[])),
    ),
  );
  when(
    () => sourceRepository.getChildren(
      computer: any(named: "computer"),
      sessionId: any(named: "sessionId"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<SessionListResponse>>.value(
      ApiResponse.success(const SessionListResponse(items: <Session>[])),
    ),
  );
  when(
    () => sourceRepository.getSessionStatuses(),
  ).thenAnswer(
    (_) => Future<ApiResponse<SessionStatusResponse>>.value(
      ApiResponse.success(const SessionStatusResponse(statuses: <String, SessionStatus>{})),
    ),
  );
  when(
    () => optionsApi.listAgents(
      projectId: any(named: "projectId"),
      pluginId: any(named: "pluginId"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<Agents>>.value(ApiResponse.success(Agents(agents: _agents()))),
  );
  when(
    () => optionsApi.listProviders(
      projectId: any(named: "projectId"),
      pluginId: any(named: "pluginId"),
    ),
  ).thenAnswer(
    (_) => Future<ApiResponse<ProviderListResponse>>.value(ApiResponse.success(_providers())),
  );
}

MessageWithParts _messageWithParts({String messageId = "msg-1"}) {
  return MessageWithParts(
    info: Message.assistant(
      id: messageId,
      sessionID: "session-1",
      agent: null,
      modelID: null,
      providerID: null,
      time: null,
      notice: null,
    ),
    parts: const [],
  );
}

List<AgentInfo> _agents() {
  return const [
    AgentInfo(name: "coder", description: "A coding assistant", model: null, mode: AgentMode.primary),
  ];
}

ProviderListResponse _providers() {
  return const ProviderListResponse(
    connectedOnly: false,
    items: [
      ProviderInfo(
        id: "anthropic",
        name: "Anthropic",
        defaultModelID: "claude-3-5-sonnet",
        models: {
          "claude-3-5-sonnet": ProviderModel(
            fastMode: null,
            id: "claude-3-5-sonnet",
            providerID: "anthropic",
            name: "Claude 3.5 Sonnet",
            variants: [],
            defaultVariant: null,
            family: null,
            releaseDate: null,
          ),
        },
      ),
    ],
  );
}

Future<void> _awaitLoaded(SessionDetailCubit cubit) async {
  await awaitState(
    cubit: cubit,
    predicate: (state) => state is SessionDetailLoaded,
    description: "SessionDetailLoaded",
  );
}
