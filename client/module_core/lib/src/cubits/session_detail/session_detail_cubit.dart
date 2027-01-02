import "dart:async";
import "dart:math" as math;

import "package:bloc/bloc.dart";
import "package:collection/collection.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../capabilities/server_connection/connection_service.dart";
import "../../capabilities/server_connection/models/connection_status.dart";
import "../../capabilities/server_connection/models/sse_event.dart";
import "../../capabilities/server_connection/request_computer.dart";
import "../../errors/api_error_remote_failure_x.dart";
import "../../foundation/identity/prompt_id.dart";
import "../../foundation/models/composer/composer_attachment.dart";
import "../../foundation/models/composer/composer_attachment_delivery.dart";
import "../../foundation/models/composer/composer_draft.dart";
import "../../foundation/models/composer/prompt_send_failure.dart";
import "../../foundation/models/composer/question_draft.dart";
import "../../foundation/models/composer/queued_session_submission.dart";
import "../../foundation/models/composer/restored_submission.dart";
import "../../foundation/models/composer/take_back_refusal.dart";
import "../../foundation/models/composer/unsent_composer.dart";
import "../../foundation/models/file_reference/file_reference.dart";
import "../../foundation/models/product_analytics/product_analytics_event.dart";
import "../../foundation/models/product_analytics/prompt_files_sent_event_builder.dart";
import "../../foundation/models/session_interaction_state.dart";
import "../../foundation/models/session_launch/launch_follow_up.dart";
import "../../foundation/models/session_launch/session_launch_composer.dart";
import "../../foundation/models/session_launch/session_launch_handoff.dart";
import "../../foundation/models/session_options/session_options_request_mode.dart";
import "../../foundation/models/side_question_availability.dart";
import "../../logging/logging.dart";
import "../../platform/lifecycle_source.dart";
import "../../platform/notification_canceller.dart";
import "../../repositories/composer_draft_repository.dart";
import "../../repositories/models/agent_account_switch.dart";
import "../../repositories/models/analytics_delivery_result.dart";
import "../../repositories/models/permission_reply_result.dart";
import "../../repositories/models/plugin_management_result.dart";
import "../../repositories/models/session_abort_not_accepted_exception.dart";
import "../../repositories/models/session_abort_rejected_exception.dart";
import "../../repositories/models/session_messages_through_result.dart";
import "../../repositories/models/session_options_repository_result.dart";
import "../../repositories/models/session_prompt_index_result.dart";
import "../../repositories/models/session_rewind_result.dart";
import "../../repositories/models/tool_output_result.dart";
import "../../repositories/permission_repository.dart";
import "../../repositories/session_repository.dart";
import "../../services/bridge_settings_service.dart";
import "../../services/composer_draft_calculator.dart";
import "../../services/fast_mode_toggle_calculator.dart";
import "../../services/feedback_prompt_service.dart";
import "../../services/file_reference_open_service.dart";
import "../../services/message_composer_restore_service.dart";
import "../../services/models/file_reference_open_outcome.dart";
import "../../services/models/sesori_chat_match.dart";
import "../../services/models/session_activity_info.dart";
import "../../services/plugin_management_service.dart";
import "../../services/product_analytics_service.dart";
import "../../services/queued_prompt_take_back_service.dart";
import "../../services/sesori_agents_service.dart";
import "../../services/session_abort_service.dart";
import "../../services/session_approval_calculator.dart";
import "../../services/session_approval_service.dart";
import "../../services/session_auto_continuation_service.dart";
import "../../services/session_detail_load_service.dart";
import "../../services/session_interaction_calculator.dart";
import "../../services/session_launch_service.dart";
import "../../services/session_selection_calculator.dart";
import "../../services/session_viewing_service.dart";
import "../../services/sse_event_tracker.dart";
import "../../services/transcript_snapshot_calculator.dart";
import "deferred_part_event_buffer.dart";
import "interrupted_turn.dart";
import "load_through_outcome.dart";
import "local_send_phase.dart";
import "prompt_send_queue.dart";
import "prompt_turn_shape_calculator.dart";
import "seeded_composer.dart";
import "session_abort_outcome.dart";
import "session_composer_mode.dart";
import "session_detail_notice.dart";
import "session_detail_resolvers.dart";
import "session_detail_state.dart";
import "streaming_text_buffer.dart";
import "tool_output_fetch.dart";
import "turn_end_calculator.dart";

enum _SessionRefreshTrigger(final String logValue) {
  commandExecuted("command_executed"),
  connectionReconnected("connection_reconnected"),
  lifecycleResumed("lifecycle_resumed"),
  dataMayBeStale("data_may_be_stale"),
  waitingForConnection("waiting_for_connection"),
  harnessAvailable("harness_available"),
  queuedEvent("queued_event"),
  earlierSendEnded("earlier_send_ended"),
  removalUnclear("removal_unclear"),
  checkSetup("check_setup"),
  historyRefreshed("history_refreshed"),
}

enum _SessionRefreshAction() {
  observed,
  ignored,
  queued,
  coalesced,
  started,
  completed,
}

enum _SessionRefreshResult() {
  applied,
  failed,
  waitingForConnection,
  staleConnection,
  closed,
}

enum _OptionsReloadResult() {
  updated,
  authenticationRequired,
  failed,
}

