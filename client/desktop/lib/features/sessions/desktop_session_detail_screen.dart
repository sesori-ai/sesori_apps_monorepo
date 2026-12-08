import "dart:async";

import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/widgets/desktop_composer_presentation_scope.dart";
import "../../core/widgets/desktop_page_toolbar.dart";
import "../../core/widgets/desktop_pane_drop_target.dart";
import "../../core/widgets/desktop_session_signals.dart";
import "../../core/widgets/desktop_transcript_width.dart";
import "desktop_side_chat_panel.dart";

/// Desktop composition for the shared interactive transcript and composer.
class const DesktopSessionDetailScreen({
  super.key,
  required final String projectId,
  required final String sessionId,
  required final String? projectName,
  required final String? sessionTitle,
  required final bool readOnly,

  /// Returns a subtask to the session that started it, from the toolbar breadcrumb.
  required final void Function({required String parentSessionId}) onOpenParentSession,
  required final VoidCallback onShowDiffs,
  required final SessionDetailSessionOpener onOpenSession,

  /// Goes back to a session the reader came from, such as a fork's origin.
  required final SessionDetailSessionReturner onReturnToSession,
  required final VoidCallback onOpenHarnessSettings,
  required final VoidCallback onOpenBridgeSettings,
  required final SessionListActionDispatcher sessionActions,

  /// Leaves the session once it is marked unread, so viewing it cannot mark
  /// it seen again.
  required final VoidCallback onMarkedUnread,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SessionDetailCubit>(
          create: (context) => createSessionDetailCubit(
            locator: getIt,
            window: context.read<SessionWindowService>(),
            sessionId: sessionId,
            projectId: projectId,
          ),
        ),
        // Lazy, so only a page whose Changes button shows asks for totals.
        BlocProvider<DiffSummaryCubit>(
          create: (_) => DiffSummaryCubit(
            sessionRepository: getIt<SessionRepository>(),
            connectionService: getIt<ConnectionService>(),
            sessionId: sessionId,
            refreshInterval: const Duration(seconds: 2),
          ),
        ),
        // The toolbar's session actions run through the same dispatcher as a
        // row's menu.
        BlocProvider(
          create: (context) => createSessionActionsCubit(locator: getIt, window: context.read<SessionWindowService>()),
        ),
      ],
      // The whole pane takes drops, for the composer inside it.
      child: DesktopPaneDropTarget(
        child: DesktopComposerPresentationScope(
          child: SessionDetailActivityOwner(
            routeSource: getIt<RouteSource>(),
            lifecycleSource: getIt<LifecycleSource>(),
            productAnalyticsService: getIt<ProductAnalyticsService>(),
            expectedDetailRoute: AppRouteDef.sessionDetail,
            child: DesktopSessionDetailView(
              projectId: projectId,
              sessionId: sessionId,
              projectName: projectName,
              sessionTitle: sessionTitle,
              readOnly: readOnly,
              onOpenParentSession: onOpenParentSession,
              onShowDiffs: onShowDiffs,
              onOpenSession: onOpenSession,
              onReturnToSession: onReturnToSession,
              onOpenHarnessSettings: onOpenHarnessSettings,
              onOpenBridgeSettings: onOpenBridgeSettings,
              sessionActions: sessionActions,
              onMarkedUnread: onMarkedUnread,
              messageImageRepository: getIt.get<MessageImageRepository>,
              imageSaver: getIt.get<ImageSaver>,
              imageClipboard: getIt.get<ImageClipboard>,
              imageSharer: getIt.get<ImageSharer>,
              sessionRepository: getIt.get<SessionRepository>,
              createPendingFormCubit: ({required requestId, required sessionId}) => PendingFormCubit(
                service: getIt<PendingFormService>(),
                connectionService: getIt<ConnectionService>(),
                requestId: requestId,
                sessionId: sessionId,
              ),
              createPendingPageCubit: ({required requestId, required sessionId}) => PendingPageCubit(
                service: getIt<PendingPageService>(),
                drafts: getIt<PageDraftRepository>(),
                filePreviews: getIt<FilePreviewRepository>(),
                connectionService: getIt<ConnectionService>(),
                requestId: requestId,
                sessionId: sessionId,
              ),
              createExternalActionCubit: ({required requestId, required sessionId}) => SessionExternalActionCubit(
                service: getIt<SessionExternalActionService>(),
                connectionService: getIt<ConnectionService>(),
                urlLauncher: getIt<UrlLauncher>(),
                requestId: requestId,
                sessionId: sessionId,
              ),
              createFilePreviewCubit: ({required reference}) => FilePreviewCubit(
                repository: getIt<FilePreviewRepository>(),
                reference: reference,
              ),
              createSideChatCubit:
                  ({
                    required sessionId,
                    required pluginId,
                    required availability,
                    required isArchived,
                    required initialQuestion,
                  }) => SideChatCubit(
                    repository: getIt<SideChatRepository>(),
                    productAnalyticsService: getIt<ProductAnalyticsService>(),
                    sessionId: sessionId,
                    pluginId: pluginId,
                    availability: availability,
                    isArchived: isArchived,
                    initialQuestion: initialQuestion,
                  ),
              canShareImages: defaultTargetPlatform != TargetPlatform.linux,
            ),
          ),
        ),
      ),
    );
  }
}

