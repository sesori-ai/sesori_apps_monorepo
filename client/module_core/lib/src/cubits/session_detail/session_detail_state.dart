import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../errors/remote_failure_reason.dart";
import "../../foundation/models/composer/composer_attachment.dart";
import "../../foundation/models/composer/queued_session_submission.dart";
import "../../foundation/models/session_interaction_state.dart";
import "../../foundation/models/session_launch/launch_follow_up.dart";
import "../../foundation/models/session_launch/session_launch_composer.dart";
import "../../foundation/models/session_launch/session_launch_handoff.dart";
import "../../foundation/models/session_options/model_orbits.dart";
import "../../foundation/models/side_question_availability.dart";
import "../../services/fast_mode_toggle_calculator.dart";
import "../../services/model_orbits_calculator.dart";
import "../../services/models/sesori_chat_match.dart";
import "../../services/session_approval_calculator.dart";
import "../../services/session_selection_calculator.dart";
import "interrupted_turn.dart";
import "local_send_phase.dart";
import "prompt_turn_shape.dart";
import "seeded_composer.dart";
import "session_composer_mode.dart";
import "tool_output_fetch.dart";

part "session_detail_state.freezed.dart";

@Freezed()
sealed class SessionDetailState with _$SessionDetailState {
  const factory loading({
    /// The first message of the launch this screen took over, shown as a
    /// sending bubble until the transcript shows what replaces it. Null for
    /// every ordinary open.
    required SessionLaunchHandoff? launchHandoff,

    /// The launch's composer, when this load builds it before the transcript.
    /// Null for every ordinary open.
    required SeededComposer? seededComposer,

    // What the seeded composer's sends show at once: the follow-ups the
    // launch has not delivered, those this screen parked, and the prompts
    // sent here. An ordinary load has none.
    @Default([]) List<LaunchFollowUp> launchFollowUps,
    @Default([]) List<AwaitingBridgeSubmission> awaitingBridgeSubmissions,
    @Default([]) List<QueuedSessionSubmission> queuedMessages,

    /// Those of [queuedMessages] the computer may hold, which offer no action;
    /// see `PromptSendQueue.lockedPromptIds`.
    @Default({}) Set<String> lockedPromptIds,

    /// Whether each user turn this state renders is a card or a bubble, as
    /// the cubit resolved it.
    @Default(PromptTurnShapes()) PromptTurnShapes promptTurnShapes,
  }) = SessionDetailLoading;