class SessionDetailCubit(
  final ConnectionService _connectionService, {
  required final SessionDetailLoadService _loadService,
  required final PluginManagementService _pluginManagementService,
  required final SessionInteractionCalculator _interactionCalculator,
  required final SessionAbortService _sessionAbortService,
  required final QueuedPromptTakeBackService _takeBackService,
  required final SessionAutoContinuationService _autoContinuationService,
  required final SessionApprovalService _approvalService,
  required SessionRepository promptDispatcher,
  required final PermissionRepository _permissionRepository,
  required final SessionViewingService _sessionViewingService,
  required final LifecycleSource _lifecycleSource,
  required final ComposerDraftRepository _composerDraftRepository,
  required final ProductAnalyticsService _productAnalyticsService,
  required final FeedbackPromptService _feedbackPromptService,
  required final String _sessionId,
  required final String _projectId,
  required final NotificationCanceller? _notificationCanceller,
  required final FailureReporter _failureReporter,
  required final BridgeSettingsService _bridgeSettingsService,
  required final SseEventTracker _sseEventTracker,
  required final SessionLaunchService _sessionLaunchService,
  required final FileReferenceOpenService _fileReferenceOpenService,
  required final MessageComposerRestoreService _composerRestore,
  required final SesoriAgentsService _agentsService,

  /// Cooldown between silent refreshes triggered by staleness events.
  /// Overridable so tests can exercise the coalescing without real waits.
  final Duration eventRefreshMinInterval = const Duration(seconds: 5),

  /// Reads the time a fast-mode tap is decided at. Overridable so tests can
  /// place a tap inside or outside the prompt-cache lifetime.
  final ClockProvider _clock = const ClockProvider(),
}) extends Cubit<SessionDetailState> {
  static const SessionSelectionCalculator _selection = SessionSelectionCalculator();
  static const FastModeToggleCalculator _fastModeToggle = FastModeToggleCalculator();
  static const SessionApprovalCalculator _approval = SessionApprovalCalculator();
  static const TranscriptSnapshotCalculator _transcript = TranscriptSnapshotCalculator();
  static const ComposerDraftCalculator _draftCalculator = ComposerDraftCalculator();
  static const PromptTurnShapeCalculator _promptTurnShapes = PromptTurnShapeCalculator();
  static const TurnEndCalculator _turnEnds = TurnEndCalculator();

  /// Shown when a catalog offers no agent at all, so the composer still names
  /// something. Backends that advertise agents always replace it.
  static const String _fallbackAgentName = "build";

  /// Bumped whenever the transcript is replaced wholesale (a refresh or
  /// reload), so an older-page request that started before it can tell its
  /// result no longer joins onto what is shown.
  int _transcriptGeneration = 0;

  /// Whether the Prompts screen, which lists the whole prompt index, is up.
  bool _promptsOpen = false;
  final SessionRepository _sessionRepository = promptDispatcher;
  ComposerDraft _composerDraft = _composerDraftRepository.readForSession(sessionId: _sessionId);
  final PromptSendQueue _promptQueue = PromptSendQueue();

  /// The queue's submissions the device stores, so that closing the app does
  /// not lose them; see [_forgetSettledSubmissions].
  final Set<String> _storedPromptIds = {};

  /// Whether a load could say which prompts from before the app closed the
  /// chat and the bridge queue have.
  bool _canConfirmRestored = false;

  /// Counts the lookups of [_lookUpRestored], so a newer load's replaces one
  /// still running.
  int _restoredLookup = 0;

  /// Whether a send of an earlier opening of this chat still runs. This one
  /// neither sends nor calls anything unsent until it ended.
  bool _earlierSendRunning = false;

  /// The [_parkEpoch] when that send ended, or when a harness block last made
  /// this screen take messages back: a load whose fetch began before it can't
  /// tell what became of them.
  int _confirmableFromEpoch = 0;
  final Set<String> _cancellingBridgePromptIds = {};

  /// Prompts Edit asked the bridge to remove without a clear answer, each with
  /// the [_parkEpoch] of that. Their rows offer nothing until the bridge says
  /// whether it still queues them.
  final Map<String, int> _unsettledRemovals = {};

  Set<String> get _removingBridgePromptIds => {..._cancellingBridgePromptIds, ..._unsettledRemovals.keys};
  final Set<String> _staleOptionsRecoveryAttemptedPromptIds = {};

  /// What the catalogs this screen showed called their models, so a message
  /// refused for one that is gone still names it as the user saw it.
  final Map<({String providerID, String modelID}), String> _shownModelNames = {};
  Session? _sessionMetadata;
  SessionInteractionState _interaction = const SessionInteractionState.checking();

  /// The orchestrator's agent id when this is its chat on a bridge that can
  /// switch its account; null for any other session or until that is known.
  String? _accountAgentId;

  /// Whether this is a Sesori profile's orchestrator chat, whose composer
  /// offers no Mode choice.
  SesoriChatMatch _sesoriChatMatch = SesoriChatMatch.unknown;

  /// Set while an account switch awaits the bridge.
  bool _switchingAccount = false;

  /// Monotonic counter stamped on parked sends, so a snapshot can settle only
  /// the parked prompts its fetch actually had a chance to observe.
  int _parkEpoch = 0;

  /// The follow-ups the launch that created this session has not delivered:
  /// queued, sending or failed. They were pressed before anything this screen
  /// queued, so this screen's queue waits until none is left.
  List<LaunchFollowUp> _unsentLaunchFollowUps = const [];

  /// The launch follow-ups a stop found still sending. The bridge may yet
  /// accept one, so it returns to the composer only if its send fails.
  final Set<String> _launchFollowUpsSendingAtStop = {};

  /// Whether this screen holds its launch's handoff. One opened before the
  /// launch created its session could not take it while opening, so it takes
  /// it once the session exists; see [_onLaunchFollowUps].
  bool _tookLaunchHandoff = false;

  /// The launch follow-ups this screen has parked as accepted. A list the
  /// launch published before this screen took the handoff can land after it
  /// and still name the ones the handoff carried.
  final Set<String> _parkedLaunchPromptIds = {};

  /// This screen's own send a stop found still in flight, which returns to
  /// the composer only if its send fails, like a launch follow-up's.
  String? _ownSendSendingAtStop;

  /// Images the launch's composer held unsent, or this chat's own when the
  /// session ended, until this screen's composer stages them.
  List<ComposerAttachment> _launchAttachments = _composerDraftRepository.takeAttachments(sessionId: _sessionId);

  /// The images this screen's composer has staged, as it last reported them.
  List<ComposerAttachment> _composerAttachments = const [];

  /// The composer's images after a stop restored queued messages into it,
  /// until the composer stages them; see [restoredAttachments].
  List<ComposerAttachment> _restoredAttachments = const [];

  /// Where the caret goes as the composer takes up a message Edit moved into
  /// it, until it did; see [restoredSelection].
  ({int base, int extent})? _restoredSelection;

  /// See [SessionDetailLoaded.composerLeftOutCount].
  int _leftOutCount = 0;

  /// The prompt Edit is moving into the composer.
  String? _takingBackPromptId;

  /// Messages the draft on the device has in front of the composer's words:
  /// the one Edit is moving, and those whose own copy did not reach the device.
  /// Closing the app can then show their words twice but never lose them.
  final Map<String, ReturnedPrompt> _keptInDraft = {};

  /// See [SessionDetailLoaded.composerRestorations].
  int _composerRestorations = 0;

  /// What Send does instead of adding a prompt, or null while it adds one; see
  /// [editMessage], [startSideQuestion] and [_composerMode].
  _ComposerOverride? _override;

  /// The earlier message the composer is editing, if it is editing one.
  _MessageEdit? get _edit => switch (_override) {
    final _MessageEdit edit => edit,
    _SideQuestionOverride() || null => null,
  };

  /// The words returned messages put at the front of the composer's draft,
  /// for a later return to go after while the draft still starts with them.
  String _restoredDraftPrefix = "";

  /// The prompts a stop returned to the composer, which neither a later stop
  /// nor a harness block may take again. A launch follow-up among them is the composer's too, so
  /// no later launch event shows or parks it again.
  final Set<String> _returnedPromptIds = {};

  /// What was queued when the agent's page began to stop this session.
  List<ReturnedPrompt> _queuedAtStopElsewhere = const [];

  /// Delivered user messages already accounted for. A message becomes
  /// renderable through its envelope and then each of its parts, so without
  /// this every update would settle another prompt.
  final Set<({String messageId, String? promptId})> _accountedUserMessages = {};

  /// Live status events seen, so a refresh can tell that one arrived while
  /// its snapshot was in flight.
  int _liveStatusCount = 0;
  final DeferredPartEventBuffer _deferredPartEvents = DeferredPartEventBuffer();

  final CompositeSubscription _subscriptions = CompositeSubscription();
  late final StreamingTextBuffer _streamingBuffer;
  Future<void>? _activeRefresh;

  /// The reload behind the unavailable shell. Check setup and the harness turning
  /// available usually ask for one together, so they share it.
  Future<void>? _shellReload;

  /// Bumped whenever an options reload applies. A session reload that started
  /// before that must not put the catalog it fetched back on screen.
  int _optionsGeneration = 0;

  /// Bumped when an options reload is requested, and recorded when one applies,
  /// so two overlapping reads cannot let the older answer land last and undo the
  /// newer one.
  int _optionsReloadRequest = 0;
  int _lastAppliedOptionsReload = 0;
  Timer? _eventRefreshCooldown;
  bool _eventRefreshQueued = false;
  bool _needsStaleRefresh = false;
  bool _waitingForConnection = false;
  bool _wasPaused = false;
  bool _wasConnected = false;
  bool _stalePromptOptionsRefreshInFlight = false;
  bool _backgroundOptionsRefreshInFlight = false;
  bool _abortRequestInFlight = false;
  bool _autoContinuationUpdateInFlight = false;
  bool _approvalUpdateInFlight = false;

  /// Route visibility is separate from app lifecycle visibility. Desktop can
  /// cover the nested session navigator with a root-level settings route while
  /// leaving this cubit mounted; a covered route must not declare the session
  /// as viewed when its load or refresh completes.
  bool _routeVisible = true;

  // A disconnect invalidates capability snapshots that could authorize image sends.
  int _connectionGeneration = 0;
  final Map<int, int> _activeLoadingRefreshes = {};
  bool _connectionRefreshQueued = false;

  /// Set when a resume/reconnect requires the next successful silent refresh
  /// to re-declare "the user is viewing this session". The viewing service
  /// clears the declaration on background (and the bridge drops it on
  /// disconnect), and deliberately never re-asserts on its own: declaring a
  /// view marks the session seen globally, so it should follow content the
  /// user can actually see. Re-asserting after the refresh keeps that honest;
  /// any interleaving gap is covered by the live SSE events the open screen
  /// applies anyway.
  bool _reassertViewAfterRefresh = false;

  /// Pending session-scoped SSE events that arrived while a load was pending
  /// (see [_holdsEventsForLoad]). Replayed once state becomes
  /// [SessionDetailLoaded]; failed loads clear them.
  final List<SesoriSessionEvent> _pendingSessionEvents = [];

  /// Pending global SSE events that arrived while a load was pending (see
  /// [_holdsEventsForLoad]). Replayed once state becomes
  /// [SessionDetailLoaded]; failed loads clear them.
  final List<SseEvent> _pendingGlobalEvents = [];

  /// Fires the [SesoriQuestionAsked] whenever a new question arrives, so the
  /// screen can auto-open the question modal.
  final StreamController<SesoriQuestionAsked> _questionStream = StreamController.broadcast();
  Stream<SesoriQuestionAsked> get questionStream => _questionStream.stream;

  /// Fires the [SesoriPermissionAsked] whenever a new permission arrives, so the
  /// screen can auto-open the permission modal.
  final StreamController<SesoriPermissionAsked> _permissionStream = StreamController.broadcast();
  Stream<SesoriPermissionAsked> get permissionStream => _permissionStream.stream;

  final StreamController<SessionDetailNotice> _noticeStream = StreamController.broadcast();
  Stream<SessionDetailNotice> get noticeStream => _noticeStream.stream;

  /// Fires for each prompt the user sends from this page, an accepted edit's
  /// included. Its pending state can pass between two frames, so nothing drawn
  /// is sure to show the send.
  final StreamController<void> _promptSentStream = StreamController.broadcast();
  Stream<void> get promptSentStream => _promptSentStream.stream;

  /// When this screen's session was created by sending its first message from
  /// this surface; null for one reopened. It outlives the state's handoff, as the
  /// row that replaces the first message's bubble still counts from then.
  DateTime? get launchStartedAt => _launchStartedAt;
  DateTime? _launchStartedAt;

  /// Whether this session's plugin names the command a user turn ran, as the
  /// launch's composer or the last load reported it. It decides the shape of
  /// the turns a state renders before the bridge confirms them.
  bool _namesCommandInvocations = false;

  // The launch's first message is taken before the first frame, so a session
  // screen replacing the composer shows it where the composer left it.
  // ignore: no_slop_linter/prefer_required_named_parameters, public cubit constructor API
  this : super(_launchState(launchHandoff: _sessionLaunchService.takeHandoff(sessionId: _sessionId))) {
    if (state case SessionDetailLoading(
      launchHandoff: SessionLaunchHandoff(:final acceptedFollowUps, :final composer, :final startedAt),
    )) {
      _tookLaunchHandoff = true;
      _launchStartedAt = startedAt;
      _namesCommandInvocations = composer?.namesCommandInvocations ?? false;
      for (final AcceptedLaunchFollowUp(:submission, :since) in acceptedFollowUps) {
        _parkLaunchFollowUp(submission: submission, since: since);
      }
      // What the launch's composer held unsent becomes this composer's, before
      // the composer first reads it.
      if (composer?.unsent case UnsentComposer(:final draft, :final attachments)) {
        if (draft.text.isNotEmpty) saveComposerDraft(draft: draft);
        _launchAttachments = attachments;
      }
      _emitQueueUpdate();
    }
    _restoreQueue();
    _reportUnsentFiles();
    _streamingBuffer = StreamingTextBuffer(onFlush: _emitStreamingSnapshot);
    // Seed the connection state so the BehaviorSubject's immediate replay isn't
    // treated as a reconnect transition.
    _wasConnected = _connectionService.currentStatus is ConnectionConnected;
    _subscriptions
      ..add(_connectionService.sessionEvents(_sessionId).listen(_handleEvent))
      ..add(_connectionService.events.listen(_handleGlobalEvent))
      ..add(_connectionService.status.listen(_onConnectionStatusChanged))
      ..add(_pluginManagementService.snapshots.listen(_onManagementResult))
      ..add(
        _connectionService.dataMayBeStale.listen(
          (_) => _onDataMayBeStale(trigger: _SessionRefreshTrigger.dataMayBeStale),
        ),
      )
      ..add(_lifecycleSource.lifecycleStateStream.listen(_onLifecycleChanged))
      ..add(_bridgeSettingsService.yoloSettings.listen(_onYoloSettings))
      ..add(_sseEventTracker.sessionActivity.listen(_onSessionActivity))
      ..add(_composerDraftRepository.stopsElsewhere.listen(_onStopElsewhere))
      ..add(_composerDraftRepository.returnedElsewhere.listen(_onReturnedElsewhere))
      ..add(_sessionLaunchService.watchForSession(sessionId: _sessionId).listen(_onLaunchFollowUps))
      ..add(_agentsService.accountSwitchAgentOf(sessionId: _sessionId).listen(_onAccountSwitchAgent))
      ..add(_agentsService.sesoriChatMatch(sessionId: _sessionId).listen(_onSesoriChatMatch));
    unawaited(_pluginManagementService.refresh());
    unawaited(_loadMessages(isReload: false));
  }

  void _onAccountSwitchAgent(String? agentId) {
    if (isClosed || agentId == _accountAgentId) return;
    _accountAgentId = agentId;
    if (state case final SessionDetailLoaded current) emit(current);
  }

  void _onSesoriChatMatch(SesoriChatMatch match) {
    if (isClosed || match == _sesoriChatMatch) return;
    _sesoriChatMatch = match;
    if (state case final SessionDetailLoaded current) emit(current);
  }

  /// Puts the orchestrator whose chat this is on its harness's added account
  /// [accountId], or on the computer's own login when it is null, from its
  /// next turn. Its running turn stops first. A switch while another one
  /// awaits the bridge is not sent.
  Future<AgentAccountSwitchOutcome> setAccount({required String? accountId}) async {
    final agentId = _accountAgentId;
    if (agentId == null) return AgentAccountSwitchOutcome.failed;
    if (_switchingAccount) return AgentAccountSwitchOutcome.busy;
    _switchingAccount = true;
    try {
      switch (await _agentsService.setAccount(computer: computer, agentId: agentId, accountId: accountId)) {
        case AgentAccountSwitched(:final session):
          if (!isClosed) _onSessionUpdated(session);
          return AgentAccountSwitchOutcome.done;
        case AgentAccountSwitchNotDone(:final outcome):
          return outcome;
      }
    } finally {
      _switchingAccount = false;
    }
  }

  static SessionDetailState _launchState({required SessionLaunchHandoff? launchHandoff}) => _withPromptTurnShapes(
    state: SessionDetailState.loading(
      launchHandoff: launchHandoff,
      seededComposer: switch (launchHandoff?.composer) {
        final composer? => SeededComposer(composer: composer, stagedCommand: composer.unsent?.command),
        null => null,
      },
    ),
    namesCommandInvocations: launchHandoff?.composer?.namesCommandInvocations ?? false,
  );

  /// The one funnel every state passes through. A loaded state that already
  /// shows what replaces the launch's first message drops its bubble here, so
  /// no emission site can keep it past its replacement. Every state leaves
  /// with the shape of each user turn it renders, and a loaded one with the
  /// added account its session runs on, the added accounts it can switch to,
  /// and whether it is Sesori's own chat.
  @override
  void emit(SessionDetailState next) {
    _forgetSettledSubmissions();
    if (next case SessionDetailLoaded(:final namesCommandInvocations)) {
      _namesCommandInvocations = namesCommandInvocations;
    }
    final shown = switch (next) {
      SessionDetailLoaded(launchHandoff: SessionLaunchHandoff(:final followUpIds))
          when next.showsLaunchReplacement(launchFollowUpIds: followUpIds) =>
        next.copyWith(
          launchHandoff: null,
          account: _accountOf(session: next.session),
          accountChoices: _accountChoices(session: next.session),
          computerAccountEmail: _computerAccountEmail(session: next.session),
          sesoriChatMatch: _sesoriChatMatch,
          composerLeftOutCount: _leftOutCount,
        ),
      SessionDetailLoaded(:final session) => next.copyWith(
        account: _accountOf(session: session),
        accountChoices: _accountChoices(session: session),
        computerAccountEmail: _computerAccountEmail(session: session),
        sesoriChatMatch: _sesoriChatMatch,
        composerLeftOutCount: _leftOutCount,
      ),
      SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => next,
    };
    super.emit(
      _withTurnEnd(
        state: _withPromptTurnShapes(
          state: shown.copyWith(lockedPromptIds: _promptQueue.lockedPromptIds),
          namesCommandInvocations: _namesCommandInvocations,
        ),
      ),
    );
    _reportUnsentFiles();
  }

  static SessionDetailState _withTurnEnd({required SessionDetailState state}) {
    switch (state) {
      case SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed():
        return state;
      case SessionDetailLoaded(:final messages, :final session, :final shownSessionStatus):
        final editPhase = switch (state.composerMode) {
          SessionComposerEditing(:final phase) => phase,
          SessionComposerNormal() => null,
          SessionComposerSideQuestion() => null,
        };
        final hasPendingPrompts =
            state.launchHandoff != null ||
            state.localSend is! LocalSendIdle ||
            state.queuedMessages.isNotEmpty ||
            state.bridgeQueuedPrompts.isNotEmpty ||
            state.awaitingBridgeSubmissions.isNotEmpty ||
            state.launchFollowUps.isNotEmpty;
        final interruptedTurn = _turnEnds.interruptedTurn(
          messages: messages,
          interruption: session.interruption,
          sessionStatus: shownSessionStatus,
          editPhase: editPhase,
          hasPendingPrompts: hasPendingPrompts,
        );
        return state.copyWith(
          interruptedTurn: interruptedTurn,
          failedTurn: _turnEnds.failedTurn(
            messages: messages,
            interruptedTurn: interruptedTurn,
            autoContinuation: session.autoContinuation,
            sessionStatus: shownSessionStatus,
            editPhase: editPhase,
            hasPendingPrompts: hasPendingPrompts,
          ),
        );
    }
  }

  static SessionDetailState _withPromptTurnShapes({
    required SessionDetailState state,
    required bool namesCommandInvocations,
  }) {
    final shapes = switch (state) {
      SessionDetailLoading(
        :final launchHandoff,
        :final launchFollowUps,
        :final awaitingBridgeSubmissions,
        :final queuedMessages,
      ) =>
        _promptTurnShapes.shapes(
          namesCommandInvocations: namesCommandInvocations,
          launch: launchHandoff?.submission,
          messages: const [],
          bridgeQueuedPrompts: const [],
          submissions: [
            for (final followUp in launchFollowUps) followUp.submission,
            for (final (:submission, since: _) in awaitingBridgeSubmissions) submission,
            ...queuedMessages,
          ],
        ),
      SessionDetailLoaded(
        :final launchHandoff,
        :final messages,
        :final bridgeQueuedPrompts,
        :final localSend,
        :final launchFollowUps,
        :final awaitingBridgeSubmissions,
        :final queuedMessages,
      ) =>
        _promptTurnShapes.shapes(
          namesCommandInvocations: namesCommandInvocations,
          launch: launchHandoff?.submission,
          messages: messages,
          bridgeQueuedPrompts: bridgeQueuedPrompts,
          submissions: [
            if (localSend case LocalSendSending(:final submission) || LocalSendFailed(:final submission)) submission,
            for (final followUp in launchFollowUps) followUp.submission,
            for (final (:submission, since: _) in awaitingBridgeSubmissions) submission,
            ...queuedMessages,
          ],
        ),
      SessionDetailHarnessUnavailable(
        :final launchFollowUps,
        :final awaitingBridgeSubmissions,
        :final queuedMessages,
      ) ||
      SessionDetailFailed(
        :final launchFollowUps,
        :final awaitingBridgeSubmissions,
        :final queuedMessages,
      ) => _promptTurnShapes.shapes(
        namesCommandInvocations: namesCommandInvocations,
        launch: null,
        messages: const [],
        bridgeQueuedPrompts: const [],
        submissions: [
          for (final followUp in launchFollowUps) followUp.submission,
          for (final (:submission, since: _) in awaitingBridgeSubmissions) submission,
          ...queuedMessages,
        ],
      ),
    };
    return state.copyWith(promptTurnShapes: shapes);
  }

  /// Parks each follow-up the launch delivered, the way this screen parks its
  /// own accepted sends, shows the rest, and releases this screen's queue once
  /// the launch owes nothing more. The launch never reports one
  /// [_settlePrompt] already forgot, so a settlement outrunning its acceptance
  /// leaves no ghost bubble.
  void _onLaunchFollowUps(List<LaunchFollowUp> followUps) {
    if (isClosed) return;
    var adopted = false;
    // Until the handoff is taken, every launch change repeats the follow-ups
    // the bridge accepted, and a later reopen would take the first message as
    // still sending. This screen never drew that message and keeps its own
    // composer, so it only parks the accepted follow-ups.
    if (!_tookLaunchHandoff) {
      if (_sessionLaunchService.takeHandoff(sessionId: _sessionId) case SessionLaunchHandoff(
        :final acceptedFollowUps,
      )) {
        _tookLaunchHandoff = true;
        for (final AcceptedLaunchFollowUp(:submission, :since) in acceptedFollowUps) {
          adopted = _parkLaunchFollowUp(submission: submission, since: since) || adopted;
        }
      }
    }
    final unsent = <LaunchFollowUp>[];
    final failedAfterStop = <QueuedSessionSubmission>[];
    for (final followUp in followUps) {
      final promptId = followUp.submission.promptId;
      // A list the launch published before a stop or a harness block took
      // these back can land after it; they are the composer's or this
      // screen's queue's now.
      if (_returnedPromptIds.contains(promptId) || _promptQueue.owedPromptIds.contains(promptId)) continue;
      if (_launchFollowUpsSendingAtStop.contains(promptId)) {
        switch (followUp) {
          case SendingLaunchFollowUp():
            break;
          case AcceptedLaunchFollowUp():
            _launchFollowUpsSendingAtStop.remove(promptId);
          case QueuedLaunchFollowUp() || FailedLaunchFollowUp():
            // Proven not accepted, so it goes where the stop put the rest.
            _launchFollowUpsSendingAtStop.remove(promptId);
            _returnedPromptIds.add(promptId);
            failedAfterStop.add(followUp.submission);
            continue;
        }
      }
      if (followUp case AcceptedLaunchFollowUp(:final submission, :final since)) {
        adopted = _parkLaunchFollowUp(submission: submission, since: since) || adopted;
      } else {
        unsent.add(followUp);
      }
    }
    final released = _unsentLaunchFollowUps.isNotEmpty && unsent.isEmpty;
    _unsentLaunchFollowUps = unsent;
    for (final submission in failedAfterStop) {
      _sessionLaunchService.cancelFollowUp(promptId: submission.promptId);
    }
    _emitQueueUpdate(switch (_restoreFailedAfterStop(failed: failedAfterStop, current: state)) {
      final SessionDetailLoaded current => current.copyWith(launchFollowUps: unsent),
      final current && (SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed()) =>
        current,
    });
    // Accepted by a harness a block already shut down: it is dropped with the
    // rest, so it is taken back as they were.
    if (state case final SessionDetailLoaded latest when adopted) emit(_takeBackUndelivered(current: latest));
    if (released) _tryDrainQueue();
  }

  /// Parks a follow-up the launch delivered the way this screen parks its own
  /// accepted sends, unless it already did. Returns whether it parked it.
  bool _parkLaunchFollowUp({required QueuedSessionSubmission submission, required DateTime since}) {
    if (!_parkedLaunchPromptIds.add(submission.promptId)) return false;
    _adoptAccepted(submission: submission, since: since, sentAt: since);
    return true;
  }

  /// Parks an accepted submission this screen's queue did not send, stored like
  /// those it did.
  void _adoptAccepted({
    required QueuedSessionSubmission submission,
    required DateTime? since,
    required DateTime sentAt,
  }) {
    _promptQueue.adoptAccepted(submission: submission, since: since, sentAt: sentAt, epoch: ++_parkEpoch);
    _storedPromptIds.add(submission.promptId);
    unawaited(
      _composerDraftRepository.keepOwed(
        sessionId: _sessionId,
        messages: [
          RestoredSubmission(
            submission: submission,
            queuedAt: sentAt,
            delivery: AcceptedDelivery(sentAt: sentAt, removalUnclear: false),
          ),
        ],
      ),
    );
  }

  /// Puts [failed], sends a stop left in flight that then failed, into the
  /// composer after what the stop returned, and gives [current] as that
  /// leaves it.
  SessionDetailState _restoreFailedAfterStop({
    required List<QueuedSessionSubmission> failed,
    required SessionDetailState current,
  }) {
    final returning = [
      for (final submission in failed)
        if (_unsentSubmission(submission: submission) case final prompt
            when prompt.draft != null || prompt.attachments.isNotEmpty)
          prompt,
    ];
    if (returning.isEmpty) return current;
    switch (current) {
      case SessionDetailLoaded(:final stagedCommand):
        _restoreToComposer(unsent: returning, stagedCommand: stagedCommand);
        return current.copyWith(stagedCommand: null, composerRestorations: _composerRestorations);
      case SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed():
        _restoreToComposer(unsent: returning, stagedCommand: null);
        return current;
    }
  }

  /// Sends a failed launch follow-up again under its original promptId, so a
  /// send the bridge did take lands as a no-op.
  void retryLaunchFollowUp({required String promptId}) => _sessionLaunchService.retryFollowUp(promptId: promptId);

  /// Drops a launch follow-up that is queued or was refused, so the ones
  /// behind it can send.
  void removeLaunchFollowUp({required String promptId}) => _sessionLaunchService.cancelFollowUp(promptId: promptId);

  /// Forgets every staged copy of a prompt the bridge terminally accounted
  /// for: this screen's, and the launch's when it is a follow-up still in
  /// flight or failed there, so its late send outcome neither parks nor
  /// fails it.
  void _settlePrompt({required String promptId}) {
    _promptQueue.removeByPromptId(promptId);
    _sessionLaunchService.settleFollowUp(promptId: promptId);
  }

  void _onYoloSettings(YoloSettingsResponse settings) {
    if (isClosed) return;
    if (state case final SessionDetailLoaded current when current.bridgeYolo != settings) {
      emit(current.copyWith(bridgeYolo: settings));
    }
  }

  /// Whether the bridge reports this session's main agent mid-turn. A session
  /// with no activity entry is idle.
  SessionActivityInfo? get _activity => _sseEventTracker.currentSessionActivity[_projectId]?[_sessionId];

  bool get _mainAgentRunning => _activity?.mainAgentRunning ?? false;

  List<ActiveSessionBackgroundCommand> get _backgroundCommands => _activity?.backgroundCommands ?? const [];

  void _onSessionActivity(Map<String, Map<String, SessionActivityInfo>> _) {
    if (isClosed) return;
    if (state case final SessionDetailLoaded current) {
      final next = current.copyWith(
        mainAgentRunning: _mainAgentRunning,
        backgroundCommands: _backgroundCommands,
        stoppingBackgroundCommandIds: _stillListed(
          ids: current.stoppingBackgroundCommandIds,
          commands: _backgroundCommands,
        ),
      );
      if (next != current) emit(next);
    }
  }

  static Set<String> _stillListed({
    required Set<String> ids,
    required List<ActiveSessionBackgroundCommand> commands,
  }) => {
    for (final command in commands)
      if (ids.contains(command.id)) command.id,
  };

  SessionInteractionState _calculateInteraction({required Session session}) {
    return _interactionCalculator.calculate(
      pluginId: session.pluginId,
      managementResult: _pluginManagementService.snapshots.hasValue ? _pluginManagementService.snapshots.value : null,
      connectionStatus: _connectionService.currentStatus,
      previous: _interaction,
    );
  }

  HarnessAccountSummary? _accountOf({required Session session}) =>
      _pluginManagementService.snapshots.valueOrNull?.account(pluginId: session.pluginId, accountId: session.accountId);

  /// The added accounts [session]'s harness can switch it to, as the harness
  /// snapshot lists them; empty unless it is the orchestrator's chat on a
  /// bridge that can switch it.
  List<HarnessAccountSummary> _accountChoices({required Session session}) => _accountAgentId == null
      ? const []
      : _pluginManagementService.snapshots.valueOrNull?.harnessAccounts(pluginId: session.pluginId) ?? const [];

  /// The email of [session]'s harness's computer login, beside [_accountChoices].
  String? _computerAccountEmail({required Session session}) => _accountAgentId == null
      ? null
      : _pluginManagementService.snapshots.valueOrNull?.computerAccountEmail(pluginId: session.pluginId);

  void _onManagementResult(PluginManagementLoadResult result) {
    if (isClosed) return;
    if (result case PluginManagementLoadResultFailure(:final error)) {
      logw("Harness availability check failed for session $_sessionId", error);
    }
    final session = _sessionMetadata;
    if (session == null) return;
    final next = _calculateInteraction(session: session);
    if (next == _interaction) {
      // An account renamed, removed or listed late changes only its label,
      // which the emit funnel reads again.
      if (state case final SessionDetailLoaded current) emit(current);
      return;
    }
    _interaction = next;

    final current = state;
    switch (current) {
      case SessionDetailLoaded(:final interaction):
        if (!next.canInteract) {
          emit(
            _takeBackUndelivered(
              current: _endTurnInHarnessBlock(current: current.copyWith(interaction: next)),
            ),
          );
        } else if (!interaction.canInteract) {
          _silentRefresh(trigger: _SessionRefreshTrigger.harnessAvailable);
        } else {
          emit(current.copyWith(interaction: next));
        }
      case SessionDetailHarnessUnavailable():
        if (next.canInteract) {
          unawaited(_reloadShell(trigger: _SessionRefreshTrigger.queuedEvent));
        } else {
          emit(_harnessUnavailable(session: session, interaction: next));
        }
      case SessionDetailLoading() || SessionDetailFailed():
        break;
    }
  }

  /// A harness that loses its login or setup mid-turn is shut down before the
  /// turn reports its end, so the turn ends here and its Working or Retrying
  /// row stops. A status the harness sends after that, such as a retry still in
  /// flight, keeps it stopped while the block lasts.
  /// The session's status in [snapshot], null when the snapshot's read
  /// could not say. A session the read covered but did not list is idle.
  SessionStatus? _snapshotSessionStatus({required SessionDetailSnapshot snapshot}) => switch (snapshot.statuses) {
    final statuses? => statuses[_sessionId] ?? const SessionStatus.idle(),
    null => null,
  };

  SessionDetailLoaded _endTurnInHarnessBlock({required SessionDetailLoaded current}) {
    if (!_isHarnessBlock(interaction: current.interaction)) return current;
    return current.copyWith(
      sessionStatus: const SessionStatus.idle(),
      childStatuses: {
        for (final MapEntry(:key, :value) in current.childStatuses.entries)
          key: isChildRunning(status: value) ? const SessionStatus.idle() : value,
      },
    );
  }

  /// Whether [interaction] says the harness lost its login or setup, which
  /// shuts it down until Check setup.
  static bool _isHarnessBlock({required SessionInteractionState interaction}) {
    if (interaction case SessionInteractionBlocked(
      reason: SessionInteractionBlockedReason.authenticationRequired || SessionInteractionBlockedReason.unavailable,
    )) {
      return true;
    }
    return false;
  }

  /// Keeps the sends a blocked harness accepted and has not shown as this
  /// app's own waiting rows, as the bridge may drop them with the harness. One
  /// it lists again, or the chat shows, leaves its row to that; the first load
  /// after the block holds the rest for the user to send again or remove.
  /// A prompt the bridge says it keeps for the user stays the bridge's.
  SessionDetailLoaded _takeBackUndelivered({required SessionDetailLoaded current}) {
    if (!_isHarnessBlock(interaction: current.interaction)) return current;
    final now = _clock();
    // The launch's follow-ups not yet sending would only reach the blocked
    // harness, so they wait here too. One still sending is followed as the
    // screen's own.
    final failures = {
      for (final followUp in _unsentLaunchFollowUps)
        if (followUp case FailedLaunchFollowUp(:final submission, :final failure)) submission.promptId: failure,
    };
    final (:withdrawn, sendingPromptIds: _) = _sessionLaunchService.withdrawFollowUps(sessionId: _sessionId);
    final delivered = {
      for (final message in current.messages)
        if (message.info case MessageUser(:final promptId?) when message.hasRenderableUserContent) promptId,
    };
    final bridgeAttachments = _promptQueue.bridgePromptAttachments;
    final launched = {
      for (final followUp in _unsentLaunchFollowUps) followUp.submission.promptId: followUp.submission,
    };
    final accepted = {
      for (final prompt in current.bridgeQueuedPrompts)
        if (prompt.handoff == null && !prompt.dispatchState.waitsForUser)
          prompt.id: (
            submission:
                launched[prompt.id] ??
                _composerDraftRepository.bridgePromptSubmission(
                  prompt: prompt,
                  attachments: bridgeAttachments[prompt.id] ?? const [],
                  agent: _agentToSend(state: current),
                  agentModel: current.selectedAgentModel,
                  fastMode: current.runsFastMode,
                ),
            sentAt: DateTime.fromMillisecondsSinceEpoch(prompt.createdAt),
          ),
      for (final entry in _promptQueue.awaitingSentAt) entry.submission.promptId: entry,
    };
    final taken = [
      for (final MapEntry(key: promptId, value: (:submission, :sentAt)) in accepted.entries)
        if (!delivered.contains(promptId) && !_returnedPromptIds.contains(promptId))
          RestoredSubmission(
            submission: submission,
            queuedAt: sentAt,
            delivery: AcceptedDelivery(sentAt: sentAt, removalUnclear: false),
          ),
      for (final submission in withdrawn)
        RestoredSubmission(
          submission: submission,
          queuedAt: now,
          delivery: failures.containsKey(submission.promptId)
              ? UnconfirmedDelivery(sentAt: now)
              : const NeverSentDelivery(),
        ),
    ];
    final takenIds = {for (final message in taken) message.submission.promptId};
    // An ambiguous stop's return keeps its bridge row, which the block drops.
    final bridgePrompts = [
      for (final prompt in current.bridgeQueuedPrompts)
        if (!takenIds.contains(prompt.id) && !_returnedPromptIds.contains(prompt.id)) prompt,
    ];
    if (taken.isNotEmpty) {
      // The launch forgets a follow-up among them, so a send outcome arriving
      // later leaves no second copy.
      for (final promptId in takenIds) {
        _settlePrompt(promptId: promptId);
      }
      _unsentLaunchFollowUps = [
        for (final followUp in _unsentLaunchFollowUps)
          if (!takenIds.contains(followUp.submission.promptId)) followUp,
      ];
      _promptQueue.takeBack([
        for (final message in taken)
          (
            submission: message.submission,
            failure: switch (message.delivery) {
              AcceptedDelivery() => message.notFound(now: now),
              UnconfirmedDelivery() || NeverSentDelivery() => failures[message.submission.promptId],
            },
          ),
      ]);
      _storedPromptIds.addAll(takenIds);
      unawaited(_composerDraftRepository.keepOwed(sessionId: _sessionId, messages: taken));
      // Only a load that starts from here on can tell what became of them.
      _canConfirmRestored = false;
      _restoredLookup++;
      _confirmableFromEpoch = ++_parkEpoch;
    }
    final queue = _queueView(bridgePrompts: bridgePrompts);
    return current.copyWith(
      launchFollowUps: _unsentLaunchFollowUps,
      bridgeQueuedPrompts: bridgePrompts,
      bridgePromptAttachments: queue.bridgePromptAttachments,
      queuedMessages: queue.queuedMessages,
      awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
      localSend: queue.localSend,
    );
  }

  /// Check setup: has the bridge inspect the session's harness setup again, as
  /// harness settings does, then lets the session continue when that finds it
  /// usable. See [PluginManagementService.checkSetup].
  Future<void> checkHarnessSetup() async {
    switch (_sessionMetadata) {
      case final session?:
        await _pluginManagementService.checkSetup(pluginId: session.pluginId);
      case null:
        await _pluginManagementService.refresh();
    }
    if (isClosed) return;
    // A blocked reload reads store-only, so it cannot wake the harness. From
    // the unavailable shell that makes Check setup the user's retry as well:
    // the read may have failed for a reason enabling the harness would not fix.
    if (state is SessionDetailHarnessUnavailable) {
      await _reloadShell(trigger: _SessionRefreshTrigger.checkSetup);
      return;
    }
    if (!_interaction.canInteract) return;
    if (state is SessionDetailLoaded) {
      _silentRefresh(trigger: _SessionRefreshTrigger.harnessAvailable);
      // Check setup shows it is checking until this returns, so it waits for
      // the refresh that swaps the notice for the composer. Joining one already in
      // flight queued another behind it, which starts as that one completes
      // and may be the one that applies the harness, so it waits for that one
      // too, but no further. Refreshes catch their own failures.
      if (_activeRefresh case final refresh?) {
        await refresh;
        if (_activeRefresh case final queued? when !identical(queued, refresh)) await queued;
      }
    } else if (state is SessionDetailFailed) {
      await reload();
    }
  }

  /// Reloads behind the unavailable shell, which stays up until the answer
  /// replaces it or leaves it as it was.
  Future<void> _reloadShell({required _SessionRefreshTrigger trigger}) =>
      _shellReload ??= _runLoadingRefresh(trigger: trigger).whenComplete(() => _shellReload = null);

  // ---------------------------------------------------------------------------
  // Loading
  // ---------------------------------------------------------------------------

  Future<_SessionRefreshResult> _loadMessages({required bool isReload}) async {
    final connectionGeneration = _connectionGeneration;
    final deferredPartEventSequence = _deferredPartEvents.latestSequence;
    _activeLoadingRefreshes.update(connectionGeneration, (count) => count + 1, ifAbsent: () => 1);
    final previous = state;
    // The unavailable shell already shows what this screen still owes, and it
    // stays up until the answer: Check setup shows the check meanwhile, so a
    // harness still blocked leaves the notice where it was.
    if (previous is! SessionDetailHarnessUnavailable) {
      emit(
        _withQueue(
          loading: SessionDetailLoading(
            launchHandoff: previous.pendingLaunchHandoff,
            seededComposer: previous is SessionDetailLoading ? previous.seededComposer : null,
          ),
        ),
      );
    }
    final parkEpochAtFetch = _parkEpoch;
    late final SessionDetailMetadataLoadResult metadataResult;
    SessionDetailLoadResult? result;
    // The interaction as the content load saw it. A block only refuses sending;
    // an already-synced transcript still serves from the bridge store, so the
    // load is attempted either way. Options come from the harness, so a blocked
    // load can never require them.
    var interactionAtLoad = _interaction;
    try {
      metadataResult = await _loadMetadata();
      if (metadataResult case SessionDetailMetadataFound(:final session)
          when !isClosed && connectionGeneration == _connectionGeneration) {
        _sessionMetadata = session;
        _interaction = _calculateInteraction(session: session);
        interactionAtLoad = _interaction;
        result = switch ((reload: isReload, canInteract: interactionAtLoad.canInteract)) {
          (reload: true, canInteract: true) => await _loadService.reload(session: session, projectId: _projectId),
          (reload: false, canInteract: true) => await _loadService.load(session: session, projectId: _projectId),
          (reload: _, canInteract: false) => await _loadService.loadWithoutHarness(
            session: session,
            projectId: _projectId,
          ),
        };
      }
    } finally {
      final remaining = (_activeLoadingRefreshes[connectionGeneration] ?? 1) - 1;
      if (remaining == 0) {
        _activeLoadingRefreshes.remove(connectionGeneration);
      } else {
        _activeLoadingRefreshes[connectionGeneration] = remaining;
      }
    }
    if (isClosed) return _SessionRefreshResult.closed;

    if (connectionGeneration != _connectionGeneration) {
      if (_isConnected) {
        if (!_activeLoadingRefreshes.containsKey(_connectionGeneration)) {
          unawaited(_runLoadingRefresh(trigger: _SessionRefreshTrigger.connectionReconnected));
        }
      } else {
        _waitingForConnection = true;
      }
      return _SessionRefreshResult.staleConnection;
    }

    switch (metadataResult) {
      case SessionDetailMetadataWaitingForConnection():
        _waitingForConnection = true;
        if (_isConnected) {
          _waitingForConnection = false;
          unawaited(_runLoadingRefresh(trigger: _SessionRefreshTrigger.waitingForConnection));
        }
        return _SessionRefreshResult.waitingForConnection;
      case SessionDetailMetadataFailed(:final error, :final stackTrace):
        _waitingForConnection = false;
        loge("Session metadata load failed", error, stackTrace);
        if (previous is SessionDetailLoaded) {
          emit(
            previous.copyWith(
              interaction: _interaction,
              isLoadingPromptIndex: false,
              isUpdatingAutoContinuation: _autoContinuationUpdateInFlight,
            ),
          );
          // An index that landed meanwhile found no transcript to join.
          unawaited(_fetchPromptIndex());
          _drainPendingEvents();
          _drainDeferredPartsForLoadedMessages();
        } else {
          _clearBufferedEvents();
          emit(
            SessionDetailState.failed(
              reason: error is ApiError ? error.remoteFailureReason : RemoteFailureReason.unknown,
              awaitingBridgeSubmissions: _promptQueue.awaitingBridge,
              launchFollowUps: _unsentLaunchFollowUps,
              queuedMessages: _promptQueue.items,
            ),
          );
        }
        return _SessionRefreshResult.failed;
      case SessionDetailMetadataFound(:final session):
        switch (result) {
          // Unreachable: the content load runs for every metadata-found outcome
          // that gets here, because the guards that skip it (cubit closed,
          // connection generation moved) already returned above. The arm exists
          // only to make the switch exhaustive over the nullable local.
          case null:
            return _SessionRefreshResult.closed;
          case SessionDetailLoadResultLoaded(:final snapshot):
            _rememberComputer();
            _waitingForConnection = false;
            // Nothing stored and the bridge says the harness still owes it: an
            // empty chat would claim this session has no history, when the
            // truth is that reading it needs the harness the user must enable.
            // Eligibility that arrived meanwhile makes it retryable instead,
            // and the recovery refresh below does exactly that.
            if (snapshot.awaitingHarnessSync && snapshot.messages.isEmpty && !_interaction.canInteract) {
              emit(_harnessUnavailable(session: session, interaction: _interaction));
              _drainPendingEvents();
              return _SessionRefreshResult.applied;
            }
            _deferredPartEvents.discardForMessagesThrough(
              messageIds: snapshot.messages.map((message) => message.info.id),
              sequence: deferredPartEventSequence,
            );
            // A load that ran blocked tolerated missing harness-owned options,
            // so it must not open the composer even if eligibility arrived
            // meanwhile. The recovery refresh below reloads them strictly first.
            final becameAvailable = !interactionAtLoad.canInteract && _interaction.canInteract;
            emit(
              _buildLoadedState(
                snapshot: snapshot,
                session: session,
                parkEpochAtFetch: parkEpochAtFetch,
                interaction: becameAvailable ? interactionAtLoad : _interaction,
                // Read before the loading state replaced it.
                previousSideChatCount: switch (previous) {
                  SessionDetailLoaded(:final archivedSideChatCount) => archivedSideChatCount,
                  SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => 0,
                },
              ),
            );
            unawaited(_fetchPromptIndex());
            if (snapshot.isArchived) unawaited(_countArchivedSideChats(sideQuestions: snapshot.sideQuestions));
            if (becameAvailable) {
              _silentRefresh(trigger: _SessionRefreshTrigger.harnessAvailable);
            } else if (parkEpochAtFetch < _confirmableFromEpoch) {
              _silentRefresh(trigger: _SessionRefreshTrigger.earlierSendEnded);
            } else if (_interaction.canInteract) {
              // A stale-options refresh captures through the plugin runtime.
              // While blocked the options are unusable anyway, and restored
              // eligibility already runs a strict refresh that reloads them.
              _refreshStaleOptions(snapshot: snapshot);
            }
            // Declare the view only now that the transcript has actually loaded —
            // a load that fails or waits for connection must not mark the session
            // read (clearing its bold globally) while the user only saw a
            // loading/error state.
            _declareViewingSessionIfVisible();
            _drainPendingEvents();
            _drainDeferredPartsForLoadedMessages();
            _tryDrainQueue();
            return _SessionRefreshResult.applied;
          case SessionDetailLoadResultWaitingForConnection():
            _waitingForConnection = true;
            if (_connectionService.currentStatus is ConnectionConnected) {
              _waitingForConnection = false;
              _logRefresh(
                action: _SessionRefreshAction.observed,
                trigger: _SessionRefreshTrigger.waitingForConnection,
              );
              unawaited(_runLoadingRefresh(trigger: _SessionRefreshTrigger.waitingForConnection));
            }
            return _SessionRefreshResult.waitingForConnection;
          case SessionDetailLoadResultFailed(:final error, :final stackTrace):
            _waitingForConnection = false;
            // Serving stored history can still need a harness-backed backfill
            // when the bridge has no complete snapshot for this session. While
            // the harness is blocked that backfill cannot run, so report the
            // block rather than a generic failure the user cannot act on.
            // Classified against the current interaction, not the one the load
            // started with: eligibility that arrived meanwhile makes this an
            // ordinary retryable failure, and a block that arrived meanwhile
            // explains one.
            if (!_interaction.canInteract) {
              logw("Session detail load failed while the harness was blocked", error, stackTrace);
              // A block racing a refresh must not blank an already-rendered
              // transcript; only a session with nothing to keep falls back to
              // the unavailable-history state.
              if (previous is SessionDetailLoaded) {
                emit(
                  previous.copyWith(
                    interaction: _interaction,
                    isLoadingPromptIndex: false,
                    isUpdatingAutoContinuation: _autoContinuationUpdateInFlight,
                  ),
                );
                // An index that landed meanwhile found no transcript to join.
                unawaited(_fetchPromptIndex());
                _drainPendingEvents();
                _drainDeferredPartsForLoadedMessages();
                return _SessionRefreshResult.applied;
              }
              emit(_harnessUnavailable(session: session, interaction: _interaction));
              _drainPendingEvents();
              return _SessionRefreshResult.applied;
            }
            _clearBufferedEvents();
            loge("Session detail load failed", error, stackTrace);
            emit(
              SessionDetailState.failed(
                reason: error is ApiError ? error.remoteFailureReason : RemoteFailureReason.unknown,
                awaitingBridgeSubmissions: _promptQueue.awaitingBridge,
                launchFollowUps: _unsentLaunchFollowUps,
                queuedMessages: _promptQueue.items,
              ),
            );
            return _SessionRefreshResult.failed;
        }
    }
  }

  void _clearBufferedEvents() {
    _pendingSessionEvents.clear();
    _pendingGlobalEvents.clear();
    _deferredPartEvents.clear();
  }

  Future<void> reload() async {
    await _loadMessages(isReload: true);
  }

  /// Loads the page of messages before the ones currently shown.
  ///
  /// A no-op when the start of the transcript is already loaded or a request
  /// is already running, so repeated scroll-to-top gestures cannot stack.
  Future<void> loadOlderMessages() async {
    final current = state;
    if (current is! SessionDetailLoaded) return;
    final cursor = current.olderMessagesCursor;
    // A refresh replaces the newest page, so a page requested against the
    // outgoing transcript could only splice unrelated history onto it.
    if (cursor == null || current.isLoadingOlderMessages || current.isRefreshing) return;

    final generation = _transcriptGeneration;
    final deferredPartEventSequence = _deferredPartEvents.latestSequence;
    emit(current.copyWith(isLoadingOlderMessages: true));
    final page = await _loadService.loadOlderMessages(
      sessionId: _sessionId,
      before: cursor,
      storedOnly: !_interaction.canInteract,
    );
    if (isClosed) return;

    final latest = state;
    if (latest is! SessionDetailLoaded) return;
    // A refresh may have replaced the transcript while this page was in
    // flight. This page describes the transcript as it was before that, so
    // prepending it would splice unrelated history onto the refreshed page,
    // leaving a gap. Compared by generation rather than by cursor value,
    // because a refresh can legitimately land on the same cursor.
    if (_transcriptGeneration != generation) return;

    if (page == null) {
      // Keep the cursor: the transcript did not end, the request failed, so
      // the user can retry.
      emit(latest.copyWith(isLoadingOlderMessages: false));
      return;
    }

    _prependOlderPage(
      latest: latest,
      page: page,
      deferredPartEventSequence: deferredPartEventSequence,
      isLoadingOlderMessages: false,
    );
  }

  /// Loads every message from [seq] down to the loaded range in one request,
  /// so the prompt [messageId] at [seq] can be shown.
  ///
  /// Runs beside [loadOlderMessages] rather than waiting for it: both only
  /// prepend, and the farther of the two keeps the cursor.
  Future<LoadThroughOutcome> loadMessagesThrough({required String messageId, required int seq}) async {
    final current = state;
    // As in [loadOlderMessages]: a refresh has already bumped the generation
    // but not yet replaced the transcript, so this cursor is about to go stale.
    if (current is! SessionDetailLoaded || current.isRefreshing) return const LoadThroughSuperseded();
    if (current.messages.any((message) => message.info.id == messageId)) return const LoadThroughLoaded();
    final cursor = current.olderMessagesCursor;
    // Everything from the cursor on is loaded, so a target there is gone.
    if (cursor == null || seq >= cursor) return const LoadThroughTargetMissing();

    final generation = _transcriptGeneration;
    final deferredPartEventSequence = _deferredPartEvents.latestSequence;
    final result = await _loadService.loadMessagesThrough(
      sessionId: _sessionId,
      throughSeq: seq,
      before: cursor,
      storedOnly: !_interaction.canInteract,
    );
    if (isClosed) return const LoadThroughSuperseded();
    final latest = state;
    // As in [loadOlderMessages]: a range read against a replaced transcript
    // would splice unrelated history onto it.
    if (latest is! SessionDetailLoaded || _transcriptGeneration != generation) return const LoadThroughSuperseded();

    switch (result) {
      case SessionMessagesThroughFailure():
        return const LoadThroughFailed();
      case SessionMessagesThroughAvailable(
        :final messages,
        :final olderMessagesCursor,
        :final userMessagesBefore,
        :final promptBefore,
      ):
        _prependOlderPage(
          latest: latest,
          page: (
            messages: messages,
            olderMessagesCursor: olderMessagesCursor,
            userMessagesBefore: userMessagesBefore,
            promptBefore: promptBefore,
          ),
          deferredPartEventSequence: deferredPartEventSequence,
          isLoadingOlderMessages: latest.isLoadingOlderMessages,
        );
        // The merged transcript decides, since a live update may have
        // delivered the target while the range was in flight.
        final merged = state;
        return merged is SessionDetailLoaded && merged.messages.any((message) => message.info.id == messageId)
            ? const LoadThroughLoaded()
            : const LoadThroughTargetMissing();
    }
  }

  /// Tells whether the Prompts screen is up. It opening fetches the prompt
  /// index, and a transcript replaced under it fetches the index again.
  void setPromptsOpen({required bool isOpen}) {
    _promptsOpen = isOpen;
    if (isOpen) unawaited(_fetchPromptIndex());
  }

  /// Fetches the prompt index when the transcript lacks older history and the
  /// Prompts screen is up to list it. A bridge that does not name the prompt
  /// before a page needs it at once, for the pin above the messages.
  ///
  /// The index is applied only to the transcript it was asked for; a
  /// replacement meanwhile asks again itself.
  Future<void> _fetchPromptIndex() async {
    final current = state;
    if (current is! SessionDetailLoaded || current.olderMessagesCursor == null) return;
    if (current.promptIndex != null || current.isLoadingPromptIndex) return;
    if (!_promptsOpen && current.promptBeforeOldest != null) return;
    final generation = _transcriptGeneration;
    emit(current.copyWith(isLoadingPromptIndex: true));
    final result = await _loadService.loadPromptIndex(sessionId: _sessionId);
    if (isClosed || _transcriptGeneration != generation) return;
    final latest = state;
    if (latest is! SessionDetailLoaded) return;
    emit(
      latest.copyWith(
        isLoadingPromptIndex: false,
        // Unsupported and failed fetches leave the list built from what is
        // loaded; the load service logs a failure.
        promptIndex: result is SessionPromptIndexAvailable ? result.entries : latest.promptIndex,
      ),
    );
  }

  /// Counts an archived session's side chats, which stay readable whatever its
  /// harness answers now, on a bridge that stores them.
  Future<void> _countArchivedSideChats({required SideQuestionAvailability sideQuestions}) async {
    switch (sideQuestions) {
      case SideQuestionAvailability.available || SideQuestionAvailability.harnessUnsupported:
        final count = await _loadService.countSideChats(computer: computer, sessionId: _sessionId);
        if (isClosed) return;
        final latest = state;
        if (latest is SessionDetailLoaded && latest.isArchived) emit(latest.copyWith(archivedSideChatCount: count));
      case SideQuestionAvailability.bridgeUpdateRequired || SideQuestionAvailability.unresolved:
        return;
    }
  }

  /// Fetches the output of an expanded summary tool part, unless it is
  /// already loaded or on its way. A failed fetch tries again.
  Future<void> fetchToolOutput({required String messageId, required String partId}) async {
    final key = (messageId: messageId, partId: partId);
    final current = state;
    if (current is! SessionDetailLoaded) return;
    if (current.toolOutputs[key] case ToolOutputLoading() || ToolOutputLoaded()) return;
    emit(current.copyWith(toolOutputs: {...current.toolOutputs, key: const ToolOutputLoading()}));
    final result = await _loadService.loadToolOutput(sessionId: _sessionId, messageId: messageId, partId: partId);
    if (isClosed) return;
    final latest = state;
    if (latest is! SessionDetailLoaded) return;
    final fetch = switch (result) {
      ToolOutputAvailable(:final output, :final error) => ToolOutputLoaded(output: output, error: error),
      ToolOutputFailure() => const ToolOutputFailed(),
    };
    emit(latest.copyWith(toolOutputs: {...latest.toolOutputs, key: fetch}));
  }

  /// Keeps the output of a finished tool that arrived live, so a later page
  /// that summarizes the same part shows it without a fetch (P14).
  static Map<ToolOutputKey, ToolOutputFetch> _withFinishedToolOutput({
    required Map<ToolOutputKey, ToolOutputFetch> toolOutputs,
    required MessagePart part,
  }) {
    if (part
        case MessagePartTool(
          :final messageID,
          :final id,
          state: ToolStateFull(
            status: ToolStatus.completed || ToolStatus.error || ToolStatus.cancelled,
            :final output,
            :final error,
          ),
        )
        when output != null || error != null) {
      return {...toolOutputs, (messageId: messageID, partId: id): ToolOutputLoaded(output: output, error: error)};
    }
    return toolOutputs;
  }

  /// Prepends [page] to [latest]'s messages.
  ///
  /// The cursor, the user count and the prompt before move together, and only
  /// toward older history: a page that lands after a farther one keeps the
  /// farther ones, whose cursor is lower (null, the start of history, is lowest).
  void _prependOlderPage({
    required SessionDetailLoaded latest,
    required SessionMessagePage page,
    required int deferredPartEventSequence,
    required bool isLoadingOlderMessages,
  }) {
    // Merge by id rather than concatenating. Live events can append a message
    // while the page is in flight, and an older page must never duplicate or
    // reorder what is already shown.
    final known = {for (final message in latest.messages) message.info.id};
    final older = [
      for (final message in page.messages)
        if (!known.contains(message.info.id)) message,
    ];
    _deferredPartEvents.discardForMessagesThrough(
      messageIds: page.messages.map((message) => message.info.id),
      sequence: deferredPartEventSequence,
    );
    final pageIsFarther = switch ((page.olderMessagesCursor, latest.olderMessagesCursor)) {
      (null, _) => true,
      (_, null) => false,
      (final int pageCursor, final int loadedCursor) => pageCursor < loadedCursor,
    };
    emit(
      latest.copyWith(
        messages: [...older, ...latest.messages],
        olderMessagesCursor: pageIsFarther ? page.olderMessagesCursor : latest.olderMessagesCursor,
        userMessagesBeforeOldest: pageIsFarther ? page.userMessagesBefore : latest.userMessagesBeforeOldest,
        promptBeforeOldest: pageIsFarther ? page.promptBefore : latest.promptBeforeOldest,
        isLoadingOlderMessages: isLoadingOlderMessages,
      ),
    );
    _drainDeferredPartsForLoadedMessages();
    _settleDelivered(messages: page.messages);
  }

  Future<void> _runLoadingRefresh({required _SessionRefreshTrigger trigger}) async {
    await _traceRefresh(
      trigger: trigger,
      operation: () => _loadMessages(isReload: true),
    );
  }

  void _silentRefresh({required _SessionRefreshTrigger trigger}) {
    if (state is! SessionDetailLoaded) {
      _logRefresh(action: _SessionRefreshAction.ignored, trigger: trigger);
      return;
    }
    final active = _activeRefresh;
    if (active != null) {
      _logRefresh(action: _SessionRefreshAction.coalesced, trigger: trigger);
      if (trigger == _SessionRefreshTrigger.connectionReconnected ||
          trigger == _SessionRefreshTrigger.harnessAvailable ||
          trigger == _SessionRefreshTrigger.earlierSendEnded ||
          trigger == _SessionRefreshTrigger.removalUnclear) {
        _queueConnectionRefreshAfter(activeRefresh: active);
      }
      // This call raced an in-flight refresh. If a staleness signal is
      // queued with no cooldown armed to drain it (the pause path cancels
      // the timer), chain the trailing refresh onto the in-flight completion
      // so the signal is never stranded.
      if (_eventRefreshQueued && _eventRefreshCooldown == null) {
        _drainQueueWhenRefreshCompletes(active);
      }
      return;
    }
    // Remove prior staleness from the live queue while this refresh runs.
    // Success consumes it; failure restores it. Signals that arrive while the
    // refresh is in flight independently re-queue behind it.
    final consumedQueuedSignal = _eventRefreshQueued;
    _eventRefreshQueued = false;
    late final Future<void> refresh;
    refresh = _traceRefresh(trigger: trigger, operation: _doSilentRefresh)
        .then((result) {
          if (result != _SessionRefreshResult.applied && consumedQueuedSignal) {
            _restoreQueuedRefreshAfterFailure();
          }
        })
        .whenComplete(() {
          if (identical(_activeRefresh, refresh)) {
            _activeRefresh = null;
          }
        });
    _activeRefresh = refresh;
  }

  void _restoreQueuedRefreshAfterFailure() {
    if (isClosed) return;
    _eventRefreshQueued = true;
    if (_wasPaused || state is! SessionDetailLoaded) return;
    if (!_isConnected) {
      _needsStaleRefresh = true;
      return;
    }
    _eventRefreshCooldown ??= Timer(eventRefreshMinInterval, _onEventRefreshCooldownElapsed);
  }

  void _drainQueueWhenRefreshCompletes(Future<void> activeRefresh) {
    unawaited(
      activeRefresh.whenComplete(() {
        // A newer signal may have armed its own cooldown in the meantime;
        // that timer owns the queue.
        if (isClosed || _eventRefreshCooldown != null) return;
        _onEventRefreshCooldownElapsed();
      }),
    );
  }

  void _queueConnectionRefreshAfter({required Future<void> activeRefresh}) {
    if (_connectionRefreshQueued) return;
    _connectionRefreshQueued = true;
    unawaited(
      activeRefresh.whenComplete(() {
        if (!_connectionRefreshQueued) return;
        _connectionRefreshQueued = false;
        if (isClosed || !_isConnected || state is! SessionDetailLoaded) return;
        _silentRefresh(trigger: _SessionRefreshTrigger.connectionReconnected);
      }),
    );
  }

  /// Coalesces event-driven staleness signals (command.executed,
  /// dataMayBeStale) into at most one silent refresh per
  /// [eventRefreshMinInterval]. Repeated signals would otherwise each refetch
  /// the whole session snapshot — ~10 encrypted relay round-trips. The first
  /// signal after a quiet period still refreshes immediately; follow-ups within
  /// the cooldown collapse into a single trailing refresh. Reconnect and
  /// app-resume refreshes bypass this on purpose: they must run promptly and
  /// re-assert the bridge-side view declaration.
  void _requestEventDrivenRefresh({required _SessionRefreshTrigger trigger}) {
    _logRefresh(action: _SessionRefreshAction.observed, trigger: trigger);
    if (state is! SessionDetailLoaded) {
      _logRefresh(action: _SessionRefreshAction.ignored, trigger: trigger);
      return;
    }
    if (_wasPaused) {
      // Don't spend the radio while backgrounded: hold the signal and let
      // the resume path's bypass refresh consume it.
      _queueEventRefresh(trigger: trigger);
      return;
    }
    if (_eventRefreshCooldown != null) {
      _queueEventRefresh(trigger: trigger);
      return;
    }
    if (_activeRefresh != null) {
      // A refresh is already in flight (e.g. the reconnect path): its
      // snapshot may predate this signal, so queue a trailing refresh behind
      // a cooldown window instead of letting _silentRefresh coalesce the
      // signal into the stale in-flight run.
      _queueEventRefresh(trigger: trigger);
      _eventRefreshCooldown = Timer(eventRefreshMinInterval, _onEventRefreshCooldownElapsed);
      return;
    }
    _eventRefreshQueued = true;
    _silentRefresh(trigger: trigger);
    _eventRefreshCooldown = Timer(eventRefreshMinInterval, _onEventRefreshCooldownElapsed);
  }

  void _queueEventRefresh({required _SessionRefreshTrigger trigger}) {
    final action = _eventRefreshQueued ? _SessionRefreshAction.coalesced : _SessionRefreshAction.queued;
    _eventRefreshQueued = true;
    _logRefresh(action: action, trigger: trigger);
  }

  void _onEventRefreshCooldownElapsed() {
    _eventRefreshCooldown = null;
    if (!_eventRefreshQueued) return;
    if (isClosed || state is! SessionDetailLoaded) {
      _eventRefreshQueued = false;
      _logRefresh(
        action: _SessionRefreshAction.ignored,
        trigger: _SessionRefreshTrigger.queuedEvent,
      );
      return;
    }
    // While backgrounded the queue is held for the resume bypass refresh.
    if (_wasPaused) return;
    if (!_isConnected) {
      _needsStaleRefresh = true;
      _logRefresh(
        action: _SessionRefreshAction.queued,
        trigger: _SessionRefreshTrigger.queuedEvent,
      );
      return;
    }
    final active = _activeRefresh;
    if (active != null) {
      _logRefresh(
        action: _SessionRefreshAction.coalesced,
        trigger: _SessionRefreshTrigger.queuedEvent,
      );
      // The minimum interval has already elapsed, so run the queued refresh
      // as soon as the in-flight one completes instead of waiting another
      // full window.
      _drainQueueWhenRefreshCompletes(active);
      return;
    }
    _logRefresh(
      action: _SessionRefreshAction.observed,
      trigger: _SessionRefreshTrigger.queuedEvent,
    );
    _silentRefresh(trigger: _SessionRefreshTrigger.queuedEvent);
    _eventRefreshCooldown = Timer(eventRefreshMinInterval, _onEventRefreshCooldownElapsed);
  }

  /// Re-declares the bridge-side view a resume or reconnect released.
  ///
  /// A blocked chat keeps its transcript on screen, so its refresh being a
  /// no-op must not leave it undeclared; otherwise the chat the user is reading
  /// keeps marking its own updates unread.
  void _reassertViewIfPending() {
    if (!_reassertViewAfterRefresh || !_routeVisible) return;
    _reassertViewAfterRefresh = false;
    _sessionViewingService.setViewingSession(_sessionId);
  }

  Future<_SessionRefreshResult> _doSilentRefresh() async {
    final current = state;
    if (current is! SessionDetailLoaded) return _SessionRefreshResult.closed;
    if (!_interaction.canInteract) {
      _reassertViewIfPending();
      return _SessionRefreshResult.applied;
    }
    final connectionGeneration = _connectionGeneration;
    final optionsGeneration = _optionsGeneration;
    final deferredPartEventSequence = _deferredPartEvents.latestSequence;
    // The transcript as the fetch sees it; live changes received while the
    // fetch is in flight are reconciled against it when the page lands.
    final before = current.messages;

    // An older page still in flight describes the transcript this refresh is
    // about to replace, so it must not join the refreshed one.
    _transcriptGeneration++;
    final queue = _queueView(bridgePrompts: current.bridgeQueuedPrompts);
    emit(
      current.copyWith(
        isRefreshing: true,
        isLoadingOlderMessages: false,
        isLoadingPromptIndex: false,
        bridgePromptAttachments: queue.bridgePromptAttachments,
        queuedMessages: queue.queuedMessages,
        awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
        localSend: queue.localSend,
      ),
    );

    final parkEpochAtFetch = _parkEpoch;
    final liveStatusCountAtFetch = _liveStatusCount;
    try {
      final metadata = await _loadMetadata();
      if (isClosed) return _SessionRefreshResult.closed;
      if (connectionGeneration != _connectionGeneration) {
        _emitRefreshEnded();
        return _SessionRefreshResult.staleConnection;
      }
      final Session session;
      switch (metadata) {
        case SessionDetailMetadataFound(session: final found):
          session = found;
          _sessionMetadata = session;
          _interaction = _calculateInteraction(session: session);
        case SessionDetailMetadataWaitingForConnection():
          _emitRefreshEnded();
          return _SessionRefreshResult.waitingForConnection;
        case SessionDetailMetadataFailed(:final error, :final stackTrace):
          logw("Session metadata refresh failed", error, stackTrace);
          _emitRefreshFailed();
          return _SessionRefreshResult.failed;
      }
      if (!_interaction.canInteract) {
        _emitRefreshEnded();
        final latest = state;
        if (latest is SessionDetailLoaded) emit(latest.copyWith(interaction: _interaction));
        _reassertViewIfPending();
        return _SessionRefreshResult.applied;
      }
      final result = await _loadService.reload(session: session, projectId: _projectId);
      if (isClosed) return _SessionRefreshResult.closed;
      if (connectionGeneration != _connectionGeneration) {
        _emitRefreshEnded();
        return _SessionRefreshResult.staleConnection;
      }

      switch (result) {
        case SessionDetailLoadResultLoaded(:final snapshot):
          _rememberComputer();
          _waitingForConnection = false;
          final derived = _deriveSnapshot(snapshot);
          final refreshedChildSessions = derived.children;

          final latest = state;
          if (latest is! SessionDetailLoaded) return _SessionRefreshResult.closed;
          final messages = _transcript.reconcile(before: before, live: latest.messages, fetched: snapshot.messages);
          _retireStreamingPartsCoveredBy(messages: messages);
          final preservedStagedCommand = latest.stagedCommand;
          // An options reload that landed while this snapshot was in flight read
          // the cache more recently than the snapshot did, so it wins.
          final optionsSuperseded = optionsGeneration != _optionsGeneration;
          final availableAgents = optionsSuperseded ? latest.availableAgents : derived.agents;
          final availableProviders = optionsSuperseded ? latest.availableProviders : derived.providers;
          final availableCommands = optionsSuperseded ? latest.availableCommands : snapshot.commands;
          // A refresh normally keeps the user's selection, but a blocked open
          // with no options cache shows a placeholder agent nobody chose.
          // Carrying that into the recovered catalog would open the composer on
          // an agent the plugin never advertised, so an empty catalog reconciles
          // against the refreshed one instead.
          // The replacement agent's own model leads: the placeholder was never a
          // catalog entry, so nothing about the model beside it was a preference
          // the recovered agent should inherit. The session's model still
          // follows, for a recovered agent that declares none, and stays
          // outright when it is the session's own and the catalog lacks it.
          final recoveredAgent = latest.availableAgents.isEmpty && availableAgents.isNotEmpty
              ? _selection.validatedAgentName(agents: availableAgents, candidates: [latest.selectedAgent])
              : null;
          final keepsSessionModel = _keepsUnofferedSessionModel(
            state: latest,
            model: latest.selectedAgentModel,
            providers: availableProviders,
          );
          final recovered = recoveredAgent == null
              ? null
              : _selection.reconcile(
                  agents: availableAgents,
                  providers: availableProviders,
                  agentNameCandidates: [recoveredAgent],
                  modelCandidates: [
                    if (!keepsSessionModel)
                      availableAgents.firstWhereOrNull((agent) => agent.name == recoveredAgent)?.model,
                    latest.selectedAgentModel,
                  ],
                  retainedModel: keepsSessionModel ? latest.selectedAgentModel : null,
                );
          final preservedSelectedAgent = switch (recovered) {
            null => latest.selectedAgent,
            final reconciled => reconciled.agentName ?? _fallbackAgentName,
          };
          final preservedSelectedAgentModel = switch (recovered) {
            null => latest.selectedAgentModel,
            final reconciled => reconciled.model,
          };
          // Assistant metadata describes the transcript actually installed,
          // not the raw fetched page a live assistant may have outrun.
          final assistantAgentModel = _assistantAgentModel(messages: messages, agents: availableAgents);
          // A queue event that landed while the fetch was in flight is newer than
          // the fetched queue, and may be the only thing still showing a prompt.
          // The getter wraps its list anew on each read; `==` compares the list
          // behind the wrappers, so it holds until the queue is replaced.
          final bridgeQueuedPrompts = latest.bridgeQueuedPrompts == current.bridgeQueuedPrompts
              ? snapshot.bridgeQueuedPrompts ?? const <QueuedSessionPrompt>[]
              : latest.bridgeQueuedPrompts;
          _reconcileStagedWithSnapshot(
            snapshot: snapshot,
            bridgeQueuedPrompts: bridgeQueuedPrompts,
            parkEpochAtFetch: parkEpochAtFetch,
          );

          // A live session update (such as an approval change) that landed
          // while the fetch was in flight is newer than the fetched metadata.
          final refreshedSession = identical(latest.session, current.session) ? session : latest.session;
          _sessionMetadata = refreshedSession;
          // A live status that arrived while the snapshot was in flight is newer.
          final refreshedSessionStatus = _liveStatusCount == liveStatusCountAtFetch
              ? _snapshotSessionStatus(snapshot: snapshot)
              : latest.sessionStatus;
          final queue = _queueView(bridgePrompts: bridgeQueuedPrompts);

          _deferredPartEvents.discardForMessagesThrough(
            messageIds: snapshot.messages.map((message) => message.info.id),
            sequence: deferredPartEventSequence,
          );
          // An index asked for while this refresh ran describes the old transcript.
          _transcriptGeneration++;
          emit(
            latest.copyWith(
              interaction: _interaction,
              messages: messages,
              // A refresh re-reads the newest page, so previously paged-back
              // history is dropped and the cursor returns to that page's edge.
              // Keeping older pages would leave a gap between them and the
              // refreshed page whenever the session moved on meanwhile.
              olderMessagesCursor: snapshot.olderMessagesCursor,
              userMessagesBeforeOldest: snapshot.userMessagesBefore,
              promptBeforeOldest: snapshot.promptBefore,
              isLoadingOlderMessages: false,
              // Fetched again for the replaced transcript when it is needed.
              promptIndex: null,
              isLoadingPromptIndex: false,
              streamingText: _streamingBuffer.snapshot(),
              sessionStatus: refreshedSessionStatus,
              pendingQuestions: _mapPendingQuestions(snapshot.pendingQuestions),
              pendingPermissions: _mapPendingPermissions(snapshot.pendingPermissions),
              // A live change that landed during the fetch is newer.
              editsAutoAccepted: latest.editsAutoAccepted == current.editsAutoAccepted
                  ? snapshot.editsAutoAccepted
                  : latest.editsAutoAccepted,
              bridgeQueuedPrompts: bridgeQueuedPrompts,
              removingBridgePromptIds: _removingBridgePromptIds,
              bridgePromptAttachments: queue.bridgePromptAttachments,
              assistantAgentModel: assistantAgentModel,
              children: refreshedChildSessions,
              childStatuses: derived.childStatuses,
              isArchived: snapshot.isArchived,
              cannotContinueMessage: snapshot.cannotContinueMessage,
              availableAgents: availableAgents,
              availableProviders: availableProviders,
              availableCommands: availableCommands,
              supportsPromptAttachments: snapshot.supportsPromptAttachments,
              supportsFileUploads: snapshot.supportsFileUploads,
              offersSessionMcp: snapshot.offersSessionMcp,
              namesCommandInvocations: snapshot.namesCommandInvocations,
              supportsRewind: snapshot.supportsRewind,
              sideQuestions: snapshot.sideQuestions,
              sessionTitle: snapshot.canonicalSessionTitle ?? latest.sessionTitle,
              session: refreshedSession,
              selectedAgent: preservedSelectedAgent,
              selectedAgentModel: preservedSelectedAgentModel,
              promptDefaults: snapshot.promptDefaults,
              stagedCommand: _selection.resolveStagedCommand(
                commands: availableCommands,
                staged: preservedStagedCommand,
              ),
              queuedMessages: queue.queuedMessages,
              awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
              localSend: queue.localSend,
              isRefreshing: false,
            ),
          );
          if (!optionsSuperseded) _refreshStaleOptions(snapshot: snapshot);
          unawaited(_fetchPromptIndex());
          _tryDrainQueue();
          // The refreshed transcript has rendered, so it is safe to re-declare
          // the view (which marks the session seen on the bridge).
          _reassertViewIfPending();
          _drainPendingEvents();
          _drainDeferredPartsForLoadedMessages();
          return _SessionRefreshResult.applied;
        case SessionDetailLoadResultWaitingForConnection():
          _waitingForConnection = true;
          _emitRefreshEnded();
          return _SessionRefreshResult.waitingForConnection;
        case SessionDetailLoadResultFailed(:final error, :final stackTrace):
          logw("Silent refresh failed", error, stackTrace);
          _emitRefreshFailed();
          return _SessionRefreshResult.failed;
      }
    } on Object catch (error, stackTrace) {
      logw("Silent refresh failed", error, stackTrace);
      if (isClosed) return _SessionRefreshResult.closed;
      _emitRefreshFailed();
      return _SessionRefreshResult.failed;
    }
  }

  void _emitRefreshFailed() {
    _emitRefreshEnded();
    final current = state;
    if (current is! SessionDetailLoaded || current.interaction.canInteract || !_interaction.canInteract) return;
    // Setup recovered, but the content/options needed to interact did not.
    // Keep the transcript read-only without repeating an obsolete setup reason.
    emit(
      current.copyWith(
        interaction: const SessionInteractionState.blocked(
          reason: SessionInteractionBlockedReason.contentLoadFailed,
          displayName: null,
          actionHint: null,
          refreshError: null,
        ),
      ),
    );
  }

  void _emitRefreshEnded() {
    final latest = state;
    if (latest is! SessionDetailLoaded) return;
    final queue = _queueView(bridgePrompts: latest.bridgeQueuedPrompts);
    emit(
      latest.copyWith(
        isRefreshing: false,
        bridgePromptAttachments: queue.bridgePromptAttachments,
        queuedMessages: queue.queuedMessages,
        awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
        localSend: queue.localSend,
      ),
    );
    // The refresh dropped an index that was still on its way.
    unawaited(_fetchPromptIndex());
  }

  Future<_SessionRefreshResult> _traceRefresh({
    required _SessionRefreshTrigger trigger,
    required Future<_SessionRefreshResult> Function() operation,
  }) async {
    final stopwatch = Stopwatch()..start();
    _logRefresh(action: _SessionRefreshAction.started, trigger: trigger);
    final result = await operation();
    stopwatch.stop();
    final resultValue = switch (result) {
      _SessionRefreshResult.applied => "applied",
      _SessionRefreshResult.failed => "failed",
      _SessionRefreshResult.waitingForConnection => "waiting_for_connection",
      _SessionRefreshResult.staleConnection => "stale_connection",
      _SessionRefreshResult.closed => "closed",
    };
    // Info, unlike the other refresh steps: release logs must show whether a
    // reconnect or resume brought back what the drop lost.
    logi(
      "[session-refresh] action=${_SessionRefreshAction.completed.name} "
      "trigger=${trigger.logValue} result=$resultValue durationMs=${stopwatch.elapsedMilliseconds}",
    );
    return result;
  }

  void _logRefresh({
    required _SessionRefreshAction action,
    required _SessionRefreshTrigger trigger,
  }) {
    logd("[session-refresh] action=${action.name} trigger=${trigger.logValue}");
  }

  /// Brings a cache the bridge served without rediscovering up to date, behind
  /// the user: the options on screen stay usable with no loading state, and
  /// change only if the backend's answer did. One runs at a time, because a
  /// reconnect can re-read the same still-stale cache while the first is still
  /// in flight.
  void _refreshStaleOptions({required SessionDetailSnapshot snapshot}) {
    // An archived session's options only name what it ran with, which never
    // justifies waking its harness.
    if (snapshot.isArchived || !snapshot.areOptionsStale || _backgroundOptionsRefreshInFlight) return;
    _backgroundOptionsRefreshInFlight = true;
    unawaited(
      _reloadOptions(mode: SessionOptionsRequestMode.forceRefresh, notify: false).whenComplete(() {
        _backgroundOptionsRefreshInFlight = false;
      }),
    );
  }

  /// The bridge committed a new options snapshot for this session's plugin.
  /// Reading it back is a local cache hit, so this never starts discovery — the
  /// bridge already did that work, and this only adopts its answer.
  void _onSessionOptionsUpdated({required String pluginId, required String? projectId}) {
    final current = state;
    if (current is! SessionDetailLoaded || current.pluginId != pluginId) return;
    // A plugin-scoped catalog names no project and applies to every one of them.
    if (projectId != null && projectId.normalize() != _projectId.normalize()) return;
    unawaited(_reloadOptions(mode: SessionOptionsRequestMode.cacheOnly, notify: false));
  }

  // ---------------------------------------------------------------------------
  // SSE event processing
  // ---------------------------------------------------------------------------

  /// Whether live events wait to replay onto a pending load's answer: while
  /// loading, and while the unavailable shell stays up over its reload.
  bool get _holdsEventsForLoad => switch (state) {
    SessionDetailLoading() => true,
    SessionDetailHarnessUnavailable() => _activeLoadingRefreshes.isNotEmpty,
    SessionDetailLoaded() || SessionDetailFailed() => false,
  };

  void _handleEvent(SesoriSessionEvent event) {
    if (_holdsEventsForLoad) {
      _pendingSessionEvents.add(event);
      return;
    }
    _processSessionEvent(event);
  }

  void _processSessionEvent(SesoriSessionEvent event) {
    try {
      switch (event) {
        case SesoriMessageUpdated(:final info):
          _onMessageUpdated(info);
        case SesoriMessageRemoved(:final messageID):
          _onMessageRemoved(messageID);
        case SesoriMessagePartDelta(:final messageID, :final partID, :final delta):
          _onPartDelta(messageId: messageID, partId: partID, delta: delta);
        case SesoriMessagePartUpdated(:final part):
          _onPartUpdated(part);
        case SesoriMessagePartRemoved(:final messageID, :final partID):
          _onPartRemoved(messageId: messageID, partId: partID);
        case SesoriSessionStatus(:final status):
          _onSessionStatus(status: status);
        case SesoriQuestionAsked():
          _onQuestionAsked(event);
        case SesoriQuestionReplied(:final requestID):
          _onQuestionResolved(requestID);
        case SesoriQuestionRejected(:final requestID):
          _onQuestionResolved(requestID);
        case SesoriPermissionAsked():
          _onPermissionAsked(event);
        case SesoriPermissionReplied(:final requestID):
          _onPermissionResolved(requestID);
        case SesoriSessionUpdated(:final info):
          _onSessionUpdated(info);
        case SesoriCommandExecuted():
          _onDataMayBeStale(trigger: _SessionRefreshTrigger.commandExecuted);
        // The bridge re-read a transcript it had served behind the harness.
        case SesoriSessionHistoryRefreshed():
          _onDataMayBeStale(trigger: _SessionRefreshTrigger.historyRefreshed);
        case SesoriSessionPromptDefaultsChanged(:final promptDefaults):
          _onPromptDefaultsChanged(promptDefaults);
        case SesoriSessionQueuedPrompts(:final prompts):
          _onBridgeQueueUpdated(prompts);
        case SesoriSessionEditsAutoAccepted(:final editsAutoAccepted):
          if (state case final SessionDetailLoaded current) {
            emit(current.copyWith(editsAutoAccepted: editsAutoAccepted));
          }
        case SesoriSessionPromptSettled(:final promptID):
          _settlePromptRepresentation(promptId: promptID);
        case SesoriSessionCreated() ||
            SesoriSessionDeleted() ||
            SesoriSessionError() ||
            SesoriSessionCompacted() ||
            SesoriTodoUpdated() ||
            SesoriTuiToastShow():
          break;
      }
    } catch (e, st) {
      loge("SSE event handler error", e, st);
      unawaited(
        _failureReporter
            .recordFailure(
              error: e,
              stackTrace: st,
              uniqueIdentifier: "session_detail_event:${event.runtimeType.toString()}",
              fatal: false,
              reason: "Failed to handle session event",
              information: [event.runtimeType.toString()],
            )
            .catchError((Object error, StackTrace stackTrace) {
              logw("Failed to record session event handler failure", error, stackTrace);
            }),
      );
    }
  }

  void _handleGlobalEvent(SseEvent event) {
    if (_holdsEventsForLoad) {
      if (_isRelevantGlobalEvent(event)) {
        _pendingGlobalEvents.add(event);
      }
      return;
    }
    _processGlobalEvent(event);
  }

  /// Returns whether a global SSE event could affect this session's state.
  /// Used to avoid buffering high-volume irrelevant events (PTY, file watcher,
  /// LSP, etc.) from the global stream while the cubit is loading.
  ///
  /// Conservative: if we can't tell at buffer time whether an event is
  /// relevant (e.g. [SesoriSessionStatus] or [SesoriSessionUpdated] may be
  /// for one of our child sessions), we queue it and let the replay handler
  /// decide.
  ///
  bool _isRelevantGlobalEvent(SseEvent event) {
    return switch (event.data) {
      // Child session created for this session — definitely relevant.
      SesoriSessionCreated(:final info) => info.parentID == _sessionId,
      // May be a status update for one of our children. We don't know our
      // children during loading, so queue conservatively and let replay handler
      // filter by checking current.children.
      SesoriSessionStatus() => true,
      // Only queue updates for our direct children (info.parentID tells us
      // this at buffer time). Updates for unrelated sessions are dropped
      // immediately to avoid accumulating irrelevant backlog.
      SesoriSessionUpdated(:final info) => info.parentID == _sessionId,
      // Permission/question events for a descendant (sub-agent) session that
      // surfaces on this session must be buffered so they replay after load.
      SesoriPermissionAsked(:final sessionID, :final displaySessionId) => _surfacesChildRequestHere(
        sessionID: sessionID,
        displaySessionId: displaySessionId,
      ),
      SesoriPermissionReplied(:final sessionID, :final displaySessionId) => _surfacesChildRequestHere(
        sessionID: sessionID,
        displaySessionId: displaySessionId,
      ),
      SesoriQuestionAsked(:final sessionID, :final displaySessionId) => _surfacesChildRequestHere(
        sessionID: sessionID,
        displaySessionId: displaySessionId,
      ),
      SesoriQuestionReplied(:final sessionID, :final displaySessionId) => _surfacesChildRequestHere(
        sessionID: sessionID,
        displaySessionId: displaySessionId,
      ),
      SesoriQuestionRejected(:final sessionID, :final displaySessionId) => _surfacesChildRequestHere(
        sessionID: sessionID,
        displaySessionId: displaySessionId,
      ),
      // The loaded session identifies its plugin after the initial snapshot,
      // so retain options updates until that scope can be matched.
      SesoriSessionOptionsUpdated() => true,
      // Definitively irrelevant high-volume events.
      SesoriServerConnected() ||
      SesoriServerHeartbeat() ||
      SesoriServerInstanceDisposed() ||
      SesoriGlobalDisposed() ||
      SesoriCatalogImportProgress() ||
      SesoriMcpInventoryChanged() ||
      SesoriMcpAuthenticationChanged() ||
      SesoriScheduledTasksChanged() ||
      SesoriPullRequestWatchesChanged() ||
      SesoriWorkListChanged() ||
      SesoriInboxCounts() ||
      SesoriProfilesChanged() ||
      SesoriDesktopUpdateChanged() ||
      SesoriDesktopUpdateRestartStarted() ||
      SesoriHostUpdateChanged() ||
      SesoriPluginManagementChanged() ||
      SesoriPluginInstallProgress() ||
      SesoriWeeklyAllowanceChanged() ||
      SesoriPluginAuthenticationProgress() ||
      SesoriSessionDeleted() ||
      SesoriSessionError() ||
      SesoriSessionCompacted() ||
      SesoriSessionHistoryRefreshed() ||
      SesoriSessionPromptSettled() ||
      SesoriCommandExecuted() ||
      SesoriMessageUpdated() ||
      SesoriMessageRemoved() ||
      SesoriMessagePartUpdated() ||
      SesoriMessagePartDelta() ||
      SesoriMessagePartRemoved() ||
      SesoriPermissionUpdated() ||
      SesoriTodoUpdated() ||
      SesoriProjectsSummary() ||
      SesoriProjectUpdated() ||
      SesoriVcsBranchUpdated() ||
      SesoriFileEdited() ||
      SesoriInstallationUpdateAvailable() ||
      SesoriTuiToastShow() ||
      SesoriSessionPromptDefaultsChanged() ||
      // Queued prompts render only for the session itself; own-session events
      // arrive through the session-scoped stream, not this global path.
      SesoriSessionQueuedPrompts() ||
      SesoriSessionEditsAutoAccepted() ||
      // Unseen-state changes are list-level concerns handled by the tracker;
      // the detail screen does not react to them.
      SesoriSessionUnseenChanged() => false,
    };
  }

  void _processGlobalEvent(SseEvent event) {
    final data = event.data;
    try {
      switch (data) {
        case SesoriSessionCreated(:final info) when info.parentID == _sessionId:
          _onChildSessionCreated(info);
        case SesoriSessionStatus(:final sessionID, :final status):
          _onChildSessionStatus(sessionId: sessionID, status: status);
        case SesoriSessionUpdated(:final info):
          _onChildSessionUpdated(info);
        // A child (sub-agent) session's permission/question, surfaced on this
        // parent session via the bridge-resolved display session so it can be
        // answered here without drilling into the child. Own-session events go
        // through _processSessionEvent; the guard matches only descendants.
        case final SesoriPermissionAsked event
            when _surfacesChildRequestHere(sessionID: event.sessionID, displaySessionId: event.displaySessionId):
          _onPermissionAsked(event);
        case final SesoriPermissionReplied event
            when _surfacesChildRequestHere(sessionID: event.sessionID, displaySessionId: event.displaySessionId):
          _onPermissionResolved(event.requestID);
        case final SesoriQuestionAsked event
            when _surfacesChildRequestHere(sessionID: event.sessionID, displaySessionId: event.displaySessionId):
          _onQuestionAsked(event);
        case final SesoriQuestionReplied event
            when _surfacesChildRequestHere(sessionID: event.sessionID, displaySessionId: event.displaySessionId):
          _onQuestionResolved(event.requestID);
        case final SesoriQuestionRejected event
            when _surfacesChildRequestHere(sessionID: event.sessionID, displaySessionId: event.displaySessionId):
          _onQuestionResolved(event.requestID);
        case SesoriSessionOptionsUpdated(:final pluginId, :final projectId):
          _onSessionOptionsUpdated(pluginId: pluginId, projectId: projectId);
        case SesoriSessionCreated() ||
            SesoriSessionDeleted() ||
            SesoriSessionError() ||
            SesoriSessionCompacted() ||
            SesoriSessionHistoryRefreshed() ||
            SesoriSessionPromptSettled() ||
            SesoriServerConnected() ||
            SesoriServerHeartbeat() ||
            SesoriServerInstanceDisposed() ||
            SesoriGlobalDisposed() ||
            SesoriCatalogImportProgress() ||
            SesoriMcpInventoryChanged() ||
            SesoriMcpAuthenticationChanged() ||
            SesoriScheduledTasksChanged() ||
            SesoriPullRequestWatchesChanged() ||
            SesoriWorkListChanged() ||
            SesoriInboxCounts() ||
            SesoriProfilesChanged() ||
            SesoriDesktopUpdateChanged() ||
            SesoriDesktopUpdateRestartStarted() ||
            SesoriHostUpdateChanged() ||
            SesoriPluginManagementChanged() ||
            SesoriPluginInstallProgress() ||
            SesoriWeeklyAllowanceChanged() ||
            SesoriPluginAuthenticationProgress() ||
            SesoriMessageUpdated() ||
            SesoriMessageRemoved() ||
            SesoriMessagePartUpdated() ||
            SesoriMessagePartDelta() ||
            SesoriMessagePartRemoved() ||
            SesoriPermissionAsked() ||
            SesoriPermissionReplied() ||
            SesoriPermissionUpdated() ||
            SesoriQuestionAsked() ||
            SesoriQuestionReplied() ||
            SesoriQuestionRejected() ||
            SesoriCommandExecuted() ||
            SesoriTodoUpdated() ||
            SesoriProjectsSummary() ||
            SesoriProjectUpdated() ||
            SesoriVcsBranchUpdated() ||
            SesoriFileEdited() ||
            SesoriInstallationUpdateAvailable() ||
            SesoriTuiToastShow() ||
            SesoriSessionUnseenChanged() ||
            SesoriSessionQueuedPrompts() ||
            SesoriSessionEditsAutoAccepted() ||
            SesoriSessionPromptDefaultsChanged():
          break;
      }
    } catch (e, st) {
      loge("SSE global event handler error", e, st);
      unawaited(
        _failureReporter
            .recordFailure(
              error: e,
              stackTrace: st,
              uniqueIdentifier: "session_detail_global_event:${data.runtimeType.toString()}",
              fatal: false,
              reason: "Failed to handle global session event",
              information: [data.runtimeType.toString()],
            )
            .catchError((Object error, StackTrace stackTrace) {
              logw("Failed to record global session event handler failure", error, stackTrace);
            }),
      );
    }
  }

  /// Replays any SSE events that were buffered while the cubit was not in
  /// [SessionDetailLoaded] state. Called after a successful load/refresh.
  void _drainPendingEvents() {
    if (state is SessionDetailHarnessUnavailable) {
      // History is still unavailable, but session metadata and acknowledged
      // setting changes received during the load remain authoritative.
      final updated = _pendingSessionEvents.whereType<SesoriSessionUpdated>().lastOrNull;
      _clearBufferedEvents();
      if (updated != null) _onSessionUpdated(updated.info);
      return;
    }
    if (state is! SessionDetailLoaded) return;
    final sessionEvents = List<SesoriSessionEvent>.of(_pendingSessionEvents);
    _pendingSessionEvents.clear();
    sessionEvents.forEach(_processSessionEvent);
    final globalEvents = List<SseEvent>.of(_pendingGlobalEvents);
    _pendingGlobalEvents.clear();
    globalEvents.forEach(_processGlobalEvent);
  }

  Future<SessionDetailMetadataLoadResult> _loadMetadata() => _loadService.loadMetadata(sessionId: _sessionId);

  void _onSessionUpdated(Session session) {
    final current = state;
    if (isClosed) return;
    _sessionMetadata = session;
    // The unavailable shell still offers the session's actions, so a rename or
    // an archive has to reach it too.
    if (current is SessionDetailHarnessUnavailable) {
      // A later availability change rebuilds this variant from the cache.
      emit(current.copyWith(session: session));
      return;
    }
    if (current is! SessionDetailLoaded) return;
    final sessionTime = session.time;

    emit(
      current.copyWith(
        sessionTitle: session.title,
        session: session,
        isArchived: sessionTime == null ? current.isArchived : sessionTime.archived != null,
      ),
    );
    // A view declared before the bridge recorded this interruption found
    // nothing to acknowledge, such as one a reconnect sent while the restarted
    // bridge was still resolving its turns. Declaring it again clears the
    // session's Interrupted label while the user is looking at it.
    if (session.interruption case final interruption? when interruption.unacknowledged) {
      if (interruption != current.session.interruption) _declareViewingSessionIfVisible();
    }
  }

  /// Opens the file [raw] names, resolving a relative path against this
  /// session's directory. Returns how it opened, or `null` when it can't be
  /// opened: [raw] is not a file reference or the session has not loaded.
  Future<FileReferenceOpenOutcome?> openFileReference({required String raw}) async {
    final session = state.hydratedSession;
    if (session == null) return null;
    final reference = parseFileReference(raw: raw, sessionDirectory: session.directory);
    if (reference == null) return null;
    return await _fileReferenceOpenService.open(reference: reference, computer: computer);
  }

  /// The session a handoff marker or card links to, read from the bridge so
  /// the page can open it in its own project; null when it can't be read, as
  /// when it was deleted or the bridge is unreachable.
  Future<Session?> linkedSession({required String sessionId}) async {
    switch (await _loadService.loadMetadata(sessionId: sessionId)) {
      case SessionDetailMetadataFound(:final session):
        return session;
      case SessionDetailMetadataWaitingForConnection():
        return null;
      case SessionDetailMetadataFailed(:final error, :final stackTrace):
        logw("Could not read linked session $sessionId to open it", error, stackTrace);
        return null;
    }
  }

  /// Reports that the Prompts screen opened from [entry].
  void reportPromptsOpened({required AnalyticsPromptsEntry entry}) =>
      _reportProductEvent(event: ProductAnalyticsEvent.transcriptPromptsOpened(entry: entry));

  Future<void> setAutoContinuation({required bool enabled}) async {
    final session = state.hydratedSession;
    if (isClosed || _autoContinuationUpdateInFlight || session == null || session.time?.archived != null) return;
    if (state case SessionDetailLoaded(isArchived: true)) return;
    _setAutoContinuationProgress(pending: true);
    try {
      final updated = await _autoContinuationService.setEnabled(
        computer: computer,
        sessionId: _sessionId,
        enabled: enabled,
      );
      if (isClosed) return;
      _handleEvent(SesoriSessionUpdated(info: updated));
      if (!enabled && updated.autoContinuation?.status is SessionAutoContinuationSubmitted) {
        _noticeStream.add(const SessionDetailAutoContinuationAlreadySubmitted());
      }
    } on SessionAutoContinuationUnavailableException catch (error, stackTrace) {
      loge("Auto continuation unavailable for session $_sessionId", error.innerError, stackTrace);
      if (!isClosed) _noticeStream.add(const SessionDetailAutoContinuationUnavailable());
    } on Object catch (error, stackTrace) {
      loge("Failed to update auto continuation for session $_sessionId", error, stackTrace);
      if (!isClosed) _noticeStream.add(const SessionDetailAutoContinuationUpdateFailed());
    } finally {
      _setAutoContinuationProgress(pending: false);
    }
  }

  /// Cancels one of the session's wake-ups. The session the bridge answers
  /// with drops it; a failure keeps it and says why.
  Future<void> cancelWakeUp({required String wakeUpId}) async {
    if (isClosed) return;
    try {
      final updated = switch (await _sessionRepository.cancelWakeUp(
        computer: computer,
        sessionId: _sessionId,
        wakeUpId: wakeUpId,
      )) {
        SuccessResponse(:final data) => data,
        ErrorResponse(:final error) => throw error,
      };
      if (isClosed) return;
      _handleEvent(SesoriSessionUpdated(info: updated));
    } on Object catch (error, stackTrace) {
      loge("Failed to cancel wake-up $wakeUpId of session $_sessionId", error, stackTrace);
      if (!isClosed) _noticeStream.add(const SessionDetailWakeUpCancelFailed());
    }
  }

  /// Stops the background commands [commandIds] the reader's row shows,
  /// which a detached transcript may have frozen, so only those still listed
  /// and stoppable are stopped. Each stays stopping until the bridge stops
  /// listing it; a refusal or failure puts its Stop back, and one notice says
  /// why, however many failed.
  Future<void> stopBackgroundCommands({required List<String> commandIds}) async {
    if (isClosed) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    final ids = [
      for (final command in current.backgroundCommands)
        if (commandIds.contains(command.id) &&
            command.stoppable &&
            !current.stoppingBackgroundCommandIds.contains(command.id))
          command.id,
    ];
    if (ids.isEmpty) return;
    emit(current.copyWith(stoppingBackgroundCommandIds: {...current.stoppingBackgroundCommandIds, ...ids}));
    final failures = await Future.wait([for (final id in ids) _stopBackgroundCommand(commandId: id)]);
    final failedIds = {
      for (final (index, failure) in failures.indexed)
        if (failure != null) ids[index],
    };
    if (failedIds.isEmpty || isClosed) return;
    if (state case final SessionDetailLoaded latest) {
      emit(
        latest.copyWith(stoppingBackgroundCommandIds: latest.stoppingBackgroundCommandIds.difference(failedIds)),
      );
    }
    final reason = failures.map((failure) => failure?.reason).nonNulls.firstOrNull;
    _noticeStream.add(SessionDetailBackgroundCommandStopFailed(count: failedIds.length, reason: reason));
  }

  /// Null once the bridge stopped the command; else the harness's refusal,
  /// with a null reason when the stop failed on the way.
  Future<({String? reason})?> _stopBackgroundCommand({required String commandId}) async {
    try {
      return switch (await _sessionRepository.stopBackgroundCommand(
        computer: computer,
        sessionId: _sessionId,
        commandId: commandId,
      )) {
        SuccessResponse(data: StopBackgroundCommandRefused(:final reason)) => (reason: reason),
        // An unknown answer is a newer bridge's: the summary still says
        // whether the command runs.
        SuccessResponse(data: StopBackgroundCommandStopped() || StopBackgroundCommandUnknown()) => null,
        ErrorResponse(:final error) => throw error,
      };
    } on Object catch (error, stackTrace) {
      loge("Failed to stop background command $commandId of session $_sessionId", error, stackTrace);
      return (reason: null);
    }
  }

  /// Asks the bridge to answer this session's permission requests in [mode].
  /// The acknowledged session carries the new override.
  Future<void> setApprovalMode({required SessionApprovalMode mode}) async {
    if (isClosed || _approvalUpdateInFlight) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    final control = current.approvalControl;
    if (control is! SessionApprovalPerSession) return;
    final change = _approval.change(session: current.session, control: control, mode: mode);
    if (change == null) return;
    _setApprovalProgress(pending: true);
    try {
      final updated = await _approvalService.setOverride(
        computer: computer,
        sessionId: _sessionId,
        approvalOverride: change.approvalOverride,
      );
      if (isClosed) return;
      _handleEvent(SesoriSessionUpdated(info: updated));
    } on Object catch (error, stackTrace) {
      loge("Failed to set the approval mode for session $_sessionId", error, stackTrace);
      if (!isClosed) _noticeStream.add(const SessionDetailApprovalUpdateFailed());
    } finally {
      _setApprovalProgress(pending: false);
    }
  }

  /// Makes the session's next file edit ask again. The line hides at once; it
  /// comes back with a notice when the bridge does not acknowledge it.
  Future<void> stopAcceptingEdits() async {
    final current = state;
    if (isClosed || current is! SessionDetailLoaded || !current.editsAutoAccepted) return;
    emit(current.copyWith(editsAutoAccepted: false));
    try {
      await _approvalService.stopAcceptingEdits(computer: computer, sessionId: _sessionId);
    } on Object catch (error, stackTrace) {
      loge("Failed to stop accepting edits for session $_sessionId", error, stackTrace);
      if (isClosed) return;
      if (state case final SessionDetailLoaded current) emit(current.copyWith(editsAutoAccepted: true));
      _noticeStream.add(const SessionDetailStopAcceptingEditsFailed());
    }
  }

  void _setApprovalProgress({required bool pending}) {
    _approvalUpdateInFlight = pending;
    if (isClosed) return;
    if (state case final SessionDetailLoaded current) emit(current.copyWith(isUpdatingApproval: pending));
  }

  void _setAutoContinuationProgress({required bool pending}) {
    _autoContinuationUpdateInFlight = pending;
    if (isClosed) return;
    switch (state) {
      case final SessionDetailLoaded current:
        emit(current.copyWith(isUpdatingAutoContinuation: pending));
      case final SessionDetailHarnessUnavailable current:
        emit(current.copyWith(isUpdatingAutoContinuation: pending));
      case SessionDetailLoading() || SessionDetailFailed():
        break;
    }
  }

  void _onPromptDefaultsChanged(SessionPromptDefaults promptDefaults) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    // The bridge's remembered selection wins where the catalog still offers it,
    // otherwise what is on screen stays. Reconciling the two together keeps the
    // variant list from describing a model that is no longer selected.
    final reconciled = _selection.reconcile(
      agents: current.availableAgents,
      providers: current.availableProviders,
      agentNameCandidates: [promptDefaults.agent, current.selectedAgent],
      modelCandidates: [promptDefaults.model],
      retainedModel: current.selectedAgentModel,
    );

    if (isClosed) return;
    emit(
      current.copyWith(
        selectedAgent: reconciled.agentName ?? current.selectedAgent,
        selectedAgentModel: reconciled.model,
        promptDefaults: promptDefaults,
        // The bridge owns the stored choice and sends it with every change.
        fastMode: promptDefaults.fastMode,
      ),
    );
  }

  void _onChildSessionCreated(Session child) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    // Avoid duplicates.
    if (current.children.any((c) => c.id == child.id)) return;

    if (isClosed) return;
    final updated = [...current.children, child];
    _sortChildrenByUpdatedDesc(updated);
    emit(current.copyWith(children: updated));
  }

  void _onChildSessionStatus({required String sessionId, required SessionStatus status}) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    // Update if this is one of our child sessions.
    if (!current.children.any((c) => c.id == sessionId)) return;

    if (isClosed) return;
    emit(
      _endTurnInHarnessBlock(
        current: current.copyWith(childStatuses: {...current.childStatuses, sessionId: status}),
      ),
    );
  }

  void _onChildSessionUpdated(Session updatedChild) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    // Only update if this is one of our child sessions.
    final index = current.children.indexWhere((c) => c.id == updatedChild.id);
    if (index < 0) return;

    if (isClosed) return;
    final updatedChildren = List<Session>.of(current.children)..[index] = updatedChild;
    _sortChildrenByUpdatedDesc(updatedChildren);
    emit(current.copyWith(children: updatedChildren));
  }

  /// Whether a child (sub-agent) permission/question event should surface on
  /// this (parent) session. Own-session events arrive via the session-scoped
  /// stream and are handled in [_processSessionEvent]; this gates the global
  /// stream to descendant requests whose display (root) session is this session.
  bool _surfacesChildRequestHere({required String sessionID, required String? displaySessionId}) {
    return sessionID != _sessionId && displaySessionId == _sessionId;
  }

  void _onMessageUpdated(Message message) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    final messages = List<MessageWithParts>.from(current.messages);
    final index = messages.indexWhere((item) => item.info.id == message.id);

    if (index >= 0) {
      messages[index] = messages[index].copyWith(info: message);
    } else {
      final entry = MessageWithParts(info: message, parts: const []);
      messages.insert(_transcript.insertionIndex(messages: messages, message: message), entry);
    }

    if (isClosed) return;

    if (message
        case MessageAssistant(sender: MessageSender.agent, :final providerID, :final modelID) ||
            MessageError(:final providerID, :final modelID)) {
      final assistantAgentModel = providerID != null && modelID != null
          ? _resolveAgentModel(
              agents: current.availableAgents,
              providerID: providerID,
              modelID: modelID,
            )
          : current.assistantAgentModel;
      emit(
        current.copyWith(
          messages: messages,
          assistantAgentModel: assistantAgentModel,
        ),
      );
    } else {
      emit(current.copyWith(messages: messages));
    }
    _drainDeferredPartsForMessage(messageId: message.id);
    // A user envelope usually arrives before its first text part; releasing
    // the queued copies runs only once the message can actually render, so
    // the row never blanks between the envelope and that part.
    if (message is MessageUser) _releaseDeliveredPrompt(messageId: message.id);
  }

  /// Drops every queued copy of a delivered prompt — the bridge queue entry
  /// and any locally staged/parked duplicate of a send whose response was
  /// lost — once its user message is renderable. The transcript list keys
  /// all of them to one row id, so the swap is seamless whichever emission
  /// order the events arrive in.
  void _releaseDeliveredPrompt({required String messageId}) {
    if (isClosed) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    final message = current.messages.where((item) => item.info.id == messageId).firstOrNull;
    if (message == null) return;
    final info = message.info;
    if (info is! MessageUser) return;
    final promptId = info.promptId;
    // The harness has it, so its sends offer no Retry any more, but their
    // words are kept until it shows them. Its picture can arrive before those.
    if (promptId != null && _promptQueue.sentAs(promptId: promptId).isNotEmpty) {
      final standIns = _settleArrived(message: message, promptId: promptId);
      if (standIns.isNotEmpty || !message.hasRenderableUserContent) {
        _emitQueueUpdate();
        return _tryDrainQueue();
      }
    }
    if (!message.hasRenderableUserContent) return;
    // Keyed by association, not just id: an upsert that later attaches a
    // prompt id must still reconcile, while repeated part updates of one
    // association stay idempotent.
    if (!_accountedUserMessages.add((messageId: messageId, promptId: promptId))) return;
    // Only identity settles a prompt. Content cannot: another surface's echo
    // may contain this text, identical prompts collide, and an attachment-only
    // echo carries none — and a wrong match would discard a send the user
    // still owns. Harness echoes reach the client with an id because each
    // plugin stamps the echo of its own dispatch; a harness that publishes no
    // user echo leaves the staged prompt to snapshot reconciliation or an
    // explicit prompt-settled event from a silent harness action.
    if (promptId == null) return;
    _settlePromptRepresentation(promptId: promptId);
  }

  /// Drops every local and bridge-owned representation of a prompt the bridge
  /// has terminally accounted for, then resumes staged FIFO delivery.
  void _settlePromptRepresentation({required String promptId}) {
    if (isClosed) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    _settlePrompt(promptId: promptId);
    final bridgePrompts = [
      for (final prompt in current.bridgeQueuedPrompts)
        if (prompt.id != promptId) prompt,
    ];
    final queue = _queueView(bridgePrompts: bridgePrompts);
    emit(
      current.copyWith(
        bridgeQueuedPrompts: bridgePrompts,
        bridgePromptAttachments: queue.bridgePromptAttachments,
        queuedMessages: queue.queuedMessages,
        awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
        localSend: queue.localSend,
      ),
    );
    // A settlement can outrun the send response. Keep the single-flight slot
    // until that response lands, then its completion path drains again.
    _tryDrainQueue();
  }

  /// Applies a full-list replacement of the bridge-owned queue. Local staged
  /// sends the bridge now owns leave the display in the same emission (covers
  /// the event racing ahead of the acceptance response).
  void _onBridgeQueueUpdated(List<QueuedSessionPrompt> prompts) {
    if (isClosed) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    final hadFailedSend = _promptQueue.failed != null;
    _unsettledRemovals.clear();
    _promptQueue.reconcileBridgeQueue(promptIds: {for (final prompt in prompts) prompt.id});
    final queue = _queueView(bridgePrompts: prompts);
    emit(
      _takeBackUndelivered(
        current: current.copyWith(
          bridgeQueuedPrompts: prompts,
          removingBridgePromptIds: _removingBridgePromptIds,
          bridgePromptAttachments: queue.bridgePromptAttachments,
          queuedMessages: queue.queuedMessages,
          awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
          localSend: queue.localSend,
        ),
      ),
    );
    // The bridge owning the failed prompt releases the sends waiting behind it.
    if (hadFailedSend && _promptQueue.failed == null) _tryDrainQueue();
  }

  /// Removes a prompt only after confirmed cancellation. A refusal can mean
  /// dispatch already transferred ownership; queue events remain authoritative.
  Future<void> cancelBridgeQueuedPrompt({required String promptId}) async {
    if (_refuseWhenInteractionBlocked(action: "cancel a bridge-queued prompt")) return;
    final waitedForUser = switch (state) {
      SessionDetailLoaded(:final bridgeQueuedPrompts) => bridgeQueuedPrompts.any(
        (prompt) => prompt.id == promptId && prompt.dispatchState.waitsForUser,
      ),
      SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => false,
    };
    if (_unsettledRemovals.containsKey(promptId) || !_cancellingBridgePromptIds.add(promptId)) return;
    _showRemovingBridgePrompts();
    try {
      final result = await _sessionRepository.cancelQueuedPrompt(
        computer: computer,
        sessionId: _sessionId,
        promptId: promptId,
      );
      if (isClosed) return;
      if (result case ErrorResponse(:final error)) {
        logw("Queued prompt cancellation was not confirmed for $_sessionId/$promptId", error);
        _noticeStream.add(
          waitedForUser ? const SessionDetailQueueRemovalFailed() : const SessionDetailQueueCancellationFailed(),
        );
        return;
      }
      _settlePrompt(promptId: promptId);
      final current = state;
      if (current is! SessionDetailLoaded) return;
      final bridgePrompts = [
        for (final prompt in current.bridgeQueuedPrompts)
          if (prompt.id != promptId) prompt,
      ];
      final queue = _queueView(bridgePrompts: bridgePrompts);
      emit(
        current.copyWith(
          bridgeQueuedPrompts: bridgePrompts,
          bridgePromptAttachments: queue.bridgePromptAttachments,
          queuedMessages: queue.queuedMessages,
          awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
          localSend: queue.localSend,
        ),
      );
    } finally {
      _cancellingBridgePromptIds.remove(promptId);
      if (!isClosed) _showRemovingBridgePrompts();
    }
  }

  void _showRemovingBridgePrompts() {
    if (state case final SessionDetailLoaded current) {
      emit(current.copyWith(removingBridgePromptIds: _removingBridgePromptIds));
    }
  }

  /// Sends a prompt that waits at the bridge for the user again. It reads as
  /// sending until the bridge's queue says more, and as before when that fails.
  Future<void> retryBridgeQueuedPrompt({required String promptId}) async {
    if (_refuseWhenInteractionBlocked(action: "retry a bridge-queued prompt")) return;
    bool resendFrom(QueuedPromptDispatchState from) =>
        _setBridgePromptState(promptId: promptId, from: from, to: QueuedPromptDispatchState.dispatched);
    final QueuedPromptDispatchState before;
    if (resendFrom(QueuedPromptDispatchState.notSent)) {
      before = QueuedPromptDispatchState.notSent;
    } else if (resendFrom(QueuedPromptDispatchState.maybeSent)) {
      before = QueuedPromptDispatchState.maybeSent;
    } else {
      return;
    }
    final result = await _sessionRepository.retryQueuedPrompt(
      computer: computer,
      sessionId: _sessionId,
      promptId: promptId,
    );
    if (isClosed) return;
    if (result case ErrorResponse(:final error)) {
      logw("Queued prompt retry was not confirmed for $_sessionId/$promptId", error);
      _setBridgePromptState(
        promptId: promptId,
        from: QueuedPromptDispatchState.dispatched,
        to: before,
      );
      _noticeStream.add(const SessionDetailQueueRetryFailed());
    }
  }

  /// Returns whether [promptId] was listed as [from].
  bool _setBridgePromptState({
    required String promptId,
    required QueuedPromptDispatchState from,
    required QueuedPromptDispatchState to,
  }) {
    final current = state;
    if (current is! SessionDetailLoaded) return false;
    final prompts = current.bridgeQueuedPrompts;
    final index = prompts.indexWhere((prompt) => prompt.id == promptId && prompt.dispatchState == from);
    if (index < 0) return false;
    emit(
      current.copyWith(
        bridgeQueuedPrompts: [...prompts]..[index] = prompts[index].copyWith(dispatchState: to),
      ),
    );
    return true;
  }

  void _onMessageRemoved(String messageId) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    final messages = current.messages.where((item) => item.info.id != messageId).toList();
    _deferredPartEvents.removeMessage(messageId: messageId);

    if (isClosed) return;
    emit(current.copyWith(messages: messages));
  }

  void _onSessionStatus({required SessionStatus status}) {
    _liveStatusCount++;
    final current = state;
    if (current is! SessionDetailLoaded || isClosed) return;
    emit(_endTurnInHarnessBlock(current: current.copyWith(sessionStatus: status)));
  }

  // ---------------------------------------------------------------------------
  // Streaming text
  // ---------------------------------------------------------------------------

  void _onPartDelta({required String messageId, required String partId, required String delta}) {
    _streamingBuffer.appendDelta(
      partId: partId,
      delta: delta,
      // A part whose earlier content arrived through a refresh snapshot keeps
      // streaming from that content; the buffer asks only when it has no
      // accumulator for the part.
      baseText: () {
        final current = state;
        if (current is! SessionDetailLoaded) return null;
        for (final message in current.messages) {
          if (message.info.id != messageId) continue;
          for (final part in message.parts) {
            if (part.id == partId) return _streamedText(part);
          }
        }
        return null;
      },
    );
  }

  /// Drops streaming accumulators whose full text the incoming transcript
  /// already contains, so the installed part is shown instead.
  ///
  /// History carries no universal completion signal (several backends load
  /// messages with a null completion time), so coverage is decided by content:
  /// only a same-ID streaming part (see [_streamedText]) that starts or ends
  /// with the entire buffered value retires it. The suffix case is a reconnect outside the
  /// replay window, where the accumulator holds only the tail of a part and
  /// the snapshot is the sole source of its prefix. An absent, shorter or
  /// divergent part keeps the buffer, which still holds live content the
  /// transcript has not shown it can replace. A same-ID compaction that has
  /// settled retires it too, since it will stream no more.
  void _retireStreamingPartsCoveredBy({required List<MessageWithParts> messages}) {
    final buffered = _streamingBuffer.snapshot();
    if (buffered.isEmpty) return;
    for (final message in messages) {
      for (final part in message.parts) {
        final live = buffered[part.id];
        if (live == null) continue;
        final covered = switch ((part, _streamedText(part))) {
          // A settled compaction streams no more, so the snapshot settling it
          // retires its buffer, as its own part update would.
          (MessagePartCompaction(state: CompactionStateCompleted() || CompactionStateFailed()), _) => true,
          (_, final installed?) => installed.startsWith(live) || installed.endsWith(live),
          (_, null) => false,
        };
        if (covered) _streamingBuffer.removePart(part.id);
      }
    }
  }

  /// The content a streaming delta accumulates for [part], or null for part
  /// kinds that never stream text, or a running compaction with no summary
  /// yet. A compaction streams its summary only while it runs.
  static String? _streamedText(MessagePart part) => switch (part) {
    MessagePartText(:final text) || MessagePartReasoning(:final text) => text,
    MessagePartCompaction(state: CompactionStateRunning(:final summary)) => summary,
    MessagePartTool() ||
    MessagePartSubtask() ||
    MessagePartStepStart() ||
    MessagePartStepFinish() ||
    MessagePartFile() ||
    MessagePartSnapshot() ||
    MessagePartPatch() ||
    MessagePartAgent() ||
    MessagePartRetry() ||
    MessagePartCompaction() => null,
  };

  void _onPartUpdated(MessagePart part) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    _streamingBuffer.removePart(part.id);

    final messages = List<MessageWithParts>.from(current.messages);
    final messageIndex = messages.indexWhere((item) => item.info.id == part.messageID);

    if (messageIndex < 0) {
      _deferredPartEvents.deferUpdated(part: part);
      if (isClosed) return;
      emit(current.copyWith(streamingText: _streamingBuffer.snapshot()));
      return;
    }

    final message = messages[messageIndex];
    final parts = List<MessagePart>.from(message.parts);
    final partIndex = parts.indexWhere((item) => item.id == part.id);

    if (partIndex >= 0) {
      parts[partIndex] = part;
    } else {
      parts.add(part);
    }

    messages[messageIndex] = message.copyWith(parts: parts);

    if (isClosed) return;
    emit(
      current.copyWith(
        messages: messages,
        streamingText: _streamingBuffer.snapshot(),
        toolOutputs: _withFinishedToolOutput(toolOutputs: current.toolOutputs, part: part),
      ),
    );
    // The part may be what makes a delivered user prompt renderable.
    if (message.info is MessageUser) _releaseDeliveredPrompt(messageId: part.messageID);
  }

  void _onPartRemoved({required String messageId, required String partId}) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    _streamingBuffer.removePart(partId);

    final messages = List<MessageWithParts>.from(current.messages);
    final messageIndex = messages.indexWhere((item) => item.info.id == messageId);

    if (messageIndex < 0) {
      _deferredPartEvents.deferRemoved(
        sessionId: _sessionId,
        messageId: messageId,
        partId: partId,
      );
      if (isClosed) return;
      emit(current.copyWith(streamingText: _streamingBuffer.snapshot()));
      return;
    }

    final message = messages[messageIndex];
    final parts = message.parts.where((item) => item.id != partId).toList();
    messages[messageIndex] = message.copyWith(parts: parts);

    if (isClosed) return;
    emit(
      current.copyWith(
        messages: messages,
        streamingText: _streamingBuffer.snapshot(),
      ),
    );
  }

  void _drainDeferredPartsForMessage({required String messageId}) {
    final events = _deferredPartEvents.takeForMessage(messageId: messageId);
    events.forEach(_processSessionEvent);
  }

  void _drainDeferredPartsForLoadedMessages() {
    final current = state;
    if (current is! SessionDetailLoaded) return;
    final knownMessageIds = current.messages.map((message) => message.info.id).toSet();
    final readyMessageIds = _deferredPartEvents.messageIds.where(knownMessageIds.contains).toList();
    for (final messageId in readyMessageIds) {
      _drainDeferredPartsForMessage(messageId: messageId);
    }
  }

  void _emitStreamingSnapshot() {
    if (isClosed) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    emit(current.copyWith(streamingText: _streamingBuffer.snapshot()));
  }

  // ---------------------------------------------------------------------------
  // Message queue
  // ---------------------------------------------------------------------------

  bool get _isConnected => _connectionService.currentStatus is ConnectionConnected;

  void _onDataMayBeStale({required _SessionRefreshTrigger trigger}) {
    if (state is! SessionDetailLoaded) {
      _logRefresh(action: _SessionRefreshAction.observed, trigger: trigger);
      _logRefresh(action: _SessionRefreshAction.ignored, trigger: trigger);
      return;
    }
    final status = _connectionService.status.value;
    if (status is ConnectionConnected) {
      _requestEventDrivenRefresh(trigger: trigger);
    } else {
      _logRefresh(action: _SessionRefreshAction.observed, trigger: trigger);
      _logRefresh(action: _SessionRefreshAction.queued, trigger: trigger);
      _needsStaleRefresh = true;
    }
  }

  void _onLifecycleChanged(LifecycleState lifecycleState) {
    switch (lifecycleState) {
      case LifecycleState.paused:
      case LifecycleState.hidden:
        _wasPaused = true;
        // Don't let a queued trailing refresh spend radio/CPU while hidden;
        // the queue is preserved and consumed by the resume bypass refresh.
        _eventRefreshCooldown?.cancel();
        _eventRefreshCooldown = null;
      case LifecycleState.resumed:
        if (!_wasPaused) return;
        const trigger = _SessionRefreshTrigger.lifecycleResumed;
        _logRefresh(action: _SessionRefreshAction.observed, trigger: trigger);
        _wasPaused = false;
        if (state is! SessionDetailLoaded) {
          _logRefresh(action: _SessionRefreshAction.ignored, trigger: trigger);
          return;
        }
        // The viewing service cleared the view on background and does not
        // re-assert on its own; refresh so the transcript reflects activity
        // that arrived while hidden, then re-declare the view once the refresh
        // renders. When disconnected, defer to the reconnect path below.
        _reassertViewAfterRefresh = true;
        if (_isConnected) {
          _silentRefresh(trigger: trigger);
        } else {
          _logRefresh(action: _SessionRefreshAction.queued, trigger: trigger);
          _needsStaleRefresh = true;
        }
      case LifecycleState.inactive:
      case LifecycleState.detached:
        break;
    }
  }

  void _onConnectionStatusChanged(ConnectionStatus status) {
    if (isClosed) return;
    final isConnected = status is ConnectionConnected;
    final reconnected = isConnected && !_wasConnected;
    if (!isConnected && _wasConnected) _connectionGeneration++;
    _wasConnected = isConnected;
    if (reconnected) {
      final session = _sessionMetadata;
      _interaction = session == null
          ? const SessionInteractionState.checking()
          : _calculateInteraction(session: session);
      final current = state;
      if (current is SessionDetailLoaded) emit(current.copyWith(interaction: _interaction));
    }
    if (!isConnected) {
      _connectionRefreshQueued = false;
      final current = state;
      if (current is SessionDetailLoaded &&
          (current.supportsPromptAttachments != null || current.supportsFileUploads != null)) {
        // Plugin capabilities belong to the bridge behind the connection and
        // must be resolved again before another bridge can receive images or
        // files.
        emit(current.copyWith(supportsPromptAttachments: null, supportsFileUploads: null));
      }
      return;
    }
    if (_waitingForConnection) {
      _waitingForConnection = false;
      const trigger = _SessionRefreshTrigger.waitingForConnection;
      _logRefresh(action: _SessionRefreshAction.observed, trigger: trigger);
      unawaited(_runLoadingRefresh(trigger: trigger));
      return;
    }
    if (reconnected && state is SessionDetailFailed) {
      // A load can fail while the app still shows as connected, such as a
      // relay timeout just before the disconnect. A reconnect then runs the
      // same reload as Retry. A Retry already in progress has put the state in
      // loading, so the reconnect skips it.
      const trigger = _SessionRefreshTrigger.connectionReconnected;
      _logRefresh(action: _SessionRefreshAction.observed, trigger: trigger);
      unawaited(_runLoadingRefresh(trigger: trigger));
      return;
    }
    _tryDrainQueue();
    if (_needsStaleRefresh) {
      _needsStaleRefresh = false;
      const trigger = _SessionRefreshTrigger.connectionReconnected;
      _logRefresh(action: _SessionRefreshAction.observed, trigger: trigger);
      // The disconnect that queued this refresh also released this
      // connection's view on the bridge, so re-assert it once the refresh
      // renders — same as the plain reconnect branch below.
      if (state is SessionDetailLoaded) _reassertViewAfterRefresh = true;
      _silentRefresh(trigger: trigger);
    } else if (reconnected && state is SessionDetailLoaded) {
      const trigger = _SessionRefreshTrigger.connectionReconnected;
      _logRefresh(action: _SessionRefreshAction.observed, trigger: trigger);
      // A foreground relay reconnect: the bridge released the old
      // connection's view declaration, so refresh and re-assert it.
      _reassertViewAfterRefresh = true;
      _silentRefresh(trigger: trigger);
    }
  }

  /// Attempts to send the next queued message when the condition is met:
  /// connection is alive.
  void _tryDrainQueue() {
    if (isClosed) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    unawaited(_drainQueuedMessages());
  }

  Future<void> sendMessage({
    required String text,
    required CommandInfo? command,
    required ComposerInputMode inputMode,
    required List<ComposerAttachment> attachments,
  }) async {
    if (_refuseComposerInput(action: "send a prompt")) return;
    final current = state;
    final seeded = _seededComposer;
    final trimmed = text.trim();
    final normalizedCommand = command?.name.normalize();
    if (trimmed.isEmpty && normalizedCommand == null && attachments.isEmpty) return;

    if (_refuseWhenArchived(action: "send a prompt")) return;

    // The bridge's command paths carry only the text part, so sending this
    // combination would drop the images without telling anyone. Refuse it at
    // the seam that formats the wire payload, not only in the composer.
    if (normalizedCommand != null && attachments.isNotEmpty) {
      logw("Refused a /$normalizedCommand submission carrying ${attachments.length} attachment(s)");
      return;
    }

    // Hold the declared capability line at the wire seam too. An unresolved
    // capability refuses as well, so undeliverable attachments never enter the
    // queue. Before the first load, the launch's composer supplies what the
    // loaded state would.
    final options = switch ((current, seeded?.composer)) {
      (final SessionDetailLoaded loaded, _) => (
        supportsPromptAttachments: loaded.supportsPromptAttachments,
        supportsFileUploads: loaded.supportsFileUploads,
        agent: _agentToSend(state: loaded),
        agentModel: loaded.selectedAgentModel,
        fastMode: loaded.runsFastMode,
      ),
      (_, final SessionLaunchComposer seed) => (
        supportsPromptAttachments: seed.supportsPromptAttachments,
        supportsFileUploads: seed.supportsFileUploads,
        agent: seed.agent,
        agentModel: seed.agentModel,
        fastMode: seed.fastMode,
      ),
      (_, null) => (
        supportsPromptAttachments: null,
        supportsFileUploads: null,
        agent: null,
        agentModel: null,
        fastMode: false,
      ),
    };
    if (!canDeliverComposerAttachments(
      attachments: attachments,
      inlineImages: options.supportsPromptAttachments,
      fileUploads: options.supportsFileUploads,
    )) {
      logw("Refused ${attachments.length} attachment(s) because plugin or bridge support is unavailable");
      return;
    }

    final selectedAgent = options.agent;
    final selectedAgentModel = options.agentModel;
    final fastMode = options.fastMode;
    // The id survives retries of the same submission, so a send whose
    // response was lost re-lands on the bridge as an idempotent no-op.
    final promptId = generatePromptId();
    final submission = normalizedCommand == null
        ? QueuedSessionSubmission.text(
            missingAttachmentCount: 0,
            promptId: promptId,
            text: trimmed,
            inputMode: inputMode,
            attachments: attachments,
            agent: selectedAgent,
            agentModel: selectedAgentModel,
            fastMode: fastMode,
          )
        : QueuedSessionSubmission.command(
            promptId: promptId,
            text: trimmed,
            command: normalizedCommand,
            commandSource: command?.source,
            agent: selectedAgent,
            agentModel: selectedAgentModel,
            fastMode: fastMode,
          );
    _promptQueue.enqueue(submission);
    _promptSentStream.add(null);
    _storedPromptIds.add(promptId);
    unawaited(
      _composerDraftRepository.addQueued(sessionId: _sessionId, submission: submission, queuedAt: _clock()),
    );
    _emitQueueUpdate(_withFollowUp(current: current, promptId: promptId));
    if (_isConnected && current is SessionDetailLoaded) await _drainQueuedMessages();
  }

  /// [current] with [promptId], a prompt authored here, which is no more the
  /// first message's replacement than one the launch sent, so it must not
  /// release the launch bubble.
  static SessionDetailState _withFollowUp({required SessionDetailState current, required String promptId}) =>
      switch (current) {
        SessionDetailLoaded(launchHandoff: final handoff?) => current.copyWith(
          launchHandoff: handoff.copyWith(followUpIds: {...handoff.followUpIds, promptId}),
        ),
        SessionDetailLoading(launchHandoff: final handoff?) => current.copyWith(
          launchHandoff: handoff.copyWith(followUpIds: {...handoff.followUpIds, promptId}),
        ),
        SessionDetailLoaded() ||
        SessionDetailLoading() ||
        SessionDetailHarnessUnavailable() ||
        SessionDetailFailed() => current,
      };

  /// Queues what this chat still owed when the app closed. What never left
  /// the app sends like any waiting message; the rest waits until a load can
  /// say whether the bridge has it.
  void _restoreQueue() {
    final restored = _composerDraftRepository.readQueued(sessionId: _sessionId);
    if (restored.isEmpty) return;
    final now = _clock();
    for (final message in restored) {
      _storedPromptIds.add(message.submission.promptId);
      if (message.delivery case AcceptedDelivery(removalUnclear: true, :final sentAt)) {
        _promptQueue.keepWhenListed(promptId: message.submission.promptId, sentAt: sentAt);
      }
      if (message.sendsByItself(now: now)) {
        _promptQueue.enqueue(message.submission);
      } else {
        _promptQueue.enqueueUnconfirmed(
          submission: message.submission,
          failure: message.notFound(now: now),
          wasSent: message.firstSentAt != null,
        );
      }
    }
    _earlierSendRunning = _composerDraftRepository.runningSend(sessionId: _sessionId) != null;
    if (_earlierSendRunning) unawaited(_followEarlierSends());
    _emitQueueUpdate();
  }

  /// Waits for the sends of an earlier opening of this chat, then takes over
  /// what they left, looking up afresh what may have arrived.
  Future<void> _followEarlierSends() async {
    Future<void>? running() => _composerDraftRepository.runningSend(sessionId: _sessionId);
    for (var send = running(); send != null; send = running()) {
      await send;
    }
    if (isClosed) return;
    _earlierSendRunning = false;
    _confirmableFromEpoch = ++_parkEpoch;
    final stored = {
      for (final message in _composerDraftRepository.readQueued(sessionId: _sessionId))
        message.submission.promptId: message,
    };
    for (final item in _promptQueue.items) {
      final message = stored[item.promptId];
      if (message == null) {
        _promptQueue.removeByPromptId(item.promptId);
      } else if (message.firstSentAt != null) {
        _promptQueue.markUnconfirmed(
          promptId: item.promptId,
          failure: message.notFound(now: _clock()),
        );
      }
    }
    _emitQueueUpdate();
    _silentRefresh(trigger: _SessionRefreshTrigger.earlierSendEnded);
    await _drainQueuedMessages();
  }

  bool _isStored({required String promptId}) => _composerDraftRepository
      .readQueued(sessionId: _sessionId)
      .any((message) => message.submission.promptId == promptId);

  /// Drops from the device every submission that left the queue, however it
  /// did: listed by the bridge, shown in the chat, removed or returned to the
  /// composer. Being accepted alone is no reason, as a harness can still lose it.
  void _forgetSettledSubmissions() {
    _releaseFromDraft();
    if (_storedPromptIds.isEmpty) return;
    final settled = _storedPromptIds.difference(_promptQueue.owedPromptIds);
    if (settled.isEmpty) return;
    _storedPromptIds.removeAll(settled);
    unawaited(_composerDraftRepository.removeQueued(sessionId: _sessionId, promptIds: settled));
  }

  /// Takes out of the stored draft every message that is not this app's to keep
  /// any more, except the one Edit is moving.
  void _releaseFromDraft() {
    if (isClosed || _keptInDraft.isEmpty) return;
    final owed = _promptQueue.owedPromptIds;
    final before = _keptInDraft.length;
    _keptInDraft.removeWhere((promptId, _) => promptId != _takingBackPromptId && !owed.contains(promptId));
    if (_keptInDraft.length < before) unawaited(_storeDraft());
  }

  /// Also before the first load, where the launch-seeded composer queues.
  /// Refuses one the computer may hold, as it may still run; its row offers no
  /// Cancel.
  void cancelQueuedMessage({required String promptId}) {
    if (_promptQueue.lockedPromptIds.contains(promptId)) return;
    final removed = _promptQueue.cancel(_promptQueue.items.indexWhere((item) => item.promptId == promptId));
    if (removed != null) {
      _staleOptionsRecoveryAttemptedPromptIds.remove(removed.promptId);
      _emitQueueUpdate();
      _tryDrainQueue();
    }
  }

  /// Syncs queued prompt items into the cubit state.
  void _emitQueueUpdate([SessionDetailState? known]) {
    // A send can settle after this screen closed.
    if (isClosed) return _forgetSettledSubmissions();
    switch (known ?? state) {
      case final SessionDetailLoaded current:
        final queue = _queueView(bridgePrompts: current.bridgeQueuedPrompts);
        emit(
          current.copyWith(
            bridgePromptAttachments: queue.bridgePromptAttachments,
            queuedMessages: queue.queuedMessages,
            awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
            localSend: queue.localSend,
          ),
        );
      case final SessionDetailLoading current:
        emit(_withQueue(loading: current));
      case final SessionDetailFailed current:
        emit(
          current.copyWith(
            awaitingBridgeSubmissions: _promptQueue.awaitingBridge,
            launchFollowUps: _unsentLaunchFollowUps,
            queuedMessages: _promptQueue.items,
          ),
        );
      case final SessionDetailHarnessUnavailable current:
        emit(
          current.copyWith(
            awaitingBridgeSubmissions: _promptQueue.awaitingBridge,
            launchFollowUps: _unsentLaunchFollowUps,
            queuedMessages: _promptQueue.items,
          ),
        );
    }
  }

  /// The blocked shell with what this screen still owes to send.
  SessionDetailState _harnessUnavailable({
    required Session session,
    required SessionInteractionState interaction,
  }) => SessionDetailState.harnessUnavailable(
    isUpdatingAutoContinuation: _autoContinuationUpdateInFlight,
    session: session,
    interaction: interaction,
    awaitingBridgeSubmissions: _promptQueue.awaitingBridge,
    launchFollowUps: _unsentLaunchFollowUps,
    queuedMessages: _promptQueue.items,
  );

  /// [loading] showing what this screen holds to send.
  SessionDetailLoading _withQueue({required SessionDetailLoading loading}) => loading.copyWith(
    launchFollowUps: _unsentLaunchFollowUps,
    awaitingBridgeSubmissions: _promptQueue.awaitingBridge,
    queuedMessages: _promptQueue.items,
  );

  /// Drops staged copies a fresh snapshot proves the bridge already owns —
  /// listed in its queue or landed as a user message with the same prompt id.
  void _reconcileStagedWithSnapshot({
    required SessionDetailSnapshot snapshot,
    required List<QueuedSessionPrompt> bridgeQueuedPrompts,
    required int parkEpochAtFetch,
  }) {
    final owned = {for (final prompt in bridgeQueuedPrompts) prompt.id};
    // A queue read from before a removal was left unclear, or none at all, is no
    // answer to it.
    if (snapshot.bridgeQueuedPrompts != null) {
      _unsettledRemovals.removeWhere((_, epoch) => epoch <= parkEpochAtFetch);
    }
    _promptQueue.reconcileBridgeQueue(promptIds: owned);
    for (final message in snapshot.messages) {
      if (message.info case MessageUser(promptId: final promptId?)) {
        // The snapshot holding the message at all proves the bridge owns the
        // prompt, so it must never be taken back as absent — but a bare envelope
        // cannot render, and releasing the local copy on it would blank the
        // row until its first part arrives (same gate as the live path).
        owned
          ..add(promptId)
          ..addAll(_settleArrived(message: message, promptId: promptId));
      }
    }
    // A failed queue read, or a store behind its harness, may miss a prompt
    // the bridge has.
    final canTell = snapshot.bridgeQueuedPrompts != null && !snapshot.awaitingHarnessSync;
    // Holding neither the queue entry nor the message for a prompt parked
    // before its fetch began, the bridge no longer owns it: older pages may
    // still show it, and otherwise the user sends it again or removes it.
    // Prompts parked after the fetch began are untouched.
    if (canTell && _promptQueue.takeBackAbsent(ownedPromptIds: owned, parkedAtOrBeforeEpoch: parkEpochAtFetch)) {
      _canConfirmRestored = false;
      _restoredLookup++;
    }
    if (canTell && !_earlierSendRunning && parkEpochAtFetch >= _confirmableFromEpoch) {
      if (snapshot.olderMessagesCursor case final before? when !_showsAllSinceRestoredSend(snapshot.messages)) {
        unawaited(_lookUpRestored(before: before));
      } else {
        _canConfirmRestored = true;
      }
    }
    if (_canConfirmRestored) _promptQueue.holdUnconfirmedHead();
  }

  /// Whether [messages] reach back to when the first message still unaccounted
  /// for was sent, also one already held for the user, so one they lack never
  /// arrived.
  // ponytail: compares this device's clock with the computer's, so clocks more
  // than the margin apart can miss a message; a bridge lookup by prompt id would not.
  bool _showsAllSinceRestoredSend(List<MessageWithParts> messages) {
    final heldPromptId = switch (_promptQueue.failed) {
      LocalSendFailed(:final submission, failure: NotFoundPromptSend()) => submission.promptId,
      LocalSendFailed() || null => null,
    };
    final sentAt = _composerDraftRepository
        .readQueued(sessionId: _sessionId)
        .where(
          (message) =>
              message.submission.promptId == heldPromptId ||
              _promptQueue.isUnconfirmed(promptId: message.submission.promptId),
        )
        .map((message) => message.firstSentAt)
        .nonNulls
        .firstOrNull;
    if (sentAt == null) return true;
    final reachesBackTo = sentAt.subtract(const Duration(minutes: 10)).millisecondsSinceEpoch;
    return messages.any(
      (message) => switch (message.info.time) {
        MessageTime(:final created) => created < reachesBackTo,
        null => false,
      },
    );
  }

  /// Looks for the restored messages in the history from [before] back to when
  /// they were sent. They stay waiting when that fails, until the next load.
  Future<void> _lookUpRestored({required int before}) async {
    final lookup = ++_restoredLookup;
    int? cursor = before;
    while (cursor != null) {
      final page = await _loadService.loadOlderMessages(
        sessionId: _sessionId,
        before: cursor,
        storedOnly: !_interaction.canInteract,
      );
      if (isClosed || lookup != _restoredLookup || page == null) return;
      _settleDelivered(messages: page.messages);
      if (_showsAllSinceRestoredSend(page.messages)) break;
      cursor = page.olderMessagesCursor;
    }
    _canConfirmRestored = true;
    _promptQueue.holdUnconfirmedHead();
    _emitQueueUpdate();
    _tryDrainQueue();
  }

  /// Accounts for [message], which the chat has under [promptId]: the sends it
  /// is go once it shows their content. Until then they stand in for it, stored
  /// and without Retry. Returns the ids of those that do.
  Set<String> _settleArrived({required MessageWithParts message, required String promptId}) {
    final own = _promptQueue.sentAs(promptId: promptId);
    final standIns = {
      for (final submission in own)
        if (!_showsContentOf(message: message, submission: submission)) submission.promptId,
    };
    if (standIns.isNotEmpty) {
      _promptQueue.parkArrived(promptIds: standIns, epoch: ++_parkEpoch, sentAt: _clock());
    } else if (own.isNotEmpty || message.hasRenderableUserContent) {
      _settlePrompt(promptId: promptId);
    }
    return standIns;
  }

  /// Whether [message] shows what [submission] says: its words, or its files
  /// when it has none. One without words whose files are gone from the device
  /// has nothing left to lose.
  static bool _showsContentOf({required MessageWithParts message, required QueuedSessionSubmission submission}) {
    if (submission.displayText != null) {
      return message.parts.whereType<MessagePartText>().any((part) => part.text.isNotEmpty);
    }
    return submission.attachments.isEmpty || message.hasRenderableUserContent;
  }

  /// Drops the submissions older history shows delivered.
  void _settleDelivered({required List<MessageWithParts> messages}) {
    if (_promptQueue.owedPromptIds.isEmpty) return;
    for (final message in messages) {
      if (message.info case MessageUser(:final promptId?)) _settleArrived(message: message, promptId: promptId);
    }
    _emitQueueUpdate();
    _tryDrainQueue();
  }

  /// Staged sends not yet owned by the bridge. A staged copy whose id the
  /// bridge queue already lists renders nowhere; its in-flight send settles
  /// (or its idempotent retry no-ops) without a second bubble.
  _QueueView _queueView({required List<QueuedSessionPrompt> bridgePrompts}) => (
    queuedMessages: _visibleStagedItems(bridgePrompts: bridgePrompts),
    awaitingBridgeSubmissions: _visibleAwaitingBridge(bridgePrompts: bridgePrompts),
    localSend: _visibleLocalSend(bridgePrompts: bridgePrompts),
    bridgePromptAttachments: _promptQueue.bridgePromptAttachments,
  );

  List<QueuedSessionSubmission> _visibleStagedItems({required List<QueuedSessionPrompt> bridgePrompts}) {
    if (bridgePrompts.isEmpty) return _promptQueue.items;
    final bridgeIds = {for (final prompt in bridgePrompts) prompt.id};
    return [
      for (final item in _promptQueue.items)
        if (!bridgeIds.contains(item.promptId)) item,
    ];
  }

  /// Accepted-but-unlisted sends still owed a bridge representation. Hidden
  /// once the bridge queue lists their prompt id.
  List<AwaitingBridgeSubmission> _visibleAwaitingBridge({required List<QueuedSessionPrompt> bridgePrompts}) {
    final awaiting = _promptQueue.awaitingBridge;
    if (bridgePrompts.isEmpty || awaiting.isEmpty) return awaiting;
    final bridgeIds = {for (final prompt in bridgePrompts) prompt.id};
    return [
      for (final item in awaiting)
        if (!bridgeIds.contains(item.submission.promptId)) item,
    ];
  }

  /// The in-flight or failed head, unless the bridge queue already lists it.
  LocalSendPhase _visibleLocalSend({required List<QueuedSessionPrompt> bridgePrompts}) {
    bool listed(QueuedSessionSubmission submission) => bridgePrompts.any((prompt) => prompt.id == submission.promptId);
    final active = _promptQueue.active;
    if (active != null) {
      return _promptQueue.isActiveSettledElsewhere || listed(active)
          ? const LocalSendPhase.idle()
          : LocalSendPhase.sending(submission: active);
    }
    final failed = _promptQueue.failed;
    if (failed == null || listed(failed.submission)) return const LocalSendPhase.idle();
    return failed;
  }

  /// The computer this chat last loaded from.
  OnlyComputer? _loadedOn;

  void _rememberComputer() {
    final connected = _connectionService.currentComputer;
    if (connected.bridgeId != null) _loadedOn = connected;
  }

  /// The computer this chat's reads and actions are for: the one it is on, or
  /// the connected one until it loaded.
  OnlyComputer get computer => _loadedOn ?? _connectionService.currentComputer;

  Future<void> _drainQueuedMessages() {
    if (_promptQueue.isSending || _earlierSendRunning) return Future.value();
    final send = _sendPendingHead();
    if (_promptQueue.isSending) _composerDraftRepository.trackSend(sessionId: _sessionId, send: send);
    return send;
  }

  Future<void> _sendPendingHead() async {
    if (_stalePromptOptionsRefreshInFlight || _abortRequestInFlight) return;
    if (_unsentLaunchFollowUps.isNotEmpty) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    if (!_isConnected) return;
    // What waits here is for the chat's own computer, and waits until it is back.
    final connected = _connectionService.currentComputer;
    if (computer.bridgeId != connected.bridgeId) return;
    if (_canConfirmRestored && _promptQueue.holdUnconfirmedHead()) return _emitQueueUpdate(current);
    if (_refuseWhenInteractionBlocked(action: "drain the prompt queue")) return;
    if (_refuseWhenArchived(action: "drain the prompt queue")) return;

    final pendingSubmission = _promptQueue.items.firstOrNull;
    if (pendingSubmission == null) return;
    // Removed or stopped where the chat was opened again after this screen
    // closed, or gone with its chat or a sign-out.
    if (isClosed && !_isStored(promptId: pendingSubmission.promptId)) return;
    if (!canDeliverComposerAttachments(
      attachments: pendingSubmission.attachments,
      inlineImages: current.supportsPromptAttachments,
      fileUploads: current.supportsFileUploads,
    )) {
      // Preserve authored FIFO order: the blocked attachment stays visible and
      // cancellable rather than allowing later text prompts to overtake it. One
      // that was sent and can't go again any more is so too: the load that said
      // so would have settled it, had the computer taken it.
      final isStranded = pendingSubmission.attachments.any(
        (attachment) => isComposerAttachmentStranded(
          attachment: attachment,
          inlineImages: current.supportsPromptAttachments,
          fileUploads: current.supportsFileUploads,
        ),
      );
      if (isStranded && _canConfirmRestored && _promptQueue.unlock(promptId: pendingSubmission.promptId)) {
        _emitQueueUpdate(current);
      }
      return;
    }
    final submission = _promptQueue.beginSend();
    if (submission == null) return;
    final sendConnectionGeneration = _connectionGeneration;

    _emitQueueUpdate(current);

    var sendSucceeded = false;
    var sendSettledElsewhere = false;
    var optionsRecovered = false;
    // A stop that found this send in flight left it to finish. If the bridge
    // did not take it, it goes where the stop put the rest instead of staying
    // for a retry.
    bool sendingAtStop() => _ownSendSendingAtStop == submission.promptId;
    await _composerDraftRepository.markSending(
      sessionId: _sessionId,
      submission: submission,
      sentAt: _clock(),
    );
    // Stopped before it left the app. A stop still running takes it back into
    // the composer, or sends it on when it is refused.
    if (_abortRequestInFlight) {
      _promptQueue.failSend(mayHaveArrived: false);
      return _emitQueueUpdate();
    }
    if (sendingAtStop()) {
      _returnStoppedSend();
      return _tryDrainQueue();
    }
    try {
      final result = await _sessionRepository.sendMessage(
        computer: computer,
        sessionId: _sessionId,
        promptId: submission.promptId,
        text: submission.outgoingText,
        attachments: submission.attachments,
        agent: submission.agent,
        model: _agentModelToPromptModel(submission.agentModel),
        variant: switch (submission.agentModel?.variant) {
          null => null,
          final variant => SessionVariant(id: variant),
        },
        fastMode: submission.fastMode,
        command: submission.command,
        commandSource: submission.commandSource,
      );

      switch (result) {
        case SuccessResponse():
          sendSucceeded = true;
          // Parked, not dropped: the bubble keeps rendering from the parked
          // slot until the bridge's queue statement, its delivered message, or
          // an authoritative refresh accounts for the prompt, so acceptance
          // outrunning those never blanks the row. A send whose echo already
          // landed was marked settled and is consumed here instead.
          if (_promptQueue.parkAccepted(epoch: ++_parkEpoch, sentAt: _clock())) {
            unawaited(
              _composerDraftRepository.markAccepted(sessionId: _sessionId, promptId: submission.promptId),
            );
          }
          _staleOptionsRecoveryAttemptedPromptIds.remove(submission.promptId);
          _feedbackPromptService.recordRequest(sessionId: _sessionId);
          _reportAcceptedSubmission(submission: submission, pluginId: current.session.pluginId);
        case ErrorResponse(:final error) when sendingAtStop():
          logw("Failed to send a queued session submission a stop left in flight", error);
        case ErrorResponse(:final error) when SessionRepository.isStalePromptOptionsError(error: error):
          sendSettledElsewhere = !_promptQueue.failSend(mayHaveArrived: false);
          if (!sendSettledElsewhere) {
            if (!_staleOptionsRecoveryAttemptedPromptIds.add(submission.promptId)) {
              if (!isClosed) _noticeStream.add(const SessionDetailPromptOptionsRecoveryFailed());
              unawaited(_feedbackPromptService.recordFailure(sessionId: _sessionId));
            } else {
              _stalePromptOptionsRefreshInFlight = true;
              try {
                optionsRecovered = await _refreshStalePromptOptions(rejectedSubmission: submission);
              } finally {
                _stalePromptOptionsRefreshInFlight = false;
              }
            }
          }
        case ErrorResponse(:final error):
          sendSettledElsewhere = !_settleFailedSend(
            sendConnectionGeneration: sendConnectionGeneration,
            failure: SessionRepository.sendFailureFor(error: error),
          );
          logw("Failed to send queued session submission", error);
          // A send the bridge already settled is not a failure the user saw.
          if (!sendSettledElsewhere) unawaited(_feedbackPromptService.recordFailure(sessionId: _sessionId));
      }
    } on Object catch (error, stackTrace) {
      logw("Failed to send queued session submission", error, stackTrace);
      if (!sendingAtStop()) {
        sendSettledElsewhere = !_settleFailedSend(
          sendConnectionGeneration: sendConnectionGeneration,
          failure: const PromptSendFailure.uncertain(mayHaveArrived: false),
        );
        if (!sendSettledElsewhere) unawaited(_feedbackPromptService.recordFailure(sessionId: _sessionId));
      }
    }

    final failedAfterStop = !sendSucceeded && sendingAtStop();
    if (failedAfterStop) {
      if (_returnStoppedSend()) unawaited(_feedbackPromptService.recordFailure(sessionId: _sessionId));
    } else if (sendingAtStop()) {
      _ownSendSendingAtStop = null;
    }

    switch (_latestLoadedState()) {
      // Accepted by a harness a block already shut down: it is dropped with
      // the rest, so it is taken back as they were.
      case final latest? when sendSucceeded && !isClosed && _isHarnessBlock(interaction: latest.interaction):
        emit(_takeBackUndelivered(current: latest));
      case final latest:
        _emitQueueUpdate(latest);
    }

    if ((sendSettledElsewhere || failedAfterStop) && _isConnected) {
      // The bridge already owns that prompt, or the composer does; the staged
      // sends behind it must not stay parked on its failure.
      unawaited(_drainQueuedMessages());
      return;
    }
    if (optionsRecovered && _isConnected) {
      unawaited(_drainQueuedMessages());
      return;
    }
    if (!sendSucceeded && sendConnectionGeneration != _connectionGeneration && _isConnected) {
      unawaited(_drainQueuedMessages());
      return;
    }
    if (sendSucceeded) {
      final latest = state;
      if (latest is SessionDetailLoaded && _isConnected) {
        unawaited(_drainQueuedMessages());
      }
    }
  }

  /// Puts the send a stop left in flight into the composer, as it did not
  /// arrive. False when the bridge settled it meanwhile.
  bool _returnStoppedSend() {
    _ownSendSendingAtStop = null;
    final abandoned = _promptQueue.abandonSend();
    if (abandoned == null) return false;
    _returnedPromptIds.add(abandoned.promptId);
    _emitQueueUpdate(_restoreFailedAfterStop(failed: [abandoned], current: state));
    return true;
  }

  /// A failure on the connection the send started on is real: the head is
  /// held with Retry and later submissions wait behind it. A failure after the
  /// connection dropped is re-queued and re-sent automatically on reconnect.
  /// Returns whether the submission was kept (false when the bridge settled
  /// it while the send was in flight).
  bool _settleFailedSend({required int sendConnectionGeneration, required PromptSendFailure failure}) =>
      sendConnectionGeneration == _connectionGeneration
      ? _promptQueue.holdFailedSend(failure: failure)
      : _promptQueue.failSend(mayHaveArrived: !failure.provesNotRun);

  /// Sends the failed head again, under its original prompt id unless the
  /// bridge accepted and lost it. A head refused for a gone pick goes with the
  /// composer's current selection, which is how the user answers that refusal;
  /// any other goes unchanged. Does nothing when [promptId] is no longer the
  /// failed head: its row was pressed just as the message settled.
  void retryFailedSend({required String promptId}) {
    final failed = _promptQueue.failed;
    if (failed == null || failed.submission.promptId != promptId) return;
    if (failed.failure case NotFoundPromptSend(accepted: true)) return _resendLost(submission: failed.submission);
    final composer = state;
    _promptQueue.retryFailedSend(
      resend: (failed) => switch ((failed.failure, composer)) {
        (PickUnavailablePromptSend(), final SessionDetailLoaded loaded) => failed.submission.withSelection(
          agent: _agentToSend(state: loaded),
          agentModel: loaded.selectedAgentModel,
          fastMode: loaded.runsFastMode,
        ),
        _ => failed.submission,
      },
    );
    _emitQueueUpdate();
    _tryDrainQueue();
  }

  /// Sends a message the bridge accepted and lost as a new one, in its place.
  void _resendLost({required QueuedSessionSubmission submission}) {
    final promptId = resentPromptId(promptId: submission.promptId);
    final resend = submission.withPromptId(promptId: promptId);
    _promptQueue.retryFailedSend(resend: (_) => resend);
    _storedPromptIds
      ..remove(submission.promptId)
      ..add(promptId);
    unawaited(
      _composerDraftRepository.replaceQueued(
        sessionId: _sessionId,
        promptId: submission.promptId,
        submission: resend,
        queuedAt: _clock(),
      ),
    );
    _emitQueueUpdate(_withFollowUp(current: state, promptId: promptId));
    _tryDrainQueue();
  }

  /// Drops the failed head so the submissions behind it can send. Like
  /// [retryFailedSend], does nothing when [promptId] is no longer that head.
  void removeFailedSend({required String promptId}) {
    if (_promptQueue.failed?.submission.promptId != promptId) return;
    final removed = _promptQueue.removeFailedSend();
    if (removed == null) return;
    _staleOptionsRecoveryAttemptedPromptIds.remove(removed.promptId);
    _emitQueueUpdate();
    _tryDrainQueue();
  }

  /// Rediscovers the catalog after the bridge rejected a send for naming an
  /// option it no longer has, and holds the send when that is one of its picks.
  /// Returns whether the queue can go on: nothing the send picks is gone, or the
  /// user removed it meanwhile. The user is waiting on this one, so it reports
  /// the outcome.
  Future<bool> _refreshStalePromptOptions({required QueuedSessionSubmission rejectedSubmission}) async {
    final reload = await _reloadOptions(mode: SessionOptionsRequestMode.forceRefresh, notify: false);
    if (isClosed) return false;
    switch (reload) {
      case _OptionsReloadResult.authenticationRequired:
        _staleOptionsRecoveryAttemptedPromptIds.remove(rejectedSubmission.promptId);
        return false;
      case _OptionsReloadResult.failed:
        _noticeStream.add(const SessionDetailPromptOptionsRecoveryFailed());
        unawaited(_feedbackPromptService.recordFailure(sessionId: _sessionId));
        return false;
      case _OptionsReloadResult.updated:
        break;
    }
    final latest = state;
    if (latest is! SessionDetailLoaded) return false;
    // A cache update may have overtaken the forced refresh. Reconcile against
    // the catalog actually applied to the screen in either case.
    if (_unavailablePick(rejected: rejectedSubmission, state: latest) case final unavailable?) {
      // What the user picked is never replaced for them: the message waits for
      // their Retry or Remove. A later Retry starts its recovery afresh.
      final held = _promptQueue.holdPendingHead(promptId: rejectedSubmission.promptId, failure: unavailable);
      _staleOptionsRecoveryAttemptedPromptIds.remove(rejectedSubmission.promptId);
      // Removed during the refresh: the messages behind it send now, as the
      // removal could not send them while the refresh ran.
      if (!held) return true;
      unawaited(_feedbackPromptService.recordFailure(sessionId: _sessionId));
      return false;
    }
    _noticeStream.add(const SessionDetailPromptOptionsUpdated());
    return true;
  }

  /// Brings the options on screen up to date with the bridge and re-validates
  /// the selection against them, so a chosen agent, model, or variant that no
  /// longer exists cannot survive on screen until the next send is rejected.
  ///
  /// [notify] belongs to a load the user is waiting on. A background one stays
  /// silent: the options simply change if the backend's answer did.
  Future<_OptionsReloadResult> _reloadOptions({
    required SessionOptionsRequestMode mode,
    required bool notify,
  }) async {
    final current = state;
    if (current is! SessionDetailLoaded) return _OptionsReloadResult.failed;
    final pluginId = current.pluginId;
    if (pluginId == null) {
      logw("Could not refresh prompt options because the session plugin is unresolved");
      if (notify && !isClosed) _noticeStream.add(const SessionDetailPromptOptionsRecoveryFailed());
      return _OptionsReloadResult.failed;
    }

    final requestGeneration = ++_optionsReloadRequest;
    try {
      final result = await _sessionRepository.loadSessionOptions(
        projectId: _projectId,
        pluginId: pluginId,
        mode: mode,
      );
      if (isClosed) return _OptionsReloadResult.failed;
      // A reload requested after this one has already applied, so it read the
      // cache more recently and this answer must not replace it. The caller
      // still succeeded: what is on screen is at least as fresh as what this
      // read fetched, which is exactly what a stale-send recovery waits for.
      // That recovery still owes the user its notice — the options did change
      // under a selection they were rejected for, whichever read delivered it.
      if (_lastAppliedOptionsReload > requestGeneration) {
        if (notify) _noticeStream.add(const SessionDetailPromptOptionsUpdated());
        return _OptionsReloadResult.updated;
      }
      final latest = state;
      if (latest is! SessionDetailLoaded) return _OptionsReloadResult.failed;

      if (result case SessionOptionsRepositoryAvailable(:final catalog)) {
        final agents = _selection.selectableAgents(agents: catalog.agents);
        final providers = catalog.providers;
        _rememberModelNames(providers: providers);
        final commands = catalog.commands;
        // A refresh answers with the catalog the backend has now, so a selection
        // it no longer offers is corrected rather than retained — that
        // correction is the whole point of refreshing.
        //
        // A replacement agent's own declared model outranks the departed one's:
        // the agent that expressed that preference is gone. It only outranks it,
        // though — a replacement declaring no model expresses no preference, so
        // the model on screen is kept rather than reset to a catalog default.
        // While the agent holds, its model holds with it.
        //
        // "Held" means the previous agent was a real catalog entry, not the
        // placeholder name shown when a catalog advertised no agents at all. A
        // catalog that later advertises an agent under that same name is a new
        // agent, and its declared model applies.
        final agentName = _selection.validatedAgentName(
          agents: agents,
          candidates: [latest.selectedAgent],
        );
        //
        // The session's own model is the exception: when the catalog does not
        // list it, it stays, and no replacement agent's model displaces it.
        // Only the user picking another model replaces it.
        final heldSameAgent =
            agentName == latest.selectedAgent &&
            latest.availableAgents.any((agent) => agent.name == latest.selectedAgent);
        final keepsSessionModel = _keepsUnofferedSessionModel(
          state: latest,
          model: latest.selectedAgentModel,
          providers: providers,
        );
        final replacedAgentModel = heldSameAgent || keepsSessionModel
            ? null
            : agents.firstWhereOrNull((agent) => agent.name == agentName)?.model;
        final reconciled = _selection.reconcile(
          agents: agents,
          providers: providers,
          agentNameCandidates: [agentName],
          modelCandidates: [replacedAgentModel, latest.selectedAgentModel],
          retainedModel: keepsSessionModel ? latest.selectedAgentModel : null,
        );
        final selectedAgent = reconciled.agentName ?? _fallbackAgentName;
        final selectedModel = reconciled.model;

        // Waiting messages keep the picks they were sent with. One the harness
        // no longer offers is refused at its send, which asks the user. Only
        // fast mode follows what the model offers now.
        _promptQueue.replacePending(
          update: (submission) => submission.withSelection(
            agent: submission.agent,
            agentModel: submission.agentModel,
            fastMode: _selection.resolvedFastMode(
              providers: providers,
              model: submission.agentModel,
              requested: submission.fastMode,
            ),
          ),
        );

        emit(
          latest.copyWith(
            availableAgents: agents,
            availableProviders: providers,
            availableCommands: commands,
            selectedAgent: selectedAgent,
            selectedAgentModel: selectedModel,
            stagedCommand: _selection.resolveStagedCommand(
              commands: commands,
              staged: latest.stagedCommand,
            ),
            queuedMessages: _visibleStagedItems(bridgePrompts: latest.bridgeQueuedPrompts),
            localSend: _visibleLocalSend(bridgePrompts: latest.bridgeQueuedPrompts),
          ),
        );
        _optionsGeneration++;
        _lastAppliedOptionsReload = requestGeneration;
        if (notify) _noticeStream.add(const SessionDetailPromptOptionsUpdated());
        return _OptionsReloadResult.updated;
      }

      if (result case SessionOptionsRepositoryAuthenticationRequired(:final actionHint)) {
        _noticeStream.add(SessionDetailAuthenticationRequired(actionHint: actionHint));
        return _OptionsReloadResult.authenticationRequired;
      }

      final error = switch (result) {
        SessionOptionsRepositoryAvailable() => null,
        SessionOptionsRepositoryCacheUnavailable() => null,
        SessionOptionsRepositoryUnsupported() => null,
        SessionOptionsRepositoryProjectNotFound(:final error) => error,
        SessionOptionsRepositoryAuthenticationRequired() => null,
        SessionOptionsRepositoryRefreshFailedRetained() => null,
        SessionOptionsRepositoryRefreshFailedUnavailable() => null,
        SessionOptionsRepositoryFailure(:final error) => error,
      };
      if (error == null) {
        logw("Failed to refresh prompt options (${result.runtimeType.toString()})");
      } else {
        logw("Failed to refresh prompt options", error);
      }
      if (notify) _noticeStream.add(const SessionDetailPromptOptionsRecoveryFailed());
      return _OptionsReloadResult.failed;
    } on Object catch (error, stackTrace) {
      logw("Failed to refresh prompt options", error, stackTrace);
      if (notify && !isClosed) _noticeStream.add(const SessionDetailPromptOptionsRecoveryFailed());
      return _OptionsReloadResult.failed;
    }
  }

  void _rememberModelNames({required List<ProviderInfo> providers}) {
    for (final provider in providers) {
      for (final MapEntry(key: modelID, value: model) in provider.models.entries) {
        _shownModelNames[(providerID: provider.id, modelID: modelID)] = model.name;
      }
    }
  }

  /// The agent a send from [state] names. Without any agents on offer the
  /// selection is this screen's placeholder, which nobody picked, so the session
  /// keeps the agent it uses: with none named, one that asks before it acts
  /// could move to a mode that does not.
  String? _agentToSend({required SessionDetailLoaded state}) =>
      state.availableAgents.isEmpty ? state.promptDefaults?.agent : state.selectedAgent;

  /// The pick a stale-options refusal of [rejected] is about: the first one it
  /// names that the refreshed catalog does not offer, or null when it offers
  /// them all. The model comes after the agent, since a harness may still run
  /// the session's own model without listing it.
  PromptSendFailure? _unavailablePick({
    required QueuedSessionSubmission rejected,
    required SessionDetailLoaded state,
  }) {
    if (rejected.command case final command? when !state.availableCommands.any((offered) => offered.name == command)) {
      return PromptSendFailure.pickUnavailable(pick: PromptPick.command, name: command);
    }
    // Without any agents on offer, there is nothing to compare the pick with.
    final agents = state.availableAgents;
    if (rejected.agent case final agent? when agents.isNotEmpty && !agents.any((offered) => offered.name == agent)) {
      return PromptSendFailure.pickUnavailable(pick: PromptPick.agent, name: agent);
    }
    final model = rejected.agentModel;
    if (model == null) return null;
    final providers = state.availableProviders;
    if (!_selection.isModelAvailable(providers: providers, model: model)) {
      return PromptSendFailure.pickUnavailable(
        pick: PromptPick.model,
        name: _shownModelNames[(providerID: model.providerID, modelID: model.modelID)] ?? model.modelID,
      );
    }
    final effort = model.variant;
    if (effort == null || effort == "none") return null;
    return _selection.availableVariants(providers: providers, model: model).any((variant) => variant.id == effort)
        ? null
        : PromptSendFailure.pickUnavailable(pick: PromptPick.effort, name: effort);
  }

  ComposerDraft get composerDraft => _composerDraft;

  /// Images the launch's composer held unsent, or this chat's own when the
  /// session ended, for this screen's composer to
  /// stage once; see [acknowledgeLaunchAttachments].
  List<ComposerAttachment> get launchAttachments => _launchAttachments;

  void acknowledgeLaunchAttachments() {
    _launchAttachments = const [];
    _reportUnsentFiles();
  }

  /// The images a restoring composer stages in place of its own: the ones it
  /// already held, then those of the queued messages a stop or a harness block
  /// moved back. Empty
  /// once staged; see [acknowledgeRestoredAttachments].
  List<ComposerAttachment> get restoredAttachments => _restoredAttachments;

  /// Where a restoring composer puts the caret, taking the keyboard: the end of
  /// the message Edit moved into it. Null for any other restoration.
  ({int base, int extent})? get restoredSelection => _restoredSelection;

  void acknowledgeRestoredAttachments() {
    _restoredAttachments = const [];
    _restoredSelection = null;
    _reportUnsentFiles();
  }

  /// The composer's images, those of a return it has not staged yet included.
  List<ComposerAttachment> get _heldAttachments =>
      _restoredAttachments.isEmpty ? _composerAttachments : _restoredAttachments;

  /// Names this screen's count in [ComposerDraftRepository.setUnsentFiles].
  final OpenChatKey _unsentFilesKey = OpenChatKey();

  /// Reports the files a restart of this app would drop. [emit] does it for
  /// whatever a state shows, so only a change that shows in none calls it.
  void _reportUnsentFiles() =>
      _composerDraftRepository.setUnsentFiles(chatKey: _unsentFilesKey, count: _countUnsentFiles());

  /// Those of the composer, those an edit set aside, and those of messages on
  /// their way. The launch's handed-off files count until the composer reports
  /// its own, so a restart while that composer mounts still names them. Host
  /// files the bridge already holds are left out: a restart doesn't lose them.
  int _countUnsentFiles() {
    final launch = _heldAttachments.isEmpty ? _launchAttachments : const <ComposerAttachment>[];
    return _countUnsentAttachments(launch) +
        _countUnsentAttachments(_heldAttachments) +
        _countUnsentAttachments(_edit?.held.attachments ?? const []) +
        _promptQueue.unsentFileCount;
  }

  static int _countUnsentAttachments(List<ComposerAttachment> attachments) =>
      attachments.where((attachment) => attachment is! ComposerHostFileAttachment).length;

  /// A side question takes no images, so staging one leaves that mode.
  void trackComposerAttachments({required List<ComposerAttachment> attachments}) {
    final removedLast = _composerAttachments.isNotEmpty && attachments.isEmpty;
    _composerAttachments = attachments;
    _reportUnsentFiles();
    if (attachments.isNotEmpty) leaveSideQuestion();
    if (removedLast) _forgetLeftOutOnceCleared();
  }

  /// An edit's words stay off the saved draft, which keeps what the composer
  /// held before the edit for when it ends or the screen closes. Typing
  /// "/btw " at its start switches the composer to a side question; see
  /// [_sideQuestionTyped].
  void saveComposerDraft({required ComposerDraft draft}) {
    if (_sideQuestionTyped(draft: draft) case final question?) {
      _override = const _SideQuestionOverride();
      _fillComposer(draft: question, restoredPrefix: "", attachments: const [], stagedCommand: null);
      // Only the mode is not saved: a restored draft comes back as plain text.
      unawaited(_storeDraft());
      return;
    }
    _composerDraft = draft;
    if (_edit == null) unawaited(_storeDraft());
    _forgetLeftOutOnceCleared();
  }

  /// Stores what the composer holds, or held before an edit, behind
  /// [_keptInDraft]. Returns whether that reached the device.
  Future<bool> _storeDraft() => _composerDraftRepository.saveForSession(
    sessionId: _sessionId,
    draft: _draftCalculator.joinParagraphs(
      drafts: [for (final message in _keptInDraft.values) ?message.draft, _edit?.held.draft ?? _composerDraft],
    ),
  );

  void _forgetLeftOutOnceCleared() {
    if (_leftOutCount == 0 || _edit != null) return;
    if (_composerDraft.text.trim().isNotEmpty || _composerAttachments.isNotEmpty) return;
    _leftOutCount = 0;
    if (state case final SessionDetailLoaded current when !isClosed) emit(current);
  }

  void clearComposerDraft() {
    _composerDraft = ComposerDraft.typed(text: "");
    _restoredDraftPrefix = "";
    if (_edit == null) unawaited(_storeDraft());
    _forgetLeftOutOnceCleared();
  }

  // ---------------------------------------------------------------------------
  // Edit an unsent message
  // ---------------------------------------------------------------------------

  /// Moves the unsent message [promptId] into the composer, ahead of what it
  /// holds: first into the draft on the device, then out of the bridge's queue
  /// if it waits there, and only then into the composer as its row goes. A
  /// refusal says why through [noticeStream] and changes nothing.
  Future<void> editUnsentMessage({required String promptId}) async {
    // A second tap before the first one's row could change.
    if (_takingBackPromptId == promptId) return;
    if (_unsettledRemovals.containsKey(promptId)) return _refuseTakeBack(refusal: TakeBackRefusal.failed);
    final message = _editableUnsent(promptId: promptId);
    if (message == null) {
      // Moved already, and its row is on its way out.
      if (_returnedPromptIds.contains(promptId)) return;
      return _refuseTakeBack(refusal: TakeBackRefusal.alreadySent);
    }
    if (_takeBackRefusal(adding: message.prompt.attachments) case final refusal?) {
      return _refuseTakeBack(refusal: refusal);
    }
    final bridgeCopy = message.bridgeCopy;
    final returnedBefore = _returnedPromptIds.contains(promptId);
    final keptBefore = _keptInDraft.containsKey(promptId);
    _takingBackPromptId = promptId;
    _keptInDraft[promptId] = message.prompt;
    final stored = await _storeDraft();
    // What a chat closed meanwhile leaves is the draft with the message in
    // front, beside its row unless the bridge removed that.
    if (isClosed) return;
    final removal = !stored || bridgeCopy == null ? null : await _removeFromBridgeQueue(copy: bridgeCopy);
    final fits = _fitsComposer(adding: message.prompt.attachments);
    final refusal = switch (removal) {
      _ when !stored => TakeBackRefusal.failed,
      QueuedPromptTakeBack.alreadySent => TakeBackRefusal.alreadySent,
      QueuedPromptTakeBack.unclearCopySaved || QueuedPromptTakeBack.unclearCopyNotSaved => TakeBackRefusal.failed,
      // It may have started to send meanwhile.
      null when !_waitsInThisApp(promptId: promptId) => TakeBackRefusal.alreadySent,
      // Something else was attached meanwhile.
      QueuedPromptTakeBack.removed || null => fits ? null : TakeBackRefusal.attachmentsOverBudget,
    };
    // This app's own copy of what the bridge may have or has removed, once it
    // has one, and whether that reached the device.
    final copySaved = switch (removal) {
      QueuedPromptTakeBack.unclearCopySaved => true,
      QueuedPromptTakeBack.unclearCopyNotSaved => false,
      QueuedPromptTakeBack.removed when !fits && bridgeCopy != null => await _takeBackService.keepCopy(
        sessionId: _sessionId,
        copy: bridgeCopy,
      ),
      QueuedPromptTakeBack.removed || QueuedPromptTakeBack.alreadySent || null => null,
    };
    // The draft has the message.
    if (isClosed) {
      if (copySaved != null) await _takeBackService.dropCopy(sessionId: _sessionId, promptId: promptId);
      return;
    }
    _takingBackPromptId = null;
    _cancellingBridgePromptIds.remove(promptId);
    // A stop meanwhile returned it to the composer already.
    final returnedByStop = !returnedBefore && _returnedPromptIds.contains(promptId);
    if (copySaved != null && bridgeCopy != null) {
      _keepOwnCopy(copy: bridgeCopy, held: !returnedByStop);
    }
    if (refusal != null || returnedByStop) {
      if (copySaved ?? !keptBefore) _keptInDraft.remove(promptId);
      unawaited(_storeDraft());
      _emitQueueUpdate();
      _showRemovingBridgePrompts();
      if (refusal != null && !returnedByStop) _refuseTakeBack(refusal: refusal);
      return;
    }
    _keptInDraft.remove(promptId);
    _settlePrompt(promptId: promptId);
    _returnedPromptIds.add(promptId);
    _moveIntoComposer(message: message.prompt, leftOutCount: message.leftOutCount);
    _tryDrainQueue();
  }

  /// Puts [message] at the very front of the composer, which goes back to
  /// adding a prompt if it held a side question, in the one state that no
  /// longer shows its row.
  void _moveIntoComposer({required ReturnedPrompt message, required int leftOutCount}) {
    if (_override is _SideQuestionOverride) _override = null;
    _restoredDraftPrefix = "";
    _restoreToComposer(
      unsent: [message],
      stagedCommand: switch (state) {
        SessionDetailLoaded(:final stagedCommand) => stagedCommand,
        SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => null,
      },
    );
    _leftOutCount += leftOutCount;
    final end = message.draft?.text.length ?? _composerDraft.text.length;
    _restoredSelection = (base: end, extent: end);
    _emitQueueUpdate(switch (state) {
      final SessionDetailLoaded current => current.copyWith(
        bridgeQueuedPrompts: [
          for (final prompt in current.bridgeQueuedPrompts)
            if (prompt.id != message.promptId) prompt,
        ],
        removingBridgePromptIds: _removingBridgePromptIds,
        composerMode: _composerMode,
        composerRestorations: _composerRestorations,
        stagedCommand: null,
      ),
      final current && (SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed()) =>
        current,
    });
  }

  void _refuseTakeBack({required TakeBackRefusal refusal}) =>
      _noticeStream.add(SessionDetailTakeBackRefused(refusal: refusal));

  /// Why the composer can't take a message with [adding] now, or null.
  TakeBackRefusal? _takeBackRefusal({required List<ComposerAttachment> adding}) {
    if (_refuseWhenInteractionBlocked(action: "edit an unsent message") || _takingBackPromptId != null) {
      return TakeBackRefusal.failed;
    }
    if (_edit != null) return TakeBackRefusal.otherEditOpen;
    return _fitsComposer(adding: adding) ? null : TakeBackRefusal.attachmentsOverBudget;
  }

  bool _fitsComposer({required List<ComposerAttachment> adding}) =>
      [..._heldAttachments, ...adding].fold(0, (total, attachment) => total + attachment.inlineByteCount) <=
      maxComposerPromptAttachmentBytes;

  /// The message [promptId] while its row offers Cancel or Remove, and so Edit:
  /// its words, how many of its attachments are gone, and this app's own copy
  /// of it when it waits in the bridge's queue. A handoff's words are not the
  /// user's.
  ({ReturnedPrompt prompt, int leftOutCount, RestoredSubmission? bridgeCopy})? _editableUnsent({
    required String promptId,
  }) {
    if (state case final SessionDetailLoaded current) {
      if (current.bridgeQueuedPrompts.firstWhereOrNull((prompt) => prompt.id == promptId) case final prompt?) {
        if (prompt.handoff != null || prompt.dispatchState == QueuedPromptDispatchState.dispatched) return null;
        final attachments = _promptQueue.bridgePromptAttachments[promptId] ?? const <ComposerAttachment>[];
        return (
          prompt: (
            promptId: promptId,
            draft: _draftCalculator.bridgePromptDraft(prompt: prompt),
            attachments: attachments,
          ),
          leftOutCount: math.max(0, prompt.attachmentCount - attachments.length),
          bridgeCopy: _bridgePromptCopy(current: current, prompt: prompt, attachments: attachments),
        );
      }
    }
    final submission = [
      if (_promptQueue.failed case LocalSendFailed(:final submission, :final failure) when failure.provesNotRun)
        submission,
      for (final item in _promptQueue.items)
        if (!_promptQueue.lockedPromptIds.contains(item.promptId)) item,
    ].firstWhereOrNull((submission) => submission.promptId == promptId);
    if (submission == null) return null;
    return (
      prompt: _unsentSubmission(submission: submission),
      leftOutCount: submission.missingAttachmentCount,
      bridgeCopy: null,
    );
  }

  bool _waitsInThisApp({required String promptId}) => switch (_editableUnsent(promptId: promptId)) {
    (prompt: _, leftOutCount: _, bridgeCopy: null) => true,
    (prompt: _, leftOutCount: _, bridgeCopy: RestoredSubmission()) || null => false,
  };

  RestoredSubmission _bridgePromptCopy({
    required SessionDetailLoaded current,
    required QueuedSessionPrompt prompt,
    required List<ComposerAttachment> attachments,
  }) {
    final sentAt = DateTime.fromMillisecondsSinceEpoch(prompt.createdAt);
    return RestoredSubmission(
      submission: _composerDraftRepository.bridgePromptSubmission(
        prompt: prompt,
        attachments: attachments,
        agent: _agentToSend(state: current),
        agentModel: current.selectedAgentModel,
        fastMode: current.runsFastMode,
      ),
      queuedAt: sentAt,
      delivery: AcceptedDelivery(sentAt: sentAt, removalUnclear: true),
    );
  }

  /// Takes [copy]'s prompt out of the bridge's queue, its row reading as
  /// removing until the answer.
  Future<QueuedPromptTakeBack> _removeFromBridgeQueue({required RestoredSubmission copy}) {
    _cancellingBridgePromptIds.add(copy.submission.promptId);
    _showRemovingBridgePrompts();
    return _takeBackService.takeBack(computer: computer, sessionId: _sessionId, copy: copy);
  }

  /// Keeps [copy], whose prompt the bridge may have removed, as this app's own
  /// accepted message: unseen while the bridge lists it, held for the user once
  /// a load finds it nowhere, and gone only once the chat shows it, the bridge
  /// confirms its removal or the user removes it. Not when the chat shows it, or
  /// something else has it and [held] is false: then it leaves the device too.
  void _keepOwnCopy({required RestoredSubmission copy, required bool held}) {
    final RestoredSubmission(:submission, :queuedAt) = copy;
    _storedPromptIds.add(submission.promptId);
    if (!held || _accountedUserMessages.any((message) => message.promptId == submission.promptId)) return;
    _promptQueue.keepWhenListed(promptId: submission.promptId, sentAt: queuedAt);
    _parkEpoch++;
    if (!_promptQueue.owedPromptIds.contains(submission.promptId)) {
      _promptQueue.adoptAccepted(submission: submission, since: null, sentAt: queuedAt, epoch: _parkEpoch);
    }
    _unsettledRemovals[submission.promptId] = _parkEpoch;
    _silentRefresh(trigger: _SessionRefreshTrigger.removalUnclear);
  }

  // ---------------------------------------------------------------------------
  // Edit and resend
  // ---------------------------------------------------------------------------

  SessionComposerMode get _composerMode => switch (_override) {
    null => const SessionComposerMode.normal(),
    _SideQuestionOverride() => const SessionComposerMode.sideQuestion(),
    final _MessageEdit edit => SessionComposerMode.editing(
      messageId: edit.messageId,
      phase: edit.phase,
      leftOutCount: edit.leftOutCount,
    ),
  };

  /// What Continue sends to pick up a turn a bridge stop cut off.
  static const String continueInterruptedTurnPrompt =
      "Your previous turn was interrupted because Sesori's bridge stopped. Any sub-agents, background tasks or "
      "processes you had running were stopped too, so restart any you still need. Then continue where you left off.";

  /// What Continue sends to pick up a turn that failed.
  static const String continueFailedTurnPrompt = "Continue where you stopped.";

  /// Picks up the turn that ended at [afterMessageId], the shown
  /// [InterruptedTurnShown.afterMessageId] or [FailedTurnShown.messageId]. A
  /// frozen transcript may still show a turn that a newer one followed, so any
  /// turn but the live one is refused. Sends its prompt like a typed one, with the
  /// composer's current agent and model. The prompt is pending before this
  /// first waits, so a second tap is refused. Returns why it sent nothing, or
  /// null once the prompt is on its way.
  Future<TurnContinueRefusal?> continueTurn({required String afterMessageId}) async {
    final turn = switch (state) {
      SessionDetailLoaded(failedTurn: FailedTurnShown(:final messageId, :final continueRefusal))
          when messageId == afterMessageId =>
        (
          prompt: continueFailedTurnPrompt,
          refusal: continueRefusal,
        ),
      SessionDetailLoaded(interruptedTurn: InterruptedTurnShown(afterMessageId: final id, :final continueRefusal))
          when id == afterMessageId =>
        (
          prompt: continueInterruptedTurnPrompt,
          refusal: continueRefusal,
        ),
      SessionDetailLoading() ||
      SessionDetailLoaded() ||
      SessionDetailHarnessUnavailable() ||
      SessionDetailFailed() => null,
    };
    if (turn case (:final prompt, refusal: null)) {
      await sendMessage(
        text: prompt,
        command: null,
        inputMode: ComposerInputMode.typed,
        attachments: const [],
      );
      return null;
    }
    final refusal = turn?.refusal ?? TurnContinueRefusal.noTurnToContinue;
    logw("Refused to continue the turn: ${refusal.name}");
    return refusal;
  }

  /// Starts editing [message], an earlier user message: the composer takes up
  /// its text and attachments, and Resend replaces it and everything after it.
  /// What the composer held comes back once the edit ends.
  Future<void> editMessage({required MessageWithParts message}) async {
    if (_refuseComposerInput(action: "edit a message") || _refuseWhenArchived(action: "edit a message")) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;
    final previous = _edit;
    // One edit is restoring or going out; the next tap waits for it.
    if (previous != null && previous.phase != SessionEditPhase.composing) return;
    final edit = _MessageEdit(
      messageId: message.info.id,
      promptId: generatePromptId(),
      phase: SessionEditPhase.restoring,
      leftOutCount: 0,
      unconfirmed: null,
      // Editing another message keeps what the composer held before the first.
      held:
          previous?.held ??
          (
            draft: _composerDraft,
            restoredPrefix: _restoredDraftPrefix,
            attachments: _heldAttachments,
            command: current.stagedCommand,
          ),
    );
    // Replaces a side question, whose words wait, as plain text, with what the
    // composer held.
    _override = edit;
    emit(current.copyWith(composerMode: _composerMode, stagedCommand: null));
    final restored = await _composerRestore.restore(
      sessionId: _sessionId,
      message: message,
      computer: computer,
    );
    // Cancelled meanwhile. A return meanwhile changed only what it holds.
    final latest = _edit;
    if (isClosed || latest == null || latest.promptId != edit.promptId) return;
    _override = _MessageEdit(
      messageId: edit.messageId,
      promptId: edit.promptId,
      phase: SessionEditPhase.composing,
      leftOutCount: restored.leftOutCount,
      unconfirmed: null,
      held: latest.held,
    );
    _fillComposer(draft: restored.draft, restoredPrefix: "", attachments: restored.attachments, stagedCommand: null);
  }

  /// Ends the edit without sending it.
  void cancelEditing() {
    final edit = _edit;
    // A sent edit cannot be called back.
    if (edit == null || edit.phase == SessionEditPhase.sending) return;
    _endEdit(edit: edit);
  }

  /// Sends the edit: the bridge removes the edited message and everything
  /// after it, then sends [text] and [attachments] in its place. A running
  /// turn answers [SessionDetailEditBusy] instead.
  Future<void> resendEdit({required String text, required List<ComposerAttachment> attachments}) async {
    final edit = _edit;
    final current = state;
    if (edit == null || edit.phase != SessionEditPhase.composing || current is! SessionDetailLoaded) return;
    if (!_editCanGo(current: current, text: text, attachments: attachments)) return;
    if (current.shownSessionStatus is! SessionStatusIdle) {
      _noticeStream.add(const SessionDetailEditBusy());
      return;
    }
    await _sendEdit(edit: edit, text: text.trim(), attachments: attachments);
  }

  /// Stops the running turn, its sub-agents included, then sends the edit
  /// the composer holds once the session is idle.
  Future<void> stopAndResendEdit() async {
    final edit = _edit;
    if (edit == null || edit.phase != SessionEditPhase.composing) return;
    // The busy notice's dialog covered the composer, so it holds what Resend
    // found.
    final text = _composerDraft.text.trim();
    final attachments = _composerAttachments;
    _setEdit(edit: edit.withPhase(phase: SessionEditPhase.stopping));
    final outcome = await abort(subAgents: SessionAbortSubAgentPolicy.stop);
    final stopped = outcome is SessionAbortAccepted && await _becomesIdle();
    final latest = _edit;
    final current = state;
    // Cancelled while it stopped.
    if (isClosed || latest == null || latest.promptId != edit.promptId || current is! SessionDetailLoaded) return;
    if (!stopped) {
      _setEdit(edit: latest.withPhase(phase: SessionEditPhase.composing));
      _noticeStream.add(const SessionDetailEditStopFailed());
      return;
    }
    if (!_editCanGo(current: current, text: text, attachments: attachments)) {
      _setEdit(edit: latest.withPhase(phase: SessionEditPhase.composing));
      return;
    }
    await _sendEdit(edit: latest, text: text, attachments: attachments);
  }

  /// Whether an edit holding [text] and [attachments] may be sent now.
  bool _editCanGo({
    required SessionDetailLoaded current,
    required String text,
    required List<ComposerAttachment> attachments,
  }) {
    if (_refuseComposerInput(action: "resend an edit") || _refuseWhenArchived(action: "resend an edit")) return false;
    if (text.trim().isEmpty && attachments.isEmpty) return false;
    if (!canDeliverComposerAttachments(
      attachments: attachments,
      inlineImages: current.supportsPromptAttachments,
      fileUploads: current.supportsFileUploads,
    )) {
      logw("Refused an edit with ${attachments.length} attachment(s) because plugin or bridge support is unavailable");
      return false;
    }
    return true;
  }

  Future<bool> _becomesIdle() async {
    bool idle(SessionDetailState state) =>
        state is SessionDetailLoaded && state.shownSessionStatus is SessionStatusIdle;
    if (idle(state)) return true;
    try {
      // A cubit closed meanwhile ends its stream, which finds no idle state.
      await stream.firstWhere(idle, orElse: () => state).timeout(_editStopTimeout);
      return idle(state);
    } on TimeoutException {
      logw("Session $_sessionId did not turn idle after a stop for an edit");
      return false;
    }
  }

  Future<void> _sendEdit({
    required _MessageEdit edit,
    required String text,
    required List<ComposerAttachment> attachments,
  }) async {
    final current = state;
    if (current is! SessionDetailLoaded) return;
    final payload = (text: text, attachments: attachments);
    // The bridge answers a prompt id it took with success, whatever the
    // payload, so only an unchanged retry may reuse it.
    final attempt = switch (edit.unconfirmed) {
      final unconfirmed? when !_samePayload(a: unconfirmed, b: payload) => edit.withAttempt(
        promptId: generatePromptId(),
        unconfirmed: null,
      ),
      _ => edit,
    };
    _setEdit(edit: attempt.withPhase(phase: SessionEditPhase.sending));
    final agentModel = current.selectedAgentModel;
    final result = await _sessionRepository.rewindSession(
      computer: computer,
      sessionId: _sessionId,
      messageId: attempt.messageId,
      promptId: attempt.promptId,
      text: text,
      attachments: attachments,
      agent: _agentToSend(state: current),
      model: _agentModelToPromptModel(agentModel),
      variant: switch (agentModel?.variant) {
        null => null,
        final variant => SessionVariant(id: variant),
      },
      fastMode: current.runsFastMode,
    );
    // Reported even when the screen closed meanwhile, as the edit ran.
    if (current.pluginId case final pluginId?) {
      _reportProductEvent(
        event: ProductAnalyticsEvent.sessionMessageEdited(
          harness: AnalyticsHarness.fromPluginId(pluginId: pluginId),
          outcome: switch (result) {
            SessionRewindAccepted() => AnalyticsMessageEditOutcome.succeeded,
            SessionRewindBusy() => AnalyticsMessageEditOutcome.refusedBusy,
            SessionRewindUnavailable() => AnalyticsMessageEditOutcome.branchPointUnavailable,
            SessionRewindOptionsChanged() || SessionRewindRejected() => AnalyticsMessageEditOutcome.refused,
            SessionRewindFailed() => AnalyticsMessageEditOutcome.failed,
          },
        ),
      );
    }
    // A return during the request may have changed what the edit holds.
    final latest = _edit;
    if (isClosed || latest == null || latest.promptId != attempt.promptId) return;
    if (result is SessionRewindAccepted) {
      // Parked like any accepted send, so the prompt rises while the edit's
      // removals fold and its echo takes the row in place, instead of
      // arriving as a second motion once the fold has pulled the list down.
      if (!_accountedUserMessages.any((message) => message.promptId == attempt.promptId)) {
        _adoptAccepted(
          submission: QueuedSessionSubmission.text(
            missingAttachmentCount: 0,
            promptId: attempt.promptId,
            text: text,
            inputMode: ComposerInputMode.typed,
            attachments: attachments,
            agent: _agentToSend(state: current),
            agentModel: agentModel,
            fastMode: current.runsFastMode,
          ),
          since: null,
          sentAt: _clock(),
        );
        _emitQueueUpdate();
      }
      _promptSentStream.add(null);
      _endEdit(edit: latest);
      return;
    }
    // The composer still holds the edit, to change or resend. A refusal ran
    // nothing; a failure may have, so its id stays tied to what it sent.
    _setEdit(
      edit: latest
          .withAttempt(promptId: latest.promptId, unconfirmed: result is SessionRewindFailed ? payload : null)
          .withPhase(phase: SessionEditPhase.composing),
    );
    switch (result) {
      case SessionRewindAccepted():
        break;
      case SessionRewindBusy():
        _noticeStream.add(const SessionDetailEditBusy());
      case SessionRewindUnavailable(:final reason) || SessionRewindRejected(:final reason):
        _noticeStream.add(SessionDetailEditRefused(reason: reason));
      case SessionRewindOptionsChanged():
        await _reloadOptions(mode: SessionOptionsRequestMode.forceRefresh, notify: false);
        if (!isClosed) _noticeStream.add(const SessionDetailEditOptionsChanged());
      case SessionRewindFailed(:final error):
        logw("Could not confirm an edit of a message in $_sessionId", error);
        _noticeStream.add(const SessionDetailEditFailed());
    }
  }

  static bool _samePayload({required _EditPayload a, required _EditPayload b}) =>
      a.text == b.text && const ListEquality<ComposerAttachment>().equals(a.attachments, b.attachments);

  /// Gives the composer back what it held before the edit.
  void _endEdit({required _MessageEdit edit}) {
    _override = null;
    final held = edit.held;
    _fillComposer(
      draft: held.draft,
      restoredPrefix: held.restoredPrefix,
      attachments: held.attachments,
      stagedCommand: held.command,
    );
  }

  /// Replaces what the composer holds, once, as a stop's return does.
  void _fillComposer({
    required ComposerDraft draft,
    required String restoredPrefix,
    required List<ComposerAttachment> attachments,
    required CommandInfo? stagedCommand,
  }) {
    _composerDraft = draft;
    _restoredDraftPrefix = restoredPrefix;
    _restoredAttachments = attachments;
    _restoredSelection = null;
    _composerRestorations++;
    final current = state;
    if (current is! SessionDetailLoaded) return _reportUnsentFiles();
    emit(
      current.copyWith(
        composerMode: _composerMode,
        composerRestorations: _composerRestorations,
        stagedCommand: stagedCommand,
      ),
    );
  }

  void _setEdit({required _MessageEdit edit}) {
    _override = edit;
    _emitComposerMode();
  }

  void _emitComposerMode() {
    final current = state;
    if (current is SessionDetailLoaded && !isClosed) emit(current.copyWith(composerMode: _composerMode));
  }

  // ---------------------------------------------------------------------------
  // Side-question mode
  // ---------------------------------------------------------------------------

  static const _sideQuestionPrefix = "/btw ";

  /// [draft] without its "/btw " prefix (any letter case) when typing it
  /// switches the composer to a side question; see [_canEnterSideQuestion].
  /// Elsewhere "/btw " stays plain text.
  ComposerDraft? _sideQuestionTyped({required ComposerDraft draft}) {
    final current = state;
    if (current is! SessionDetailLoaded || !_canEnterSideQuestion(state: current)) return null;
    final text = draft.text;
    if (text.length < _sideQuestionPrefix.length ||
        text.substring(0, _sideQuestionPrefix.length).toLowerCase() != _sideQuestionPrefix) {
      return null;
    }
    return _draftCalculator.replaceTyped(draft: draft, start: 0, end: _sideQuestionPrefix.length, replacement: "");
  }

  /// Whether the composer may switch to a side question: on a root session
  /// that can ask one, from a normal composer holding no staged command or
  /// images, which a side question doesn't take.
  bool _canEnterSideQuestion({required SessionDetailLoaded state}) =>
      state.sideQuestions == SideQuestionAvailability.available &&
      state.session.parentID == null &&
      _override == null &&
      state.stagedCommand == null &&
      _composerAttachments.isEmpty;

  /// Switches the composer to a side question, keeping what it holds, as the
  /// command picker's btw row does.
  void startSideQuestion() {
    final current = state;
    if (current is! SessionDetailLoaded || !_canEnterSideQuestion(state: current)) return;
    _override = const _SideQuestionOverride();
    _emitComposerMode();
  }

  /// Returns the composer to sending prompts, keeping its text.
  void leaveSideQuestion() {
    if (_override is! _SideQuestionOverride) return;
    _override = null;
    _emitComposerMode();
  }

  /// Takes the side question the composer holds: leaves the mode, clears the
  /// draft and returns the trimmed text for a new side chat to ask, or null
  /// when there is none to ask.
  String? submitSideQuestion() {
    if (_override is! _SideQuestionOverride) return null;
    final question = _composerDraft.text.trim();
    if (question.isEmpty) return null;
    _override = null;
    clearComposerDraft();
    _emitComposerMode();
    return question;
  }

  void reportVoiceTranscriptionCompleted({required AnalyticsVoiceFinish finish, required AnalyticsVoiceMode mode}) {
    _reportProductEvent(
      event: ProductAnalyticsEvent.voiceTranscriptionCompleted(finish: finish, mode: mode),
    );
  }

  void _reportAcceptedSubmission({required QueuedSessionSubmission submission, required String pluginId}) {
    final analyticsSubmission = switch (submission) {
      QueuedTextSubmission(:final inputMode) => AnalyticsSubmission.text(
        inputMode: _analyticsInputMode(inputMode),
      ),
      QueuedCommandSubmission() => const AnalyticsSubmission.command(),
    };
    _reportProductEvent(
      event: ProductAnalyticsEvent.sessionMessageSent(
        submission: analyticsSubmission,
        harness: AnalyticsHarness.fromPluginId(pluginId: pluginId),
      ),
    );
    if (promptFilesSentEvent(attachments: submission.attachments) case final filesSent?) {
      _reportProductEvent(event: filesSent);
    }
  }

  AnalyticsInputMode _analyticsInputMode(ComposerInputMode inputMode) => switch (inputMode) {
    ComposerInputMode.typed => AnalyticsInputMode.typed,
    ComposerInputMode.voiceAssisted => AnalyticsInputMode.voiceAssisted,
  };

  void _reportProductEvent({required ProductAnalyticsEvent event}) {
    unawaited(
      _productAnalyticsService
          .logEvent(event: event, occurredAtUtc: DateTime.now().toUtc())
          .then<void>((result) {
            if (result == AnalyticsDeliveryResult.failed && _productAnalyticsService.state.isActive) {
              logw("Failed to deliver session outcome analytics event");
            }
          })
          .catchError((Object error, StackTrace stackTrace) {
            logw("Failed to report session outcome analytics event", error, stackTrace);
          }),
    );
  }

  SessionDetailLoaded? _latestLoadedState() {
    final current = state;
    return current is SessionDetailLoaded ? current : null;
  }

  PromptModel? _agentModelToPromptModel(AgentModel? agentModel) {
    if (agentModel == null) return null;
    return PromptModel(providerID: agentModel.providerID, modelID: agentModel.modelID);
  }

  AgentModel? _resolveAgentModel({
    required List<AgentInfo> agents,
    required String? providerID,
    required String? modelID,
  }) {
    if (providerID == null || modelID == null) return null;
    final agent = agents.firstWhereOrNull(
      (a) => a.model?.providerID == providerID && a.model?.modelID == modelID,
    );
    return agent?.model ??
        AgentModel(
          providerID: providerID,
          modelID: modelID,
          variant: null,
        );
  }

  // ---------------------------------------------------------------------------
  // Notifications
  // ---------------------------------------------------------------------------

  /// Clears all push notifications for this session.
  ///
  /// Call when the session detail screen is entered or when a question/permission
  /// prompt becomes visible — the notification has served its purpose once the
  /// user is already looking at the content.
  void clearNotifications() {
    final notificationCanceller = _notificationCanceller;
    if (notificationCanceller != null) {
      unawaited(notificationCanceller.cancelForSession(sessionId: _sessionId));
    }
  }

  /// Shell-reported visibility also gates transient UI above a nested navigator.
  bool get isRouteVisible => _routeVisible;

  /// Updates whether this detail route is currently visible to the user.
  ///
  /// A root-level route can cover the nested session navigator without
  /// disposing this cubit, so shell-reported visibility fences both the initial
  /// load and later refresh declarations.
  ///
  /// Becoming visible restores only a loaded session as the active view. The
  /// initial load and refresh paths own their own declarations; an unloaded or
  /// failed route must not mark the session seen.
  void setRouteVisible({required bool isVisible}) {
    if (_routeVisible == isVisible) return;
    _routeVisible = isVisible;
    if (!isVisible) {
      _sessionViewingService.clearViewingSession(_sessionId);
    } else if (state is SessionDetailLoaded) {
      _sessionViewingService.setViewingSession(_sessionId);
    }
  }

  void _declareViewingSessionIfVisible() {
    if (_routeVisible) {
      _sessionViewingService.setViewingSession(_sessionId);
    }
  }

  // ---------------------------------------------------------------------------
  // Questions
  // ---------------------------------------------------------------------------

  void _onQuestionAsked(SesoriQuestionAsked question) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    final pending = List<SesoriQuestionAsked>.from(current.pendingQuestions);
    // Avoid duplicates (same question arriving twice).
    if (pending.any((q) => q.id == question.id)) return;

    pending.add(question);

    if (isClosed) return;
    emit(current.copyWith(pendingQuestions: pending));
    if (current.interaction.canInteract) _questionStream.add(question);
  }

  /// Names [question] for its unsent picks, taken as its sheet opens.
  QuestionDraftKey questionDraftKey({required SesoriQuestionAsked question}) =>
      _composerDraftRepository.questionKey(question: question);

  /// What the user picked in a question's sheet before leaving it.
  List<QuestionDraft>? questionDrafts({required QuestionDraftKey key}) =>
      _composerDraftRepository.readQuestion(key: key);

  void keepQuestionDrafts({required QuestionDraftKey key, required List<QuestionDraft> drafts}) =>
      _composerDraftRepository.keepQuestion(key: key, drafts: drafts);

  void _onQuestionResolved(String requestId) {
    final current = state;
    if (current is! SessionDetailLoaded) return;
    for (final question in current.pendingQuestions.where((q) => q.id == requestId)) {
      _composerDraftRepository.clearQuestion(key: questionDraftKey(question: question));
    }

    final pending = current.pendingQuestions.where((q) => q.id != requestId).toList();

    if (isClosed) return;
    emit(current.copyWith(pendingQuestions: pending));
  }

  /// A request settled through its own service, such as a typed native
  /// request or a question page, ahead of the bridge's settlement event.
  void acknowledgeQuestionSettlement({required String requestId}) => _onQuestionResolved(requestId);

  void _onPermissionAsked(SesoriPermissionAsked permission) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    final pending = List<SesoriPermissionAsked>.from(current.pendingPermissions);
    if (pending.any((item) => item.requestID == permission.requestID)) return;

    pending.add(permission);

    if (isClosed) return;
    emit(current.copyWith(pendingPermissions: pending));
    if (current.interaction.canInteract) _permissionStream.add(permission);
  }

  void _onPermissionResolved(String requestId) {
    final current = state;
    if (current is! SessionDetailLoaded) return;

    final pending = current.pendingPermissions.where((item) => item.requestID != requestId).toList();

    if (isClosed) return;
    emit(current.copyWith(pendingPermissions: pending));
  }

  /// Gate the mutation seam too, including callbacks from an already-open UI.
  bool _refuseWhenInteractionBlocked({required String action}) {
    final current = state;
    if (current is SessionDetailLoaded && current.interaction.canInteract) return false;
    logw("Refused to $action while the session harness is unavailable");
    return true;
  }

  /// The launch's composer while this screen's first load builds it, so what
  /// the user sends or stages before the transcript arrives is kept for it.
  SeededComposer? get _seededComposer => switch (state) {
    SessionDetailLoading(:final seededComposer) => seededComposer,
    SessionDetailLoaded() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => null,
  };

  /// [_refuseWhenInteractionBlocked], except that the launch's composer takes
  /// input before the first load.
  bool _refuseComposerInput({required String action}) =>
      _seededComposer == null && _refuseWhenInteractionBlocked(action: action);

  bool _refuseWhenArchived({required String action}) {
    final current = state;
    if (current is! SessionDetailLoaded || !current.isArchived) return false;
    logw("Refused to $action for archived session $_sessionId");
    return true;
  }

  bool _isTypedInteraction({required String requestId}) => switch (state) {
    SessionDetailLoaded(:final pendingQuestions) => pendingQuestions.any(
      (question) => question.id == requestId && question.interactionKind != QuestionInteractionKind.question,
    ),
    SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => false,
  };

  Future<bool> replyToQuestion({
    required String requestId,
    required String sessionId,
    required List<ReplyAnswer> answers,
  }) async {
    final reportQuestionOutcome = !_isTypedInteraction(requestId: requestId);
    final reply = await _submitReply(
      requestId: requestId,
      sessionId: sessionId,
      archivedAction: "reply to a question",
      failureAction: "reply to question",
      resolve: _onQuestionResolved,
      submit: () => _sessionRepository.replyToQuestion(
        computer: computer,
        requestId: requestId,
        sessionId: sessionId,
        answers: answers,
      ),
      reportSuccess: (_) {
        if (reportQuestionOutcome) _reportProductEvent(event: const ProductAnalyticsEvent.sessionQuestionAnswered());
      },
    );
    return reply != null;
  }

  Future<bool> rejectQuestion(String requestId) async {
    if (_refuseWhenArchived(action: "reject a question")) return false;
    final reportQuestionOutcome = !_isTypedInteraction(requestId: requestId);

    // Reject against the question's owning session (which may be a child/
    // sub-agent surfaced on this root), mirroring the reply path, so the bridge
    // clears its tracker under the correct session instead of the open root.
    final current = state;
    final ownerSessionId = current is SessionDetailLoaded
        ? (current.pendingQuestions.firstWhereOrNull((q) => q.id == requestId)?.sessionID ?? _sessionId)
        : _sessionId;
    final reply = await _submitReply(
      requestId: requestId,
      sessionId: _sessionId,
      archivedAction: "reject a question",
      failureAction: "reject question",
      resolve: _onQuestionResolved,
      submit: () =>
          _sessionRepository.rejectQuestion(computer: computer, requestId: requestId, sessionId: ownerSessionId),
      reportSuccess: (_) {
        if (reportQuestionOutcome) _reportProductEvent(event: const ProductAnalyticsEvent.sessionQuestionRejected());
      },
      checkArchived: false,
    );
    return reply != null;
  }

  /// What became of the [reply], or null when it failed and the request shows
  /// again.
  Future<PermissionReplyResult?> replyToPermission({
    required String requestId,
    required String sessionId,
    required PermissionReply reply,
  }) async => (await _submitReply(
    requestId: requestId,
    sessionId: sessionId,
    archivedAction: "reply to a permission",
    failureAction: "reply to permission",
    resolve: _onPermissionResolved,
    submit: () => _permissionRepository.replyToPermission(
      computer: computer,
      requestId: requestId,
      sessionId: sessionId,
      reply: reply,
    ),
    reportSuccess: (result) {
      if (result != PermissionReplyResult.settled) return;
      _reportProductEvent(
        event: ProductAnalyticsEvent.sessionPermissionAnswered(decision: _analyticsPermissionDecision(reply: reply)),
      );
    },
  ))?.data;

  /// The bridge's answer, or null when the reply did not go through.
  Future<({T data})?> _submitReply<T>({
    required String requestId,
    required String sessionId,
    required String archivedAction,
    required String failureAction,
    required void Function(String requestId) resolve,
    required Future<ApiResponse<T>> Function() submit,
    required void Function(T data) reportSuccess,
    bool checkArchived = true,
  }) async {
    if (_refuseWhenInteractionBlocked(action: archivedAction)) return null;
    if (checkArchived && _refuseWhenArchived(action: archivedAction)) return null;
    final asked = state;
    resolve(requestId);
    final notificationCanceller = _notificationCanceller;
    if (notificationCanceller != null) {
      unawaited(notificationCanceller.cancelForSession(sessionId: sessionId));
    }
    try {
      final data = switch (await submit()) {
        SuccessResponse(:final data) => data,
        ErrorResponse(:final error) => throw error,
      };
      reportSuccess(data);
      return (data: data);
    } on Object catch (error, stackTrace) {
      loge("Failed to $failureAction $requestId", error, stackTrace);
      // A sub-agent's request belongs to the turn of the session on screen;
      // sub-agent sessions never hold points, so the failure counts here.
      unawaited(_feedbackPromptService.recordFailure(sessionId: _sessionId));
      _putBackRequest(requestId: requestId, asked: asked);
      await _loadMessages(isReload: true);
      return null;
    }
  }

  /// Shows [requestId] again as it was [asked], for a reply that failed: the
  /// reload can fail too, as it does on another computer than the chat's.
  void _putBackRequest({required String requestId, required SessionDetailState asked}) {
    final current = state;
    if (isClosed || current is! SessionDetailLoaded || asked is! SessionDetailLoaded) return;
    emit(
      current.copyWith(
        pendingQuestions: [
          ...asked.pendingQuestions.where((question) => question.id == requestId),
          ...current.pendingQuestions.where((question) => question.id != requestId),
        ],
        pendingPermissions: [
          ...asked.pendingPermissions.where((permission) => permission.requestID == requestId),
          ...current.pendingPermissions.where((permission) => permission.requestID != requestId),
        ],
      ),
    );
  }

  AnalyticsPermissionDecision _analyticsPermissionDecision({required PermissionReply reply}) => switch (reply) {
    PermissionReply.once => AnalyticsPermissionDecision.once,
    PermissionReply.always => AnalyticsPermissionDecision.always,
    PermissionReply.reject => AnalyticsPermissionDecision.reject,
  };

  // ---------------------------------------------------------------------------
  // Settings & control
  // ---------------------------------------------------------------------------

  void selectAgent(String agent) {
    if (_refuseWhenInteractionBlocked(action: "select an agent")) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;

    final agentInfo = current.availableAgents.firstWhereOrNull((a) => a.name == agent);
    if (agentInfo == null) return;
    // An agent with no declared model keeps the one already on screen, which is
    // also where a declared model the catalog no longer offers falls back to.
    final reconciled = _selection.reconcile(
      agents: current.availableAgents,
      providers: current.availableProviders,
      agentNameCandidates: [agent],
      modelCandidates: [agentInfo.model],
      retainedModel: current.selectedAgentModel,
    );

    if (isClosed) return;
    emit(
      current.copyWith(
        selectedAgent: agent,
        selectedAgentModel: reconciled.model,
      ),
    );
  }

  /// Switches to the model at the first variant it offers among: [variant]
  /// (picked together with the model), the previous model's variant, and the
  /// variant an agent declares for this model; otherwise at the model's
  /// default.
  ///
  /// Returns the selection it applied, so an open model list can show the
  /// level the switch landed on, or null when nothing changed.
  AgentModel? selectModel({required String providerID, required String modelID, required SessionVariant? variant}) {
    if (_refuseWhenInteractionBlocked(action: "select a model")) return null;
    final current = state;
    if (current is! SessionDetailLoaded) return null;

    final agentModel = _resolveAgentModel(
      agents: current.availableAgents,
      providerID: providerID,
      modelID: modelID,
    );
    final newModel = AgentModel(providerID: providerID, modelID: modelID, variant: null);
    final resolvedVariant = _selection.switchedModelVariant(
      providers: current.availableProviders,
      model: newModel,
      candidates: [variant?.id, current.selectedAgentModel?.variant, agentModel?.variant],
    );

    if (isClosed) return null;
    final selected = agentModel?.copyWith(variant: resolvedVariant);
    emit(current.copyWith(selectedAgentModel: selected));
    return selected;
  }

  /// What tapping the fast-mode control should do right now, or null before
  /// the session has loaded.
  FastModeToggleDecision? fastModeToggleDecision() {
    final current = state;
    if (current is! SessionDetailLoaded) return null;
    return _fastModeToggle.decide(
      support: current.fastModeSupport,
      fastMode: current.runsFastMode,
      hasHistory: current.messages.isNotEmpty,
      lastModelActivity: _fastModeToggle.lastModelActivity(messages: current.messages, session: current.session),
      now: _clock(),
    );
  }

  void setFastMode(bool fastMode) {
    if (_refuseWhenInteractionBlocked(action: "change fast mode")) return;
    final current = state;
    if (current is! SessionDetailLoaded) return;

    if (isClosed) return;
    emit(current.copyWith(fastMode: fastMode));
  }

  void stageCommand(CommandInfo command) => _setStagedCommand(command: command, action: "stage a command");

  void clearStagedCommand() => _setStagedCommand(command: null, action: "clear a staged command");

  void _setStagedCommand({required CommandInfo? command, required String action}) {
    if (_refuseComposerInput(action: action) || isClosed) return;
    switch (state) {
      case final SessionDetailLoaded current:
        // A side question takes no command.
        if (command != null && _override is _SideQuestionOverride) _override = null;
        emit(current.copyWith(stagedCommand: command, composerMode: _composerMode));
      case final SessionDetailLoading current:
        if (current.seededComposer case final seeded?) {
          emit(
            current.copyWith(
              seededComposer: SeededComposer(composer: seeded.composer, stagedCommand: command),
            ),
          );
        }
      case SessionDetailHarnessUnavailable() || SessionDetailFailed():
        break;
    }
  }

  /// Stops the session with the given sub-agent scope.
  ///
  /// Queue draining, the launch's follow-ups included, pauses for the request
  /// lifetime. Only exact non-mutating rejection/refusal outcomes retain local
  /// queue and stale-option state;
  /// accepted or ambiguous outcomes clear them and move every queued message
  /// not yet sent back into the composer, so a stop never loses typed words.
  Future<SessionAbortOutcome> abort({required SessionAbortSubAgentPolicy subAgents}) async {
    // A scope dialog can outlive an archive event from another surface.
    if (_refuseWhenArchived(action: "stop the session") || _refuseWhenInteractionBlocked(action: "stop the session")) {
      return const SessionAbortOutcome.failed();
    }
    _abortRequestInFlight = true;
    // Like this screen's own queue, the launch's follow-ups wait for the stop.
    _sessionLaunchService.holdFollowUps(sessionId: _sessionId);
    _feedbackPromptService.recordUserStop(sessionId: _sessionId);
    // The bridge drops its queue as the stop lands, and the queue event saying
    // so can outrun the response, so what it holds is taken now.
    final queuedAtStop = _unsentQueuedPrompts();
    final bridgeListedAtStop = _bridgeListedPromptIds;
    try {
      await _sessionAbortService.abortSession(computer: computer, sessionId: _sessionId, subAgents: subAgents);
      _returnQueuedToComposer(queuedAtStop: queuedAtStop, bridgeListedAtStop: bridgeListedAtStop, bridgeDropped: true);
      _reportProductEvent(event: const ProductAnalyticsEvent.sessionAbortSucceeded());
      return const SessionAbortOutcome.aborted();
    } on SessionAbortRejectedException catch (error) {
      _sessionLaunchService.resumeFollowUps(sessionId: _sessionId);
      _feedbackPromptService.recordUserStopRefused(sessionId: _sessionId);
      return SessionAbortOutcome.rejected(rejection: error.rejection);
    } on SessionAbortNotAcceptedException catch (error) {
      _sessionLaunchService.resumeFollowUps(sessionId: _sessionId);
      _feedbackPromptService.recordUserStopRefused(sessionId: _sessionId);
      return SessionAbortOutcome.notAccepted(refusal: error.refusal);
    } on SessionAbortDescendantFailureException catch (error) {
      // The session itself stopped; only a sub-agent did not.
      _returnQueuedToComposer(queuedAtStop: queuedAtStop, bridgeListedAtStop: bridgeListedAtStop, bridgeDropped: true);
      loge("Failed to abort session descendants", error.cause, error.causeStackTrace);
      return const SessionAbortOutcome.failed();
    } on Object catch (error, stackTrace) {
      // Response loss and partial bridge failures may follow a mutating stop.
      // The bridge may still hold its queue, whose events keep showing it; a
      // message both queued there and restored beats one lost.
      _returnQueuedToComposer(queuedAtStop: queuedAtStop, bridgeListedAtStop: bridgeListedAtStop, bridgeDropped: false);
      loge("Failed to abort session(s)", error, stackTrace);
      return const SessionAbortOutcome.failed();
    } finally {
      _abortRequestInFlight = false;
      if (_isConnected) unawaited(_drainQueuedMessages());
    }
  }

  /// What is staged here waits for a stop from the agent's page too, or it
  /// would start the stopped session again.
  void _onStopElsewhere(StopElsewhere stop) {
    if (stop.sessionId != _sessionId) return;
    _abortRequestInFlight = stop.running;
    _queuedAtStopElsewhere = stop.running ? _unsentQueuedPrompts() : const [];
    if (!stop.running && _isConnected) unawaited(_drainQueuedMessages());
  }

  /// The agent's page stopped this session, which ends here as a stop from
  /// this chat does. What waited may be off the list already, so it comes with
  /// [stopped], and its images from what this chat held before.
  void _onReturnedElsewhere(StoppedPrompts stopped) {
    if (stopped.sessionId != _sessionId) return;
    _returnQueuedToComposer(
      queuedAtStop: [
        ..._queuedAtStopElsewhere,
        for (final prompt in stopped.prompts)
          (
            promptId: prompt.id,
            draft: _draftCalculator.bridgePromptDraft(prompt: prompt),
            attachments: const <ComposerAttachment>[],
          ),
      ],
      bridgeListedAtStop: {for (final prompt in stopped.prompts) prompt.id},
      bridgeDropped: stopped.bridgeDropped,
    );
    // The stored draft got them without what this composer holds.
    unawaited(_storeDraft());
  }

  /// Ends every local send after a stop, and puts back into the composer each
  /// queued message the stop kept from being sent: those queued at [queuedAtStop]
  /// and those staged while it ran, minus any the transcript shows delivered
  /// and any send still in flight, which the bridge may yet accept.
  /// When [bridgeDropped], the bridge's listing of those messages goes too,
  /// rather than showing beside the composer until its queue event lands.
  /// [bridgeListedAtStop] are the prompts the bridge listed as the stop began.
  void _returnQueuedToComposer({
    required List<ReturnedPrompt> queuedAtStop,
    required Set<String> bridgeListedAtStop,
    required bool bridgeDropped,
  }) {
    final current = state;
    final delivered = <String>{
      if (current case SessionDetailLoaded(:final messages))
        for (final message in messages)
          if (message.info case MessageUser(:final promptId?) when message.hasRenderableUserContent) promptId,
    };
    final queuedNow = _unsentQueuedPrompts();
    // The launch's follow-ups the bridge has not accepted are this screen's to
    // return like its own staged sends, so none may send after the stop.
    // One still sending stays, as the bridge may yet accept it, unless the
    // bridge already listed it: its queue holds it then, and goes with the stop.
    final (:withdrawn, :sendingPromptIds) = _sessionLaunchService.withdrawFollowUps(sessionId: _sessionId);
    final bridgeListed = {...bridgeListedAtStop, ..._bridgeListedPromptIds};
    final stillSending = {
      for (final promptId in sendingPromptIds)
        if (!bridgeListed.contains(promptId)) promptId,
    };
    _launchFollowUpsSendingAtStop.addAll(stillSending);
    // Recorded as returned only once the list below is built, which skips
    // what earlier returns took.
    final returnedFollowUpIds = [
      for (final followUp in _unsentLaunchFollowUps)
        if (!stillSending.contains(followUp.submission.promptId)) followUp.submission.promptId,
      for (final submission in withdrawn) submission.promptId,
    ];
    // The launch forgets one returned while its send was pending, so a failure
    // arriving later leaves no copy to show or retry when the session reopens.
    for (final promptId in sendingPromptIds.difference(stillSending)) {
      _sessionLaunchService.settleFollowUp(promptId: promptId);
    }
    _unsentLaunchFollowUps = [
      for (final followUp in _unsentLaunchFollowUps)
        if (stillSending.contains(followUp.submission.promptId)) followUp,
    ];
    // This screen's own send still in flight stays the same way.
    final ownStillSending = switch (_promptQueue.active) {
      final active? when !_promptQueue.isActiveSettledElsewhere && !bridgeListed.contains(active.promptId) =>
        active.promptId,
      _ => null,
    };
    _ownSendSendingAtStop = ownStillSending;
    // A harness block during the stop may have made these rows of their own.
    final staying = _staysThroughStop;
    final unsent = _draftCalculator.uniqueReturned(
      prompts: [
        for (final prompt in [
          ...queuedAtStop,
          ...queuedNow,
          for (final submission in withdrawn) _unsentSubmission(submission: submission),
        ])
          if (!delivered.contains(prompt.promptId) &&
              !stillSending.contains(prompt.promptId) &&
              prompt.promptId != ownStillSending &&
              !staying.contains(prompt.promptId) &&
              !_returnedPromptIds.contains(prompt.promptId))
            prompt,
      ],
    );
    _returnedPromptIds
      ..addAll([for (final prompt in unsent) prompt.promptId])
      ..addAll(returnedFollowUpIds);
    _promptQueue.clear(keepActive: ownStillSending != null, keep: staying);
    _staleOptionsRecoveryAttemptedPromptIds.clear();
    final restored = unsent.any((prompt) => prompt.draft != null || prompt.attachments.isNotEmpty);
    if (restored) {
      _restoreToComposer(
        unsent: unsent,
        stagedCommand: current is SessionDetailLoaded ? current.stagedCommand : null,
      );
    }
    if (current is! SessionDetailLoaded) {
      _emitQueueUpdate();
      return;
    }
    _emitQueueUpdate(
      current.copyWith(
        // A stop ends the first message's send too.
        launchHandoff: null,
        launchFollowUps: _unsentLaunchFollowUps,
        bridgeQueuedPrompts: bridgeDropped
            ? [
                for (final prompt in current.bridgeQueuedPrompts)
                  if (!_returnedPromptIds.contains(prompt.id)) prompt,
              ]
            : current.bridgeQueuedPrompts,
        stagedCommand: restored ? null : current.stagedCommand,
        composerRestorations: _composerRestorations,
      ),
    );
  }

  /// The restored messages a stop leaves in the list instead of returning them
  /// to the composer: those that may have arrived, and those whose files are
  /// gone, as only their row says so.
  Set<String> get _staysThroughStop {
    final mayHaveArrived = {
      for (final message in _unconfirmedSent) message.submission.promptId,
    };
    return {
      for (final submission in [?_promptQueue.failed?.submission, ..._promptQueue.items])
        if (submission.missingAttachmentCount > 0 || mayHaveArrived.contains(submission.promptId)) submission.promptId,
    };
  }

  /// The restored messages that left the app and that no load has accounted
  /// for yet, oldest first.
  Iterable<RestoredSubmission> get _unconfirmedSent => _composerDraftRepository
      .readQueued(sessionId: _sessionId)
      .where(
        (message) => message.firstSentAt != null && _promptQueue.isUnconfirmed(promptId: message.submission.promptId),
      );

  /// The prompts the bridge's queue lists.
  Set<String> get _bridgeListedPromptIds => switch (state) {
    SessionDetailLoaded(:final bridgeQueuedPrompts) => {for (final prompt in bridgeQueuedPrompts) prompt.id},
    SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => const {},
  };

  /// What is queued and not yet in the transcript, oldest first: the prompts
  /// the bridge holds, then this screen's sends it has not listed yet, the
  /// launch's follow-ups it has not accepted, the one sending, the failed one
  /// and those still staged. A dispatched prompt counts
  /// too: until the harness echoes it, as Claude steering the stop interrupts
  /// before the CLI reads it, nothing says it will ever reach the transcript.
  /// A prompt the bridge sent to send one session into another is the
  /// bridge's own, never the user's draft, so it is left out, as is what
  /// [_staysThroughStop].
  List<ReturnedPrompt> _unsentQueuedPrompts() {
    final bridgePrompts = switch (state) {
      SessionDetailLoaded(:final bridgeQueuedPrompts) => bridgeQueuedPrompts,
      SessionDetailLoading() ||
      SessionDetailHarnessUnavailable() ||
      SessionDetailFailed() => const <QueuedSessionPrompt>[],
    };
    final bridgeAttachments = _promptQueue.bridgePromptAttachments;
    final staying = _staysThroughStop;
    return [
      for (final prompt in bridgePrompts)
        if (prompt.handoff == null)
          (
            promptId: prompt.id,
            draft: _draftCalculator.bridgePromptDraft(prompt: prompt),
            attachments: bridgeAttachments[prompt.id] ?? const <ComposerAttachment>[],
          ),
      for (final submission in [
        for (final entry in _promptQueue.awaitingBridge) entry.submission,
        // Typed before the session existed, so ahead of all sent from here.
        for (final followUp in _unsentLaunchFollowUps) followUp.submission,
        if (!_promptQueue.isActiveSettledElsewhere) ?_promptQueue.active,
        ?_promptQueue.failed?.submission,
        ..._promptQueue.items,
      ])
        if (!staying.contains(submission.promptId)) _unsentSubmission(submission: submission),
    ];
  }

  static ReturnedPrompt _unsentSubmission({required QueuedSessionSubmission submission}) => (
    promptId: submission.promptId,
    draft: _draftCalculator.submissionDraft(submission: submission),
    attachments: submission.attachments,
  );

  /// Puts [unsent] into the composer ahead of what it holds, each after a
  /// blank line, but after what an earlier return put there, so all returned
  /// stays oldest first; their images go after its own and earlier returns'.
  /// A [stagedCommand] becomes its literal text, as the restored words would
  /// otherwise be its arguments, even when [unsent] brings only images.
  void _restoreToComposer({required List<ReturnedPrompt> unsent, required CommandInfo? stagedCommand}) {
    final restored = [for (final prompt in unsent) ?prompt.draft];
    // The composer holds an edit, so they join what it held before, which
    // comes back when the edit ends.
    if (_edit case final edit?) {
      final held = edit.held;
      final restoration = switch (held.command) {
        null => _draftCalculator.restoreParagraphs(
          held: held.draft,
          restoredPrefix: held.restoredPrefix,
          restored: restored,
        ),
        CommandInfo(:final name) => _draftCalculator.restoreParagraphsUnderCommand(
          command: name,
          args: held.draft,
          restoredPrefix: held.restoredPrefix,
          restored: restored,
        ),
      };
      _override = edit.withHeld(
        held: (
          draft: restoration.draft,
          restoredPrefix: restoration.restoredPrefix,
          attachments: [...held.attachments, for (final prompt in unsent) ...prompt.attachments],
          command: null,
        ),
      );
      unawaited(_storeDraft());
      return;
    }
    final restoration = switch (stagedCommand) {
      null => _draftCalculator.restoreParagraphs(
        held: _composerDraft,
        restoredPrefix: _restoredDraftPrefix,
        restored: restored,
      ),
      CommandInfo(:final name) => _draftCalculator.restoreParagraphsUnderCommand(
        command: name,
        args: _composerDraft,
        restoredPrefix: _restoredDraftPrefix,
        restored: restored,
      ),
    };
    saveComposerDraft(draft: restoration.draft);
    _restoredDraftPrefix = restoration.restoredPrefix;
    // The composer stages these up to its budget and stops at the first that
    // does not fit, so its own images, which fit before the stop, go first.
    // An earlier return the composer has not staged yet already holds them,
    // and its messages' images, which its own report would not.
    _restoredAttachments = [..._heldAttachments, for (final prompt in unsent) ...prompt.attachments];
    _restoredSelection = null;
    _composerRestorations++;
  }

  _SnapshotDerivation _deriveSnapshot(SessionDetailSnapshot snapshot) {
    final providers = snapshot.providerData?.items ?? <ProviderInfo>[];
    _rememberModelNames(providers: providers);
    final children = [...snapshot.childSessions];
    _sortChildrenByUpdatedDesc(children);
    final childIds = children.map((child) => child.id).toSet();
    return (
      children: children,
      childStatuses: Map.fromEntries(
        (snapshot.statuses ?? const {}).entries.where((entry) => childIds.contains(entry.key)),
      ),
      agents: _selection.selectableAgents(agents: snapshot.agents),
      providers: providers,
    );
  }

  /// The model the latest agent-authored assistant/error message of [messages]
  /// ran on, resolved against the [agents] catalog in effect.
  AgentModel? _assistantAgentModel({required List<MessageWithParts> messages, required List<AgentInfo> agents}) {
    final reply = messages.latestAgentReply;
    return _resolveAgentModel(agents: agents, providerID: reply?.providerID, modelID: reply?.modelID);
  }

  /// The model the session itself names: the selection the bridge recorded
  /// for it, otherwise the one its transcript last ran on. Null for a session
  /// with no model of its own yet.
  AgentModel? _sessionModel({
    required SessionPromptDefaults? promptDefaults,
    required AgentModel? assistantAgentModel,
  }) => promptDefaults?.model ?? assistantAgentModel;

  /// Whether a catalog refresh keeps [model] although [providers] do not offer
  /// it: only the session's own model, which only the user replaces. Any other
  /// selection the catalog does not offer is corrected as usual.
  bool _keepsUnofferedSessionModel({
    required SessionDetailLoaded state,
    required AgentModel? model,
    required List<ProviderInfo> providers,
  }) {
    final own = _sessionModel(promptDefaults: state.promptDefaults, assistantAgentModel: state.assistantAgentModel);
    return model != null &&
        own != null &&
        own.providerID == model.providerID &&
        own.modelID == model.modelID &&
        !_selection.isModelAvailable(providers: providers, model: model);
  }

  SessionDetailLoaded _buildLoadedState({
    required SessionDetailSnapshot snapshot,
    required Session session,
    required int parkEpochAtFetch,
    required SessionInteractionState interaction,
    required int previousSideChatCount,
  }) {
    // The load replaces the loading state, keeping what was sent or staged
    // meanwhile: the launch bubble with its follow-up ids, and the command.
    final loading = state;
    final bridgeQueuedPrompts = snapshot.bridgeQueuedPrompts ?? const <QueuedSessionPrompt>[];
    _reconcileStagedWithSnapshot(
      snapshot: snapshot,
      bridgeQueuedPrompts: bridgeQueuedPrompts,
      parkEpochAtFetch: parkEpochAtFetch,
    );
    final derived = _deriveSnapshot(snapshot);
    final childSessions = derived.children;
    final agents = derived.agents;
    final providers = derived.providers;

    final assistantAgentModel = _assistantAgentModel(messages: snapshot.messages, agents: agents);
    // The session's own model is retained rather than validated: a session
    // must not silently resume on a different model because the harness's
    // catalog does not list what it ran on. Its recorded selection leads, as
    // it carries the effort the transcript does not.
    final reconciled = _selection.reconcile(
      agents: agents,
      providers: providers,
      agentNameCandidates: [snapshot.promptDefaults?.agent],
      modelCandidates: [snapshot.promptDefaults?.model],
      retainedModel: _sessionModel(promptDefaults: snapshot.promptDefaults, assistantAgentModel: assistantAgentModel),
    );

    final initialSessionStatus = _snapshotSessionStatus(snapshot: snapshot);
    final queue = _queueView(bridgePrompts: bridgeQueuedPrompts);

    _transcriptGeneration++;
    return SessionDetailLoaded(
      isUpdatingAutoContinuation: _autoContinuationUpdateInFlight,
      interaction: interaction,
      messages: snapshot.messages,
      olderMessagesCursor: snapshot.olderMessagesCursor,
      userMessagesBeforeOldest: snapshot.userMessagesBefore,
      promptBeforeOldest: snapshot.promptBefore,
      promptIndex: null,
      streamingText: const {},
      sessionStatus: initialSessionStatus,
      pendingQuestions: _mapPendingQuestions(snapshot.pendingQuestions),
      pendingPermissions: _mapPendingPermissions(snapshot.pendingPermissions),
      editsAutoAccepted: snapshot.editsAutoAccepted,
      bridgeQueuedPrompts: bridgeQueuedPrompts,
      removingBridgePromptIds: _removingBridgePromptIds,
      bridgePromptAttachments: queue.bridgePromptAttachments,
      sessionTitle: snapshot.canonicalSessionTitle,
      session: session,
      pluginId: snapshot.pluginId,
      supportsPromptAttachments: snapshot.supportsPromptAttachments,
      supportsFileUploads: snapshot.supportsFileUploads,
      offersSessionMcp: snapshot.offersSessionMcp,
      namesCommandInvocations: snapshot.namesCommandInvocations,
      supportsRewind: snapshot.supportsRewind,
      sideQuestions: snapshot.sideQuestions,
      assistantAgentModel: assistantAgentModel,
      children: childSessions,
      childStatuses: derived.childStatuses,
      isRootSession: snapshot.isRootSession,
      isArchived: snapshot.isArchived,
      // A reload keeps the count until it is counted again, so the notice's
      // link doesn't fold away and back.
      archivedSideChatCount: snapshot.isArchived ? previousSideChatCount : 0,
      cannotContinueMessage: snapshot.cannotContinueMessage,
      queuedMessages: queue.queuedMessages,
      awaitingBridgeSubmissions: queue.awaitingBridgeSubmissions,
      localSend: queue.localSend,
      launchFollowUps: _unsentLaunchFollowUps,
      availableAgents: agents,
      availableProviders: providers,
      availableCommands: snapshot.commands,
      selectedAgent: reconciled.agentName ?? _fallbackAgentName,
      selectedAgentModel: reconciled.model,
      promptDefaults: snapshot.promptDefaults,
      fastMode: snapshot.promptDefaults?.fastMode ?? false,
      stagedCommand: loading is SessionDetailLoading ? loading.seededComposer?.stagedCommand : null,
      composerRestorations: _composerRestorations,
      composerMode: _composerMode,
      isRefreshing: false,
      bridgeYolo: _bridgeSettingsService.yoloSettings.value,
      mainAgentRunning: _mainAgentRunning,
      backgroundCommands: _backgroundCommands,
      isUpdatingApproval: _approvalUpdateInFlight,
      launchHandoff: loading.pendingLaunchHandoff,
      // [emit] fills in both.
      account: null,
      computerAccountEmail: null,
    );
  }

  List<SesoriQuestionAsked> _mapPendingQuestions(List<PendingQuestion> pendingQuestions) {
    // The bridge already returns the questions to surface on this session (its
    // own plus any descendant/sub-agent session whose root is this session), so
    // map all of them through.
    return pendingQuestions
        .map(
          (q) => SesoriQuestionAsked(
            interactionKind: q.interactionKind,
            id: q.id,
            sessionID: q.sessionID,
            displaySessionId: q.displaySessionId,
            questions: q.questions,
          ),
        )
        .toList();
  }

  List<SesoriPermissionAsked> _mapPendingPermissions(List<PendingPermission> pendingPermissions) {
    // The bridge already returns the permissions to surface on this session (its
    // own plus any descendant/sub-agent session whose root is this session), so
    // map all of them through.
    return pendingPermissions
        .map(
          (p) => SesoriPermissionAsked(
            requestID: p.id,
            sessionID: p.sessionID,
            displaySessionId: p.displaySessionId,
            tool: p.tool,
            description: p.description,
            allowAlways: p.allowAlways,
          ),
        )
        .toList();
  }

  static void _sortChildrenByUpdatedDesc(List<Session> children) {
    children.sort((a, b) => (b.time?.updated ?? 0).compareTo(a.time?.updated ?? 0));
  }

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  @override
  Future<void> close() {
    final edit = _edit;
    _composerDraftRepository.keepIfSessionEnded(
      sessionId: _sessionId,
      // An edit's words are not saved as they are typed.
      draft: edit == null
          ? null
          : _draftCalculator.joinParagraphs(
              drafts: [for (final message in _keptInDraft.values) ?message.draft, edit.held.draft, _composerDraft],
            ),
      attachments: [...?edit?.held.attachments, ..._heldAttachments, ..._launchAttachments],
    );
    _composerDraftRepository.forgetUnsentFiles(chatKey: _unsentFilesKey);
    _sessionViewingService.clearViewingSession(_sessionId);
    _pendingSessionEvents.clear();
    _pendingGlobalEvents.clear();
    _deferredPartEvents.clear();
    _subscriptions.dispose();
    _eventRefreshCooldown?.cancel();
    _streamingBuffer.dispose();
    _questionStream.close();
    _permissionStream.close();
    _noticeStream.close();
    _promptSentStream.close();
    return super.close();
  }
}

