import "dart:async";
import "dart:math" as math;

import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../../utils/markdown_plain_text.dart";
import "../../../widgets/composer_or_notice.dart";
import "../session_detail_opening_scope.dart";
import "../session_detail_presentation_scope.dart";
import "edit_message_dialogs.dart";
import "handoff_session_link.dart";
import "message_window_transcript.dart";
import "sent_bubble_landing.dart";
import "session_auto_continuation_notice.dart";
import "session_composer_extent.dart";
import "session_detail_message_list.dart";
import "session_detail_scaffold_sections.dart";
import "session_edits_auto_accepted_line.dart";
import "transcript_jump_notifier.dart";
import "transcript_laid_out_list_view.dart";
import "transcript_motion.dart";

typedef SessionDetailBottomControlsBuilder = Widget Function({
  required BuildContext context,
  required String projectId,
  required String sessionId,
  required SessionComposerSource source,
});

/// What the session composer is built from.
sealed class const SessionComposerSource();

/// The loaded session.
final class const LoadedSessionComposerSource({required final SessionDetailLoaded state}) extends SessionComposerSource;

/// The composer the session's launch handed over, while the first load runs:
/// it shows the options the launch committed and holds what was unsent.
final class const LaunchSessionComposerSource({
  required final SessionLaunchComposer composer,
  required final CommandInfo? stagedCommand,
}) extends SessionComposerSource;

/// The widths of the two centred columns a pointer surface reads a session in.
/// They are separate design constants rather than one number: body text carries
/// a longer measure comfortably, while a text field and its pill row look
/// stretched well before it does. Both are always known together, so the pair
/// travels as one value.
final class const SessionDetailColumnWidths({
  /// Caps the transcript's reading column.
  required final double transcript,

  /// Caps the floating bottom controls — the needs-you cards, the composer and
  /// its pills.
  required final double composer,
});

/// The pending-request sheet open over the session. Its card steps aside while
/// the sheet rises, so the transcript has already settled when the sheet
/// closes.
enum OpenRequestSheet() {
  question,
  permission,
}

class SessionDetailLoadedView extends StatelessWidget {
  final String? projectId;
  final String sessionId;
  final SessionDetailLoaded state;
  final bool readOnly;
  final Widget? bottomControls;

  /// Centres the transcript and the bottom controls in their own columns; null
  /// lets both span the pane, as the phone does.
  final SessionDetailColumnWidths? columnWidths;
  final VoidCallback onShowPendingQuestions;
  final VoidCallback onShowPendingPermissions;

  /// The request sheet open over this page, if any.
  final OpenRequestSheet? openRequestSheet;

  /// Forwarded to the transcript: see [SessionDetailMessageList.currentPromptId],
  /// [SessionDetailMessageList.jumpNotifier] and [SessionDetailMessageList.onPinchIn].
  final ValueNotifier<String?> currentPromptId;
  final TranscriptJumpNotifier jumpNotifier;
  final void Function({required Offset focalPoint}) onPinchIn;

  /// The old part of the chat shown in place of the live transcript, if any.
  final MessageWindow? window;

  const new readOnly({
    super.key,
    required this.projectId,
    required this.sessionId,
    required this.state,
    required this.onShowPendingQuestions,
    required this.onShowPendingPermissions,
    required this.openRequestSheet,
    required this.bottomControls,
    required this.columnWidths,
    required this.currentPromptId,
    required this.jumpNotifier,
    required this.onPinchIn,
    required this.window,
  }) : readOnly = true;

  const new interactive({
    super.key,
    required this.projectId,
    required this.sessionId,
    required this.state,
    required this.onShowPendingQuestions,
    required this.onShowPendingPermissions,
    required this.openRequestSheet,
    required this.bottomControls,
    required this.columnWidths,
    required this.currentPromptId,
    required this.jumpNotifier,
    required this.onPinchIn,
    required this.window,
  }) : readOnly = false;