  const factory loaded({
    required SessionInteractionState interaction,
    required List<MessageWithParts> messages,

    /// Cursor for the page of messages before [messages], or null when the
    /// start of the transcript is loaded — so the UI shows no load-older
    /// affordance. Also null against a bridge that predates pagination, which
    /// always sends the whole transcript.
    required int? olderMessagesCursor,

    /// How many of the session's user messages precede [messages], from the
    /// oldest page loaded, so prompts can be numbered absolutely. Null when
    /// the bridge does not count them, and then no prompt shows a number.
    required int? userMessagesBeforeOldest,

    /// The newest prompt older than [messages]. Null when the bridge does not
    /// send it, and then [promptIndex] names it.
    required SessionPromptBefore? promptBeforeOldest,

    /// Whether a load-older request is in flight, so the action is not
    /// re-issued while it runs.
    @Default(false) bool isLoadingOlderMessages,

    /// Every prompt in the session's history, oldest first, so the Prompts
    /// screen can list the ones not loaded yet; the screen opening fetches it.
    /// Null until it arrives, when the bridge predates it or its fetch failed,
    /// and when the transcript already loaded the whole history.
    required List<SessionPromptIndexEntry>? promptIndex,

    /// Whether [promptIndex] is on its way.
    @Default(false) bool isLoadingPromptIndex,

    /// The fetched output of summary tool parts the user expanded. It
    /// outlives a refresh, which brings the summaries back, so an expanded
    /// row keeps its output. A full part for the same key wins over it.
    @Default({}) Map<ToolOutputKey, ToolOutputFetch> toolOutputs,

    required Map<String, String> streamingText,

    /// The session's status as the bridge last said it, by a status event or
    /// a status read that covered the session's harness. Null while unknown,
    /// as after a failed read; views show that as idle
    /// ([SessionDetailLoadedX.shownSessionStatus]).
    required SessionStatus? sessionStatus,
    required List<SesoriQuestionAsked> pendingQuestions,
    required List<SesoriPermissionAsked> pendingPermissions,
    // Session title — updated reactively via SSE `session.updated` events.
    required String? sessionTitle,
    // The hydrated session, for surfaces that act on it (rename, archive,
    // delete).
    required Session session,
    @Default(false) bool isUpdatingAutoContinuation,
    // The harness running this session, or null when it could not be resolved.
    required String? pluginId,

    /// The added account [session] runs on, as the harness snapshot lists it.
    /// Null on the computer's own login, and when the account is gone or the
    /// snapshot has not loaded.
    required HarnessAccountSummary? account,
    // Null when the plugin metadata lookup could not resolve the capability.
    required bool? supportsPromptAttachments,
    // Whether the bridge saves prompt files that are not inline images; null
    // while unresolved: the listing failed, the session is archived or has no
    // plugin id, or the connection dropped.
    required bool? supportsFileUploads,
    // Whether the session menu offers MCP; false only when the bridge reports
    // that the harness answers no MCP for a session.
    required bool offersSessionMcp,
    // Whether the session's plugin names the command a user turn ran, so a
    // command not confirmed yet shows as the card it will be confirmed as.
    required bool namesCommandInvocations,
    // Whether the session can ask side questions, and if not, why.
    required SideQuestionAvailability sideQuestions,

    /// Whether the bridge can edit and resend this session's earlier messages.
    @Default(false) bool supportsRewind,

    /// What Send does: add a prompt, or resend an edited earlier message.
    @Default(SessionComposerMode.normal()) SessionComposerMode composerMode,
    // Model from the latest assistant message.
    required AgentModel? assistantAgentModel,
    // Background tasks (child sessions).
    required List<Session> children,
    required Map<String, SessionStatus> childStatuses,
    // Whether this session is a root (main) session. `true` = root,
    // `false` = child, `null` = unknown (metadata lookup failed).
    required bool? isRootSession,
    required bool isArchived,

    /// How many side chats an archived session's notice offers to read. It is
    /// counted after the load, so it stays 0 until then, for a session that
    /// isn't archived, on a bridge without side chats, or when the count fails.
    @Default(0) int archivedSideChatCount,

    /// The harness's explanation of why this session can no longer be
    /// continued, shown above the transcript; null when nothing restricts it.
    required String? cannotContinueMessage,
    // Queued messages (waiting to be sent when connection is restored).
    required List<QueuedSessionSubmission> queuedMessages,
    // The head submission awaiting bridge acceptance, or failed; later
    // [queuedMessages] wait behind a failed one until Retry or removal.
    required LocalSendPhase localSend,

    // Prompts the bridge has accepted and retains until their user echo is visible,
    // owned by the bridge (snapshot + session.queued-prompts events). Distinct
    // from [queuedMessages], which only stages sends the bridge has not
    // accepted yet.
    @Default([]) List<QueuedSessionPrompt> bridgeQueuedPrompts,

    /// Those of [queuedMessages] the computer may hold, which offer no action;
    /// see `PromptSendQueue.lockedPromptIds`.
    @Default({}) Set<String> lockedPromptIds,
    // Those of the bridge's prompts the user is removing, until it answers.
    @Default({}) Set<String> removingBridgePromptIds,
    // Memory-only, bounded previews retained from this surface's submissions.
    required Map<String, List<ComposerAttachment>> bridgePromptAttachments,
    // Accepted sends whose bridge-side representation has not arrived yet.
    // Rendered as rows still sending so a prompt never blanks between
    // its acceptance response and the bridge's queue event listing it.
    @Default([]) List<AwaitingBridgeSubmission> awaitingBridgeSubmissions,
    // Messages sent before this session existed that its launch has not
    // delivered yet: queued, sending or failed, in press order. The launch
    // owns and sends them; this screen only shows them.
    @Default([]) List<LaunchFollowUp> launchFollowUps,
    // Available agents and providers for selection.
    required List<AgentInfo> availableAgents,
    required List<ProviderInfo> availableProviders,
    required List<CommandInfo> availableCommands,

    // Currently selected agent and model (pre-populated from defaults, never null once loaded).
    required String selectedAgent,
    required AgentModel? selectedAgentModel,

    /// The session's prompt defaults as the bridge last reported them, before
    /// any catalog fallback, or null when it holds none.
    required SessionPromptDefaults? promptDefaults,

    /// The user's fast-mode choice, reconciled from the bridge's prompt
    /// defaults. It only runs while the selected model's fast mode is
    /// available; see [SessionDetailLoadedX.runsFastMode].
    required bool fastMode,
    required CommandInfo? stagedCommand,

    /// How often unsent messages moved back into the composer on this screen,
    /// by a stop or by Edit. The composer takes up its restored
    /// draft and images once each time this grows.
    @Default(0) int composerRestorations,

    /// How many attachments of messages Edit moved into the composer could not
    /// be brought back, until the composer is sent or cleared.
    @Default(0) int composerLeftOutCount,
    required bool isRefreshing,

    /// The connected bridge's YOLO setting, as last known by
    /// `BridgeSettingsService`. See [SessionDetailLoadedX.approvalControl].
    @Default(YoloSettingsResponse(enabled: false)) YoloSettingsResponse bridgeYolo,

    /// Whether the bridge reports the main agent mid-turn, as last known by
    /// `SseEventTracker`. Its root status alone cannot tell, since some
    /// harnesses hold it busy while only sub-agents work.
    @Default(false) bool mainAgentRunning,

    /// Commands the agent left running after its turn ended, as last known by
    /// `SseEventTracker`.
    @Default([]) List<ActiveSessionBackgroundCommand> backgroundCommands,

    /// The [backgroundCommands] a stop was sent for. An id leaves when its
    /// stop fails or the command leaves [backgroundCommands].
    @Default({}) Set<String> stoppingBackgroundCommandIds,

    /// Whether a change to the session's approval mode awaits the bridge.
    @Default(false) bool isUpdatingApproval,

    /// Whether the session's file edits run without asking for the rest of
    /// the session, as the bridge last reported it.
    @Default(false) bool editsAutoAccepted,

    /// The taken launch's first message, kept until [SessionDetailLoadedLaunch.showsLaunchReplacement]
    /// holds; see [SessionDetailLoading.launchHandoff].
    required SessionLaunchHandoff? launchHandoff,

    /// Whether each user turn this state renders is a card or a bubble, as
    /// the cubit resolved it.
    @Default(PromptTurnShapes()) PromptTurnShapes promptTurnShapes,

    /// How the transcript ends the turn a bridge stop cut off, as the cubit
    /// resolved it from [session]'s interruption.
    @Default(InterruptedTurnView.absent()) InterruptedTurnView interruptedTurn,

    /// The failed turn [messages] end with, as the cubit resolved it.
    @Default(FailedTurnView.absent()) FailedTurnView failedTurn,

    /// The added accounts the session's harness can switch it to, beside the
    /// computer's own login, as the cubit resolved them. Only the
    /// orchestrator's chat on a bridge that can switch it has any.
    @Default(<HarnessAccountSummary>[]) List<HarnessAccountSummary> accountChoices,

    /// The email of the computer's own login among [accountChoices]' harness,
    /// when it keeps one.
    required String? computerAccountEmail,

    /// Whether this is a Sesori profile's orchestrator chat, as the cubit
    /// last learned from Sesori's profiles.
    @Default(SesoriChatMatch.unknown) SesoriChatMatch sesoriChatMatch,
  }) = SessionDetailLoaded;

