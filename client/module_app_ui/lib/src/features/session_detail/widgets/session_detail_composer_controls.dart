import "dart:async";

import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../../extensions/build_context_x.dart";
import "../../sesori/sesori_agent_account_sheet.dart";
import "../../sesori/sesori_chat_actions.dart";
import "../composer_presentation_scope.dart";
import "../session_detail_presentation_scope.dart";
import "agent_model_buttons.dart";
import "background_tasks_bar.dart";
import "composer_options_accordion.dart";
import "composer_surface_style.dart";
import "edit_message_banner.dart";
import "model_picker.dart" show ComposerAccountEntry;
import "prompt_input.dart";
import "session_abort_scope_dialog.dart";
import "session_approval_chip.dart";
import "session_auto_continuation_chip.dart";
import "session_auto_continuation_notice.dart";
import "session_detail_loaded_view.dart";
import "session_wake_up_chip.dart";
import "transcript_motion.dart";
import "yolo_chip.dart";

/// Shared session composer controls injected below the transcript view.
///
/// Product shells provide platform and voice capabilities through
/// [ComposerPresentationScope].
class const SessionDetailComposerControls({
  super.key,
  required final String projectId,
  required final String sessionId,
  required final SessionComposerSource source,
}) extends StatefulWidget {
  @override
  State<SessionDetailComposerControls> createState() => _SessionDetailComposerControlsState();
}

class _SessionDetailComposerControlsState() extends State<SessionDetailComposerControls> {
  late final ValueNotifier<PregoComposerSurfaceStyle> _composerSurfaceStyle;

  @override
  void initState() {
    super.initState();
    _composerSurfaceStyle = ValueNotifier(
      resolveInitialComposerSurfaceStyle(
        inputMode: ComposerPresentationScope.read(context).inputMode,
        draft: context.read<SessionDetailCubit>().composerDraft,
        stagedCommand: switch (widget.source) {
          LoadedSessionComposerSource(:final state) => state.stagedCommand,
          LaunchSessionComposerSource(:final stagedCommand) => stagedCommand,
        },
      ),
    );
  }

  @override
  void dispose() {
    _composerSurfaceStyle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<SessionDetailCubit>();
    return switch (widget.source) {
      LoadedSessionComposerSource(:final state) => _buildLoaded(context: context, state: state),
      // The launch's options stay read-only until the load, as they were
      // while the session was being created: the cubit refuses to change them.
      LaunchSessionComposerSource(:final composer, :final stagedCommand) => _buildComposer(
        context: context,
        // The launch's first message is already in the transcript.
        hasMessages: true,
        attachmentsSupported: composer.supportsPromptAttachments,
        fileUploadsSupported: composer.supportsFileUploads,
        isBusy: false,
        restorationKey: null,
        initialAttachments: cubit.launchAttachments,
        onInitialAttachmentsConsumed: cubit.acknowledgeLaunchAttachments,
        autofocus: composer.hadFocus,
        initialSelection: composer.unsent?.selection,
        leftOutCount: 0,
        // D9: the options are committed at Send.
        optionsReadOnly: true,
        agents: composer.agents,
        selectedAgent: composer.agent,
        providers: composer.providers,
        selectedAgentModel: composer.agentModel,
        modelOrbits: composer.modelOrbits,
        fastModeControl: composer.fastModeControl,
        statusChips: ({required surfaceStyle, required pointer}) => const [],
        wakeUpChip: ({required surfaceStyle, required pointer}) => null,
        composerTrailing: null,
        availableCommands: composer.commands,
        stagedCommand: stagedCommand,
        composerMode: const SessionComposerMode.normal(),
        account: null,
        // A launch is never a sub-agent. Its button waits for the load, in place.
        sideQuestion: SessionDetailPresentationScope.of(context).openSideChat == null
            ? null
            : const ComposerSideQuestionPending(),
      ),
    };
  }

