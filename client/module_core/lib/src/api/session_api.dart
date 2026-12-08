import "dart:convert";
import "dart:typed_data";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../foundation/models/composer/composer_attachment.dart";
import "../foundation/models/session_options/session_options_request_mode.dart";
import "../logging/logging.dart";
import "../utils/bounded_json_encoder.dart";
import "client/relay_http_client.dart";

class const SessionCleanupApiRejectedException({required final SessionCleanupRejection rejection}) implements Exception;

/// A `confirm` stop the bridge refused because sub-agents are running.
class const SessionAbortApiRejectedException({required final SessionAbortRejection rejection}) implements Exception;

/// A typed 409 proving the bridge performed no abort side effect.
class const SessionAbortApiNotAcceptedException({
  required final SessionAbortNotPerformedRefusal refusal,
  required final Object innerError,
}) implements Exception;

@lazySingleton
class SessionApi({required final RelayHttpApiClient _client}) {
  static const Duration _attachmentRequestTimeout = Duration(minutes: 2);

  final BoundedJsonEncoder _attachmentEncoder = BoundedJsonEncoder(
    chunkSize: BoundedJsonEncoder.defaultChunkSize,
    yieldTurn: BoundedJsonEncoder.eventLoopTurn,
  );

  Future<ApiResponse<Agents>> listAgents({required String projectId, required String pluginId}) {
    return _client.post(
      "/agent",
      fromJson: Agents.fromJson,
      body: PluginProjectIdRequest(projectId: projectId, pluginId: pluginId),
    );
  }

  Future<ApiResponse<ProviderListResponse>> listProviders({required String projectId, required String pluginId}) {
    return _client.post(
      "/provider",
      fromJson: ProviderListResponse.fromJson,
      body: PluginProjectIdRequest(projectId: projectId, pluginId: pluginId),
    );
  }

  Future<ApiResponse<CommandListResponse>> listCommands({required String projectId, required String pluginId}) {
    return _client.post(
      "/command",
      fromJson: CommandListResponse.fromJson,
      body: PluginProjectIdRequest(projectId: projectId, pluginId: pluginId),
    );
  }

  /// Discovery can legitimately outlast an ordinary request: a backend that
  /// indexes its command catalog on first use keeps the bridge waiting, and
  /// OpenCode has been measured past half a minute on a cold server. This is the
  /// outer deadline of that chain, so it must exceed every bridge-side one;
  /// abandoning the request here would report a transport failure for a
  /// slow-but-healthy catalog the bridge is about to return.
  static const Duration _optionsTimeout = Duration(minutes: 2);

  Future<ApiResponse<SessionOptionsResponse>> loadSessionOptions({
    required String projectId,
    required String pluginId,
    required SessionOptionsRequestMode mode,
  }) {
    return _client.post(
      "/session/options",
      fromJson: SessionOptionsResponse.fromJson,
      body: PluginProjectIdRequest(projectId: projectId, pluginId: pluginId),
      queryParameters: switch (mode) {
        SessionOptionsRequestMode.dynamic => null,
        SessionOptionsRequestMode.cacheOnly => const {"refresh": "false"},
        SessionOptionsRequestMode.forceRefresh => const {"refresh": "true"},
      },
      timeout: _optionsTimeout,
    );
  }

  /// Creation can start a cold harness and prepare a git worktree before the
  /// first prompt is accepted, and the cold budgets of those stages exceed an
  /// ordinary request's deadline. The submitted message is already on screen
  /// while it runs, so a longer honest wait beats reporting a slow success as
  /// an uncertain failure.
  static const Duration _createTimeout = Duration(seconds: 180);