  /// The harness is blocked *and* the bridge's store holds nothing for this
  /// session, so the transcript only exists behind the harness the user has to
  /// enable. A blocked session with any stored history is an ordinary
  /// [SessionDetailLoaded] carrying a blocked interaction.
  const factory harnessUnavailable({
    required Session session,
    required SessionInteractionState interaction,
    @Default(false) bool isUpdatingAutoContinuation,

    /// What this screen still owes, as in [SessionDetailFailed], so a session
    /// just created keeps its unsent messages and their actions in view.
    @Default([]) List<AwaitingBridgeSubmission> awaitingBridgeSubmissions,
    @Default([]) List<LaunchFollowUp> launchFollowUps,
    @Default([]) List<QueuedSessionSubmission> queuedMessages,

    /// Those of [queuedMessages] the computer may hold, which offer no action;
    /// see `PromptSendQueue.lockedPromptIds`.
    @Default({}) Set<String> lockedPromptIds,

    /// Whether each user turn this state renders is a card or a bubble, as
    /// the cubit resolved it.
    @Default(PromptTurnShapes()) PromptTurnShapes promptTurnShapes,
  }) = SessionDetailHarnessUnavailable;

  const factory failed({
    required RemoteFailureReason reason,

    /// Sends the bridge took that it has not listed yet, shown read-only so
    /// a failed load does not hide a message that went out.
    @Default([]) List<AwaitingBridgeSubmission> awaitingBridgeSubmissions,

    /// Messages sent before this session existed that its launch still owes,
    /// so a failed load keeps their Retry and Remove actions in view.
    @Default([]) List<LaunchFollowUp> launchFollowUps,

    /// Prompts sent before the first load that are still waiting for it, so
    /// a failed load never hides them. Retry sends them once it loads.
    @Default([]) List<QueuedSessionSubmission> queuedMessages,

    /// Those of [queuedMessages] the computer may hold, which offer no action;
    /// see `PromptSendQueue.lockedPromptIds`.
    @Default({}) Set<String> lockedPromptIds,

    /// Whether each user turn this state renders is a card or a bubble, as
    /// the cubit resolved it.
    @Default(PromptTurnShapes()) PromptTurnShapes promptTurnShapes,
  }) = SessionDetailFailed;
}