  Widget _buildLoaded({required BuildContext context, required SessionDetailLoaded state}) => _buildComposer(
    context: context,
    // A stop or Edit moved unsent messages back into the draft: the composer
    // takes them up, with their images and its own, even while a notice hides
    // it.
    restorationKey: state.composerRestorations == 0 ? null : ValueKey(state.composerRestorations),
    // Queued messages count: the user has already "sent" something, so the
    // composer should rest as a follow-up field even before the first message
    // lands in the list.
    // Sesori's own opening doesn't: the chat waits for the user's first words.
    hasMessages:
        (state.hasRenderableMessages && state.hasUserMessage) ||
        state.launchHandoff != null ||
        state.localSend is! LocalSendIdle ||
        state.queuedMessages.isNotEmpty ||
        state.awaitingBridgeSubmissions.isNotEmpty ||
        state.bridgeQueuedPrompts.isNotEmpty,
    attachmentsSupported: state.supportsPromptAttachments,
    fileUploadsSupported: state.supportsFileUploads,
    isBusy: hasActiveWork(sessionStatus: state.shownSessionStatus, childStatuses: state.childStatuses),
    // Only a restored composer holds images of its own to take up.
    initialAttachments: state.composerRestorations == 0
        ? const []
        : context.read<SessionDetailCubit>().restoredAttachments,
    onInitialAttachmentsConsumed: context.read<SessionDetailCubit>().acknowledgeRestoredAttachments,
    // Editing a message, sent or not, takes the keyboard to it, as does text
    // landing in a Sesori chat whose shell asks for it.
    autofocus:
        state.composerMode is SessionComposerEditing ||
        context.read<SessionDetailCubit>().restoredSelection != null ||
        (SesoriChatActions.maybeOf(context)?.composerTakesKeyboard ?? false),
    initialSelection: context.read<SessionDetailCubit>().restoredSelection,
    leftOutCount: state.composerLeftOutCount,
    optionsReadOnly: false,
    agents: state.modeChoices,
    selectedAgent: state.selectedAgent,
    providers: state.availableProviders,
    selectedAgentModel: state.selectedAgentModel,
    modelOrbits: state.modelOrbits,
    fastModeControl: state.fastModeControl,
    statusChips: ({required surfaceStyle, required pointer}) =>
        _statusChips(state: state, surfaceStyle: surfaceStyle, pointer: pointer),
    wakeUpChip: ({required surfaceStyle, required pointer}) => switch (state.session.wakeUps) {
      [] => null,
      final wakeUps => SessionWakeUpChip(
        surfaceStyle: surfaceStyle,
        wakeUps: wakeUps,
        showLabel: pointer,
        onCancel: (wakeUpId) => unawaited(context.read<SessionDetailCubit>().cancelWakeUp(wakeUpId: wakeUpId)),
      ),
    },
    composerTrailing: state.children.isEmpty
        ? null
        : ValueListenableBuilder<PregoComposerSurfaceStyle>(
            valueListenable: _composerSurfaceStyle,
            builder: (context, surfaceStyle, _) => BackgroundTasksBar(
              surfaceStyle: surfaceStyle,
              projectId: widget.projectId,
              children: state.children,
              childStatuses: state.childStatuses,
            ),
          ),
    availableCommands: switch (state.composerMode) {
      // Sesori's chat takes requests in words, so it offers no slash commands.
      _ when SesoriChatActions.maybeOf(context) != null => null,
      // An edit resends text and attachments only.
      SessionComposerEditing() => const [],
      SessionComposerNormal() || SessionComposerSideQuestion() => state.availableCommands,
    },
    stagedCommand: state.stagedCommand,
    composerMode: state.composerMode,
    sideQuestion: _sideQuestion(context: context, state: state),
    account: _account(context: context, state: state),
  );