  Future<ApiResponse<Session>> createSessionWithMessage({
    required String projectId,
    required String pluginId,
    required String text,
    required List<ComposerAttachment> attachments,
    required String? agent,
    required PromptModel? model,
    required SessionVariant? variant,
    required bool fastMode,
    required String? command,
    required CommandSource? commandSource,
    required bool dedicatedWorktree,
  }) {
    if (attachments.isEmpty) {
      return _client.post(
        "/session/create",
        fromJson: Session.fromJson,
        body: CreateSessionRequest(
          commandSource: commandSource,
          projectId: projectId,
          pluginId: pluginId,
          parts: _buildParts(text: text, attachments: attachments),
          agent: agent,
          model: model,
          variant: variant,
          fastMode: fastMode,
          command: command,
          dedicatedWorktree: dedicatedWorktree,
        ),
        timeout: _createTimeout,
      );
    }

    return _createSessionWithAttachments(
      projectId: projectId,
      pluginId: pluginId,
      text: text,
      attachments: attachments,
      agent: agent,
      model: model,
      variant: variant,
      fastMode: fastMode,
      command: command,
      commandSource: commandSource,
      dedicatedWorktree: dedicatedWorktree,
    );
  }

  Future<ApiResponse<Session>> _createSessionWithAttachments({
    required String projectId,
    required String pluginId,
    required String text,
    required List<ComposerAttachment> attachments,
    required String? agent,
    required PromptModel? model,
    required SessionVariant? variant,
    required bool fastMode,
    required String? command,
    required CommandSource? commandSource,
    required bool dedicatedWorktree,
  }) async {
    await BoundedJsonEncoder.eventLoopTurn();
    final request = CreateSessionRequest(
      commandSource: commandSource,
      projectId: projectId,
      pluginId: pluginId,
      parts: [if (text.isNotEmpty) PromptPart.text(text: text)],
      agent: agent,
      model: model,
      variant: variant,
      fastMode: fastMode,
      command: command,
      dedicatedWorktree: dedicatedWorktree,
    );
    return await _client.post(
      "/session/create",
      fromJson: Session.fromJson,
      body: await _attachmentEncoder.convertToString(
        value: _BoundedCreateSessionBody(request: request, attachments: attachments).toJson(),
      ),
      timeout: _createTimeout,
    );
  }

  Future<ApiResponse<void>> sendMessage({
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
  }) {
    return _client.post(
      "/session/prompt_async",
      fromJson: SuccessEmptyResponse.fromJson,
      body: SendPromptRequest(
        commandSource: commandSource,
        sessionId: sessionId,
        parts: _buildParts(text: text, attachments: attachments),
        agent: agent,
        model: model,
        variant: variant,
        fastMode: fastMode,
        command: command,
        promptId: promptId,
      ),
    );
  }

  /// Removes [messageId] and every later message, then sends the edit as the
  /// session's next prompt. Refusals answer `SessionBranchErrorResponse`.
  Future<ApiResponse<void>> rewindSession({
    required String sessionId,
    required String messageId,
    required String promptId,
    required String text,
    required List<ComposerAttachment> attachments,
    required String? agent,
    required PromptModel? model,
    required SessionVariant? variant,
    required bool fastMode,
  }) {
    return _client.post(
      "/session/rewind",
      fromJson: SuccessEmptyResponse.fromJson,
      body: RewindSessionRequest(
        sessionId: sessionId,
        messageId: messageId,
        promptId: promptId,
        parts: _buildParts(text: text, attachments: attachments),
        agent: agent,
        model: model,
        variant: variant,
        fastMode: fastMode,
      ),
      // A first-message edit creates a new harness session.
      timeout: _createTimeout,
    );
  }

  /// A new session holding [sessionId]'s conversation up to [point]. Answers
  /// the fork; refusals answer `SessionBranchErrorResponse`.
  Future<ApiResponse<Session>> forkSession({
    required String sessionId,
    required ForkPoint point,
    required bool recreateFromBase,
  }) {
    return _client.post(
      "/session/fork",
      fromJson: Session.fromJson,
      body: ForkSessionRequest(sessionId: sessionId, point: point, recreateFromBase: recreateFromBase),
      // The bridge creates a harness session and reads its history back.
      timeout: _createTimeout,
    );
  }