extension SessionDetailStateX on SessionDetailState {
  /// Whether something the user sent still needs the bridge: unsent, sending,
  /// failed, or not yet part of the transcript.
  bool get hasWaitingMessage => switch (this) {
    SessionDetailLoaded(
      :final localSend,
      :final queuedMessages,
      :final awaitingBridgeSubmissions,
      :final bridgeQueuedPrompts,
      :final launchFollowUps,
    ) =>
      localSend is! LocalSendIdle ||
          queuedMessages.isNotEmpty ||
          awaitingBridgeSubmissions.isNotEmpty ||
          bridgeQueuedPrompts.isNotEmpty ||
          launchFollowUps.isNotEmpty,
    SessionDetailLoading(:final queuedMessages, :final awaitingBridgeSubmissions, :final launchFollowUps) ||
    SessionDetailHarnessUnavailable(:final queuedMessages, :final awaitingBridgeSubmissions, :final launchFollowUps) ||
    SessionDetailFailed(
      :final queuedMessages,
      :final awaitingBridgeSubmissions,
      :final launchFollowUps,
    ) => queuedMessages.isNotEmpty || awaitingBridgeSubmissions.isNotEmpty || launchFollowUps.isNotEmpty,
  };

  bool get autoContinuationUpdatePending => switch (this) {
    SessionDetailLoaded(:final isUpdatingAutoContinuation) ||
    SessionDetailHarnessUnavailable(:final isUpdatingAutoContinuation) => isUpdatingAutoContinuation,
    SessionDetailLoading() || SessionDetailFailed() => false,
  };

  /// The taken launch's first message, for the variants that carry it.
  SessionLaunchHandoff? get pendingLaunchHandoff => switch (this) {
    SessionDetailLoading(:final launchHandoff) || SessionDetailLoaded(:final launchHandoff) => launchHandoff,
    SessionDetailHarnessUnavailable() || SessionDetailFailed() => null,
  };

  /// The hydrated session, for the variants that have one.
  Session? get hydratedSession => switch (this) {
    SessionDetailLoaded(:final session) || SessionDetailHarnessUnavailable(:final session) => session,
    SessionDetailLoading() || SessionDetailFailed() => null,
  };

  /// Whether [session] is archived: the loaded session says so once loaded,
  /// [session]'s own record until then.
  bool sessionArchived({required Session session}) => switch (this) {
    SessionDetailLoaded(:final isArchived) => isArchived,
    SessionDetailLoading() ||
    SessionDetailHarnessUnavailable() ||
    SessionDetailFailed() => session.time?.archived != null,
  };

  /// Whether the session menu offers MCP. Until the session loads, nothing
  /// says its harness lacks MCP, so the entry stays.
  bool get offersMcp => switch (this) {
    SessionDetailLoaded(:final offersSessionMcp) => offersSessionMcp,
    SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => true,
  };
}

