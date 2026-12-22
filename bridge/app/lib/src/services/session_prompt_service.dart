import "dart:async";
import "dart:math";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show buildWorktreeSystemContext;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show
        Log,
        PluginBranchPointUnavailableException,
        PluginOperationException,
        PluginPromptOrigin,
        PluginRefusalException,
        PluginSessionUnrestorableException,
        PluginStaleOptionsException;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/accepted_prompts_repository.dart";
import "../repositories/models/deliverable_prompt_part.dart";
import "../repositories/models/prompt_acceptance.dart";
import "../repositories/models/session_compaction_result.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/models/stored_session.dart";
import "../repositories/models/waiting_prompt.dart";
import "../repositories/random_hex_id.dart";
import "../repositories/scheduled_task_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_continuation_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/trackers/prompt_stamp.dart";
import "../server/models/left_behind_harness_exception.dart";
import "../server/services/left_behind_process_service.dart";
import "archived_session_validator.dart";
import "chat_history_service.dart";
import "prompt_part_delivery_service.dart";
import "session_branch_refused_exception.dart";
import "session_mutation_dispatcher.dart";
import "session_operation_dispatcher.dart";
import "session_options_service.dart";
import "session_prompt_refused_exception.dart";
import "session_view_service.dart";
import "stale_session_prompt_options_exception.dart";
import "waiting_prompt_service.dart";

class const SessionPromptDefaultsChange({
  required final String sessionId,
  required final SessionPromptDefaults promptDefaults,
});

/// The settings a prompt takes from a session's remembered prompt defaults.
typedef PromptSettings = ({SessionVariant? variant, bool fastMode, String? agent, PromptModel? model});

/// What a send asks its session's plugin to do with the prompt.
sealed class const _PromptSend();

/// A prompt; [mark] marks one the bridge wrote itself, such as a handoff from
/// another session or a notice, and a [runContext] note leads its parts for
/// the harness only.
final class const _PromptSendPrompt({
  required final BridgePromptMark? mark,
  required final String? runContext,
}) extends _PromptSend;

final class const _PromptSendCommand({
  required final String command,
  required final CommandSource? commandSource,
}) extends _PromptSend;

/// An edit: rewind to before [beforeMessageId], then send the prompt.
final class const _PromptSendRewind({required final String beforeMessageId}) extends _PromptSend;