/// How long a stop for an edit may take to leave the session idle.
const Duration _editStopTimeout = Duration(seconds: 15);

/// What the composer held when an edit began.
/// What the composer held before an edit. [restoredPrefix] is what earlier
/// returns put ahead of the draft, so later ones still go after them.
typedef _HeldComposer = ({
  ComposerDraft draft,
  String restoredPrefix,
  List<ComposerAttachment> attachments,
  CommandInfo? command,
});

/// What the composer's Send does instead of adding a prompt.
sealed class const _ComposerOverride();

/// Send asks the composer's text as a side question.
final class const _SideQuestionOverride() extends _ComposerOverride;

/// An edit of an earlier message the composer holds.
final class const _MessageEdit({
  required final String messageId,

  /// The edit's prompt id, so a retry after a lost answer cannot rewind twice.
  required final String promptId,
  required final SessionEditPhase phase,

  /// How many of the message's attachments could not be brought back.
  required final int leftOutCount,

  /// What went out under [promptId] without an answer, if anything: only
  /// that same payload may go out under it again.
  required final _EditPayload? unconfirmed,
  required final _HeldComposer held,
}) extends _ComposerOverride {
  _MessageEdit withPhase({required SessionEditPhase phase}) => _MessageEdit(
    messageId: messageId,
    promptId: promptId,
    phase: phase,
    leftOutCount: leftOutCount,
    unconfirmed: unconfirmed,
    held: held,
  );

  _MessageEdit withHeld({required _HeldComposer held}) => _MessageEdit(
    messageId: messageId,
    promptId: promptId,
    phase: phase,
    leftOutCount: leftOutCount,
    unconfirmed: unconfirmed,
    held: held,
  );

  _MessageEdit withAttempt({required String promptId, required _EditPayload? unconfirmed}) => _MessageEdit(
    messageId: messageId,
    promptId: promptId,
    phase: phase,
    leftOutCount: leftOutCount,
    unconfirmed: unconfirmed,
    held: held,
  );
}

typedef _EditPayload = ({String text, List<ComposerAttachment> attachments});

typedef _QueueView = ({
  Map<String, List<ComposerAttachment>> bridgePromptAttachments,
  List<QueuedSessionSubmission> queuedMessages,
  List<AwaitingBridgeSubmission> awaitingBridgeSubmissions,
  LocalSendPhase localSend,
});

typedef _SnapshotDerivation = ({
  List<Session> children,
  Map<String, SessionStatus> childStatuses,
  List<AgentInfo> agents,
  List<ProviderInfo> providers,
});