class const DesktopSessionDetailView({
  super.key,
  required final String projectId,
  required final String sessionId,
  required final String? projectName,
  required final String? sessionTitle,
  required final bool readOnly,

  /// Returns a subtask to the session that started it, from the toolbar breadcrumb.
  required final void Function({required String parentSessionId}) onOpenParentSession,
  required final VoidCallback onShowDiffs,
  required final SessionDetailSessionOpener onOpenSession,

  /// Goes back to a session the reader came from, such as a fork's origin.
  required final SessionDetailSessionReturner onReturnToSession,
  required final VoidCallback onOpenHarnessSettings,
  required final VoidCallback onOpenBridgeSettings,
  required final SessionListActionDispatcher sessionActions,

  /// Leaves the session once it is marked unread, so viewing it cannot mark
  /// it seen again.
  required final VoidCallback onMarkedUnread,
  required final SessionDetailCapabilityProvider<MessageImageRepository> messageImageRepository,
  required final SessionDetailCapabilityProvider<ImageSaver> imageSaver,
  required final SessionDetailCapabilityProvider<ImageClipboard> imageClipboard,
  required final SessionDetailCapabilityProvider<ImageSharer> imageSharer,
  required final SessionDetailCapabilityProvider<SessionRepository> sessionRepository,
  required final SessionExternalActionCubitFactory createExternalActionCubit,
  required final PendingFormCubitFactory createPendingFormCubit,
  required final PendingPageCubitFactory createPendingPageCubit,
  required final FilePreviewCubitFactory createFilePreviewCubit,
  required final DesktopSideChatCubitFactory createSideChatCubit,
  required final bool canShareImages,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DesktopSideChatPanelHost(
      createCubit: createSideChatCubit,
      builder: (context, {required openSideChat, required panel}) => SessionDetailPresentationScope(
        messageImageRepository: messageImageRepository,
        imageSaver: imageSaver,
        imageClipboard: imageClipboard,
        imageSharer: imageSharer,
        sessionRepository: sessionRepository,
        createExternalActionCubit: createExternalActionCubit,
        createPendingFormCubit: createPendingFormCubit,
        createPendingPageCubit: createPendingPageCubit,
        createFilePreviewCubit: createFilePreviewCubit,
        canShareImages: canShareImages,
        openExternalLink: openDesktopExternalLink,
        openSession: onOpenSession,
        returnToSession: onReturnToSession,
        openHarnessSettings: onOpenHarnessSettings,
        openBridgeSettings: onOpenBridgeSettings,
        openSideChat: openSideChat,
        child: _MarkUnreadShortcut(
          onMarkUnread: () {
            final session = context.read<SessionDetailCubit>().state.hydratedSession;
            if (session != null) _markUnread(context: context, session: session);
          },
          // The side chats float over the page, which keeps its layout under them.
          child: Stack(
            fit: StackFit.expand,
            children: [
              SessionDetailBody(
                projectId: projectId,
                sessionId: sessionId,
                sessionTitle: sessionTitle,
                readOnly: readOnly,
                banner: null,
                // The page goes back with Cmd/Ctrl+[, so its toolbar has no Back.
                onBack: null,
                onShowDiffs: onShowDiffs,
                bottomControlsBuilder: ({required context, required projectId, required sessionId, required source}) =>
                    // Voice lives with the composer, so a block that removes it also
                    // closes any recording.
                    DesktopVoiceInputScope(
                      projectId: projectId,
                      child: SessionDetailComposerControls(
                        projectId: projectId,
                        sessionId: sessionId,
                        source: source,
                      ),
                    ),
                pageChrome: SessionDetailPageChrome(
                  columnWidths: const SessionDetailColumnWidths(
                    transcript: desktopTranscriptWidth,
                    composer: desktopComposerWidth,
                  ),
                  headerBuilder: _buildToolbar,
                ),
                menuEntriesBuilder: null,
              ),
              panel,
            ],
          ),
        ),
      ),
    );
  }

  void _markUnread({required BuildContext context, required Session session}) {
    sessionActions.handleSessionMarkUnread(
      context: context,
      actions: context.read<SessionActionsCubit>(),
      session: session,
    );
    onMarkedUnread();
  }

  Widget _buildToolbar({
    required BuildContext context,
    required String title,
    required bool isBusy,
    required VoidCallback? onShowDiffs,
    required Session? session,
    required void Function({required Offset origin})? onShowPrompts,
  }) {
    final loc = context.loc;
    final state = context.read<SessionDetailCubit>().state;
    final isAwaitingInput = switch (state) {
      SessionDetailLoaded(:final pendingQuestions, :final pendingPermissions) =>
        pendingQuestions.isNotEmpty || pendingPermissions.isNotEmpty,
      SessionDetailLoading() || SessionDetailHarnessUnavailable() || SessionDetailFailed() => false,
    };
    return DesktopPageToolbar(
      breadcrumb: switch (session?.parentID) {
        final parentSessionId? => (
          label: loc.desktopSessionParentBreadcrumb,
          onPressed: () => onOpenParentSession(parentSessionId: parentSessionId),
        ),
        null => null,
      },
      // The turning sparkle leads the title while the session works; a waiting question takes its place.
      status: isAwaitingInput || isBusy
          ? DesktopSessionSignals(isAwaitingInput: isAwaitingInput, isRunning: !isAwaitingInput, isUnseen: false)
          : null,
      title: title,
      titleDetail: switch ([
        ?projectName,
        if (session case final session?) PregoBrandLogo.displayNameFor(session.pluginId),
      ]) {
        [] => null,
        final parts => parts.join(" · "),
      },
      subtitle: null,
      keptSuffix: sessionForkTitleSuffix,
      // One group, whose actions bring their own gaps, so the toolbar's spacing
      // never sees an empty slot.
      actions: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SessionDetailActionSwitcher(
              surface: SessionDetailActionSurface.plain,
              gapAfter: PregoSpacing.md,
              child: onShowDiffs == null
                  ? null
                  : BlocBuilder<DiffSummaryCubit, DiffSummaryState>(
                      builder: (context, summary) => PregoButtonsSolid(
                        key: const Key("desktop-session-page-changes"),
                        label: loc.sessionChangesLabel,
                        leadingIcon: TablerRegular.git_compare,
                        // A slot of its own, so the button holds still as counts arrive.
                        labelTrailing: ConstrainedBox(
                          constraints: const BoxConstraints(minWidth: 40),
                          child:
                              sessionChangesCounts(state: summary, style: context.prego.textTheme.textSm.medium) ??
                              const SizedBox.shrink(),
                        ),
                        hierarchy: PregoButtonsSolidHierarchy.secondary,
                        size: PregoButtonsSolidSize.sm,
                        onPressed: onShowDiffs,
                      ),
                    ),
            ),
            // Comes and goes as the agent watches pull requests, mid-session, so
            // it grows its room rather than squeezing the title in one frame.
            AnimatedSize(
              duration: context.isReducedMotion ? Duration.zero : pregoAnimatedListItemDuration,
              curve: Curves.easeOut,
              child: SessionDetailActionSwitcher(
                surface: SessionDetailActionSurface.plain,
                gapAfter: PregoSpacing.md,
                child: switch (session?.pullRequestWatches) {
                  null || [] => null,
                  final watches => Tooltip(
                    message: loc.sessionPullRequestWatchesButton(watches.length),
                    child: PregoButtonsSolid(
                      key: const Key("desktop-session-page-pull-requests"),
                      label: "${watches.length}",
                      leadingIcon: TablerRegular.git_pull_request,
                      hierarchy: PregoButtonsSolidHierarchy.secondary,
                      size: PregoButtonsSolidSize.sm,
                      onPressed: () => unawaited(
                        showPullRequestWatchesSheet(
                          context: context,
                          sessionId: sessionId,
                          openExternalLink: openDesktopExternalLink,
                          // This session is already open.
                          onOpenSession: null,
                        ),
                      ),
                    ),
                  ),
                },
              ),
            ),
            SessionDetailActionSwitcher(
              surface: SessionDetailActionSurface.plain,
              gapAfter: PregoSpacing.md,
              child: onShowPrompts == null
                  ? null
                  : Builder(
                      builder: (buttonContext) => IconButton(
                        key: const Key("desktop-session-page-prompts"),
                        style: _headerIconStyle,
                        tooltip: loc.transcriptPrompts,
                        onPressed: () => onShowPrompts(origin: buttonContext.globalCentre),
                        icon: const Icon(TablerRegular.list_details, size: PregoIconSize.md),
                      ),
                    ),
            ),
            PregoAnchorMenu(
              flat: true,
              menuWidth: 220,
              entriesBuilder: () => session == null
                  ? const []
                  : sessionActions.sessionMenuEntries(
                      context: context,
                      actions: context.read<SessionActionsCubit>(),
                      session: session,
                      isRunning: isBusy,
                      canFork: context.read<SessionActionsCubit>().canFork(session: session),
                      readEntry: const SessionReadMenuNone(),
                      archivesAlongside: const [],
                      surfaceEntries: [
                        if (state.offersMcp)
                          PregoMenuItem(
                            leadingIcon: TablerRegular.plug,
                            title: loc.mcpMenuLabel,
                            subtitle: null,
                            isSelected: false,
                            shortcutLabel: null,
                            onTap: () => showMcpInventory(
                              context: context,
                              request: McpInventoryRequest(
                                pluginId: session.pluginId,
                                scope: McpSessionScope(sessionId: session.id),
                              ),
                              createService: getIt.call<McpService>,
                              authenticationService: getIt.call<McpAuthenticationService>,
                              mutationsAllowed:
                                  !readOnly &&
                                  session.parentID == null &&
                                  session.time?.archived == null &&
                                  !(state is SessionDetailLoaded && state.isArchived),
                            ),
                          ),
                        if (!readOnly &&
                            session.time?.archived == null &&
                            !(state is SessionDetailLoaded && state.isArchived))
                          sessionAutoContinuationMenuEntry(context: context, session: session),
                        PregoMenuItem(
                          leadingIcon: TablerRegular.mail,
                          title: loc.sessionListMarkUnread,
                          subtitle: null,
                          isSelected: false,
                          shortcutLabel: defaultTargetPlatform == TargetPlatform.macOS ? "⇧⌘U" : "Ctrl+Shift+U",
                          onTap: () => _markUnread(context: context, session: session),
                        ),
                      ],
                    ),
              triggerBuilder: (context, openMenu) => IconButton(
                key: const Key("desktop-session-page-more"),
                style: _headerIconStyle,
                tooltip: loc.sessionDetailMoreActions,
                onPressed: session == null ? null : openMenu,
                icon: const Icon(TablerRegular.dots, size: PregoIconSize.md),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// `Shift+Cmd/Ctrl+U` marks the open session unread. It lives with the page, so
/// it is inert wherever no session is open.
class const _MarkUnreadShortcut({required final VoidCallback onMarkUnread, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => CallbackShortcuts(
    bindings: {
      SingleActivator(
        LogicalKeyboardKey.keyU,
        shift: true,
        meta: defaultTargetPlatform == TargetPlatform.macOS,
        control: defaultTargetPlatform != TargetPlatform.macOS,
        includeRepeats: false,
      ): onMarkUnread,
    },
    child: child,
  );
}

/// The header's icon actions: 32 pt boxes on the page's inset and 8 pt gaps.
final ButtonStyle _headerIconStyle = IconButton.styleFrom(
  fixedSize: const Size.square(32),
  minimumSize: const Size.square(32),
  padding: EdgeInsets.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);