class SessionPromptService({
  required final SessionRepository _sessionRepository,
  required final AcceptedPromptsRepository _acceptedPromptsRepository,
  required final WaitingPromptService _waitingPrompts,
  required final SessionOperationDispatcher _dispatcher,
  required final ArchivedSessionValidator _archivedSessionValidator,
  required final SessionOptionsService _sessionOptionsService,
  required final SessionContinuationRepository _continuations,
  required final SessionViewService _views,
  required final SessionMutationDispatcher _mutations,
  required final PromptPartDeliveryService _promptPartDelivery,
  required final ChatHistoryService _chatHistory,
  required final ScheduledTaskRepository _scheduledTasks,
  required final SesoriAgentRepository _sesoriAgents,
  required final LeftBehindProcessService _leftBehindProcesses,
}) {
  final StreamController<SessionPromptDefaultsChange> _promptDefaultsChangesController =
      StreamController<SessionPromptDefaultsChange>.broadcast(sync: true);

  /// Sessions of an earlier bridge whose harness never had a prompt.
  final Set<String> _unstartedSessionIds = {};

  Stream<SessionPromptDefaultsChange> get promptDefaultsChanges => _promptDefaultsChangesController.stream;

  Future<void> sendPrompt({
    required String sessionId,
    required String? promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required String? command,
    required CommandSource? commandSource,
    required BridgePromptMark? mark,
  }) {
    final send = _promptOrCommand(command: command, commandSource: commandSource, mark: mark, runContext: null);
    return _dispatcher.dispatch(
      sessionId: sessionId,
      operation: switch (send) {
        _PromptSendCommand() => SessionOperation.sendCommand,
        _PromptSendPrompt() || _PromptSendRewind() => SessionOperation.sendPrompt,
      },
      body: () => _sendPrompt(
        sessionId: sessionId,
        // Clients that predate prompt ids omit them; plugins always receive
        // one so queue entries and dedupe stay uniformly keyed.
        promptId: promptId ?? generatePromptId(),
        parts: parts,
        variant: variant,
        fastMode: fastMode,
        agent: agent,
        model: model,
        send: send,
        byUser: true,
        isResend: false,
      ),
    );
  }

  /// Stores the first message of the new session [sessionId], in the
  /// transaction that stores the session, so neither is ever left without the
  /// other. [sendFirstPrompt] then sends it.
  Future<void> keepFirstPrompt({required String sessionId, required CreateSessionRequest request}) =>
      _waitingPrompts.add(
        promptId: WaitingPromptService.firstPromptId(sessionId: sessionId),
        request: _firstPromptRequest(sessionId: sessionId, request: request),
        listedAs: QueuedPromptDispatchState.queued,
      );

  /// Sends what [keepFirstPrompt] stored. Throws when the harness refuses it,
  /// unless the bridge is stopping: the next one then sends it.
  Future<void> sendFirstPrompt({required String sessionId, required CreateSessionRequest request}) =>
      _dispatcher.dispatch(
        sessionId: sessionId,
        operation: SessionOperation.sendPrompt,
        body: () async {
          final promptId = WaitingPromptService.firstPromptId(sessionId: sessionId);
          if (!_waitingPrompts.takeUnsent(sessionId: sessionId, promptId: promptId)) return;
          try {
            await _recordUnstarted(sessionId: sessionId);
            await _sendKeptPrompt(
              promptId: promptId,
              request: _firstPromptRequest(sessionId: sessionId, request: request),
            );
          } on Object catch (error, stackTrace) {
            if (!_waitingPrompts.isShuttingDown) rethrow;
            Log.w("The first prompt of session $sessionId waits for the next bridge start", error, stackTrace);
          }
        },
      );

  static SendPromptRequest _firstPromptRequest({required String sessionId, required CreateSessionRequest request}) =>
      SendPromptRequest(
        sessionId: sessionId,
        parts: request.parts,
        agent: request.agent,
        model: request.model,
        command: request.command,
        commandSource: request.commandSource,
        variant: request.variant,
        fastMode: request.fastMode,
        promptId: WaitingPromptService.firstPromptId(sessionId: sessionId),
      );

  Future<void> _recordUnstarted({required String sessionId}) async {
    try {
      await _chatHistory.recordUnstarted(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("The first read of session $sessionId goes to its harness", error, stackTrace);
    }
  }

  /// Whether [promptId] is the first message its session was created with, and
  /// the chat has shown none since.
  Future<bool> _isPendingFirstPrompt({required String sessionId, required String promptId}) async =>
      promptId == WaitingPromptService.firstPromptId(sessionId: sessionId) &&
      !await _chatHistory.hasStoredPrompt(sessionId: sessionId);

  /// Sends again, in order, the prompts an earlier bridge stop left unsent.
  /// Returns once each is ahead of any prompt its session accepts later.
  Future<void> recoverWaitingPrompts() async {
    try {
      final (:unsent, :unstarted, :uncertain) = await _waitingPrompts.start();
      _unstartedSessionIds.addAll(unstarted);
      for (final sessionId in uncertain) {
        unawaited(_settleFirstPrompt(sessionId: sessionId));
      }
      for (final prompt in unsent) {
        unawaited(_resendWaitingPrompt(prompt: prompt));
      }
    } on Object catch (error, stackTrace) {
      // Its text can quote a row, and so what the user wrote.
      Log.w("Could not read the prompts an earlier bridge left (${error.runtimeType})", null, stackTrace);
    }
  }

  /// Looks for the first message of [sessionId] in the harness's own history,
  /// which holds nothing else. When it isn't there, the chat no longer shows it
  /// as sent, and the user decides. When the harness can't say, all stays as it
  /// is until the next start.
  Future<void> _settleFirstPrompt({required String sessionId}) async {
    try {
      await _dispatcher.dispatch(
        sessionId: sessionId,
        operation: SessionOperation.getSessionMessages,
        body: () async {
          if (!_waitingPrompts.isFirstPromptUncertain(sessionId: sessionId)) return;
          final isInHarness = await _harnessHasMessages(sessionId: sessionId);
          final shown = await _chatHistory.newestStoredMessage(sessionId: sessionId);
          if (isInHarness) {
            // Stopped before the harness had echoed it.
            if (shown == null) await _chatHistory.reimport(sessionId: sessionId);
          } else {
            _unstartedSessionIds.add(sessionId);
            await _publishRewound(sessionId: sessionId, removedMessageIds: [?shown?.id]);
            await _mutations.clearInterruption(sessionId: sessionId);
          }
          _waitingPrompts.settleFirstPrompt(sessionId: sessionId, isInHarness: isInHarness);
        },
      );
    } on Object catch (error, stackTrace) {
      Log.w("Could not settle the first prompt of session $sessionId", error, stackTrace);
    }
  }

  Future<bool> _harnessHasMessages({required String sessionId}) async {
    try {
      return (await _sessionRepository.getSessionMessages(sessionId: sessionId)).messages.isNotEmpty;
    } on PluginSessionUnrestorableException catch (error, stackTrace) {
      Log.w("The harness of session $sessionId can't restore it", error, stackTrace);
      return false;
    } on PluginOperationException catch (error) {
      if (!error.isNotFound) rethrow;
      return false;
    }
  }

  /// Several harnesses can't load a session that had no turn once they
  /// restarted, so the first prompt after an earlier bridge gets a new one.
  Future<void> _replaceUnstartedSession({required String sessionId, required bool fastMode}) async {
    if (!_unstartedSessionIds.contains(sessionId)) return;
    await _replaceHarnessSession(
      sessionId: sessionId,
      parts: const [],
      userVisibleText: null,
      variant: null,
      fastMode: fastMode,
      agent: null,
      model: null,
    );
    _unstartedSessionIds.remove(sessionId);
    await _recordUnstarted(sessionId: sessionId);
  }

  /// Sends a prompt that waits for the user because they ask for it. Returns
  /// whether it is sent now or was already, as for a repeat of a lost answer.
  Future<bool> retryQueuedPrompt({required String sessionId, required String promptId}) => _dispatcher.dispatch(
    sessionId: sessionId,
    operation: SessionOperation.sendPrompt,
    body: () async {
      await _archivedSessionValidator.requireNotArchived(sessionId: sessionId);
      final prompt = await _waitingPrompts.takeWaitingForUser(sessionId: sessionId, promptId: promptId);
      if (prompt == null) {
        return await _acceptedPromptsRepository.isAccepted(sessionId: sessionId, promptId: promptId);
      }
      await _sendKeptPrompt(promptId: promptId, request: prompt.request);
      return true;
    },
  );

  Future<void> _sendKeptPrompt({required String promptId, required SendPromptRequest request}) {
    return _sendPrompt(
      sessionId: request.sessionId,
      promptId: promptId,
      parts: request.parts,
      variant: request.variant,
      fastMode: request.fastMode,
      agent: request.agent,
      model: request.model,
      send: _promptOrCommand(
        command: request.command,
        commandSource: request.commandSource,
        mark: null,
        runContext: null,
      ),
      byUser: true,
      isResend: true,
    );
  }

  Future<void> _resendWaitingPrompt({required WaitingPrompt prompt}) async {
    final WaitingPrompt(:sessionId, :promptId) = prompt;
    try {
      await _dispatcher.dispatch(
        sessionId: sessionId,
        operation: SessionOperation.sendPrompt,
        body: () async {
          if (!_waitingPrompts.takeUnsent(sessionId: sessionId, promptId: promptId)) return;
          Log.i("Sending prompt $promptId of session $sessionId again: an earlier bridge never handed it over");
          await _sendKeptPrompt(promptId: promptId, request: prompt.request);
        },
      );
    } on Object catch (error, stackTrace) {
      Log.w("Could not send prompt $promptId of session $sessionId again", error, stackTrace);
    }
  }

  /// Edits [messageId], a prompt that opens a turn: removes it and every
  /// later message from the session's conversation, then sends [parts] in its
  /// place. Files are never touched.
  ///
  /// A send in every other respect: the same archived rejection, [promptId]
  /// dedupe (a retry of an accepted edit succeeds without rewinding again),
  /// attachment delivery and prompt defaults. Refusals are
  /// [SessionBranchRefusedException]s.
  Future<void> rewindAndSendPrompt({
    required String sessionId,
    required String messageId,
    required String promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
  }) {
    return _dispatcher.dispatch(
      sessionId: sessionId,
      operation: SessionOperation.rewindSession,
      body: () async {
        try {
          await _sendPrompt(
            sessionId: sessionId,
            promptId: promptId,
            parts: parts,
            variant: variant,
            fastMode: fastMode,
            agent: agent,
            model: model,
            send: _PromptSendRewind(beforeMessageId: messageId),
            byUser: true,
            isResend: false,
          );
        } on StaleSessionPromptOptionsException catch (error) {
          throw SessionBranchRefusedException(
            code: SessionBranchErrorCode.staleSessionOptions,
            message: error.message,
            cause: error.cause,
            causeStackTrace: error.causeStackTrace,
          );
        } on SessionPromptRefusedException catch (error) {
          throw SessionBranchRefusedException(
            code: SessionBranchErrorCode.refused,
            message: error.userFacingReason,
            cause: error.cause,
            causeStackTrace: error.causeStackTrace,
          );
        }
      },
    );
  }

  /// Sends a prompt the bridge starts itself (session sending, quota
  /// continuation) through [send], with the settings [sessionId]'s remembered
  /// [defaults] give.
  ///
  /// When the harness refuses those settings as stale, it recovers the way
  /// the app does: it rediscovers the catalog, corrects the agent, variant and
  /// fast mode with [correctedDefaults], and sends once more when that changed
  /// anything. The model is never replaced. A refusal the correction can't
  /// answer, such as a model the catalog no longer offers, is rethrown.
  Future<T> sendWithDefaults<T>({
    required String sessionId,
    required SessionPromptDefaults? defaults,
    required Future<T> Function(PromptSettings settings) send,
  }) async {
    try {
      return await send(settingsFrom(defaults: defaults));
    } on StaleSessionPromptOptionsException catch (error, stackTrace) {
      if (defaults == null) rethrow;
      final corrected = await _correctedAfterRefusal(
        defaults: defaults,
        target: "session $sessionId",
        catalog: () => _rediscoveredCatalog(sessionId: sessionId),
      );
      if (corrected == null) Error.throwWithStackTrace(error, stackTrace);
      return await send(settingsFrom(defaults: corrected));
    }
  }

  /// Sends a scheduled run's prompt through [send] with [settings], into an
  /// existing session or a new one of [pluginId] in [projectId], recovering
  /// from a stale refusal as [sendWithDefaults] does against that harness's
  /// catalog. Returns what [send] returns.
  Future<T> sendWithSettingsIn<T>({
    required String pluginId,
    required String projectId,
    required PromptSettings settings,
    required Future<T> Function(PromptSettings settings) send,
  }) async {
    try {
      return await send(settings);
    } on StaleSessionPromptOptionsException catch (error, stackTrace) {
      final model = settings.model;
      final corrected = await _correctedAfterRefusal(
        defaults: SessionPromptDefaults(
          agent: settings.agent,
          model: model == null
              ? null
              : AgentModel(providerID: model.providerID, modelID: model.modelID, variant: settings.variant?.id),
          fastMode: settings.fastMode,
        ),
        target: "a $pluginId session in project $projectId",
        catalog: () => _refreshedCatalog(pluginId: pluginId, projectId: projectId),
      );
      if (corrected == null) Error.throwWithStackTrace(error, stackTrace);
      return await send(settingsFrom(defaults: corrected));
    }
  }

  /// [defaults] corrected against the [catalog] rediscovered after a stale
  /// refusal, or null when the catalog can't be read, no longer offers the
  /// model, or the correction changes nothing.
  Future<SessionPromptDefaults?> _correctedAfterRefusal({
    required SessionPromptDefaults defaults,
    required String target,
    required Future<SessionOptionsResponse?> Function() catalog,
  }) async {
    final rediscovered = await catalog();
    if (rediscovered == null) return null;
    final corrected = correctedDefaults(defaults: defaults, catalog: rediscovered);
    if (corrected == null || corrected == defaults) return null;
    Log.i("Resending a bridge prompt to $target with options corrected against the harness catalog");
    return corrected;
  }

  /// Sends as [sendPrompt] does, for a caller that already holds the session's
  /// lane. It is the bridge's own send (a scheduled run, a quota continuation,
  /// a send-to-session summary request), never a person's prompt. A
  /// [runContext] note leads a text prompt, never a command's arguments, and a
  /// [mark] names what the bridge wrote.
  Future<PromptAcceptance> sendPromptAlreadyReserved({
    required String sessionId,
    required String promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required String? command,
    required CommandSource? commandSource,
    required BridgePromptMark? mark,
    required String? runContext,
  }) => _sendPrompt(
    sessionId: sessionId,
    promptId: promptId,
    parts: parts,
    variant: variant,
    fastMode: fastMode,
    agent: agent,
    model: model,
    send: _promptOrCommand(
      command: command,
      commandSource: commandSource,
      mark: mark,
      runContext: runContext,
    ),
    byUser: false,
    isResend: false,
  );

  static _PromptSend _promptOrCommand({
    required String? command,
    required CommandSource? commandSource,
    required BridgePromptMark? mark,
    required String? runContext,
  }) {
    final normalizedCommand = command?.trim();
    return normalizedCommand == null || normalizedCommand.isEmpty
        ? _PromptSendPrompt(mark: mark, runContext: runContext)
        : _PromptSendCommand(command: normalizedCommand, commandSource: commandSource);
  }

  Future<PromptAcceptance> _sendPrompt({
    required String sessionId,
    required String promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
    required _PromptSend send,
    // A person's own prompt, which hands a scheduled run's session back to
    // the user, so its completions push again.
    required bool byUser,
    // An accepted prompt that an earlier bridge stop left unsent.
    required bool isResend,
  }) async {
    // Inside the dispatched body, so this cannot race a concurrent archive on
    // the same family lane.
    await _archivedSessionValidator.requireNotArchived(sessionId: sessionId);
    // A client retries a send whose response was lost with the same id,
    // possibly hours later, when the plugin's own dedup may be gone (idle
    // reap, bridge restart). The lane keeps this check and the record below
    // atomic, and the repeat succeeds as the first send did.
    // A prompt still waiting here answers the same.
    if (!isResend &&
        (_waitingPrompts.holds(sessionId: sessionId, promptId: promptId) ||
            await _acceptedPromptsRepository.isAccepted(sessionId: sessionId, promptId: promptId))) {
      Log.i("Ignoring repeated prompt $promptId for session $sessionId: it was already accepted");
      return const PromptAcceptance(reachesAgent: null);
    }
    // A marked prompt is one the bridge wrote, even when a person's action
    // sent it (a send-to-session message).
    final origin = switch (send) {
      _PromptSendPrompt(mark: _?) => PluginPromptOrigin.sesori,
      _ when !byUser => PluginPromptOrigin.sesori,
      _ => PluginPromptOrigin.user,
    };
    // Built before the quota cancellation below, so an edit its own checks
    // refuse leaves a pending continuation alone.
    final sendToPlugin = switch (send) {
      _PromptSendPrompt(:final mark, :final runContext) => () async => await _sessionRepository.sendPrompt(
        sessionId: sessionId,
        promptId: promptId,
        origin: origin,
        parts: await _withFirstPromptContext(
          sessionId: sessionId,
          promptId: promptId,
          parts: [
            if (runContext != null) DeliverablePromptPart.text(text: runContext),
            ...await _deliverableParts(sessionId: sessionId, parts: parts),
          ],
        ),
        variant: variant,
        fastMode: fastMode,
        agent: agent,
        model: model,
        mark: mark,
        hold: _waitingPrompts.holdOf(sessionId: sessionId, promptId: promptId),
      ),
      _PromptSendCommand(:final command, :final commandSource) => () async {
        final arguments = parts.whereType<PromptPartText>().firstOrNull?.text;
        // Per the BridgePluginApi contract, sendCommand completes once the
        // backend has accepted the command — not when its run finishes — so
        // awaiting it here never holds the phone's relay request open for
        // the duration of the command's agent run. A command sends only its
        // text, so it saves no files.
        return await _sessionRepository.sendCommand(
          sessionId: sessionId,
          promptId: promptId,
          command: command,
          arguments: await _withFirstCommandContext(
            sessionId: sessionId,
            promptId: promptId,
            arguments: arguments ?? '',
          ),
          userVisibleArguments: arguments == null || arguments.trim().isEmpty ? null : arguments,
          origin: origin,
          variant: variant,
          fastMode: fastMode,
          agent: agent,
          model: model,
          hold: _waitingPrompts.holdOf(sessionId: sessionId, promptId: promptId),
          commandSource: commandSource,
        );
      },
      _PromptSendRewind(:final beforeMessageId) => _withoutReach(
        edit: await _checkedRewind(
          sessionId: sessionId,
          beforeMessageId: beforeMessageId,
          promptId: promptId,
          parts: parts,
          variant: variant,
          fastMode: fastMode,
          agent: agent,
          model: model,
        ),
      ),
    };
    if (await _continuations.cancelCurrentObservationAlreadyReserved(sessionId: sessionId)) {
      try {
        _mutations.continuationUpdated(session: await _views.get(sessionId: sessionId));
      } on Object catch (error, stackTrace) {
        Log.w("Could not publish quota cancellation before prompt for session $sessionId", error, stackTrace);
      }
    }
    // An edit isn't kept: sent again, it would remove messages once more.
    final keeps = origin == PluginPromptOrigin.user && send is! _PromptSendRewind;
    if (keeps && !isResend) {
      final (command, commandSource) = switch (send) {
        _PromptSendCommand(:final command, :final commandSource) => (command, commandSource),
        _PromptSendPrompt() || _PromptSendRewind() => (null, null),
      };
      await _waitingPrompts.add(
        promptId: promptId,
        request: SendPromptRequest(
          sessionId: sessionId,
          parts: parts,
          agent: agent,
          model: model,
          command: command,
          commandSource: commandSource,
          variant: variant,
          fastMode: fastMode,
          promptId: promptId,
        ),
        listedAs: null,
      );
    }
    final PromptAcceptance acceptance;
    try {
      acceptance = await _sendMappingRejections(
        sessionId: sessionId,
        agent: agent,
        model: model,
        variant: variant,
        send: () async {
          await _replaceUnstartedSession(sessionId: sessionId, fastMode: fastMode);
          return await sendToPlugin();
        },
      );
    } on Object {
      if (keeps) _waitingPrompts.refused(sessionId: sessionId, promptId: promptId);
      rethrow;
    }
    try {
      await _acceptedPromptsRepository.recordAccepted(sessionId: sessionId, promptId: promptId);
    } catch (error, stackTrace) {
      // The plugin already owns the prompt; failing the send would only make
      // the client retry it.
      Log.w("Failed to record accepted prompt $promptId for session $sessionId", error, stackTrace);
    }
    // After the record, which answers a repeat once the prompt is let go here.
    if (keeps) {
      _waitingPrompts.follow(sessionId: sessionId, promptId: promptId, reachesAgent: acceptance.reachesAgent);
    }
    if (byUser) {
      try {
        await _scheduledTasks.recordUserPrompted(sessionId: sessionId, at: DateTime.now());
      } on Object catch (error, stackTrace) {
        // The prompt went out; only the run's completion push stays silenced.
        Log.w("Failed to record the user's prompt on the scheduled run of session $sessionId", error, stackTrace);
      }
    }
    // The user moved on from an interrupted turn once the bridge accepted
    // something for it, whether or not the harness echoes the prompt.
    await _mutations.acknowledgeInterruption(sessionId: sessionId);
    await _updatePromptDefaults(
      sessionId: sessionId,
      variant: variant,
      fastMode: fastMode,
      agent: agent,
      model: model,
    );
    return acceptance;
  }

  /// [edit], which carries no harness answer for its prompt.
  static Future<PromptAcceptance> Function() _withoutReach({required Future<void> Function() edit}) => () async {
    await edit();
    return const PromptAcceptance(reachesAgent: null);
  };

  /// Starts the harness process of [sessionId] without running a turn. Throws a
  /// [LeftBehindHarnessException] while one left by an earlier bridge still runs.
  Future<void> startSessionProcess({required String sessionId}) async {
    await _requireNoLeftBehindHarness(sessionId: sessionId);
    await _sessionRepository.startSessionProcess(sessionId: sessionId);
  }

  /// Asks the harness of [sessionId] to compact its context, which starts its
  /// process when none runs. Throws a [LeftBehindHarnessException] while one left
  /// by an earlier bridge still runs.
  Future<SessionCompactionResult> compactSession({required String sessionId}) async {
    await _requireNoLeftBehindHarness(sessionId: sessionId);
    return await _sessionRepository.compactSession(sessionId: sessionId, promptId: generatePromptId());
  }

  /// Throws a [LeftBehindHarnessException] while a harness process an earlier
  /// bridge left in the session's folder still runs.
  Future<void> _requireNoLeftBehindHarness({required String sessionId}) async {
    final session = await _sessionRepository.getStoredSession(sessionId: sessionId);
    if (session == null) return;
    await _leftBehindProcesses.requireEnded(
      pluginId: session.pluginId,
      directory: session.worktreePath ?? session.directory,
    );
  }

  /// Sends through [send], turning the plugin's typed rejections into
  /// bridge-owned ones. When the plugin rejects the selection as stale, the
  /// rejected cache row is gone before the typed failure reaches the client
  /// and triggers forced discovery.
  Future<T> _sendMappingRejections<T>({
    required String sessionId,
    required String? agent,
    required PromptModel? model,
    required SessionVariant? variant,
    required Future<T> Function() send,
  }) async {
    try {
      // Before the plugin accepts the prompt, so a refused one stays with the
      // client, which offers to retry it.
      await _requireNoLeftBehindHarness(sessionId: sessionId);
      return await send();
    } on PluginStaleOptionsException catch (error, stackTrace) {
      await _invalidateStaleOptionsCache(sessionId: sessionId);
      throw StaleSessionPromptOptionsException(
        cause: error,
        causeStackTrace: stackTrace,
        agent: agent,
        model: model,
        variant: variant,
      );
    } on PluginRefusalException catch (error, stackTrace) {
      throw SessionPromptRefusedException(cause: error, causeStackTrace: stackTrace);
    }
  }

  /// The parts the plugin receives: files it can't take inline are saved and
  /// named by path. Called only once a send is going ahead, after the accepted
  /// check and the session's own checks (archived, busy, turn), so a repeated
  /// prompt, or one those checks refuse, saves no files.
  Future<List<DeliverablePromptPart>> _deliverableParts({
    required String sessionId,
    required List<PromptPart> parts,
  }) async => await _promptPartDelivery.deliverableParts(
    sessionId: sessionId,
    inlineImages: await _sessionRepository.inlineImagesSupportedForSession(sessionId: sessionId),
    parts: parts,
  );

  /// [parts], led by the bridge's worktree context when they open the
  /// conversation of a session with a dedicated worktree, as a new session's
  /// first prompt is. A fork that kept nothing has had no first prompt yet.
  Future<List<DeliverablePromptPart>> _withFirstPromptContext({
    required String sessionId,
    required String promptId,
    required List<DeliverablePromptPart> parts,
  }) async {
    final opensConversation =
        await _isPendingFirstPrompt(sessionId: sessionId, promptId: promptId) ||
        await _chatHistory.isKnownEmpty(sessionId: sessionId);
    if (!opensConversation) return parts;
    return [...await _worktreeContextParts(sessionId: sessionId), ...parts];
  }

  /// [arguments], led by the same context when a command opens the
  /// conversation, joined as session creation joins them.
  Future<String> _withFirstCommandContext({
    required String sessionId,
    required String promptId,
    required String arguments,
  }) async {
    final context = await _withFirstPromptContext(sessionId: sessionId, promptId: promptId, parts: const []);
    if (context case [DeliverablePromptPartText(:final text)]) {
      final trimmedArguments = arguments.trim();
      return trimmedArguments.isEmpty ? text.trimRight() : "${text.trimRight()}\n\n$trimmedArguments";
    }
    return arguments;
  }

  /// Checks the edit, then returns the send that rewinds through the plugin
  /// and removes the rewound messages from the store and every client by
  /// exact id. The ids are read before the send, so the edited prompt's own
  /// messages, which may be captured before the plugin returns, are never
  /// among them.
  Future<Future<void> Function()> _checkedRewind({
    required String sessionId,
    required String beforeMessageId,
    required String promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
  }) async {
    if (await _sessionRepository.sessionHasWork(sessionId: sessionId)) {
      throw const SessionBranchRefusedException(
        code: SessionBranchErrorCode.sessionBusy,
        message: null,
        cause: null,
        causeStackTrace: null,
      );
    }
    final removal = await _chatHistory.removalForRewind(sessionId: sessionId, messageId: beforeMessageId);
    final (:removedMessageIds, :edit) = switch (removal) {
      RewindRemovalLaterTurn(:final removedMessageIds) => (
        removedMessageIds: removedMessageIds,
        edit: () => _nativeRewind(
          sessionId: sessionId,
          beforeMessageId: beforeMessageId,
          removedMessageIds: removedMessageIds,
          promptId: promptId,
          parts: parts,
          variant: variant,
          fastMode: fastMode,
          agent: agent,
          model: model,
        ),
      ),
      // Nothing before the first turn is kept, so the edited prompt starts a
      // new harness session. Decided here, before any plugin rewind call, so
      // it works on every harness.
      RewindRemovalFirstTurn(:final removedMessageIds) => (
        removedMessageIds: removedMessageIds,
        edit: () => _replaceFirstTurn(
          sessionId: sessionId,
          parts: parts,
          variant: variant,
          fastMode: fastMode,
          agent: agent,
          model: model,
        ),
      ),
      RewindRemovalNotTurnOpener() => throw const SessionBranchRefusedException(
        code: SessionBranchErrorCode.branchPointUnavailable,
        message: null,
        cause: null,
        causeStackTrace: null,
      ),
    };
    return () async {
      await edit();
      await _publishRewound(sessionId: sessionId, removedMessageIds: removedMessageIds);
    };
  }

  /// Rewinds through the plugin. When the edit fails after the harness may
  /// have rewound, the messages it no longer has are removed anyway.
  Future<void> _nativeRewind({
    required String sessionId,
    required String beforeMessageId,
    required List<String> removedMessageIds,
    required String promptId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
  }) async {
    try {
      await _sessionRepository.rewindAndSendPrompt(
        sessionId: sessionId,
        beforeMessageId: beforeMessageId,
        promptId: promptId,
        parts: await _deliverableParts(sessionId: sessionId, parts: parts),
        variant: variant,
        fastMode: fastMode,
        agent: agent,
        model: model,
      );
    } on PluginBranchPointUnavailableException catch (error, stackTrace) {
      throw SessionBranchRefusedException(
        code: SessionBranchErrorCode.branchPointUnavailable,
        message: error.userFacingReason,
        cause: error,
        causeStackTrace: stackTrace,
      );
    } on PluginStaleOptionsException {
      // Like the branch point, refused before the conversation changed.
      rethrow;
    } on PluginRefusalException {
      rethrow;
    } on Object {
      await _reconcileFailedRewind(sessionId: sessionId, removedMessageIds: removedMessageIds);
      rethrow;
    }
  }

  /// Moves the session onto a new harness session whose first prompt is [parts].
  Future<void> _replaceFirstTurn({
    required String sessionId,
    required List<PromptPart> parts,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
  }) async {
    final userParts = await _deliverableParts(sessionId: sessionId, parts: parts);
    await _replaceHarnessSession(
      sessionId: sessionId,
      parts: [
        ...await _worktreeContextParts(sessionId: sessionId),
        ...userParts,
      ],
      userVisibleText: DeliverablePromptPart.userVisibleText(parts: userParts),
      variant: variant,
      fastMode: fastMode,
      agent: agent,
      model: model,
    );
  }

  /// Moves the session onto a new harness session, then purges the history of
  /// the sub-agent sessions that went with the old one.
  Future<void> _replaceHarnessSession({
    required String sessionId,
    required List<DeliverablePromptPart> parts,
    required String? userVisibleText,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
  }) async {
    final removedSessionIds = await _sessionRepository.replaceBackendSession(
      sessionId: sessionId,
      parts: parts,
      userVisibleText: userVisibleText,
      variant: variant,
      fastMode: fastMode,
      agent: agent,
      model: model,
    );
    try {
      await _chatHistory.purgeSessionsHistory(sessionIds: removedSessionIds, includeArchive: true);
    } on Object catch (error, stackTrace) {
      Log.w("Failed to purge the history of sessions $removedSessionIds removed by an edit", error, stackTrace);
    }
  }

  /// The worktree context a new harness session's first prompt carries, as
  /// at session creation, when the session runs in a dedicated worktree.
  Future<List<DeliverablePromptPart>> _worktreeContextParts({required String sessionId}) async {
    final session = await _sessionRepository.getStoredSession(sessionId: sessionId);
    if (session case StoredSession(isDedicated: true, :final worktreePath?, :final baseBranch?)) {
      return [
        DeliverablePromptPart.text(
          text: buildWorktreeSystemContext(worktreePath: worktreePath, baseBranch: baseBranch),
        ),
      ];
    }
    return const [];
  }

  /// The harness may have rewound before the edit's resend failed (Codex
  /// reverts, then starts the turn), so the messages it no longer has are
  /// removed as a successful edit removes them. The edit still fails, and the
  /// client keeps the edited text.
  Future<void> _reconcileFailedRewind({required String sessionId, required List<String> removedMessageIds}) async {
    final List<String> missing;
    try {
      missing = await _chatHistory.messagesMissingFromHarness(sessionId: sessionId, messageIds: removedMessageIds);
    } on Object catch (error, stackTrace) {
      Log.w("Could not read session $sessionId from its harness after its edit failed", error, stackTrace);
      return;
    }
    await _publishRewound(sessionId: sessionId, removedMessageIds: missing);
  }

  /// Removes [removedMessageIds] from the store and every client. Never
  /// fails: the edit's outcome is already decided, and a later backfill drops
  /// what this could not.
  Future<void> _publishRewound({required String sessionId, required List<String> removedMessageIds}) async {
    if (removedMessageIds.isEmpty) return;
    try {
      final session = await _sessionRepository.getCatalogSession(sessionId: sessionId);
      if (session == null) {
        Log.w("Session $sessionId disappeared after its edit; its rewound messages stay stored");
        return;
      }
      _mutations.messagesRewound(session: session, removedMessageIds: removedMessageIds);
    } on Object catch (error, stackTrace) {
      Log.w("Could not publish the rewound messages of session $sessionId", error, stackTrace);
    }
  }

  Future<void> _invalidateStaleOptionsCache({required String sessionId}) async {
    try {
      final scope = await _sessionRepository.findSessionOptionsScope(sessionId: sessionId);
      if (scope == null) return;
      await _sessionOptionsService.invalidateRejectedSelection(
        pluginId: scope.pluginId,
        projectId: scope.projectId,
      );
    } on Object catch (error, stackTrace) {
      Log.w("Failed to invalidate stale session options cache for session $sessionId", error, stackTrace);
    }
  }

  /// The catalog of [sessionId]'s harness, discovered afresh, or null when it
  /// can't be read.
  Future<SessionOptionsResponse?> _rediscoveredCatalog({required String sessionId}) async {
    try {
      final scope = await _sessionRepository.findSessionOptionsScope(sessionId: sessionId);
      if (scope == null) return null;
      return await _refreshedCatalog(pluginId: scope.pluginId, projectId: scope.projectId);
    } on Object catch (error, stackTrace) {
      Log.w("Could not rediscover the session options of session $sessionId", error, stackTrace);
      return null;
    }
  }

  /// [pluginId]'s catalog for [projectId], discovered afresh, or null when it
  /// can't be read.
  Future<SessionOptionsResponse?> _refreshedCatalog({required String pluginId, required String projectId}) async {
    try {
      final outcome = await _sessionOptionsService.refreshExplicit(pluginId: pluginId, projectId: projectId);
      return switch (outcome) {
        SessionOptionsAvailable(:final response) => response,
        _ => null,
      };
    } on Object catch (error, stackTrace) {
      Log.w("Could not rediscover the session options of $pluginId in project $projectId", error, stackTrace);
      return null;
    }
  }

  /// Cancels the queued prompt [promptId] on [sessionId] before dispatch.
  ///
  /// Runs on the same serialized family lane as sends, so a cancel cannot
  /// race the enqueue or dispatch of the entry it names, and holds the same
  /// archive-permanence rule as every other session mutation. Returns whether
  /// an entry was removed.
  Future<bool> cancelQueuedPrompt({required String sessionId, required String promptId}) {
    return _dispatcher.dispatch(
      sessionId: sessionId,
      operation: SessionOperation.cancelQueuedPrompt,
      body: () async {
        await _archivedSessionValidator.requireNotArchived(sessionId: sessionId);
        final removed = await _sessionRepository.cancelQueuedPrompt(sessionId: sessionId, promptId: promptId);
        return await _waitingPrompts.cancel(sessionId: sessionId, promptId: promptId, removedByHarness: removed);
      },
    );
  }

  Future<void> _updatePromptDefaults({
    required String sessionId,
    required SessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required PromptModel? model,
  }) async {
    final agentModel = model != null
        ? AgentModel(
            providerID: model.providerID,
            modelID: model.modelID,
            variant: variant?.id,
          )
        : null;
    try {
      await _sessionRepository.updateRequestedPromptDefaults(
        sessionId: sessionId,
        agent: agent,
        agentModel: agentModel,
        fastMode: fastMode,
      );
      _promptDefaultsChangesController.add(
        SessionPromptDefaultsChange(
          sessionId: sessionId,
          promptDefaults: SessionPromptDefaults(
            agent: agent,
            model: agentModel,
            fastMode: fastMode,
          ),
        ),
      );
    } catch (error, stackTrace) {
      Log.w("Failed to update prompt defaults for session $sessionId", error, stackTrace);
    }
  }

  /// Stores [model], with its effort, as the model [sessionId]'s next turns
  /// run on, keeping the stored agent and fast mode, and publishes the
  /// defaults. It is the same remembered selection a prompt from the composer
  /// writes, so the later of the two wins. Returns the stored defaults.
  Future<SessionPromptDefaults> selectModel({required String sessionId, required AgentModel model}) async {
    final stored = (await _sessionRepository.getCatalogSession(sessionId: sessionId))?.promptDefaults;
    final fastMode = stored?.fastMode ?? false;
    await _sessionRepository.updateRequestedPromptDefaults(
      sessionId: sessionId,
      agent: stored?.agent,
      agentModel: model,
      fastMode: fastMode,
    );
    final defaults = SessionPromptDefaults(agent: stored?.agent, model: model, fastMode: fastMode);
    _promptDefaultsChangesController.add(SessionPromptDefaultsChange(sessionId: sessionId, promptDefaults: defaults));
    return defaults;
  }

  /// Records the agent and model the backend reports for [sessionId] and
  /// publishes the stored prompt defaults, which keep the session's fast mode.
  /// The stored model of Sesori's orchestrator and agents stays.
  /// A report matching the stored defaults writes and publishes nothing, since
  /// a backend can repeat its selection at every step of a turn.
  ///
  /// Publishes nothing when the write fails: a report without the stored fast
  /// mode would switch it off on the client. Returns what it published.
  Future<SessionPromptDefaults?> recordBackendPromptDefaults({
    required String sessionId,
    required String? agent,
    required AgentModel? agentModel,

    /// Rechecked after the write: a retired plugin generation must not reach clients.
    required bool Function() isCurrentSource,
  }) async {
    final SessionPromptDefaults? stored;
    try {
      final current = (await _sessionRepository.getCatalogSession(sessionId: sessionId))?.promptDefaults;
      // Sesori sets the model and effort of its orchestrator and agents, and
      // sends them with every turn; the harness reporting its own keeps none.
      final model = _sesoriAgents.isPivotSession(sessionId: sessionId) ? current?.model ?? agentModel : agentModel;
      if (current != null && current.agent == agent && current.model == model) return null;
      stored = await _sessionRepository.updatePromptDefaults(
        sessionId: sessionId,
        agent: agent,
        agentModel: model,
      );
    } on Object catch (error, stackTrace) {
      Log.w("Failed to persist backend-originated prompt defaults for session $sessionId", error, stackTrace);
      return null;
    }
    if (stored == null || !isCurrentSource()) return null;
    _promptDefaultsChangesController.add(SessionPromptDefaultsChange(sessionId: sessionId, promptDefaults: stored));
    return stored;
  }

  /// Takes up the agent and model [sessionId]'s harness has selected, when
  /// they differ from the stored ones, and publishes them. Called when the
  /// session is opened: a selection changed in the harness's own UI reaches
  /// the bridge by no other way until a turn runs on it.
  ///
  /// A harness that has no model recorded for the session leaves the stored
  /// defaults alone. Never throws: a failure only keeps the stored defaults.
  /// Returns the defaults it published, or null when nothing changed.
  Future<SessionPromptDefaults?> reconcileBackendPromptDefaults({required String sessionId}) async {
    try {
      final read = await _sessionRepository.readBackendSelection(sessionId: sessionId);
      final model = read?.model;
      if (read == null || model == null) return null;
      final stored = (await _sessionRepository.getCatalogSession(sessionId: sessionId))?.promptDefaults;
      return await recordBackendPromptDefaults(
        sessionId: sessionId,
        agent: read.agent ?? stored?.agent,
        agentModel: model,
        isCurrentSource: read.isCurrent,
      );
    } on Object catch (error, stackTrace) {
      Log.w("Failed to reconcile prompt defaults of session $sessionId with its harness", error, stackTrace);
      return null;
    }
  }

  Future<void> dispose() async {
    await _promptDefaultsChangesController.close();
  }

  static final Random _secureRandom = Random.secure();

  /// Bridge-generated prompt identity for sends that carry none (old clients,
  /// bridge-originated initial commands).
  static String generatePromptId() => generateRandomHexId(
    secureRandom: _secureRandom,
    prefix: "prm_",
    byteLength: 16,
  );

  /// The settings a bridge-originated prompt to a session takes from its
  /// remembered [defaults].
  static PromptSettings settingsFrom({required SessionPromptDefaults? defaults}) {
    final model = defaults?.model;
    final variant = model?.variant;
    return (
      variant: variant == null ? null : SessionVariant(id: variant),
      fastMode: defaults?.fastMode ?? false,
      agent: defaults?.agent,
      model: model == null ? null : PromptModel(providerID: model.providerID, modelID: model.modelID),
    );
  }

  /// [defaults] corrected against [catalog] by the rules the app applies to a
  /// stale selection: an agent the catalog no longer offers becomes its first
  /// selectable one, a variant the model no longer offers becomes the model's
  /// default, and fast mode stays on only while the model offers it. An unset
  /// agent stays unset, so the harness keeps choosing it.
  ///
  /// Null when the catalog no longer offers the model. The session keeps its
  /// own model, so the user picks another one instead.
  static SessionPromptDefaults? correctedDefaults({
    required SessionPromptDefaults defaults,
    required SessionOptionsResponse catalog,
  }) {
    const catalogCalculator = SessionOptionsCatalogCalculator();
    final providers = catalog.providers.items;
    final model = defaults.model;
    if (model != null && !catalogCalculator.isModelAvailable(providers: providers, model: model)) return null;
    final agent = defaults.agent;
    return SessionPromptDefaults(
      agent: agent == null
          ? null
          : catalogCalculator.validatedAgentName(agents: catalog.agents.agents, candidates: [agent]),
      model: catalogCalculator.withResolvedVariant(providers: providers, model: model),
      fastMode: catalogCalculator.resolvedFastMode(providers: providers, model: model, requested: defaults.fastMode),
    );
  }
}
