import "dart:async";
import "dart:convert";

import "package:mocktail/mocktail.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_dart_core/src/api/session_api.dart";
import "package:sesori_dart_core/src/capabilities/relay/relay_client.dart";
import "package:sesori_dart_core/src/capabilities/server_connection/request_computer.dart";
import "package:sesori_dart_core/src/foundation/models/composer/prompt_send_failure.dart";
import "package:sesori_dart_core/src/foundation/models/session_options/session_options_request_mode.dart";
import "package:sesori_dart_core/src/repositories/models/pull_request_watch_auto_merge_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_abort_not_accepted_exception.dart";
import "package:sesori_dart_core/src/repositories/models/session_messages_through_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_options_repository_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_process_start_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_prompt_index_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_prompt_page_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_prompt_search_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_rewind_result.dart";
import "package:sesori_dart_core/src/repositories/models/session_search_result.dart";
import "package:sesori_dart_core/src/repositories/session_repository.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../helpers/test_helpers.dart";

enum _LegacyOptionsFailureSource() {
  agents,
  providers,
  commands,
}

void main() {
  setUpAll(registerAllFallbackValues);

  test("recognizes the structured stale prompt options error", () {
    final error = ApiError.nonSuccessCode(
      errorCode: 409,
      rawErrorString: jsonEncode(
        const SendPromptErrorResponse(
          code: SendPromptErrorCode.staleSessionOptions,
          message: "unsupported agent",
          refusalReason: null,
        ).toJson(),
      ),
    );

    expect(SessionRepository.isStalePromptOptionsError(error: error), isTrue);
  });

  test("does not classify legacy plain-text send failures as stale options", () {
    final error = ApiError.nonSuccessCode(errorCode: 400, rawErrorString: "unsupported agent");

    expect(SessionRepository.isStalePromptOptionsError(error: error), isFalse);
  });

  for (final (error, failure) in [
    (ApiError.nonSuccessCode(errorCode: 400, rawErrorString: null), const PromptSendFailure.rejected(reason: null)),
    (ApiError.notAuthenticated(), const PromptSendFailure.rejected(reason: null)),
    for (final (code, mayHaveArrived) in [(500, true), (502, true), (503, false)])
      (
        ApiError.nonSuccessCode(errorCode: code, rawErrorString: null),
        PromptSendFailure.uncertain(mayHaveArrived: mayHaveArrived),
      ),
    (ApiError.dartHttpClient(TimeoutException("late")), const PromptSendFailure.uncertain(mayHaveArrived: true)),
    (
      ApiError.dartHttpClient(const RelayResponseLostException(message: "lost")),
      const PromptSendFailure.uncertain(mayHaveArrived: true),
    ),
    (
      ApiError.dartHttpClient(Exception("Relay is not connected")),
      const PromptSendFailure.uncertain(mayHaveArrived: false),
    ),
    (
      ApiError.dartHttpClient(const OtherComputerConnectedException()),
      const PromptSendFailure.uncertain(mayHaveArrived: false),
    ),
    (ApiError.generic(), const PromptSendFailure.uncertain(mayHaveArrived: false)),
    (ApiError.emptyResponse(), const PromptSendFailure.uncertain(mayHaveArrived: false)),
  ]) {
    test("classifies the send failure $error as ${failure.runtimeType}", () {
      expect(SessionRepository.sendFailureFor(error: error), failure);
    });
  }

  test("a refusal carries the harness's reason for the user", () {
    final error = ApiError.nonSuccessCode(
      errorCode: 409,
      rawErrorString: jsonEncode(
        const SendPromptErrorResponse(
          code: SendPromptErrorCode.refused,
          message: "Switch providers to continue.",
          refusalReason: null,
        ).toJson(),
      ),
    );

    expect(
      SessionRepository.sendFailureFor(error: error),
      const PromptSendFailure.rejected(reason: "Switch providers to continue."),
    );
  });

  test("a rejection without a refusal body shows no reason", () {
    expect(
      SessionRepository.sendFailureFor(
        error: ApiError.nonSuccessCode(
          errorCode: 409,
          rawErrorString: "PluginOperationException: thread/resume failed with status 409",
        ),
      ),
      const PromptSendFailure.rejected(reason: null),
    );
  });

  test("a stale-options refusal is told apart, without the plugin's raw message", () {
    final error = ApiError.nonSuccessCode(
      errorCode: 409,
      rawErrorString: jsonEncode(
        const SendPromptErrorResponse(
          code: SendPromptErrorCode.staleSessionOptions,
          message: "raw",
          refusalReason: null,
        ).toJson(),
      ),
    );

    expect(SessionRepository.sendFailureFor(error: error), const PromptSendFailure.optionsChanged());
  });

  test("a refusal because another app holds the session is told apart from the plugin's sentence", () {
    final error = ApiError.nonSuccessCode(
      errorCode: 409,
      rawErrorString: jsonEncode(
        const SendPromptErrorResponse(
          code: SendPromptErrorCode.refused,
          message: "This session is open in another Codex app.",
          refusalReason: SendPromptRefusalReason.sessionOpenElsewhere,
        ).toJson(),
      ),
    );

    final failure = SessionRepository.sendFailureFor(error: error);
    expect(failure, const PromptSendFailure.sessionOpenElsewhere());
    expect(failure.provesNotRun, isTrue);
  });

  test("a refusal with a reason this client does not know keeps the plugin's sentence", () {
    final error = ApiError.nonSuccessCode(
      errorCode: 409,
      rawErrorString: jsonEncode({"code": "refused", "message": "Explained.", "refusalReason": "fromTheFuture"}),
    );

    expect(SessionRepository.sendFailureFor(error: error), const PromptSendFailure.rejected(reason: "Explained."));
  });

  test("session detail flows route through session api and repository", () async {
    final api = MockSessionApi();
    final repository = SessionRepository(api: api);

    when(
      () => api.getMessages(
        computer: any(named: "computer"),
        sessionId: "session-1",
        limit: null,
        before: null,
        storedOnly: false,
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        const MessageWithPartsResponse(
          messages: <MessageWithParts>[],
          nextCursor: null,
          userMessagesBefore: null,
          promptBefore: null,
          replayedPromptDefaults: null,
          cannotContinueMessage: null,
        ),
      ),
    );
    when(() => api.getPendingQuestions(sessionId: "session-1")).thenAnswer(
      (_) async => ApiResponse.success(const PendingQuestionResponse(data: <PendingQuestion>[])),
    );
    when(() => api.getPendingPermissions(sessionId: "session-1")).thenAnswer(
      (_) async => ApiResponse.success(const PendingPermissionResponse(data: <PendingPermission>[])),
    );
    when(
      () => api.getChildren(
        computer: any(named: "computer"),
        sessionId: "session-1",
      ),
    ).thenAnswer(
      (_) async => ApiResponse.success(const SessionListResponse(items: <Session>[])),
    );
    when(() => api.getSessionStatuses(computer: const ConnectedComputer())).thenAnswer(
      (_) async => ApiResponse.success(const SessionStatusResponse(statuses: <String, SessionStatus>{})),
    );
    when(
      () => api.sendMessage(
        promptId: any(named: "promptId"),
        attachments: const [],
        sessionId: "session-1",
        text: "hello",
        agent: "build",
        model: const PromptModel(providerID: "openai", modelID: "gpt-4.1"),
        variant: const SessionVariant(id: "xhigh"),
        fastMode: false,
        command: "review",
        commandSource: any(named: "commandSource"),
        computer: any(named: "computer"),
      ),
    ).thenAnswer((_) async => ApiResponse.success(null));
    when(
      () => api.abortSession(
        computer: any(named: "computer"),
        sessionId: "session-1",
        subAgents: SessionAbortSubAgentPolicy.stop,
      ),
    ).thenAnswer((_) async => ApiResponse.success(const SessionAbortResponse(subAgentsHandled: true)));
    when(
      () => api.replyToQuestion(
        computer: any(named: "computer"),
        requestId: "question-1",
        sessionId: "session-1",
        answers: const [
          ReplyAnswer(values: <String>["Yes"]),
        ],
      ),
    ).thenAnswer((_) async => ApiResponse.success(null));
    when(
      () => api.rejectQuestion(
        computer: any(named: "computer"),
        requestId: "question-1",
        sessionId: "session-1",
      ),
    ).thenAnswer((_) async => ApiResponse.success(null));
    await repository.getMessages(
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      sessionId: "session-1",
      limit: null,
      before: null,
      storedOnly: false,
    );
    await repository.getPendingQuestions(sessionId: "session-1");
    await repository.getPendingPermissions(sessionId: "session-1");
    await repository.getChildren(
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      sessionId: "session-1",
    );
    await repository.getSessionStatuses(computer: const ConnectedComputer());
    await repository.sendMessage(
      promptId: "prompt-1",
      attachments: const [],
      sessionId: "session-1",
      text: "hello",
      agent: "build",
      model: const PromptModel(providerID: "openai", modelID: "gpt-4.1"),
      variant: const SessionVariant(id: "xhigh"),
      fastMode: false,
      command: "review",
      commandSource: null,
      computer: const OnlyComputer(bridgeId: "bridge"),
    );
    final abortResult = await repository.abortSession(
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      sessionId: "session-1",
      subAgents: SessionAbortSubAgentPolicy.stop,
    );
    expect(abortResult, isA<SuccessResponse<bool>>().having((response) => response.data, "acknowledgment", true));
    await repository.replyToQuestion(
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      requestId: "question-1",
      sessionId: "session-1",
      answers: const [
        ReplyAnswer(values: <String>["Yes"]),
      ],
    );
    await repository.rejectQuestion(
      computer: const OnlyComputer(bridgeId: "bridge-a"),
      requestId: "question-1",
      sessionId: "session-1",
    );
    verify(
      () => api.getMessages(
        computer: any(named: "computer"),
        sessionId: "session-1",
        limit: null,
        before: null,
        storedOnly: false,
      ),
    ).called(1);
    verify(() => api.getPendingQuestions(sessionId: "session-1")).called(1);
    verify(() => api.getPendingPermissions(sessionId: "session-1")).called(1);
    verify(
      () => api.getChildren(
        computer: any(named: "computer"),
        sessionId: "session-1",
      ),
    ).called(1);
    verify(() => api.getSessionStatuses(computer: const ConnectedComputer())).called(1);
    verify(
      () => api.sendMessage(
        promptId: "prompt-1",
        attachments: const [],
        sessionId: "session-1",
        text: "hello",
        agent: "build",
        model: const PromptModel(providerID: "openai", modelID: "gpt-4.1"),
        variant: const SessionVariant(id: "xhigh"),
        fastMode: false,
        command: "review",
        commandSource: null,
        computer: any(named: "computer"),
      ),
    ).called(1);
    verify(
      () => api.abortSession(
        computer: any(named: "computer"),
        sessionId: "session-1",
        subAgents: SessionAbortSubAgentPolicy.stop,
      ),
    ).called(1);
    verify(
      () => api.replyToQuestion(
        computer: any(named: "computer"),
        requestId: "question-1",
        sessionId: "session-1",
        answers: const [
          ReplyAnswer(values: <String>["Yes"]),
        ],
      ),
    ).called(1);
    verify(
      () => api.rejectQuestion(
        computer: any(named: "computer"),
        requestId: "question-1",
        sessionId: "session-1",
      ),
    ).called(1);
  });

  group("rewindSession", () {
    Future<SessionRewindResult> rewindAnswering(ApiResponse<void> response) {
      final api = MockSessionApi();
      when(
        () => api.rewindSession(
          computer: any(named: "computer"),
          sessionId: any(named: "sessionId"),
          messageId: any(named: "messageId"),
          promptId: any(named: "promptId"),
          text: any(named: "text"),
          attachments: any(named: "attachments"),
          agent: any(named: "agent"),
          model: any(named: "model"),
          variant: any(named: "variant"),
          fastMode: any(named: "fastMode"),
        ),
      ).thenAnswer((_) async => response);
      return SessionRepository(api: api).rewindSession(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "session-1",
        messageId: "message-1",
        promptId: "prompt-1",
        text: "edited",
        attachments: const [],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
      );
    }

    ApiResponse<void> refusal({required SessionBranchErrorCode code, required String? message}) => ErrorResponse(
      NonSuccessCodeError(
        errorCode: 409,
        rawErrorString: jsonEncode(SessionBranchErrorResponse(code: code, message: message).toJson()),
      ),
    );

    test("maps each refusal the bridge explains", () async {
      expect(await rewindAnswering(SuccessResponse(null)), isA<SessionRewindAccepted>());
      expect(
        await rewindAnswering(refusal(code: SessionBranchErrorCode.sessionBusy, message: null)),
        isA<SessionRewindBusy>(),
      );
      expect(
        await rewindAnswering(refusal(code: SessionBranchErrorCode.branchPointUnavailable, message: "no checkpoint")),
        isA<SessionRewindUnavailable>().having((result) => result.reason, "reason", "no checkpoint"),
      );
      expect(
        await rewindAnswering(refusal(code: SessionBranchErrorCode.staleSessionOptions, message: null)),
        isA<SessionRewindOptionsChanged>(),
      );
      expect(
        await rewindAnswering(refusal(code: SessionBranchErrorCode.refused, message: "too long")),
        isA<SessionRewindRejected>().having((result) => result.reason, "reason", "too long"),
      );
    });

    test("only an explained refusal proves nothing ran; any other error stays retryable", () async {
      expect(
        await rewindAnswering(ErrorResponse(NonSuccessCodeError(errorCode: 400, rawErrorString: "empty parts"))),
        isA<SessionRewindFailed>(),
      );
      expect(
        await rewindAnswering(ErrorResponse(NonSuccessCodeError(errorCode: 502, rawErrorString: null))),
        isA<SessionRewindFailed>(),
      );
    });
  });

  test("announces each message the bridge accepted, and none it refused", () async {
    final api = MockSessionApi();
    final repository = SessionRepository(api: api);
    addTearDown(repository.dispose);
    final accepted = <AcceptedMessage>[];
    final subscription = repository.acceptedMessages.listen(accepted.add);
    addTearDown(subscription.cancel);
    when(
      () => api.sendMessage(
        promptId: any(named: "promptId"),
        attachments: const [],
        sessionId: any(named: "sessionId"),
        text: any(named: "text"),
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        commandSource: null,
        computer: any(named: "computer"),
      ),
    ).thenAnswer(
      (invocation) async => invocation.namedArguments[#sessionId] == "accepted"
          ? ApiResponse.success(null)
          : ErrorResponse(NonSuccessCodeError(errorCode: 409, rawErrorString: "busy")),
    );

    for (final sessionId in ["accepted", "refused"]) {
      await repository.sendMessage(
        sessionId: sessionId,
        promptId: "prompt-$sessionId",
        text: "hello",
        attachments: const [],
        agent: null,
        model: null,
        variant: null,
        fastMode: false,
        command: null,
        commandSource: null,
        computer: const OnlyComputer(bridgeId: "bridge"),
      );
    }
    await Future<void>.delayed(Duration.zero);

    expect(accepted, [(sessionId: "accepted", promptId: "prompt-accepted")]);
  });

  test("abort translates typed not-accepted failure and retains API cause", () async {
    final api = MockSessionApi();
    final repository = SessionRepository(api: api);
    const refusal = SessionAbortNotPerformedRefusal(
      reason: SessionAbortRefusalReason.residentWorkCompletionUnknown,
    );
    final transport = NonSuccessCodeError(errorCode: 409, rawErrorString: jsonEncode(refusal.toJson()));
    final apiFailure = SessionAbortApiNotAcceptedException(refusal: refusal, innerError: transport);
    when(
      () => api.abortSession(
        computer: any(named: "computer"),
        sessionId: "session-1",
        subAgents: SessionAbortSubAgentPolicy.confirm,
      ),
    ).thenThrow(apiFailure);

    await expectLater(
      repository.abortSession(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "session-1",
        subAgents: SessionAbortSubAgentPolicy.confirm,
      ),
      throwsA(
        isA<SessionAbortNotAcceptedException>()
            .having((error) => error.refusal, "refusal", refusal)
            .having((error) => error.innerError, "cause", same(apiFailure)),
      ),
    );
  });

  test("loadLegacySessionOptions calls all three APIs and maps their catalogs", () async {
    final api = MockSessionApi();
    final repository = SessionRepository(api: api);
    const agent = AgentInfo(
      name: "build",
      description: "Build",
      model: null,
      mode: AgentMode.primary,
    );
    const provider = ProviderInfo(
      id: "provider-1",
      name: "Provider One",
      models: <String, ProviderModel>{},
      defaultModelID: null,
    );
    final command = testCommandInfo();
    when(
      () => api.listAgents(projectId: "p1", pluginId: "plugin-1"),
    ).thenAnswer((_) async => ApiResponse.success(const Agents(agents: [agent])));
    when(
      () => api.listProviders(projectId: "p1", pluginId: "plugin-1"),
    ).thenAnswer(
      (_) async => ApiResponse.success(
        const ProviderListResponse(connectedOnly: false, items: [provider]),
      ),
    );
    when(
      () => api.listCommands(projectId: "p1", pluginId: "plugin-1"),
    ).thenAnswer((_) async => ApiResponse.success(CommandListResponse(items: [command])));

    final result = await repository.loadLegacySessionOptions(projectId: "p1", pluginId: "plugin-1");

    expect(
      result,
      isA<LegacySessionOptionsRepositoryAvailable>()
          .having((value) => value.catalog.agents, "agents", const [agent])
          .having((value) => value.catalog.providers, "providers", const [provider])
          .having((value) => value.catalog.providersConnectedOnly, "connectedOnly", isFalse)
          .having((value) => value.catalog.commands, "commands", [command]),
    );
    verify(() => api.listAgents(projectId: "p1", pluginId: "plugin-1")).called(1);
    verify(() => api.listProviders(projectId: "p1", pluginId: "plugin-1")).called(1);
    verify(() => api.listCommands(projectId: "p1", pluginId: "plugin-1")).called(1);
  });

  test("loadLegacySessionOptions preserves successful sources after each API failure", () async {
    for (final failureSource in _LegacyOptionsFailureSource.values) {
      final api = MockSessionApi();
      final repository = SessionRepository(api: api);
      final error = ApiError.generic();
      when(
        () => api.listAgents(projectId: "p1", pluginId: "plugin-1"),
      ).thenAnswer(
        (_) async => failureSource == _LegacyOptionsFailureSource.agents
            ? ApiResponse<Agents>.error(error)
            : ApiResponse.success(const Agents(agents: [])),
      );
      when(
        () => api.listProviders(projectId: "p1", pluginId: "plugin-1"),
      ).thenAnswer(
        (_) async => failureSource == _LegacyOptionsFailureSource.providers
            ? ApiResponse<ProviderListResponse>.error(error)
            : ApiResponse.success(const ProviderListResponse(connectedOnly: false, items: [])),
      );
      when(
        () => api.listCommands(projectId: "p1", pluginId: "plugin-1"),
      ).thenAnswer(
        (_) async => failureSource == _LegacyOptionsFailureSource.commands
            ? ApiResponse<CommandListResponse>.error(error)
            : ApiResponse.success(const CommandListResponse(items: [])),
      );

      final result = await repository.loadLegacySessionOptions(projectId: "p1", pluginId: "plugin-1");

      expect(
        result,
        isA<LegacySessionOptionsRepositoryPartial>()
            .having((value) => value.errors.single.source.name, "source", failureSource.name)
            .having((value) => value.errors.single.error, "error", error),
        reason: "failed to map $failureSource",
      );
      verify(() => api.listAgents(projectId: "p1", pluginId: "plugin-1")).called(1);
      verify(() => api.listProviders(projectId: "p1", pluginId: "plugin-1")).called(1);
      verify(() => api.listCommands(projectId: "p1", pluginId: "plugin-1")).called(1);
    }
  });

  test("loadLegacySessionOptions preserves every source error", () async {
    final api = MockSessionApi();
    final repository = SessionRepository(api: api);
    final agentsError = ApiError.generic();
    final commandsError = ApiError.generic();
    when(
      () => api.listAgents(projectId: "p1", pluginId: "plugin-1"),
    ).thenAnswer((_) async => ApiResponse<Agents>.error(agentsError));
    when(
      () => api.listProviders(projectId: "p1", pluginId: "plugin-1"),
    ).thenAnswer(
      (_) async => ApiResponse.success(const ProviderListResponse(connectedOnly: false, items: [])),
    );
    when(
      () => api.listCommands(projectId: "p1", pluginId: "plugin-1"),
    ).thenAnswer((_) async => ApiResponse<CommandListResponse>.error(commandsError));

    final result = await repository.loadLegacySessionOptions(projectId: "p1", pluginId: "plugin-1");

    expect(
      result,
      isA<LegacySessionOptionsRepositoryPartial>().having(
        (value) => value.errors.map((failure) => (failure.source, failure.error)),
        "errors",
        [
          (LegacySessionOptionSource.agents, agentsError),
          (LegacySessionOptionSource.commands, commandsError),
        ],
      ),
    );
  });

  test("loadSessionOptions maps a successful aggregate", () async {
    final api = MockSessionApi();
    final repository = SessionRepository(api: api);
    const response = SessionOptionsResponse(
      agents: Agents(agents: <AgentInfo>[]),
      providers: ProviderListResponse(items: <ProviderInfo>[], connectedOnly: false),
      commands: CommandListResponse(items: <CommandInfo>[]),
      lastUsedPromptDefaults: SessionPromptDefaults(
        agent: "review",
        model: AgentModel(providerID: "provider-1", modelID: "model-1", variant: "high"),
      ),
      lastUsedAccountId: null,
    );
    when(
      () => api.loadSessionOptions(
        projectId: "p1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.dynamic,
      ),
    ).thenAnswer((_) async => ApiResponse.success(response));

    final result = await repository.loadSessionOptions(
      projectId: "p1",
      pluginId: "plugin-1",
      mode: SessionOptionsRequestMode.dynamic,
    );

    expect(
      result,
      isA<SessionOptionsRepositoryAvailable>()
          .having((value) => value.catalog.agents, "agents", response.agents.agents)
          .having((value) => value.catalog.providers, "providers", response.providers.items)
          .having((value) => value.catalog.commands, "commands", response.commands.items)
          .having(
            (value) => value.catalog.lastUsedPromptDefaults,
            "last used prompt defaults",
            response.lastUsedPromptDefaults,
          ),
    );
  });

  test("loadSessionOptions maps an unsupported aggregate route", () async {
    final api = MockSessionApi();
    final repository = SessionRepository(api: api);
    when(
      () => api.loadSessionOptions(
        projectId: "p1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.cacheOnly,
      ),
    ).thenAnswer(
      (_) async => ApiResponse.error(
        ApiError.nonSuccessCode(errorCode: 404, rawErrorString: null),
      ),
    );

    final result = await repository.loadSessionOptions(
      projectId: "p1",
      pluginId: "plugin-1",
      mode: SessionOptionsRequestMode.cacheOnly,
    );

    expect(result, isA<SessionOptionsRepositoryUnsupported>());
  });

  test("loadSessionOptions maps every typed code independently of HTTP status", () async {
    final cases = <(SessionOptionsErrorCode, int, Type)>[
      (SessionOptionsErrorCode.cacheUnavailable, 400, SessionOptionsRepositoryCacheUnavailable),
      (SessionOptionsErrorCode.projectNotFound, 503, SessionOptionsRepositoryProjectNotFound),
      (SessionOptionsErrorCode.authenticationRequired, 401, SessionOptionsRepositoryAuthenticationRequired),
      (SessionOptionsErrorCode.refreshFailedRetained, 502, SessionOptionsRepositoryRefreshFailedRetained),
      (SessionOptionsErrorCode.refreshFailedUnavailable, 418, SessionOptionsRepositoryRefreshFailedUnavailable),
    ];

    for (final (code, status, expectedType) in cases) {
      final api = MockSessionApi();
      final repository = SessionRepository(api: api);
      when(
        () => api.loadSessionOptions(
          projectId: "p1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.forceRefresh,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.nonSuccessCode(
            errorCode: status,
            rawErrorString: jsonEncode(
              SessionOptionsErrorResponse(
                code: code,
                actionHint: code == SessionOptionsErrorCode.authenticationRequired ? "Authenticate locally." : null,
              ).toJson(),
            ),
          ),
        ),
      );

      final result = await repository.loadSessionOptions(
        projectId: "p1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.forceRefresh,
      );

      expect(result.runtimeType, expectedType, reason: "failed to map $code from HTTP $status");
      expect(result, isNot(isA<SessionOptionsRepositoryFailure>()));
      if (result case SessionOptionsRepositoryAuthenticationRequired(:final actionHint)) {
        expect(actionHint, "Authenticate locally.");
      }
    }
  });

  test("authentication-required errors without usable guidance remain ordinary failures", () async {
    for (final body in <Map<String, dynamic>>[
      const {"code": "authenticationRequired"},
      const {"code": "authenticationRequired", "actionHint": "   "},
    ]) {
      final api = MockSessionApi();
      final repository = SessionRepository(api: api);
      when(
        () => api.loadSessionOptions(
          projectId: "p1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.forceRefresh,
        ),
      ).thenAnswer(
        (_) async => ApiResponse.error(
          ApiError.nonSuccessCode(
            errorCode: 503,
            rawErrorString: jsonEncode(body),
          ),
        ),
      );

      final result = await repository.loadSessionOptions(
        projectId: "p1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.forceRefresh,
      );

      expect(result, isA<SessionOptionsRepositoryFailure>());
    }
  });

  test("normalized plugin authentication failure remains a typed refresh failure", () async {
    final api = MockSessionApi();
    final repository = SessionRepository(api: api);
    when(
      () => api.loadSessionOptions(
        projectId: "p1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.forceRefresh,
      ),
    ).thenAnswer(
      (_) async => ApiResponse.error(
        ApiError.nonSuccessCode(
          errorCode: 502,
          rawErrorString: jsonEncode(
            const SessionOptionsErrorResponse(
              code: SessionOptionsErrorCode.refreshFailedRetained,
              actionHint: null,
            ).toJson(),
          ),
        ),
      ),
    );

    final result = await repository.loadSessionOptions(
      projectId: "p1",
      pluginId: "plugin-1",
      mode: SessionOptionsRequestMode.forceRefresh,
    );

    expect(result, isA<SessionOptionsRepositoryRefreshFailedRetained>());
    expect(result, isNot(isA<NotAuthenticatedError>()));
  });

  test("unknown and malformed aggregate errors remain ordinary failures", () async {
    for (final body in <String>[
      jsonEncode(const {"code": "futureCode"}),
      "not-json",
    ]) {
      final api = MockSessionApi();
      final repository = SessionRepository(api: api);
      final error = ApiError.nonSuccessCode(errorCode: 599, rawErrorString: body);
      when(
        () => api.loadSessionOptions(
          projectId: "p1",
          pluginId: "plugin-1",
          mode: SessionOptionsRequestMode.dynamic,
        ),
      ).thenAnswer((_) async => ApiResponse.error(error));

      final result = await repository.loadSessionOptions(
        projectId: "p1",
        pluginId: "plugin-1",
        mode: SessionOptionsRequestMode.dynamic,
      );

      expect(result, isA<SessionOptionsRepositoryFailure>().having((value) => value.error, "error", error));
    }
  });

  group("getMessagesThrough", () {
    Future<SessionMessagesThroughResult> throughFor({required ApiResponse<MessageWithPartsResponse> response}) {
      final api = MockSessionApi();
      when(
        () => api.getMessagesThrough(
          computer: any(named: "computer"),
          sessionId: "s1",
          throughSeq: 2,
          before: 9,
          storedOnly: false,
        ),
      ).thenAnswer((_) async => response);
      return SessionRepository(api: api).getMessagesThrough(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "s1",
        throughSeq: 2,
        before: 9,
        storedOnly: false,
      );
    }

    test("passes the range through", () async {
      const response = MessageWithPartsResponse(
        messages: [],
        nextCursor: 2,
        replayedPromptDefaults: null,
        userMessagesBefore: 1,
        promptBefore: null,
        cannotContinueMessage: null,
      );

      final result = await throughFor(response: ApiResponse.success(response));

      expect(
        result,
        isA<SessionMessagesThroughAvailable>()
            .having((value) => value.messages, "messages", response.messages)
            .having((value) => value.olderMessagesCursor, "olderMessagesCursor", 2)
            .having((value) => value.userMessagesBefore, "userMessagesBefore", 1),
      );
    });

    test("keeps the route's own 404 a failure", () async {
      // A plugin that lost the transcript answers 404 through the route.
      final error = ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "session not found");

      final result = await throughFor(response: ApiResponse.error(error));

      expect(result, isA<SessionMessagesThroughFailure>().having((value) => value.error, "error", error));
    });

    test("keeps any other status a failure", () async {
      final error = ApiError.nonSuccessCode(errorCode: 400, rawErrorString: "throughSeq must be lower than before");

      final result = await throughFor(response: ApiResponse.error(error));

      expect(result, isA<SessionMessagesThroughFailure>().having((value) => value.error, "error", error));
    });
  });

  group("getPromptIndex", () {
    Future<SessionPromptIndexResult> indexFor({required ApiResponse<SessionPromptIndexResponse> response}) {
      final api = MockSessionApi();
      when(
        () => api.getPromptIndex(
          computer: any(named: "computer"),
          sessionId: "s1",
        ),
      ).thenAnswer((_) async => response);
      return SessionRepository(api: api).getPromptIndex(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "s1",
      );
    }

    test("passes the entries through", () async {
      const entries = [
        SessionPromptIndexEntry.opener(
          invocation: null,
          messageId: "m1",
          seq: 1,
          number: 1,
          createdAt: null,
          preview: "Hi",
        ),
      ];

      final result = await indexFor(response: ApiResponse.success(const SessionPromptIndexResponse(entries: entries)));

      expect(result, isA<SessionPromptIndexAvailable>().having((value) => value.entries, "entries", entries));
    });

    test("reads only the router's 404 as a bridge that predates the route", () async {
      final unsupported = await indexFor(
        response: ApiResponse.error(
          ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "no handler found for POST /session/prompts"),
        ),
      );
      final failed = await indexFor(
        response: ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "session not found")),
      );

      expect(unsupported, isA<SessionPromptIndexUnsupported>());
      expect(failed, isA<SessionPromptIndexFailure>());
    });
  });

  group("startSessionProcess", () {
    Future<SessionProcessStartResult> startFor({required ApiResponse<StartSessionProcessResponse> response}) {
      final api = MockSessionApi();
      when(
        () => api.startSessionProcess(
          computer: any(named: "computer"),
          sessionId: "s1",
        ),
      ).thenAnswer((_) async => response);
      return SessionRepository(api: api).startSessionProcess(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "s1",
      );
    }

    test("a started session is ready, a refusal keeps its reason, and an error fails", () async {
      final started = await startFor(response: ApiResponse.success(const StartSessionProcessResponse.started()));
      final refused = await startFor(
        response: ApiResponse.success(const StartSessionProcessResponse.refused(message: "Folder gone.")),
      );
      final failed = await startFor(
        response: ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "session not found")),
      );

      expect(started, isA<SessionProcessStartReady>());
      expect(refused, isA<SessionProcessStartRefused>().having((value) => value.message, "message", "Folder gone."));
      expect(failed, isA<SessionProcessStartFailure>());
    });
  });

  group("setPullRequestWatchAutoMerge", () {
    Future<PullRequestWatchAutoMergeResult> autoMergeFor({required ApiError error}) {
      final api = MockSessionApi();
      when(
        () => api.setPullRequestWatchAutoMerge(
          computer: any(named: "computer"),
          sessionId: "s1",
          repository: "acme/web",
          number: 7,
          enabled: true,
        ),
      ).thenAnswer((_) async => ApiResponse.error(error));
      return SessionRepository(
        api: api,
      ).setPullRequestWatchAutoMerge(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "s1",
        repository: "acme/web",
        number: 7,
        enabled: true,
      );
    }

    test("the bridge's 409 says why the ready pull request was not merged", () async {
      final result = await autoMergeFor(
        error: ApiError.nonSuccessCode(
          errorCode: 409,
          rawErrorString: jsonEncode(
            const PullRequestWatchMergeErrorResponse(
              reason: PullRequestMergeFailureReason.refused,
              detail: "Required review is missing",
            ).toJson(),
          ),
        ),
      );

      expect(
        result,
        isA<PullRequestWatchAutoMergeNotMerged>()
            .having((value) => value.reason, "reason", PullRequestMergeFailureReason.refused)
            .having((value) => value.detail, "detail", "Required review is missing"),
      );
    });

    test("any other error is a failed change", () async {
      final result = await autoMergeFor(error: ApiError.nonSuccessCode(errorCode: 409, rawErrorString: "conflict"));

      expect(result, isA<PullRequestWatchAutoMergeFailure>());
    });
  });

  group("getPromptPage", () {
    const newest = SessionPromptPagePosition.newest();

    Future<SessionPromptPageResult> pageFor({required ApiResponse<SessionPromptPageResponse> response}) {
      final api = MockSessionApi();
      when(
        () => api.getPromptPage(
          computer: any(named: "computer"),
          sessionId: "s1",
          position: newest,
          limit: 50,
        ),
      ).thenAnswer((_) async => response);
      return SessionRepository(api: api).getPromptPage(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "s1",
        position: newest,
        limit: 50,
      );
    }

    test("passes the page through", () async {
      final result = await pageFor(
        response: ApiResponse.success(
          const SessionPromptPageResponse(entries: [], olderCursor: 3, newerCursor: null, total: 9),
        ),
      );
      expect(
        result,
        isA<SessionPromptPageAvailable>()
            .having((value) => value.olderCursor, "olderCursor", 3)
            .having((value) => value.total, "total", 9),
      );
    });

    test("reads only the router's 404 as a bridge that predates the route", () async {
      expect(
        await pageFor(
          response: ApiResponse.error(
            ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "no handler found for POST /session/prompts/page"),
          ),
        ),
        isA<SessionPromptPageUnsupported>(),
      );
      expect(
        await pageFor(
          response: ApiResponse.error(ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "session not found")),
        ),
        isA<SessionPromptPageFailure>(),
      );
    });
  });

  group("searchSession", () {
    Future<SessionSearchResult> searchFor({required ApiResponse<SessionSearchResponse> response}) {
      final api = MockSessionApi();
      when(
        () => api.searchSession(
          computer: any(named: "computer"),
          sessionId: "s1",
          query: "cake",
          author: null,
          limit: 50,
          before: null,
        ),
      ).thenAnswer((_) async => response);
      return SessionRepository(
        api: api,
      ).searchSession(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "s1",
        query: "cake",
        author: null,
        limit: 50,
        before: null,
      );
    }

    test("passes the matches through", () async {
      final result = await searchFor(
        response: ApiResponse.success(const SessionSearchResponse.results(matches: [], nextCursor: 4, total: 12)),
      );
      expect(
        result,
        isA<SessionSearchAvailable>()
            .having((value) => value.nextCursor, "nextCursor", 4)
            .having((value) => value.total, "total", 12),
      );
    });

    test("a missing index, an unknown answer and an older bridge all mean the prompts alone", () async {
      for (final response in [
        ApiResponse.success(const SessionSearchResponse.notIndexed()),
        ApiResponse.success(const SessionSearchResponse.unknown()),
        ApiResponse<SessionSearchResponse>.error(
          ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "no handler found for POST /session/search"),
        ),
      ]) {
        expect(await searchFor(response: response), isA<SessionSearchNotIndexedResult>());
      }
      expect(await searchFor(response: ApiResponse.error(ApiError.generic())), isA<SessionSearchFailure>());
    });
  });

  group("searchPrompts", () {
    Future<SessionPromptSearchResult> searchFor({required ApiResponse<SessionPromptSearchResponse> response}) {
      final api = MockSessionApi();
      when(
        () => api.searchPrompts(
          computer: any(named: "computer"),
          sessionId: "s1",
          query: "deploy",
        ),
      ).thenAnswer((_) async => response);
      return SessionRepository(api: api).searchPrompts(
        computer: const OnlyComputer(bridgeId: "bridge-a"),
        sessionId: "s1",
        query: "deploy",
      );
    }

    test("passes the matches through", () async {
      const matches = [
        SessionPromptSearchMatch(
          messageId: "m1",
          excerpt: SessionPromptExcerpt(before: "", match: "deploy", after: " it"),
        ),
      ];

      final result = await searchFor(
        response: ApiResponse.success(const SessionPromptSearchResponse(matches: matches)),
      );

      expect(result, isA<SessionPromptSearchAvailable>().having((value) => value.matches, "matches", matches));
    });

    test("passes an error through as a failure", () async {
      final error = ApiError.nonSuccessCode(errorCode: 404, rawErrorString: "session not found");

      final result = await searchFor(response: ApiResponse.error(error));

      expect(result, isA<SessionPromptSearchFailure>().having((value) => value.error, "error", error));
    });
  });
}