  /// The bridge-owned queued prompts for a session. Old bridges without the
  /// route answer an error, which callers degrade to an empty list.
  Future<ApiResponse<QueuedPromptResponse>> getQueuedPrompts({required String sessionId}) {
    return _client.post(
      "/session/queued_prompts",
      fromJson: QueuedPromptResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  /// Cancels a bridge-queued prompt before it dispatches to the harness.
  Future<ApiResponse<void>> cancelQueuedPrompt({required String sessionId, required String promptId}) {
    return _client.post(
      "/session/prompt/cancel",
      fromJson: SuccessEmptyResponse.fromJson,
      body: CancelQueuedPromptRequest(sessionId: sessionId, promptId: promptId),
    );
  }

  /// The text part leads and is only omitted for attachment-only prompts, so
  /// text-only payloads stay byte-identical to what older clients sent.
  static List<PromptPart> _buildParts({
    required String text,
    required List<ComposerAttachment> attachments,
  }) {
    return [
      if (text.isNotEmpty || attachments.isEmpty) PromptPart.text(text: text),
      for (final attachment in attachments)
        switch (attachment) {
          ComposerImageAttachment(:final mime, :final bytes, :final filename) => PromptPart.fileData(
            mime: mime,
            base64: base64Encode(bytes),
            filename: filename,
          ),
          ComposerFileAttachment(:final mime, :final bytes, :final filename) => PromptPart.fileData(
            mime: mime,
            base64: base64Encode(bytes),
            filename: filename,
          ),
          ComposerHostFileAttachment() => _hostFilePart(attachment: attachment),
        },
    ];
  }

  /// The bridge already holds the file, so it goes by its path on the
  /// bridge's computer and nothing is uploaded again.
  static PromptPart _hostFilePart({required ComposerHostFileAttachment attachment}) => PromptPart.filePath(
    mime: composerFileAttachmentMime,
    path: attachment.path,
    filename: attachment.filename,
  );

  Future<ApiResponse<Session>> archiveSession({
    required String sessionId,
    required bool deleteWorktree,
    required bool force,
  }) async {
    final response = await _client.patch(
      "/session/update/archive",
      fromJson: Session.fromJson,
      body: UpdateSessionArchiveRequest(
        sessionId: sessionId,
        archived: true,
        deleteWorktree: deleteWorktree,
        // COMPATIBILITY 2026-08-13 (v1.7.1): Published bridges require this
        // retired field. Remove it when v1.7.1 bridges are unsupported.
        deleteBranch: false,
        force: force,
      ),
    );

    _throwIfCleanupRejected(response);
    return response;
  }

  Future<ApiResponse<Session>> renameSession({required String sessionId, required String title}) {
    return _client.patch(
      "/session/title",
      fromJson: Session.fromJson,
      body: RenameSessionRequest(sessionId: sessionId, title: title),
    );
  }

  Future<ApiResponse<Session>> setAutoContinuation({required String sessionId, required bool enabled}) {
    return _client.patch(
      "/session/auto-continuation",
      fromJson: Session.fromJson,
      body: SetSessionAutoContinuationRequest(sessionId: sessionId, enabled: enabled),
    );
  }

  /// Cancels one of a root session's wake-ups. The bridge answers with the
  /// session, also when the wake-up was already gone.
  Future<ApiResponse<Session>> cancelWakeUp({required String sessionId, required String wakeUpId}) {
    return _client.post(
      "/session/wake-up/cancel",
      fromJson: Session.fromJson,
      body: CancelSessionWakeUpRequest(sessionId: sessionId, wakeUpId: wakeUpId),
    );
  }

  /// Stops one background command of a root session. A command that already
  /// ended answers stopped.
  Future<ApiResponse<StopBackgroundCommandResponse>> stopBackgroundCommand({
    required String sessionId,
    required String commandId,
  }) {
    return _client.post(
      "/session/background-command/stop",
      fromJson: StopBackgroundCommandResponse.fromJson,
      body: StopBackgroundCommandRequest(sessionId: sessionId, commandId: commandId),
    );
  }

  /// Stops watching one of a root session's pull requests. The bridge
  /// answers with the session, also when the watch was already gone.
  Future<ApiResponse<Session>> stopPullRequestWatch({
    required String sessionId,
    required String repository,
    required int number,
  }) {
    return _client.post(
      "/session/pull-request-watch/stop",
      fromJson: Session.fromJson,
      body: StopPullRequestWatchRequest(sessionId: sessionId, repository: repository, number: number),
    );
  }

  /// Turns auto-merge on or off for one of a root session's pull request
  /// watches. The bridge answers with the session, also when the watch was
  /// already gone.
  Future<ApiResponse<Session>> setPullRequestWatchAutoMerge({
    required String sessionId,
    required String repository,
    required int number,
    required bool enabled,
  }) {
    return _client.post(
      "/session/pull-request-watch/auto-merge",
      fromJson: Session.fromJson,
      body: SetPullRequestWatchAutoMergeRequest(
        sessionId: sessionId,
        repository: repository,
        number: number,
        enabled: enabled,
      ),
    );
  }

  Future<ApiResponse<Session>> setApprovalOverride({
    required String sessionId,
    required SessionApprovalMode? approvalOverride,
  }) {
    return _client.patch(
      "/session/approval-override",
      fromJson: Session.fromJson,
      body: SetSessionApprovalOverrideRequest(sessionId: sessionId, approvalOverride: approvalOverride),
    );
  }

  Future<ApiResponse<SuccessEmptyResponse>> stopAcceptingEdits({required String sessionId}) {
    return _client.post(
      "/session/stop-accepting-edits",
      fromJson: SuccessEmptyResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  /// The bridge waits up to 15 minutes for the source's summary, so the
  /// request outlives that wait.
  static const Duration _sendToSessionTimeout = Duration(minutes: 16);

  /// Sends [sourceSessionId] into [targetSessionId]. The bridge answers once
  /// the target has accepted the handoff, after the source has written its
  /// summary, or with a 409 [SendToSessionErrorResponse].
  Future<ApiResponse<SuccessEmptyResponse>> sendToSession({
    required String sourceSessionId,
    required String targetSessionId,
  }) {
    return _client.post(
      "/session/send-to-session",
      fromJson: SuccessEmptyResponse.fromJson,
      body: SendToSessionRequest(sourceSessionId: sourceSessionId, targetSessionId: targetSessionId),
      timeout: _sendToSessionTimeout,
    );
  }

  Future<ApiResponse<Session>> setPinned({required String sessionId, required bool pinned}) {
    return _client.patch(
      "/session/pinned",
      fromJson: Session.fromJson,
      body: SetSessionPinnedRequest(sessionId: sessionId, pinned: pinned),
    );
  }

  Future<ApiResponse<MoveSessionPinResponse>> movePin({required String sessionId, required String? afterSessionId}) {
    return _client.patch(
      "/session/pin-position",
      fromJson: MoveSessionPinResponse.fromJson,
      body: MoveSessionPinRequest(sessionId: sessionId, afterSessionId: afterSessionId),
    );
  }

  Future<ApiResponse<void>> deleteSession({
    required String sessionId,
    required bool deleteWorktree,
    required bool deleteSessionFolder,
    required bool force,
  }) async {
    final response = await _client.delete(
      "/session/delete",
      fromJson: SuccessEmptyResponse.fromJson,
      body: DeleteSessionRequest(
        sessionId: sessionId,
        deleteWorktree: deleteWorktree,
        // COMPATIBILITY 2026-08-13 (v1.7.1): Published bridges require this
        // retired field. Remove it when v1.7.1 bridges are unsupported.
        deleteBranch: false,
        force: force,
        deleteSessionFolder: deleteSessionFolder,
      ),
    );

    _throwIfCleanupRejected(response);
    return response;
  }

  void _throwIfCleanupRejected<T>(ApiResponse<T> response) {
    if (response case ErrorResponse(error: NonSuccessCodeError(errorCode: 409, rawErrorString: final rawBody))) {
      try {
        if (rawBody == null) {
          throw const FormatException("invalid cleanup rejection json");
        }
        final rejection = SessionCleanupRejection.fromJson(jsonDecodeMap(rawBody));
        throw SessionCleanupApiRejectedException(rejection: rejection);
      } on SessionCleanupApiRejectedException {
        rethrow;
      } on Object catch (e) {
        logw("Failed to parse 409 cleanup rejection body: ${e.toString()}");
        return;
      }
    }
  }

  Future<ApiResponse<SessionListResponse>> getChildren({required String sessionId}) {
    return _client.post(
      "/session/children",
      fromJson: SessionListResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  Future<ApiResponse<SessionStatusResponse>> getSessionStatuses() {
    return _client.get(
      "/session/status",
      fromJson: SessionStatusResponse.fromJson,
    );
  }

  Future<ApiResponse<SessionDiffSummaryResponse>> getSessionDiffSummary({required String sessionId}) {
    return _client.post(
      "/session/diff-summary",
      fromJson: SessionDiffSummaryResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  Future<ApiResponse<SessionDiffsResponse>> getSessionDiffs({required String sessionId}) {
    return _client.post(
      "/session/diffs",
      fromJson: SessionDiffsResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  Future<ApiResponse<Session>> getSession({required String sessionId}) {
    return _client.post(
      "/session/detail",
      fromJson: Session.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  Future<ApiResponse<SessionAttachmentResponse>> getAttachment({
    required String sessionId,
    required String attachmentId,
    required SessionAttachmentRendition rendition,
  }) {
    return _client.postWithTimeout(
      "/session/attachment",
      fromJson: SessionAttachmentResponse.fromJson,
      body: SessionAttachmentRequest(
        sessionId: sessionId,
        attachmentId: attachmentId,
        rendition: rendition,
      ),
      timeout: _attachmentRequestTimeout,
    );
  }

  /// A page of the session's messages. A null [limit] requests the whole
  /// transcript, which is also what an older bridge always returns.
  ///
  /// [storedOnly] asks the bridge to answer from its own store without waking
  /// the harness, for a session the client knows it cannot start. An older
  /// bridge ignores the flag and backfills as usual.
  Future<ApiResponse<MessageWithPartsResponse>> getMessages({
    required String sessionId,
    required int? limit,
    required int? before,
    required bool storedOnly,
  }) {
    return _client.post(
      "/session/messages",
      fromJson: MessageWithPartsResponse.fromJson,
      body: SessionMessagesRequest(
        sessionId: sessionId,
        limit: limit,
        before: before,
        attachmentDelivery: MessageAttachmentDelivery.storedReference,
        storedOnly: storedOnly,
        // A bridge that predates the field ignores it and sends full parts.
        toolOutputDelivery: ToolOutputDelivery.onExpand,
        // The open session view refetches on `session.history-refreshed`. A
        // bridge that predates the field ignores it and waits for the re-read.
        backgroundRefresh: true,
      ),
    );
  }

  /// The output and error of a tool part a page sent as a summary.
  Future<ApiResponse<SessionToolOutputResponse>> getToolOutput({
    required String sessionId,
    required String messageId,
    required String partId,
  }) {
    return _client.post(
      "/session/tool-output",
      fromJson: SessionToolOutputResponse.fromJson,
      body: SessionToolOutputRequest(sessionId: sessionId, messageId: messageId, partId: partId),
    );
  }

  /// Every message from [throughSeq] up to, but not including, [before], in
  /// one response.
  ///
  /// The response can carry a whole session, so it decodes off the UI isolate.
  Future<ApiResponse<MessageWithPartsResponse>> getMessagesThrough({
    required String sessionId,
    required int throughSeq,
    required int before,
    required bool storedOnly,
  }) {
    return _client.postDecodedInBackground(
      path: "/session/messages/through",
      fromJson: MessageWithPartsResponse.fromJson,
      body: SessionMessagesThroughRequest(
        sessionId: sessionId,
        throughSeq: throughSeq,
        before: before,
        attachmentDelivery: MessageAttachmentDelivery.storedReference,
        storedOnly: storedOnly,
        toolOutputDelivery: ToolOutputDelivery.onExpand,
      ),
      sensitiveResponse: false,
      timeout: RelayHttpApiClient.defaultRequestTimeout,
    );
  }

  /// One page of root sessions across the bridge's visible projects, with the
  /// counts behind each chip. A bridge that predates the route answers 404.
  Future<ApiResponse<SessionPageResponse>> getSessionPage({required SessionPageRequest request}) {
    // A page can hold a thousand sessions; decode off the UI isolate.
    return _client.postDecodedInBackground(
      path: "/sessions/page",
      fromJson: SessionPageResponse.fromJson,
      body: request,
      sensitiveResponse: false,
      timeout: RelayHttpApiClient.defaultRequestTimeout,
    );
  }

  /// Every prompt in the session's history, oldest first. A bridge that
  /// predates the route answers 404.
  Future<ApiResponse<SessionPromptIndexResponse>> getPromptIndex({required String sessionId}) {
    return _client.post(
      "/session/prompts",
      fromJson: SessionPromptIndexResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  /// Every prompt in the session's history that holds [query], oldest first.
  /// A bridge that predates the route answers 404.
  Future<ApiResponse<SessionPromptSearchResponse>> searchPrompts({required String sessionId, required String query}) {
    return _client.postDecodedInBackground(
      path: "/session/prompts/search",
      fromJson: SessionPromptSearchResponse.fromJson,
      body: SessionPromptSearchRequest(sessionId: sessionId, query: query),
      sensitiveResponse: false,
      timeout: RelayHttpApiClient.defaultRequestTimeout,
    );
  }

  /// Stops a session with the given sub-agent scope. Typed 409 bodies surface
  /// as their exact refusal/rejection; malformed or unknown bodies stay errors.
  Future<ApiResponse<SessionAbortResponse>> abortSession({
    required String sessionId,
    required SessionAbortSubAgentPolicy subAgents,
  }) async {
    final response = await _client.post(
      "/session/abort",
      fromJson: SessionAbortResponse.fromJson,
      body: AbortSessionRequest(sessionId: sessionId, subAgents: subAgents, useAtomicStop: true),
    );
    if (response case ErrorResponse(:final error) when error is NonSuccessCodeError) {
      final rawBody = error.rawErrorString;
      if (error.errorCode == 409 && rawBody != null) {
        try {
          final body = jsonDecodeMap(rawBody);
          if (body.containsKey("kind")) {
            final refusal = SessionAbortRefusal.fromJson(body);
            if (refusal case final SessionAbortNotPerformedRefusal notPerformed) {
              throw SessionAbortApiNotAcceptedException(refusal: notPerformed, innerError: error);
            }
            return response;
          }
          throw SessionAbortApiRejectedException(rejection: SessionAbortRejection.fromJson(body));
        } on SessionAbortApiNotAcceptedException {
          rethrow;
        } on SessionAbortApiRejectedException {
          rethrow;
        } on Object catch (e, st) {
          logw("Failed to parse 409 abort response body", e, st);
          return response;
        }
      }
    }
    return response;
  }

  /// Marks a session read ([read] == true) or unread ([read] == false).
  Future<ApiResponse<SuccessEmptyResponse>> markSessionSeen({
    required String sessionId,
    required bool read,
  }) {
    return _client.post(
      "/session/seen",
      fromJson: SuccessEmptyResponse.fromJson,
      body: MarkSessionSeenRequest(sessionId: sessionId, read: read),
    );
  }

  Future<ApiResponse<PendingQuestionResponse>> getPendingQuestions({required String sessionId}) {
    return _client.post(
      "/session/questions",
      fromJson: PendingQuestionResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  Future<ApiResponse<PendingExternalActionsResponse>> getPendingExternalActions({required String sessionId}) {
    // Authorization URLs must not be retained in response-error bodies.
    return _client.postWithTimeout(
      "/session/external-actions",
      fromJson: PendingExternalActionsResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
      timeout: const Duration(seconds: 30),
    );
  }

  Future<ApiResponse<ExternalActionReplyResult>> replyToExternalAction({
    required ReplyToExternalActionRequest request,
  }) {
    return _client.post(
      "/external-action/reply",
      fromJson: ExternalActionReplyResult.fromJson,
      body: request,
    );
  }

  Future<ApiResponse<PendingFormsResponse>> getPendingForms({required String sessionId}) => _client.postWithTimeout(
    "/session/forms",
    fromJson: PendingFormsResponse.fromJson,
    body: SessionIdRequest(sessionId: sessionId),
    timeout: const Duration(seconds: 30),
  );

  Future<ApiResponse<FormReplyResult>> replyToForm({required ReplyToFormRequest request}) => _client.postWithTimeout(
    "/form/reply",
    fromJson: FormReplyResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
  );

  Future<ApiResponse<FormReplyResult>> declineForm({required DeclineFormRequest request}) => _client.postWithTimeout(
    "/form/decline",
    fromJson: FormReplyResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
  );

  Future<ApiResponse<PageLookupResponse>> lookupPage({required PageLookupRequest request}) => _client.postWithTimeout(
    "/page",
    fromJson: PageLookupResponse.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
  );

  Future<ApiResponse<PageSubmitResult>> submitPage({required SubmitPageRequest request}) => _client.postWithTimeout(
    "/page/submit",
    fromJson: PageSubmitResult.fromJson,
    body: request,
    timeout: const Duration(seconds: 30),
  );

  Future<ApiResponse<PendingPermissionResponse>> getPendingPermissions({required String sessionId}) {
    return _client.post(
      "/session/permissions",
      fromJson: PendingPermissionResponse.fromJson,
      body: SessionIdRequest(sessionId: sessionId),
    );
  }

  Future<ApiResponse<void>> replyToQuestion({
    required String requestId,
    required String sessionId,
    required List<ReplyAnswer> answers,
  }) {
    return _client.post(
      "/question/reply",
      fromJson: SuccessEmptyResponse.fromJson,
      body: ReplyToQuestionRequest(requestId: requestId, sessionId: sessionId, answers: answers),
    );
  }

  Future<ApiResponse<void>> rejectQuestion({required String requestId, required String sessionId}) {
    return _client.post(
      "/question/reject",
      fromJson: SuccessEmptyResponse.fromJson,
      body: RejectQuestionRequest(requestId: requestId, sessionId: sessionId),
    );
  }
}

final class _BoundedCreateSessionBody({
  required final CreateSessionRequest request,
  required final List<ComposerAttachment> attachments,
}) {
  Map<String, dynamic> toJson() {
    return request.toJson()
      ..["parts"] = [
        for (final part in request.parts) part.toJson(),
        for (final attachment in attachments)
          switch (attachment) {
            ComposerImageAttachment(:final mime, :final bytes, :final filename) => _fileDataJson(
              mime: mime,
              bytes: bytes,
              filename: filename,
            ),
            ComposerFileAttachment(:final mime, :final bytes, :final filename) => _fileDataJson(
              mime: mime,
              bytes: bytes,
              filename: filename,
            ),
            ComposerHostFileAttachment() => SessionApi._hostFilePart(attachment: attachment).toJson(),
          },
      ];
  }

  static Map<String, dynamic> _fileDataJson({
    required String mime,
    required Uint8List bytes,
    required String? filename,
  }) => {
    "mime": mime,
    "base64": BoundedBase64Value(bytes: bytes),
    "filename": ?filename,
    "type": "file_data",
  };
}