extension SessionLaunchComposerX on SessionLaunchComposer {
  static const SessionSelectionCalculator _selection = SessionSelectionCalculator();
  static const FastModeToggleCalculator _fastModeToggle = FastModeToggleCalculator();
  static const ModelOrbitsCalculator _orbits = ModelOrbitsCalculator();

  FastModeControl get fastModeControl => _fastModeToggle.control(
    support: _selection.fastModeSupport(providers: providers, model: agentModel),
    fastMode: fastMode,
  );

  /// The launch's model and effort as orbits, or null when its catalog is not
  /// orbit-shaped.
  ModelOrbits? get modelOrbits => _orbits.orbits(providers: providers, selected: agentModel);
}

extension SessionDetailLoadedX on SessionDetailLoaded {
  /// [sessionStatus], with an unknown status shown as idle.
  SessionStatus get shownSessionStatus => sessionStatus ?? const SessionStatus.idle();

  static const SessionSelectionCalculator _selection = SessionSelectionCalculator();
  static const FastModeToggleCalculator _fastModeToggle = FastModeToggleCalculator();
  static const SessionApprovalCalculator _approval = SessionApprovalCalculator();
  static const ModelOrbitsCalculator _orbits = ModelOrbitsCalculator();

  String? get retryErrorMessage => switch (sessionStatus) {
    SessionStatusRetry(:final message) => message,
    SessionStatusIdle() || SessionStatusBusy() || null => null,
  };

  /// The selected model's fast mode, or null when it has none.
  FastModeSupport? get fastModeSupport =>
      _selection.fastModeSupport(providers: availableProviders, model: selectedAgentModel);

  /// Whether the next prompt runs in fast mode.
  bool get runsFastMode =>
      _selection.resolvedFastMode(providers: availableProviders, model: selectedAgentModel, requested: fastMode);

  /// Whether the transcript offers to edit and resend earlier messages.
  bool get editsMessages => supportsRewind && !isArchived && cannotContinueMessage == null;

  /// What the composer offers for this session's permission approval.
  SessionApprovalControl get approvalControl => _approval.control(bridge: bridgeYolo, session: session);

  FastModeControl get fastModeControl => _fastModeToggle.control(support: fastModeSupport, fastMode: runsFastMode);

  /// The selected model and effort as orbits, or null when the catalog is not
  /// orbit-shaped.
  ModelOrbits? get modelOrbits => _orbits.orbits(providers: availableProviders, selected: selectedAgentModel);

  /// Whether the user's own words are in this chat: a user message loaded or
  /// before the loaded pages, or a send on its way. Sesori's notices, page
  /// answers included, arrive as assistant messages and don't count.
  bool get hasUserMessage =>
      (userMessagesBeforeOldest ?? 0) > 0 ||
      messages.any((message) => message.info is MessageUser) ||
      hasWaitingMessage;

  /// Whether the user has answered Sesori in any way: [hasUserMessage], or a
  /// question page or To-do answer the bridge noted in the chat, such as one
  /// sent from the Inbox.
  bool get hasUserAnswer =>
      hasUserMessage ||
      messages.any(
        (message) => switch (message.info) {
          MessageAssistant(notice: SesoriNoticePagesAnswered()) => true,
          MessageAssistant() || MessageUser() || MessageError() => false,
        },
      );

  /// The words the agent's own replies are streaming now, by text part: no
  /// reasoning, tool output or Sesori notices. Empty when nothing streams.
  Map<String, String> get agentStreamingText => {
    if (streamingText.isNotEmpty)
      for (final message in messages)
        if (message.info case MessageAssistant(sender: MessageSender.agent, notice: null))
          for (final part in message.parts)
            if (part case MessagePartText(:final id)) id: ?streamingText[id],
  };

  /// The agents the composer's Mode choice offers: none in Sesori's own chat,
  /// which always runs as the harness's default agent, nor until Sesori's
  /// profiles tell whether this is that chat; else every available one.
  List<AgentInfo> get modeChoices => switch (sesoriChatMatch) {
    SesoriChatMatch.otherSession => availableAgents,
    SesoriChatMatch.sesoriChat || SesoriChatMatch.unknown => const [],
  };
}