  /// The orchestrator's account entry, or null for any other session, an
  /// older bridge or a harness without added accounts.
  ComposerAccountEntry? _account({required BuildContext context, required SessionDetailLoaded state}) {
    final pluginId = state.pluginId;
    final accounts = state.accountChoices;
    if (pluginId == null || accounts.isEmpty) return null;
    final loc = context.loc;
    final account = state.account;
    return (
      label: sesoriAccountText(loc: loc, pluginId: pluginId, account: account),
      onSwitch: () => unawaited(
        switchSesoriAccount(
          context: context,
          name: loc.sesoriTalkSesori,
          pluginId: pluginId,
          accounts: accounts,
          computerAccountEmail: state.computerAccountEmail,
          currentAccountId: account?.id,
          setAccount: context.read<SessionDetailCubit>().setAccount,
        ),
      ),
    );
  }

  /// Null where side questions don't apply: a shell without a side chat, and
  /// sub-agent sessions, whose questions belong to their parent.
  ComposerSideQuestion? _sideQuestion({required BuildContext context, required SessionDetailLoaded state}) {
    final openSideChat = SessionDetailPresentationScope.of(context).openSideChat;
    if (openSideChat == null || state.session.parentID != null) return null;
    final loc = context.loc;
    final cubit = context.read<SessionDetailCubit>();
    void open({required String pluginId}) => openSideChat(
      context: context,
      sessionId: widget.sessionId,
      pluginId: pluginId,
      availability: state.sideQuestions,
      isArchived: state.isArchived,
      initialQuestion: null,
    );
    return switch ((state.sideQuestions, state.pluginId)) {
      (SideQuestionAvailability.available, final String pluginId) => switch (state.composerMode) {
        SessionComposerSideQuestion() => ComposerSideQuestionAsking(
          onOpen: () => open(pluginId: pluginId),
          onLeave: cubit.leaveSideQuestion,
        ),
        SessionComposerNormal() => ComposerSideQuestionOpen(
          onOpen: () => open(pluginId: pluginId),
          onAskInComposer: cubit.startSideQuestion,
        ),
        // A side question never discards an edit: Cancel it first.
        SessionComposerEditing() => ComposerSideQuestionOpen(
          onOpen: () => open(pluginId: pluginId),
          onAskInComposer: null,
        ),
      },
      (SideQuestionAvailability.bridgeUpdateRequired, _) => ComposerSideQuestionBlocked(
        reason: loc.sideQuestionBridgeUpdateRequired,
      ),
      (SideQuestionAvailability.harnessUnsupported, final String pluginId) => ComposerSideQuestionBlocked(
        reason: loc.sideQuestionHarnessUnsupported(PregoBrandLogo.displayNameFor(pluginId)),
      ),
      _ => const ComposerSideQuestionPending(),
    };
  }

  /// Send in side-question mode: a new side chat asks what the composer holds.
  void _askSideQuestion({required BuildContext context}) {
    final openSideChat = SessionDetailPresentationScope.read(context).openSideChat;
    final cubit = context.read<SessionDetailCubit>();
    final current = cubit.state;
    if (openSideChat == null || current is! SessionDetailLoaded) return;
    final pluginId = current.pluginId;
    if (pluginId == null) return;
    final question = cubit.submitSideQuestion();
    if (question == null) return;
    openSideChat(
      context: context,
      sessionId: widget.sessionId,
      pluginId: pluginId,
      availability: current.sideQuestions,
      isArchived: current.isArchived,
      initialQuestion: question,
    );
  }

