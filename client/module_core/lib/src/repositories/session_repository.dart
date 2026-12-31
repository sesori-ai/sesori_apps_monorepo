import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/session_api.dart";
import "../capabilities/relay/relay_client.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../foundation/models/composer/composer_attachment.dart";
import "../foundation/models/composer/prompt_send_failure.dart";
import "../foundation/models/session_options/session_options_request_mode.dart";
import "../logging/logging.dart";
import "models/pull_request_watch_auto_merge_result.dart";
import "models/session_abort_not_accepted_exception.dart";
import "models/session_abort_rejected_exception.dart";
import "models/session_message_window_result.dart";
import "models/session_messages_through_result.dart";
import "models/session_options_repository_result.dart";
import "models/session_process_start_result.dart";
import "models/session_prompt_index_result.dart";
import "models/session_prompt_page_result.dart";
import "models/session_prompt_search_result.dart";
import "models/session_rewind_result.dart";
import "models/session_search_result.dart";
import "models/tool_output_result.dart";

/// A message the bridge accepted: its session and the prompt id it was sent
/// under, which the message's echo carries.
typedef AcceptedMessage = ({String sessionId, String promptId});

@lazySingleton
class SessionRepository({
  required final SessionApi _api,
}) {
  final StreamController<AcceptedMessage> _acceptedMessages = StreamController.broadcast();

  Future<ApiResponse<Session>> setAutoContinuation({
    required OnlyComputer computer,
    required String sessionId,
    required bool enabled,
  }) {
    return _api.setAutoContinuation(computer: computer, sessionId: sessionId, enabled: enabled);
  }

  Future<ApiResponse<Session>> cancelWakeUp({
    required OnlyComputer computer,
    required String sessionId,
    required String wakeUpId,
  }) {
    return _api.cancelWakeUp(computer: computer, sessionId: sessionId, wakeUpId: wakeUpId);
  }

  Future<ApiResponse<StopBackgroundCommandResponse>> stopBackgroundCommand({
    required OnlyComputer computer,
    required String sessionId,
    required String commandId,
  }) {
    return _api.stopBackgroundCommand(computer: computer, sessionId: sessionId, commandId: commandId);
  }

  Future<ApiResponse<Session>> stopPullRequestWatch({
    required OnlyComputer computer,
    required String sessionId,
    required String repository,
    required int number,
  }) {
    return _api.stopPullRequestWatch(computer: computer, sessionId: sessionId, repository: repository, number: number);
  }

  Future<PullRequestWatchAutoMergeResult> setPullRequestWatchAutoMerge({
    required OnlyComputer computer,
    required String sessionId,
    required String repository,
    required int number,
    required bool enabled,
  }) async {
    final response = await _api.setPullRequestWatchAutoMerge(
      computer: computer,
      sessionId: sessionId,
      repository: repository,
      number: number,
      enabled: enabled,
    );
    return switch (response) {
      SuccessResponse(:final data) => PullRequestWatchAutoMergeUpdated(session: data),
      ErrorResponse(:final error) => _mapAutoMergeError(error: error),
    };
  }

  /// The bridge's 409 says why turning auto-merge on did not merge the ready
  /// pull request; any other error is a failed change.
  PullRequestWatchAutoMergeResult _mapAutoMergeError({required ApiError error}) {
    if (error case NonSuccessCodeError(errorCode: 409, :final rawErrorString?)) {
      try {
        final body = PullRequestWatchMergeErrorResponse.fromJson(jsonDecodeMap(rawErrorString));
        return PullRequestWatchAutoMergeNotMerged(reason: body.reason, detail: body.detail);
      } on Object catch (parseError, stackTrace) {
        logw("Auto-merge conflict carried no structured merge failure", parseError, stackTrace);
      }
    }
    return PullRequestWatchAutoMergeFailure(error: error);
  }

  Future<ApiResponse<Session>> setApprovalOverride({
    required OnlyComputer computer,
    required String sessionId,
    required SessionApprovalMode? approvalOverride,
  }) {
    return _api.setApprovalOverride(computer: computer, sessionId: sessionId, approvalOverride: approvalOverride);
  }

  Future<ApiResponse<SuccessEmptyResponse>> stopAcceptingEdits({
    required OnlyComputer computer,
    required String sessionId,
  }) {
    return _api.stopAcceptingEdits(computer: computer, sessionId: sessionId);
  }

  /// Throws typed exceptions only for exact non-mutating 409 outcomes.
  Future<ApiResponse<bool>> abortSession({
    required OnlyComputer computer,
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
  }) async {
    try {
      return switch (await _api.abortSession(computer: computer, sessionId: sessionId, subAgents: subAgents)) {
        SuccessResponse(:final data) => ApiResponse.success(data.subAgentsHandled),
        ErrorResponse(:final error) => ApiResponse.error(error),
      };
    } on SessionAbortApiRejectedException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        SessionAbortRejectedException(rejection: error.rejection, innerError: error),
        stackTrace,
      );
    } on SessionAbortApiNotAcceptedException catch (error, stackTrace) {
      Error.throwWithStackTrace(
        SessionAbortNotAcceptedException(refusal: error.refusal, innerError: error),
        stackTrace,
      );
    }
  }

  Future<ApiResponse<void>> replyToQuestion({
    required OnlyComputer computer,
    required String requestId,
    required String sessionId,
    required List<ReplyAnswer> answers,
  }) {
    return _api.replyToQuestion(computer: computer, requestId: requestId, sessionId: sessionId, answers: answers);
  }

  Future<ApiResponse<void>> rejectQuestion({
    required OnlyComputer computer,
    required String requestId,
    required String sessionId,
  }) {
    return _api.rejectQuestion(computer: computer, requestId: requestId, sessionId: sessionId);
  }

  Future<ApiResponse<MessageWithPartsResponse>> getMessages({
    required RequestComputer computer,
    required String sessionId,
    required int? limit,
    required int? before,
    required bool storedOnly,
  }) {
    return _api.getMessages(
      computer: computer,
      sessionId: sessionId,
      limit: limit,
      before: before,
      storedOnly: storedOnly,
    );
  }

  Future<SessionMessagesThroughResult> getMessagesThrough({
    required OnlyComputer computer,
    required String sessionId,
    required int throughSeq,
    required int before,
    required bool storedOnly,
  }) async {
    final response = await _api.getMessagesThrough(
      computer: computer,
      sessionId: sessionId,
      throughSeq: throughSeq,
      before: before,
      storedOnly: storedOnly,
    );
    return switch (response) {
      SuccessResponse(:final data) => SessionMessagesThroughAvailable(
        messages: data.messages,
        olderMessagesCursor: data.nextCursor,
        userMessagesBefore: data.userMessagesBefore,
        promptBefore: data.promptBefore,
      ),
      ErrorResponse(:final error) => SessionMessagesThroughFailure(error: error),
    };
  }

  /// Up to [limit] stored messages at [position], which need not reach the
  /// newest one.
  Future<SessionMessageWindowResult> getMessageWindow({
    required OnlyComputer computer,
    required String sessionId,
    required SessionMessageWindowPosition position,
    required int limit,
  }) async {
    final response = await _api.getMessageWindow(
      computer: computer,
      sessionId: sessionId,
      position: position,
      limit: limit,
    );
    return switch (response) {
      SuccessResponse(:final data) => SessionMessageWindowAvailable(
        messages: data.messages,
        olderCursor: data.olderCursor,
        newerCursor: data.newerCursor,
        promptBefore: data.promptBefore,
      ),
      // COMPATIBILITY 2026-12-31 (v2.0.3): a bridge without the
      // /session/messages/window route answers with the router's
      // route-not-found 404. Remove once no supported bridge predates it.
      ErrorResponse(:final error) when _isMissingRoute(error: error) => const SessionMessageWindowUnsupported(),
      ErrorResponse(:final error) => SessionMessageWindowFailure(error: error),
    };
  }

  Future<SessionPromptIndexResult> getPromptIndex({required OnlyComputer computer, required String sessionId}) async {
    final response = await _api.getPromptIndex(computer: computer, sessionId: sessionId);
    return switch (response) {
      SuccessResponse(:final data) => SessionPromptIndexAvailable(entries: data.entries),
      // COMPATIBILITY 2026-10-07 (v1.9.1): a bridge without the
      // /session/prompts route answers with the router's route-not-found 404.
      // A 404 from the route itself stays a failure. Remove once no supported
      // bridge predates the route.
      ErrorResponse(:final error) when _isMissingRoute(error: error) => const SessionPromptIndexUnsupported(),
      ErrorResponse(:final error) => SessionPromptIndexFailure(error: error),
    };
  }

  /// Starts [sessionId]'s harness process without running a turn, so reads
  /// that need the session live, such as its MCP servers, answer.
  Future<SessionProcessStartResult> startSessionProcess({
    required OnlyComputer computer,
    required String sessionId,
  }) async {
    final response = await _api.startSessionProcess(computer: computer, sessionId: sessionId);
    return switch (response) {
      SuccessResponse(data: StartSessionProcessStarted() || StartSessionProcessUnknown()) =>
        const SessionProcessStartReady(),
      SuccessResponse(data: StartSessionProcessRefused(:final message)) => SessionProcessStartRefused(message: message),
      ErrorResponse(:final error) => SessionProcessStartFailure(error: error),
    };
  }

  Future<SessionPromptSearchResult> searchPrompts({
    required OnlyComputer computer,
    required String sessionId,
    required String query,
  }) async {
    final response = await _api.searchPrompts(computer: computer, sessionId: sessionId, query: query);
    return switch (response) {
      SuccessResponse(:final data) => SessionPromptSearchAvailable(matches: data.matches),
      ErrorResponse(:final error) => SessionPromptSearchFailure(error: error),
    };
  }

  /// Up to [limit] of the session's prompts at [position].
  Future<SessionPromptPageResult> getPromptPage({
    required OnlyComputer computer,
    required String sessionId,
    required SessionPromptPagePosition position,
    required int limit,
  }) async {
    final response = await _api.getPromptPage(
      computer: computer,
      sessionId: sessionId,
      position: position,
      limit: limit,
    );
    return switch (response) {
      SuccessResponse(:final data) => SessionPromptPageAvailable(
        entries: data.entries,
        olderCursor: data.olderCursor,
        newerCursor: data.newerCursor,
        total: data.total,
      ),
      // COMPATIBILITY 2026-12-31 (v2.0.3): a bridge without the
      // /session/prompts/page route answers with the router's route-not-found
      // 404. Remove once no supported bridge predates it.
      ErrorResponse(:final error) when _isMissingRoute(error: error) => const SessionPromptPageUnsupported(),
      ErrorResponse(:final error) => SessionPromptPageFailure(error: error),
    };
  }

  /// Up to [limit] messages by [author], or by either side when null, that hold
  /// [query], newest first and older than [before].
  Future<SessionSearchResult> searchSession({
    required OnlyComputer computer,
    required String sessionId,
    required String query,
    required SessionSearchAuthor? author,
    required int limit,
    required int? before,
  }) async {
    final response = await _api.searchSession(
      computer: computer,
      sessionId: sessionId,
      query: query,
      author: author,
      limit: limit,
      before: before,
    );
    return switch (response) {
      SuccessResponse(data: SessionSearchResults(:final matches, :final nextCursor, :final total)) =>
        SessionSearchAvailable(matches: matches, nextCursor: nextCursor, total: total),
      SuccessResponse(data: SessionSearchNotIndexed() || SessionSearchUnknown()) =>
        const SessionSearchNotIndexedResult(),
      // COMPATIBILITY 2026-12-31 (v2.0.3): a bridge without the
      // /session/search route answers with the router's route-not-found 404.
      // Remove once no supported bridge predates it.
      ErrorResponse(:final error) when _isMissingRoute(error: error) => const SessionSearchNotIndexedResult(),
      ErrorResponse(:final error) => SessionSearchFailure(error: error),
    };
  }

  Future<ToolOutputResult> getToolOutput({
    required OnlyComputer computer,
    required String sessionId,
    required String messageId,
    required String partId,
  }) async {
    final response = await _api.getToolOutput(
      computer: computer,
      sessionId: sessionId,
      messageId: messageId,
      partId: partId,
    );
    return switch (response) {
      SuccessResponse(:final data) => ToolOutputAvailable(output: data.output, error: data.error),
      ErrorResponse(:final error) => ToolOutputFailure(error: error),
    };
  }

  /// Whether [error] is the bridge router's own 404 for a route it does not
  /// have, as opposed to a 404 a route returned.
  static bool _isMissingRoute({required ApiError error}) =>
      error is NonSuccessCodeError &&
      error.errorCode == 404 &&
      (error.rawErrorString?.startsWith("no handler found for ") ?? false);

  Future<ApiResponse<PendingQuestionResponse>> getPendingQuestions({required String sessionId}) {
    return _api.getPendingQuestions(sessionId: sessionId);
  }

  Future<ApiResponse<PendingExternalActionsResponse>> getPendingExternalActions({
    required OnlyComputer computer,
    required String sessionId,
  }) {
    return _api.getPendingExternalActions(computer: computer, sessionId: sessionId);
  }

  Future<ApiResponse<ExternalActionReplyResult>> replyToExternalAction({
    required OnlyComputer computer,
    required ReplyToExternalActionRequest request,
  }) {
    return _api.replyToExternalAction(computer: computer, request: request);
  }

  Future<ApiResponse<PendingFormsResponse>> getPendingForms({
    required OnlyComputer computer,
    required String sessionId,
  }) => _api.getPendingForms(computer: computer, sessionId: sessionId);

  Future<ApiResponse<FormReplyResult>> replyToForm({
    required OnlyComputer computer,
    required ReplyToFormRequest request,
  }) => _api.replyToForm(computer: computer, request: request);

  Future<ApiResponse<FormReplyResult>> declineForm({
    required OnlyComputer computer,
    required DeclineFormRequest request,
  }) => _api.declineForm(computer: computer, request: request);

  Future<ApiResponse<PageLookupResponse>> lookupPage({
    required OnlyComputer computer,
    required PageLookupRequest request,
  }) => _api.lookupPage(computer: computer, request: request);

  Future<ApiResponse<PageSubmitResult>> submitPage({
    required OnlyComputer computer,
    required SubmitPageRequest request,
  }) => _api.submitPage(request: request, computer: computer);

  Future<ApiResponse<PendingPermissionResponse>> getPendingPermissions({required String sessionId}) {
    return _api.getPendingPermissions(sessionId: sessionId);
  }

  Future<ApiResponse<SessionListResponse>> getChildren({required OnlyComputer computer, required String sessionId}) {
    return _api.getChildren(computer: computer, sessionId: sessionId);
  }

  Future<ApiResponse<SessionStatusResponse>> getSessionStatuses({required RequestComputer computer}) {
    return _api.getSessionStatuses(computer: computer);
  }

  Future<ApiResponse<Session>> getSession({required String sessionId}) {
    return _api.getSession(sessionId: sessionId);
  }

  Future<LegacySessionOptionsRepositoryResult> loadLegacySessionOptions({
    required String projectId,
    required String pluginId,
  }) async {
    final (agents, providers, commands) = await (
      _api.listAgents(projectId: projectId, pluginId: pluginId),
      _api.listProviders(projectId: projectId, pluginId: pluginId),
      _api.listCommands(projectId: projectId, pluginId: pluginId),
    ).wait;
    final catalog = SessionOptionsCatalog(
      agents: switch (agents) {
        SuccessResponse(:final data) => data.agents,
        ErrorResponse() => const <AgentInfo>[],
      },
      providers: switch (providers) {
        SuccessResponse(:final data) => data.items,
        ErrorResponse() => const <ProviderInfo>[],
      },
      providersConnectedOnly: switch (providers) {
        SuccessResponse(:final data) => data.connectedOnly,
        ErrorResponse() => false,
      },
      commands: switch (commands) {
        SuccessResponse(:final data) => data.items,
        ErrorResponse() => const <CommandInfo>[],
      },
      lastUsedPromptDefaults: null,
    );
    final errors = <LegacySessionOptionError>[
      if (agents case ErrorResponse(:final error))
        LegacySessionOptionError(source: LegacySessionOptionSource.agents, error: error),
      if (providers case ErrorResponse(:final error))
        LegacySessionOptionError(source: LegacySessionOptionSource.providers, error: error),
      if (commands case ErrorResponse(:final error))
        LegacySessionOptionError(source: LegacySessionOptionSource.commands, error: error),
    ];
    if (errors.isEmpty) return LegacySessionOptionsRepositoryAvailable(catalog: catalog);
    final anyAvailable = agents is SuccessResponse || providers is SuccessResponse || commands is SuccessResponse;
    return anyAvailable
        ? LegacySessionOptionsRepositoryPartial(catalog: catalog, errors: errors)
        : LegacySessionOptionsRepositoryFailure(errors: errors);
  }

  Future<SessionOptionsRepositoryResult> loadSessionOptions({
    required String projectId,
    required String pluginId,
    required SessionOptionsRequestMode mode,
  }) async {
    final response = await _api.loadSessionOptions(
      projectId: projectId,
      pluginId: pluginId,
      mode: mode,
    );
    return _mapSessionOptionsResponse(response: response);
  }

  SessionOptionsRepositoryResult _mapSessionOptionsResponse({
    required ApiResponse<SessionOptionsResponse> response,
  }) {
    return switch (response) {
      SuccessResponse(:final data) => SessionOptionsRepositoryAvailable(
        catalog: SessionOptionsCatalog(
          agents: data.agents.agents,
          providers: data.providers.items,
          providersConnectedOnly: data.providers.connectedOnly,
          commands: data.commands.items,
          lastUsedPromptDefaults: data.lastUsedPromptDefaults,
        ),
        isStale: data.stale,
      ),
      ErrorResponse(:final error) => _mapSessionOptionsError(error: error),
    };
  }

  SessionOptionsRepositoryResult _mapSessionOptionsError({required ApiError error}) {
    if (error case NonSuccessCodeError(:final errorCode, :final rawErrorString)) {
      if (rawErrorString != null) {
        try {
          final response = SessionOptionsErrorResponse.fromJson(jsonDecodeMap(rawErrorString));
          final actionHint = response.actionHint?.trim();
          return switch (response.code) {
            SessionOptionsErrorCode.cacheUnavailable => const SessionOptionsRepositoryCacheUnavailable(),
            SessionOptionsErrorCode.projectNotFound => SessionOptionsRepositoryProjectNotFound(error: error),
            SessionOptionsErrorCode.authenticationRequired when actionHint != null && actionHint.isNotEmpty =>
              SessionOptionsRepositoryAuthenticationRequired(actionHint: actionHint),
            SessionOptionsErrorCode.authenticationRequired => SessionOptionsRepositoryFailure(error: error),
            SessionOptionsErrorCode.refreshFailedRetained => const SessionOptionsRepositoryRefreshFailedRetained(),
            SessionOptionsErrorCode.refreshFailedUnavailable =>
              const SessionOptionsRepositoryRefreshFailedUnavailable(),
            SessionOptionsErrorCode.unknown => SessionOptionsRepositoryFailure(error: error),
          };
        } on Object {
          // Route absence is classified below; other transport failures retain
          // the original error as their explicit observable outcome.
        }
      }
      if (errorCode == 404) return const SessionOptionsRepositoryUnsupported();
    }
    return SessionOptionsRepositoryFailure(error: error);
  }

  Future<ApiResponse<void>> sendMessage({
    required OnlyComputer computer,
    required String sessionId,
    required String promptId,
    required String text,
    required List<ComposerAttachment> attachments,
    required String? agent,
    required PromptModel? model,
    required SessionVariant? variant,
    required bool fastMode,
    required String? command,
    required CommandSource? commandSource,
  }) async {
    final response = await _api.sendMessage(
      computer: computer,
      sessionId: sessionId,
      promptId: promptId,
      text: text,
      attachments: attachments,
      agent: agent,
      model: _normalizeModel(model: model),
      variant: variant,
      fastMode: fastMode,
      command: command?.normalize(),
      commandSource: commandSource,
    );
    if (response is SuccessResponse && !_acceptedMessages.isClosed) {
      _acceptedMessages.add((sessionId: sessionId, promptId: promptId));
    }
    return response;
  }

  /// Each message the bridge accepted from [sendMessage].
  Stream<AcceptedMessage> get acceptedMessages => _acceptedMessages.stream;

  @disposeMethod
  Future<void> dispose() => _acceptedMessages.close();

  /// Edits [messageId], a user message that opens a turn: the bridge removes
  /// it and every later message, then sends [text] and [attachments] instead.
  Future<SessionRewindResult> rewindSession({
    required OnlyComputer computer,
    required String sessionId,
    required String messageId,
    required String promptId,
    required String text,
    required List<ComposerAttachment> attachments,
    required String? agent,
    required PromptModel? model,
    required SessionVariant? variant,
    required bool fastMode,
  }) async {
    final response = await _api.rewindSession(
      computer: computer,
      sessionId: sessionId,
      messageId: messageId,
      promptId: promptId,
      text: text,
      attachments: attachments,
      agent: agent,
      model: _normalizeModel(model: model),
      variant: variant,
      fastMode: fastMode,
    );
    return switch (response) {
      SuccessResponse() => const SessionRewindAccepted(),
      ErrorResponse(:final NonSuccessCodeError error) when error.errorCode >= 400 && error.errorCode < 500 =>
        switch (_branchErrorResponse(error: error)) {
          SessionBranchErrorResponse(code: SessionBranchErrorCode.sessionBusy) => const SessionRewindBusy(),
          SessionBranchErrorResponse(code: SessionBranchErrorCode.branchPointUnavailable, :final message) =>
            SessionRewindUnavailable(reason: message),
          SessionBranchErrorResponse(code: SessionBranchErrorCode.staleSessionOptions) =>
            const SessionRewindOptionsChanged(),
          SessionBranchErrorResponse(code: SessionBranchErrorCode.refused, :final message) => SessionRewindRejected(
            reason: message,
          ),
          // Fork-only codes never answer an edit.
          SessionBranchErrorResponse(
            code: SessionBranchErrorCode.nothingToFork ||
                SessionBranchErrorCode.worktreeBranchMissing ||
                SessionBranchErrorCode.unknown,
          ) =>
            const SessionRewindRejected(reason: null),
          // Without a refusal the bridge may have rewound before failing, so
          // this stays a failure the same prompt id can retry.
          null => SessionRewindFailed(error: error),
        },
      ErrorResponse(error: NotAuthenticatedError()) => const SessionRewindRejected(reason: null),
      ErrorResponse(:final error) => SessionRewindFailed(error: error),
    };
  }

  static SessionBranchErrorResponse? _branchErrorResponse({required NonSuccessCodeError error}) {
    if (error.rawErrorString case final raw?) {
      try {
        return SessionBranchErrorResponse.fromJson(jsonDecodeMap(raw));
      } on Object catch (parseError, stackTrace) {
        logw("Session branch error carried no structured refusal", parseError, stackTrace);
      }
    }
    return null;
  }

  PromptModel? _normalizeModel({required PromptModel? model}) {
    final normalizedProviderID = model?.providerID.normalize();
    final normalizedModelID = model?.modelID.normalize();
    if (normalizedProviderID == null || normalizedModelID == null) return null;
    return PromptModel(providerID: normalizedProviderID, modelID: normalizedModelID);
  }

  static bool isStalePromptOptionsError({required ApiError error}) =>
      _sendPromptErrorResponse(error: error)?.code == SendPromptErrorCode.staleSessionOptions;

  /// Only a client-error answer proves the prompt was not accepted. A 5xx (an
  /// OpenCode 502 can still run the prompt), a transport error or a timeout
  /// may have reached the harness anyway.
  static PromptSendFailure sendFailureFor({required ApiError error}) => switch (error) {
    NonSuccessCodeError(errorCode: >= 400 && < 500) => _rejectedSend(
      response: _sendPromptErrorResponse(error: error),
    ),
    NotAuthenticatedError() => const PromptSendFailure.rejected(reason: null),
    DartHttpClientError(
      innerError: TimeoutException() || RelayResponseLostException(),
    ) =>
      const PromptSendFailure.uncertain(mayHaveArrived: true),
    // The bridge answers 503 when it never handed the prompt over, almost
    // always, and any other server error when it doesn't know the outcome.
    NonSuccessCodeError(errorCode: 503) => const PromptSendFailure.uncertain(mayHaveArrived: false),
    NonSuccessCodeError(errorCode: >= 500 && < 600) => const PromptSendFailure.uncertain(mayHaveArrived: true),
    NonSuccessCodeError() ||
    DartHttpClientError() ||
    GenericError() ||
    EmptyResponseError() ||
    JsonParsingError() => const PromptSendFailure.uncertain(mayHaveArrived: false),
  };

  static PromptSendFailure _rejectedSend({required SendPromptErrorResponse? response}) => switch (response?.code) {
    SendPromptErrorCode.staleSessionOptions => const PromptSendFailure.optionsChanged(),
    SendPromptErrorCode.refused when response?.refusalReason == SendPromptRefusalReason.sessionOpenElsewhere =>
      const PromptSendFailure.sessionOpenElsewhere(),
    SendPromptErrorCode.refused => PromptSendFailure.rejected(reason: response?.message),
    SendPromptErrorCode.unknown || null => const PromptSendFailure.rejected(reason: null),
  };

  static SendPromptErrorResponse? _sendPromptErrorResponse({required ApiError error}) {
    if (error case NonSuccessCodeError(:final rawErrorString?)) {
      try {
        return SendPromptErrorResponse.fromJson(jsonDecodeMap(rawErrorString));
      } on Object {
        // Older bridges answer with plain-text errors, which carry no
        // structured send error.
      }
    }
    return null;
  }

  Future<ApiResponse<QueuedPromptResponse>> getQueuedPrompts({required String sessionId}) {
    return _api.getQueuedPrompts(sessionId: sessionId);
  }

  Future<ApiResponse<void>> cancelQueuedPrompt({
    required OnlyComputer computer,
    required String sessionId,
    required String promptId,
  }) {
    return _api.cancelQueuedPrompt(computer: computer, sessionId: sessionId, promptId: promptId);
  }

  Future<ApiResponse<void>> retryQueuedPrompt({
    required OnlyComputer computer,
    required String sessionId,
    required String promptId,
  }) {
    return _api.retryQueuedPrompt(computer: computer, sessionId: sessionId, promptId: promptId);
  }
}
