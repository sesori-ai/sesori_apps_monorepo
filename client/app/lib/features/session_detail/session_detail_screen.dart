import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show McpInventoryRequest, McpSessionScope, Session;
import "package:theme_prego/module_prego.dart";

import "../../core/di/injection.dart";
import "../../core/external_link.dart";
import "../../core/routing/app_router.dart";
import "../../core/routing/imperative_pane_route.dart";
import "widgets/session_detail_composer_controls.dart";

class const SessionDetailScreen({
  super.key,
  required final String projectId,
  required final bool auditView,
  required final VoidCallback? onBack,
  required final String? projectName,
  required final String sessionId,
  final String? sessionTitle,
  final bool readOnly = false,
}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(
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
        // Lazy: only the live page's menu actions run on it.
        BlocProvider(
          create: (context) => createSessionActionsCubit(locator: getIt, window: context.read<SessionWindowService>()),
        ),
      ],
      child: SessionDetailActivityOwner(
        routeSource: getIt<RouteSource>(),
        lifecycleSource: getIt<LifecycleSource>(),
        productAnalyticsService: getIt<ProductAnalyticsService>(),
        expectedDetailRoute: auditView ? AppRouteDef.archivedSessionDetail : AppRouteDef.sessionDetail,
        // The page holds its keyboard while a side chat covers it.
        child: SideChatKeyboardHold(
          child: _MobileSessionDetailBody(
            auditView: auditView,
            onBack: onBack,
            projectId: projectId,
            projectName: projectName,
            sessionId: sessionId,
            sessionTitle: sessionTitle,
            readOnly: readOnly,
          ),
        ),
      ),
    );
  }
}

/// The open page's actions. Each one that takes the session away from the
/// reader — archive, delete, Mark as unread — returns to the session list.
const _sessionActions = SessionListActionDispatcher(
  deleteConfirmation: SessionDeleteConfirmation.sheet,
  onSessionArchived: closeDeletedSessionRoute,
  onSessionDeleted: closeDeletedSessionRoute,
  onSessionMarkedUnread: _leaveMarkedUnreadSession,
  openSession: openSentSession,
  createSessionSearch: createSendSessionSearch,
  openTaskRuns: openTaskRuns,
);

void _openSideChat({
  required BuildContext context,
  required String sessionId,
  required String pluginId,
  required SideQuestionAvailability availability,
  required bool isArchived,
  required String? initialQuestion,
}) => showSideChatSheet(
  context: context,
  pluginId: pluginId,
  createCubit: () => SideChatCubit(
    repository: getIt<SideChatRepository>(),
    productAnalyticsService: getIt<ProductAnalyticsService>(),
    sessionId: sessionId,
    pluginId: pluginId,
    availability: availability,
    isArchived: isArchived,
    initialQuestion: initialQuestion,
  ),
);

void _leaveMarkedUnreadSession({required BuildContext context, required Session session}) =>
    closeDeletedSessionRoute(context: context, sessionId: session.id);