  Widget _buildComposer({
    required BuildContext context,
    required Key? restorationKey,
    required bool hasMessages,
    required bool? attachmentsSupported,
    required bool? fileUploadsSupported,
    required bool isBusy,
    required List<ComposerAttachment> initialAttachments,
    required VoidCallback onInitialAttachmentsConsumed,
    required bool autofocus,
    required ({int base, int extent})? initialSelection,
    required int leftOutCount,
    required bool optionsReadOnly,
    required List<AgentInfo> agents,
    required String? selectedAgent,
    required List<ProviderInfo> providers,
    required AgentModel? selectedAgentModel,
    required ModelOrbits? modelOrbits,
    required FastModeControl fastModeControl,
    required List<Widget> Function({required PregoComposerSurfaceStyle surfaceStyle, required bool pointer})
    statusChips,
    required Widget? Function({required PregoComposerSurfaceStyle surfaceStyle, required bool pointer}) wakeUpChip,
    required Widget? composerTrailing,
    required List<CommandInfo>? availableCommands,
    required CommandInfo? stagedCommand,
    required SessionComposerMode composerMode,
    required ComposerSideQuestion? sideQuestion,
    required ComposerAccountEntry? account,
  }) {
    final composerCapabilities = ComposerPresentationScope.of(context);
    final cubit = context.read<SessionDetailCubit>();
    final editing = switch (composerMode) {
      final SessionComposerEditing editing => editing,
      SessionComposerNormal() || SessionComposerSideQuestion() => null,
    };
    final asksSideQuestion = composerMode is SessionComposerSideQuestion;
    // ignore: no_slop_linter/avoid_interaction_mode_reads, pending: variant
    final pointer = composerCapabilities.presentation == ComposerPresentation.pointer;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CallbackShortcuts(
            bindings: {
              if (editing != null) const SingleActivator(LogicalKeyboardKey.escape): cubit.cancelEditing,
              if (asksSideQuestion) const SingleActivator(LogicalKeyboardKey.escape): cubit.leaveSideQuestion,
            },
            child: PromptInput(
              draftIdentity: widget.sessionId,
              restorationKey: restorationKey,
              initialDraft: context.read<SessionDetailCubit>().composerDraft,
              initialSelection: initialSelection,
              initialAttachments: initialAttachments,
              onInitialAttachmentsConsumed: onInitialAttachmentsConsumed,
              onAttachmentsChanged: (attachments) =>
                  context.read<SessionDetailCubit>().trackComposerAttachments(attachments: attachments),
              onSelectionChanged: null,
              onBusyChanged: null,
              autofocus: autofocus,
              hasMessages: hasMessages,
              attachmentsSupported: attachmentsSupported,
              fileUploadsSupported: fileUploadsSupported,
              isBusy: isBusy,
              canSend: editing == null || editing.phase == SessionEditPhase.composing,
              // A sent edit holds the composer until the bridge answers.
              lockedNote: switch (editing?.phase) {
                SessionEditPhase.stopping || SessionEditPhase.sending => context.loc.sessionDetailEditSendingLock,
                null || SessionEditPhase.restoring || SessionEditPhase.composing => null,
              },
              // An edit stays in the composer until the bridge takes it.
              submitAction: editing == null
                  ? null
                  : PromptSubmitAction(label: context.loc.sessionDetailEditResend, icon: TablerRegular.arrow_up),
              onSend: ({required draft, required command, required attachments}) {
                switch (composerMode) {
                  case SessionComposerNormal():
                    unawaited(
                      cubit.sendMessage(
                        text: draft.text,
                        command: command,
                        inputMode: command == null ? draft.inputMode : ComposerInputMode.typed,
                        attachments: attachments,
                      ),
                    );
                  case SessionComposerEditing():
                    unawaited(cubit.resendEdit(text: draft.text, attachments: attachments));
                  case SessionComposerSideQuestion():
                    _askSideQuestion(context: context);
                }
              },
              onVoiceTranscriptionFinished: composerCapabilities.voiceSupport.isSupported
                  ? context.read<SessionDetailCubit>().reportVoiceTranscriptionCompleted
                  : null,
              onDraftChanged: (draft) => context.read<SessionDetailCubit>().saveComposerDraft(draft: draft),
              onDraftCleared: context.read<SessionDetailCubit>().clearComposerDraft,
              onAbort: () => stopSessionWithScope(
                context: context,
                cubit: context.read<SessionDetailCubit>(),
              ),
              surfaceStyleController: _composerSurfaceStyle,
              header: AnimatedBanner(
                banner: switch (editing) {
                  final editing? => EditMessageBanner(editing: editing, onCancel: cubit.cancelEditing),
                  null when leftOutCount > 0 => _LeftOutLine(count: leftOutCount),
                  null => null,
                },
              ),
              sideQuestion: sideQuestion,
              composerHeader: ValueListenableBuilder<PregoComposerSurfaceStyle>(
                valueListenable: _composerSurfaceStyle,
                builder: (context, surfaceStyle, _) => AgentModelButtons(
                  surfaceStyle: surfaceStyle,
                  agents: agents,
                  selectedAgent: selectedAgent,
                  onAgentSelected: context.read<SessionDetailCubit>().selectAgent,
                  providers: providers,
                  selectedAgentModel: selectedAgentModel,
                  onModelSelected: context.read<SessionDetailCubit>().selectModel,
                  modelOrbits: modelOrbits,
                  fastModeControl: fastModeControl,
                  decideFastModeToggle: context.read<SessionDetailCubit>().fastModeToggleDecision,
                  onFastModeChanged: context.read<SessionDetailCubit>().setFastMode,
                  compact: pointer,
                  readOnly: optionsReadOnly,
                  trailing: statusChips(surfaceStyle: surfaceStyle, pointer: pointer),
                  transientTrailing: wakeUpChip(surfaceStyle: surfaceStyle, pointer: pointer),
                  account: account,
                ),
              ),
              composerTrailing: composerTrailing,
              availableCommands: availableCommands,
              stagedCommand: stagedCommand,
              onCommandSelected: context.read<SessionDetailCubit>().stageCommand,
              onCommandCleared: context.read<SessionDetailCubit>().clearStagedCommand,
            ),
          ),
        ),
      ],
    );
  }

  /// Quiet session states beside the pickers: the session's approval mode, and
  /// auto-continuation while it is enabled but not due. Sesori's chat has no
  /// approval mode to show or change.
  List<Widget> _statusChips({
    required SessionDetailLoaded state,
    required PregoComposerSurfaceStyle surfaceStyle,
    required bool pointer,
  }) {
    final view = state.session.autoContinuation;
    // Enabled with nothing due: the chip stands in for the hidden card. Sesori's
    // sessions have no chip: they follow the one switch in Settings › Check-ins.
    final continuation =
        view != null &&
            view.enabled &&
            !sessionAutoContinuationNoticeVisible(view: view) &&
            !view.followsComputerSetting
        ? view
        : null;
    return [
      // Touch status chips stay glyphs so the shared-width pickers keep their labels.
      ?switch (state.approvalControl) {
        _ when SesoriChatActions.maybeOf(context) != null => null,
        SessionApprovalHidden() => null,
        SessionApprovalBridgeWideYolo() => YoloChip(
          surfaceStyle: surfaceStyle,
          showLabel: pointer,
          onOpenSettings: () => SessionDetailPresentationScope.read(context).openBridgeSettings(),
        ),
        final SessionApprovalPerSession control => SessionApprovalChip(
          surfaceStyle: surfaceStyle,
          control: control,
          showLabel: pointer,
          updating: state.isUpdatingApproval,
          onSelect: (mode) => unawaited(context.read<SessionDetailCubit>().setApprovalMode(mode: mode)),
        ),
      },
      if (continuation != null)
        SessionAutoContinuationChip(
          surfaceStyle: surfaceStyle,
          view: continuation,
          showLabel: pointer,
          updating: state.isUpdatingAutoContinuation,
          onDisable: () => unawaited(context.read<SessionDetailCubit>().setAutoContinuation(enabled: false)),
        ),
    ];
  }
}

/// Over the composer: how many attachments of the messages Edit moved into it
/// could not be brought back.
class const _LeftOutLine({required final int count}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: PregoSpacing.xs),
      child: PregoPageHalo(
        radius: PregoRadius.x2l,
        child: Text(
          context.loc.sessionDetailEditBannerLeftOut(count),
          style: prego.textTheme.textXs.regular.copyWith(color: prego.colors.textSecondary),
        ),
      ),
    );
  }
}
