import "package:flutter/foundation.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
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

  /// Goes back to Sesori's chat from a top-level session's toolbar breadcrumb.
  required final VoidCallback onOpenSesori,

  /// Returns a subtask to the session that started it, from the toolbar breadcrumb.
  required final void Function({required String parentSessionId}) onOpenParentSession,
  required final SessionDetailSessionOpener onOpenSession,

  /// Goes back to a session the reader came from, such as a fork's origin.
  required final SessionDetailSessionReturner onReturnToSession,
  required final VoidCallback onOpenHarnessSettings,
  required final VoidCallback onOpenBridgeSettings,

  /// The route that shows the session, such as Sesori's home for its chat.
  required final AppRouteDef expectedDetailRoute,

  /// False where the page around the session has its own toolbar, such as
  /// Sesori's home around its chat.
  required final bool hasToolbar,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SessionDetailCubit>(
          create: (context) => createSessionDetailCubit(
            locator: getIt,
            sessionId: sessionId,
            projectId: projectId,
          ),
        ),
      ],
      // The whole pane takes drops, for the composer inside it.
      child: DesktopPaneDropTarget(
        child: DesktopComposerPresentationScope(
          child: SessionDetailActivityOwner(
            routeSource: getIt<RouteSource>(),
            lifecycleSource: getIt<LifecycleSource>(),
            productAnalyticsService: getIt<ProductAnalyticsService>(),
            sesoriFunnelAnalyticsService: getIt<SesoriFunnelAnalyticsService>(),
            expectedDetailRoute: expectedDetailRoute,
            child: DesktopSessionDetailView(
              projectId: projectId,
              sessionId: sessionId,
              projectName: projectName,
              sessionTitle: sessionTitle,
              readOnly: readOnly,
              onOpenSesori: onOpenSesori,
              onOpenParentSession: onOpenParentSession,
              onOpenSession: onOpenSession,
              onReturnToSession: onReturnToSession,
              onOpenHarnessSettings: onOpenHarnessSettings,
              onOpenBridgeSettings: onOpenBridgeSettings,
              hasToolbar: hasToolbar,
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
                source: getIt<AgentQuestionPageSource>(param1: requestId, param2: sessionId),
                drafts: getIt<PageDraftRepository>(),
                filePreviews: getIt<FilePreviewRepository>(),
                connectionService: getIt<ConnectionService>(),
                fileReferenceOpener: getIt<FileReferenceOpenService>(),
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

  /// Goes back to Sesori's chat from a top-level session's toolbar breadcrumb.
  required final VoidCallback onOpenSesori,

  /// Returns a subtask to the session that started it, from the toolbar breadcrumb.
  required final void Function({required String parentSessionId}) onOpenParentSession,
  required final SessionDetailSessionOpener onOpenSession,

  /// Goes back to a session the reader came from, such as a fork's origin.
  required final SessionDetailSessionReturner onReturnToSession,
  required final VoidCallback onOpenHarnessSettings,
  required final VoidCallback onOpenBridgeSettings,

  /// False where the page around the session has its own toolbar.
  required final bool hasToolbar,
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
                headerBuilder: hasToolbar ? _buildToolbar : _noToolbar,
              ),
              menuEntriesBuilder: null,
            ),
            panel,
          ],
        ),
      ),
    );
  }

  static Widget _noToolbar({
    required BuildContext context,
    required String title,
    required bool isBusy,
    required Session? session,
    required void Function({required Offset origin})? onShowPrompts,
  }) => const SizedBox.shrink();

  Widget _buildToolbar({
    required BuildContext context,
    required String title,
    required bool isBusy,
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
    List<PregoMenuEntry> menuEntries() => session == null
        ? const []
        : [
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
                !(state is SessionDetailLoaded && state.isArchived) &&
                session.autoContinuation?.followsComputerSetting != true)
              sessionAutoContinuationMenuEntry(context: context, session: session),
          ];
    return DesktopPageToolbar(
      breadcrumb: switch (session) {
        Session(parentID: final parentSessionId?) => (
          label: loc.desktopSessionParentBreadcrumb,
          onPressed: () => onOpenParentSession(parentSessionId: parentSessionId),
        ),
        // Until the session loads, it may yet turn out to have a parent.
        null when state is SessionDetailLoading => null,
        // A top-level session's way back is Sesori's chat, as is a failed load's.
        _ => (label: sesoriName, onPressed: onOpenSesori),
      },
      // The turning sparkle leads the title while the session works; a waiting question takes its place.
      status: isAwaitingInput || isBusy
          ? DesktopSessionSignals(isAwaitingInput: isAwaitingInput, isRunning: !isAwaitingInput, isUnseen: false)
          : null,
      title: title,
      titleDetail: switch ([
        ?projectName,
        if (session case final session?)
          switch (state) {
            SessionDetailLoaded(account: final account?) => loc.harnessAccountName(
              PregoBrandLogo.displayNameFor(session.pluginId),
              account.label,
            ),
            _ => PregoBrandLogo.displayNameFor(session.pluginId),
          },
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
            // A page with nothing to offer has no More button, rather than one
            // that opens an empty menu or ignores the click.
            if (menuEntries().isNotEmpty)
              PregoAnchorMenu(
                flat: true,
                menuWidth: 220,
                entriesBuilder: menuEntries,
                triggerBuilder: (context, openMenu) => IconButton(
                  key: const Key("desktop-session-page-more"),
                  style: _headerIconStyle,
                  tooltip: loc.sessionDetailMoreActions,
                  onPressed: openMenu,
                  icon: const Icon(TablerRegular.dots, size: PregoIconSize.md),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// The product's name, which is not translated.

/// The header's icon actions: 32 pt boxes on the page's inset and 8 pt gaps.
final ButtonStyle _headerIconStyle = IconButton.styleFrom(
  fixedSize: const Size.square(32),
  minimumSize: const Size.square(32),
  padding: EdgeInsets.zero,
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
);

/// Sesori's chat on desktop, with its opening until the user acts there.
class const DesktopSesoriChatOpening({super.key, required final String sessionId, required final Widget child})
    extends StatelessWidget {
  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => SesoriOpeningCubit(store: getIt<SesoriOpeningStore>(), sessionId: sessionId),
    child: SesoriOpening(child: child),
  );
}