class const _MobileSessionDetailBody({
  required final String projectId,
  required final bool auditView,
  required final VoidCallback? onBack,
  required final String? projectName,
  required final String sessionId,
  required final String? sessionTitle,
  required final bool readOnly,
}) extends StatelessWidget {
  /// The page for a session this one links to, such as a handoff's or a
  /// fork's origin. A live session opens live, even from the archive.
  AppRoute _linkedSessionRoute({
    required String projectId,
    required String sessionId,
    required String? sessionTitle,
    required bool readOnly,
  }) {
    // A handoff can name a session in another project, whose name this screen doesn't know.
    final linkedProjectName = projectId == this.projectId ? projectName : null;
    return auditView && readOnly
        ? AppRoute.archivedSessionDetail(
            projectId: projectId,
            projectName: linkedProjectName,
            sessionId: sessionId,
            sessionTitle: sessionTitle,
          )
        : AppRoute.sessionDetail(
            projectId: projectId,
            projectName: linkedProjectName,
            sessionId: sessionId,
            readOnly: readOnly,
            sessionTitle: sessionTitle,
            fromLaunch: false,
          );
  }

  @override
  Widget build(BuildContext context) {
    final isPane = SessionSidebarShell.layoutOf(context) == SessionShellLayout.pane;
    final isImperative = isImperativePaneRoute(context);
    final showLeading = !isPane || isImperative;
    return SessionDetailPresentationScope(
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
      canShareImages: true,
      openExternalLink: openExternalLink,
      openBridgeSettings: () => context.pushRoute(const AppRoute.settings()),
      openSideChat: _openSideChat,
      openHarnessSettings: () => context.pushRoute(
        const AppRoute.settingsHarnesses(presentation: HarnessSettingsPresentation.modal),
      ),
      openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
          context.pushRoute(
            _linkedSessionRoute(
              projectId: projectId,
              sessionId: sessionId,
              sessionTitle: sessionTitle,
              readOnly: readOnly,
            ),
          ),
      returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
          returnToSessionRoute(
            context: context,
            projectId: projectId,
            sessionId: sessionId,
            route: _linkedSessionRoute(
              projectId: projectId,
              sessionId: sessionId,
              sessionTitle: sessionTitle,
              readOnly: readOnly,
            ),
          ),
      child: SessionDetailBody(
        projectId: projectId,
        sessionId: sessionId,
        sessionTitle: sessionTitle,
        readOnly: readOnly,
        banner: ConnectionBanner.maybeFor(context),
        onBack:
            onBack ??
            (showLeading ? () => isImperative ? context.pop() : context.goRoute(const AppRoute.home()) : null),
        onShowDiffs: auditView
            ? null
            : () => context.pushRoute(
                AppRoute.sessionDiffs(
                  projectId: projectId,
                  projectName: projectName,
                  sessionId: sessionId,
                ),
              ),
        pageChrome: null,
        // Audit and read-only views retain read-only inventory without session mutations.
        menuEntriesBuilder: ({required context, required session, required isBusy, required canFork}) {
          final pageEntries = [
            if (context.read<SessionDetailCubit>().state.offersMcp)
              PregoMenuItem(
                leadingIcon: TablerRegular.plug,
                title: context.loc.mcpMenuLabel,
                subtitle: null,
                isSelected: false,
                shortcutLabel: null,
                onTap: () async {
                  final state = context.read<SessionDetailCubit>().state;
                  await showMcpInventory(
                    context: context,
                    request: McpInventoryRequest(
                      pluginId: session.pluginId,
                      scope: McpSessionScope(sessionId: session.id),
                    ),
                    createService: getIt.call<McpService>,
                    authenticationService: getIt.call<McpAuthenticationService>,
                    mutationsAllowed:
                        !readOnly &&
                        !auditView &&
                        session.parentID == null &&
                        session.time?.archived == null &&
                        !(state is SessionDetailLoaded && state.isArchived),
                  );
                },
              ),
          ];
          // An archived session still forks.
          if (auditView || readOnly || session.parentID != null) {
            return [
              ...pageEntries,
              ?_sessionActions.forkMenuEntry(
                context: context,
                actions: context.read<SessionActionsCubit>(),
                session: session,
                canFork: canFork,
              ),
            ];
          }
          return _sessionActions.sessionMenuEntries(
            context: context,
            actions: context.read<SessionActionsCubit>(),
            session: session,
            isRunning: isBusy,
            canFork: canFork,
            readEntry: const SessionReadMenuMarkUnread(),
            surfaceEntries: pageEntries,
            archivesAlongside: const [],
          );
        },
        bottomControlsBuilder: ({required context, required projectId, required sessionId, required source}) =>
            MobileSessionDetailComposerControls(
              projectId: projectId,
              sessionId: sessionId,
              source: source,
            ),
      ),
    );
  }
}