  @override
  Widget build(BuildContext context) {
    final columnWidths = this.columnWidths;
    if (columnWidths == null) return _buildContent(context: context, transcriptInset: 0, composerInset: 0);
    return LayoutBuilder(
      builder: (context, constraints) => _buildContent(
        context: context,
        transcriptInset: math.max(0, (constraints.maxWidth - columnWidths.transcript) / 2),
        composerInset: math.max(0, (constraints.maxWidth - columnWidths.composer) / 2),
      ),
    );
  }

  Widget _buildContent({
    required BuildContext context,
    required double transcriptInset,
    required double composerInset,
  }) {
    final loc = context.loc;
    // Sesori's chat presents its opening in place of both.
    final opening = SessionDetailOpeningScope.maybeOf(context);
    final showEmptyState =
        !_isBusy(state: state) &&
        !state.hasRenderableMessages &&
        state.retryErrorMessage == null &&
        state.olderMessagesCursor == null &&
        !state.isLoadingOlderMessages &&
        state.localSend is LocalSendIdle &&
        state.queuedMessages.isEmpty &&
        state.awaitingBridgeSubmissions.isEmpty &&
        state.launchFollowUps.isEmpty &&
        state.bridgeQueuedPrompts.isEmpty &&
        state.launchHandoff == null;
    final questionCount = state.pendingQuestions.fold<int>(0, (sum, q) => sum + q.questions.length);
    final hasTypedRequest = state.pendingQuestions.any((q) => q.interactionKind != QuestionInteractionKind.question);
    // An archived session's requests can never be answered.
    final canAnswer = !readOnly && !state.isArchived && state.interaction.canInteract;
    final showsQuestionCard = canAnswer && openRequestSheet != OpenRequestSheet.question;
    final needsYou = [
      if (state.pendingQuestions.firstOrNull?.questions.firstOrNull case final question? when showsQuestionCard)
        SessionDetailNeedsYouCard(
          key: const ValueKey("needs-you-question"),
          icon: TablerRegular.help,
          label: hasTypedRequest
              ? (state.pendingQuestions.length == 1
                    ? loc.pendingRequestBannerSingle
                    : loc.pendingRequestBannerMultiple(state.pendingQuestions.length))
              : (questionCount == 1 ? loc.questionBannerSingle : loc.questionBannerMultiple(questionCount)),
          request: needsYouRequestLine(text: question.question),
          action: hasTypedRequest ? loc.needsYouReview : loc.needsYouAnswer,
          leads: true,
          onPressed: onShowPendingQuestions,
        ),
      if (state.pendingPermissions.firstOrNull case final permission?
          when canAnswer && openRequestSheet != OpenRequestSheet.permission)
        SessionDetailNeedsYouCard(
          key: const ValueKey("needs-you-permission"),
          icon: TablerRegular.shield,
          label: state.pendingPermissions.length == 1
              ? loc.permissionBannerSingle
              : loc.permissionBannerMultiple(state.pendingPermissions.length),
          request: needsYouRequestLine(text: permission.description),
          action: loc.needsYouReview,
          leads: !showsQuestionCard || state.pendingQuestions.firstOrNull?.questions.firstOrNull == null,
          onPressed: onShowPendingPermissions,
        ),
    ];
    final hasBottomControls = needsYou.isNotEmpty || bottomControls != null;

    // The scaffold lets this view fill the full height behind the transparent
    // bar (reserveBarSpace: false), so the message list scrolls behind it like
    // every other screen. The chat's content inset — and the pinned refresh
    // indicator and archived notice — come from PregoTopBarInsetBuilder so
    // they clear the bar at rest and ride the top-nav connection banner's height
    // animation frame-by-frame.
    //
    // Built once per state, so the controls growing or folding moves the
    // transcript through its inset alone, without rebuilding its rows.
    final content = Stack(
      children: [
        Column(
          children: [
            Expanded(
              child: _presentTranscript(
                opening: opening,
                transcript: showEmptyState
                    ? Center(child: Text(loc.sessionDetailEmpty))
                    : PregoTopBarInsetBuilder(
                        builder: (context, topInset, _) => _TranscriptHeldWhileRequestSettles(
                          state: state,
                          builder: (state) => MessageWindowSwitcher(
                            window: window,
                            live: _buildTranscript(
                              context: context,
                              state: state,
                              topInset: topInset,
                              transcriptInset: transcriptInset,
                            ),
                            windowBuilder: ({required window, required handle}) => _buildWindowTranscript(
                              context: context,
                              state: state,
                              window: window,
                              handle: handle,
                              topInset: topInset,
                              transcriptInset: transcriptInset,
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ],
        ),
        // The refresh indicator and archived notice pin just below the
        // transparent bar, floating over the chat that scrolls behind them —
        // rather than pushing the chat down out of the behind-bar region. The
        // cluster itself is inset-independent, so it rides through as `child`
        // and only the Positioned offset follows the banner animation.
        PregoTopBarInsetBuilder(
          builder: (context, topInset, child) => Positioned(
            top: topInset,
            left: 0,
            right: 0,
            child: child ?? const SizedBox.shrink(),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (state.isRefreshing) const LinearProgressIndicator(),
              // Archiving is permanent, so this session is audit-only: say so
              // where the composer used to be. An archive from another device
              // fades it in with the composer's change below.
              AnimatedSwitcher(
                duration: context.isReducedMotion ? Duration.zero : transcriptMotionDuration,
                switchInCurve: transcriptMotionCurve,
                switchOutCurve: transcriptMotionReverseCurve,
                child: state.isArchived
                    ? SessionDetailArchivedNotice(
                        sideChatCount: state.archivedSideChatCount,
                        onOpenSideChats: switch ((
                          SessionDetailPresentationScope.of(context).openSideChat,
                          state.pluginId,
                        )) {
                          (final openSideChat?, final pluginId?) => () => openSideChat(
                            context: context,
                            sessionId: state.session.id,
                            pluginId: pluginId,
                            availability: state.sideQuestions,
                            isArchived: true,
                            initialQuestion: null,
                          ),
                          _ => null,
                        },
                      )
                    : const SizedBox.shrink(),
              ),
              // The harness can no longer restore this session; its stored
              // history stays readable beneath this floating layer, which
              // fades rather than moving the transcript.
              AnimatedSwitcher(
                duration: context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 200),
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: switch (state.cannotContinueMessage) {
                  final message? => SessionDetailCannotContinueNotice(message: message),
                  null => const SizedBox.shrink(),
                },
              ),
            ],
          ),
        ),
      ],
    );
    return PregoFloatingBottomControlsLayout(
      contentBuilder: (context, bottomControlsHeight) => TranscriptBottomInset(
        inset: bottomControlsHeight,
        // A read-only page's controls only say what it ran with, so a surface
        // floating over the page may cover them.
        child: SessionComposerExtentReport(extent: readOnly ? 0 : bottomControlsHeight, child: content),
      ),
      // Floating bottom controls: the needs-you cards docked above the
      // background-tasks bar and composer. Queued submissions are regular
      // rows in the transcript above them. The transcript runs on to the
      // bottom of the screen behind them and shows between them: each has its
      // own halo and nothing spans the page. A product decision, see
      // docs/regression/session-turns.md.
      controls: hasBottomControls
          ? _BottomEdgeFade(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: composerInset),
                child: PregoPageHaloLayer(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Each card grows into its room and folds away as it last
                      // looked, so the transcript above glides rather than snaps.
                      // A card folds away while its sheet rises, so nothing moves
                      // when the sheet closes.
                      TranscriptPresenceColumn(risesFromBottom: true, children: needsYou),
                      if (!readOnly && !state.isArchived)
                        SessionAutoContinuationNotice(
                          view: state.session.autoContinuation,
                          updating: state.isUpdatingAutoContinuation,
                          canInteract: state.interaction.canInteract,
                          onEnabledChanged: (enabled) =>
                              unawaited(context.read<SessionDetailCubit>().setAutoContinuation(enabled: enabled)),
                        ),
                      // Fades in after Always on an edit and out on Turn off;
                      // the composer below never moves.
                      TranscriptPresenceColumn(
                        risesFromBottom: true,
                        children: [
                          if (!readOnly && !state.isArchived && state.editsAutoAccepted)
                            SessionEditsAutoAcceptedLine(
                              key: const ValueKey("edits-auto-accepted"),
                              onTurnOff: state.interaction.canInteract
                                  ? () => unawaited(context.read<SessionDetailCubit>().stopAcceptingEdits())
                                  : null,
                            ),
                        ],
                      ),
                      if (bottomControls case final controls?)
                        SentBubbleRowReach(
                          reach: composerInset - transcriptInset,
                          // An archive from another device turns this page
                          // read-only: the composer cross-fades into what the
                          // session ran with as the cards above fold, so the
                          // transcript glides down once.
                          child: CrossFadeRoomSwitcher(
                            alignment: Alignment.bottomCenter,
                            child: KeyedSubtree(
                              key: ValueKey(readOnly),
                              child: switch (opening) {
                                final opening? => opening.composerBuilder(state: state, composer: controls),
                                null => controls,
                              },
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            )
          : null,
    );
  }

  Widget _presentTranscript({required SessionDetailOpeningScope? opening, required Widget transcript}) =>
      switch (opening) {
        final opening? => opening.transcriptBuilder(state: state, transcript: transcript),
        null => transcript,
      };

  Widget _buildTranscript({
    required BuildContext context,
    required SessionDetailLoaded state,
    required double topInset,
    required double transcriptInset,
  }) {
    // A lost response may already have reached the bridge, so only an
    // authoritative rejection can be removed.
    final canRemoveFailedSend =
        !readOnly &&
        switch (state.localSend) {
          // The bridge may still list one a blocked harness had accepted.
          LocalSendFailed(failure: NotFoundPromptSend(accepted: true)) => state.interaction.canInteract,
          LocalSendFailed(:final failure) => failure.provesNotRun,
          LocalSendIdle() || LocalSendSending() => false,
        };
    return SessionDetailMessageList(
      projectId: projectId,
      messages: state.messages,
      localSend: state.localSend,
      queuedMessages: state.queuedMessages,
      lockedPromptIds: state.lockedPromptIds,
      harnessName: state.interaction.harnessDisplayName,
      launchHandoff: state.launchHandoff,
      launchStartedAt: context.read<SessionDetailCubit>().launchStartedAt,
      onRetryFailedSend: readOnly || !state.interaction.canInteract
          ? null
          : context.read<SessionDetailCubit>().retryFailedSend,
      onRemoveFailedSend: canRemoveFailedSend ? context.read<SessionDetailCubit>().removeFailedSend : null,
      launchFollowUps: state.launchFollowUps,
      promptTurnShapes: state.promptTurnShapes,
      onRetryLaunchFollowUp: readOnly || !state.interaction.canInteract
          ? null
          : context.read<SessionDetailCubit>().retryLaunchFollowUp,
      onRemoveLaunchFollowUp: readOnly ? null : context.read<SessionDetailCubit>().removeLaunchFollowUp,
      bridgeQueuedPrompts: state.bridgeQueuedPrompts,
      removingBridgePromptIds: state.removingBridgePromptIds,
      bridgePromptAttachments: state.bridgePromptAttachments,
      awaitingBridgeSubmissions: state.awaitingBridgeSubmissions,
      onCancelBridgeQueuedPrompt: readOnly || !state.interaction.canInteract
          ? null
          : (promptId) => unawaited(
              context.read<SessionDetailCubit>().cancelBridgeQueuedPrompt(promptId: promptId),
            ),
      onRetryBridgeQueuedPrompt: readOnly || !state.interaction.canInteract
          ? null
          : (promptId) => unawaited(
              context.read<SessionDetailCubit>().retryBridgeQueuedPrompt(promptId: promptId),
            ),
      isLoadingOlderMessages: state.isLoadingOlderMessages,
      isRefreshing: state.isRefreshing,
      currentPromptId: currentPromptId,
      jumpNotifier: jumpNotifier,
      onPinchIn: onPinchIn,
      onEditMessage: readOnly || !state.interaction.canInteract || !state.editsMessages
          ? null
          : ({required message, required refusal}) => unawaited(switch (refusal) {
              null => context.read<SessionDetailCubit>().editMessage(message: message),
              final refusal => showEditUnavailableDialog(context: context, refusal: refusal),
            }),
      forkedFrom: state.session.forkedFrom,
      onOpenForkOrigin: ({required sessionId, required sessionTitle}) =>
          unawaited(openForkOrigin(context: context, sessionId: sessionId)),
      editingMessageId: switch (state.composerMode) {
        SessionComposerEditing(:final messageId) => messageId,
        SessionComposerNormal() || SessionComposerSideQuestion() => null,
      },
      streamingText: state.streamingText,
      children: state.children,
      childStatuses: state.childStatuses,
      isBusy: _isBusy(state: state),
      mainAgentRunning: state.mainAgentRunning,
      backgroundCommands: state.backgroundCommands,
      stoppingBackgroundCommandIds: state.stoppingBackgroundCommandIds,
      onStopBackgroundCommands: readOnly
          ? null
          : ({required commandIds}) =>
                unawaited(context.read<SessionDetailCubit>().stopBackgroundCommands(commandIds: commandIds)),
      interruptedTurn: state.interruptedTurn,
      failedTurn: state.failedTurn,
      onContinueTurn: readOnly || !state.interaction.canInteract
          ? null
          : context.read<SessionDetailCubit>().continueTurn,
      // Null once the start of the transcript is loaded,
      // so the list stops asking for more.
      onLoadOlderMessages: state.olderMessagesCursor == null
          ? null
          : context.read<SessionDetailCubit>().loadOlderMessages,
      promptBefore: state.promptBeforeOldest,
      promptIndex: state.promptIndex,
      onLoadThrough: context.read<SessionDetailCubit>().loadMessagesThrough,
      onCancelQueuedMessage: readOnly ? null : context.read<SessionDetailCubit>().cancelQueuedMessage,
      // Without a composer there is nowhere to move it.
      onEditUnsentMessage: readOnly || !state.interaction.canInteract
          ? null
          : ({required promptId}) =>
                unawaited(context.read<SessionDetailCubit>().editUnsentMessage(promptId: promptId)),
      retryErrorMessage: state.retryErrorMessage,
      // Pad the oldest-message edge clear of the bar it scrolls
      // behind; the list pads the newest-message edge clear of
      // the floating bottom controls by the TranscriptBottomInset
      // above it. Content in between scrolls up behind the bar's
      // fade and the composer's fade.
      topInset: topInset,
      horizontalInset: transcriptInset,
    );
  }

  /// An old part of the chat, read-only: nothing in it is on its way, and
  /// whatever the live transcript offers to send, edit or continue stays there.
  Widget _buildWindowTranscript({
    required BuildContext context,
    required SessionDetailLoaded state,
    required MessageWindow window,
    required MessageWindowHandle handle,
    required double topInset,
    required double transcriptInset,
  }) => SessionDetailMessageList(
    projectId: projectId,
    messages: window.loaded.messages,
    localSend: const LocalSendIdle(),
    queuedMessages: const [],
    lockedPromptIds: const {},
    harnessName: state.interaction.harnessDisplayName,
    launchHandoff: null,
    launchStartedAt: null,
    onRetryFailedSend: null,
    onRemoveFailedSend: null,
    launchFollowUps: const [],
    promptTurnShapes: window.loaded.promptTurnShapes,
    onRetryLaunchFollowUp: null,
    onRemoveLaunchFollowUp: null,
    bridgeQueuedPrompts: const [],
    bridgePromptAttachments: const {},
    onRetryBridgeQueuedPrompt: null,
    removingBridgePromptIds: const {},
    streamingText: const {},
    children: state.children,
    childStatuses: state.childStatuses,
    isBusy: false,
    mainAgentRunning: false,
    backgroundCommands: const [],
    stoppingBackgroundCommandIds: const {},
    onStopBackgroundCommands: null,
    interruptedTurn: const InterruptedTurnView.absent(),
    failedTurn: const FailedTurnView.absent(),
    onContinueTurn: null,
    onLoadOlderMessages: window.loaded.olderCursor == null ? null : window.onLoadOlder,
    promptBefore: window.loaded.promptBefore,
    promptIndex: null,
    onLoadThrough: window.onLoadThrough,
    onCancelQueuedMessage: null,
    onEditUnsentMessage: null,
    isLoadingOlderMessages: window.loaded.isLoadingOlder,
    isRefreshing: false,
    currentPromptId: handle.currentPromptId,
    jumpNotifier: handle.jumpNotifier,
    onPinchIn: onPinchIn,
    onEditMessage: null,
    forkedFrom: state.session.forkedFrom,
    onOpenForkOrigin: ({required sessionId, required sessionTitle}) =>
        unawaited(openForkOrigin(context: context, sessionId: sessionId)),
    editingMessageId: null,
    topInset: topInset,
    horizontalInset: transcriptInset,
    window: (onLoadNewer: window.loaded.newerCursor == null ? null : window.onLoadNewer, onLeave: window.onLeave),
  );
}

/// A session waiting on the user is not working; its card says so.
bool _isBusy({required SessionDetailLoaded state}) =>
    hasActiveWork(sessionStatus: state.shownSessionStatus, childStatuses: state.childStatuses) &&
    state.pendingQuestions.isEmpty &&
    state.pendingPermissions.isEmpty;

/// Builds the transcript from [state], except that for the moment after a
/// pending request goes away it keeps showing what it showed. That moment is
/// the request's card folding away, or its sheet leaving, so the transcript's
/// own changes, such as an interrupted turn folding its steps, follow that
/// motion instead of stacking onto it. Then everything that arrived applies.
class const _TranscriptHeldWhileRequestSettles({
  required final SessionDetailLoaded state,
  required final Widget Function(SessionDetailLoaded state) builder,
}) extends StatefulWidget {
  @override
  State<_TranscriptHeldWhileRequestSettles> createState() => _TranscriptHeldWhileRequestSettlesState();
}

class _TranscriptHeldWhileRequestSettlesState() extends State<_TranscriptHeldWhileRequestSettles> {
  late SessionDetailLoaded _shown = widget.state;
  Timer? _settling;

  static int _requestCount(SessionDetailLoaded state) =>
      state.pendingQuestions.length + state.pendingPermissions.length;

  @override
  void didUpdateWidget(_TranscriptHeldWhileRequestSettles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_requestCount(widget.state) < _requestCount(oldWidget.state) && !context.isReducedMotion) {
      _settling?.cancel();
      // A card folds and a bottom sheet leaves in this time.
      _settling = Timer(transcriptMotionDuration, () => setState(() => _shown = widget.state));
    }
    if (!(_settling?.isActive ?? false)) _shown = widget.state;
  }

  @override
  void dispose() {
    _settling?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(_shown);
}

/// A needs-you card's preview of a request: its first line as the words the
/// request's modal renders, so a bridge's `**bold**` warning reads without its
/// markers and a command keeps every character. "…" says that more follows.
/// A sentence above a command, such as where it runs, gives way to the command.
@visibleForTesting
String needsYouRequestLine({required String text}) {
  // The card shows words beside a label, never a picture.
  final request = text.replaceFirst(RegExp(r"^\S[^\n]*\n\n(?= {4})"), "");
  final plain = markdownPlainText(markdown: request, nameImage: null);
  final lines = (plain.isEmpty ? text.trim() : plain).split("\n");
  return lines.length == 1 ? lines.first : "${lines.first} …";
}

bool hasActiveWork({
  required SessionStatus sessionStatus,
  required Map<String, SessionStatus> childStatuses,
}) {
  return sessionStatus is! SessionStatusIdle || childStatuses.values.any((status) => isChildRunning(status: status));
}

/// Fades the transcript out over the strip below the composer, at the very
/// bottom of the screen, so it never reaches up behind [child]'s controls. It
/// leaves a desktop scrollbar's track clear.
class const _BottomEdgeFade({required final Widget child}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).scaffoldBackgroundColor;
    final track = PregoDesktopScrollBehavior.trackInsetOf(context: context);
    return Stack(
      fit: StackFit.passthrough,
      children: [
        Positioned(
          left: track.left,
          right: track.right,
          bottom: 0,
          // The composer's own gap to the bottom edge.
          height: MediaQuery.paddingOf(context).bottom + 8,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color.withValues(alpha: 0), color],
                ),
              ),
            ),
          ),
        ),
        child,
      ],
    );
  }
}
