import "dart:async";

import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart" show Session;
import "package:theme_prego/module_prego.dart";

import "../../features/auth_gate/auth_gate.dart";
import "../../features/home/desktop_home_pane.dart";
import "../../features/new_session/desktop_new_session_screen.dart";
import "../../features/scheduled_tasks/desktop_scheduled_task_editor_screen.dart";
import "../../features/sesori/desktop_sesori_screen.dart";
import "../../features/sessions/desktop_session_detail_screen.dart";
import "../../features/settings/desktop_settings_modal.dart";
import "../di/injection.dart";
import "../external_link.dart";
import "../widgets/desktop_cockpit_shell.dart";
import "../widgets/desktop_sidebar_expansion.dart";

/// Root navigator shared by desktop routes and app-wide presentation hosts.
final GlobalKey<NavigatorState> desktopRootNavigatorKey = GlobalKey<NavigatorState>();
final Completer<void> _desktopRouterReady = Completer<void>();
bool _desktopRouterReadyScheduled = false;

/// Completes only after the product router has mounted through its first frame.
Future<void> get desktopRouterReady => _desktopRouterReady.future;

void scheduleDesktopRouterReady() {
  if (_desktopRouterReady.isCompleted || _desktopRouterReadyScheduled) {
    return;
  }
  _desktopRouterReadyScheduled = true;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!_desktopRouterReady.isCompleted) {
      _desktopRouterReady.complete();
    }
  });
}

const _desktopSessionActions = SessionListActionDispatcher(
  deleteConfirmation: SessionDeleteConfirmation.alert,
  // An archived session is read-only, so its open page gives way to the home.
  onSessionArchived: _closeDeletedSessionRoute,
  onSessionDeleted: _closeDeletedSessionRoute,
  onSessionMarkedUnread: null,
  openSession: _openSentSession,
  createSessionSearch: _createSendSessionSearch,
  openTaskRuns: _openTaskRuns,
);

/// One routed main pane beside the sidebar, under a single authenticated shell.
/// The sidebar's shared list stays mounted across main-pane navigation.
final GoRouter desktopRouter = GoRouter(
  navigatorKey: desktopRootNavigatorKey,
  initialLocation: AppRouteDef.splash.path,
  routes: buildDesktopRoutes(),
);

@visibleForTesting
List<RouteBase> buildDesktopRoutes() => <RouteBase>[
  ShellRoute(
    builder: (BuildContext context, GoRouterState state, Widget child) => AuthGate(
      child: DesktopCockpitCubitProvider(
        child: Builder(
          // Root overlays must capture AuthGate and the cockpit's session
          // scope from inside their providers.
          builder: (context) => DesktopCockpitShell(
            selectedProjectId: state.pathParameters[projectIdPathParam],
            selectedSessionId: state.pathParameters[sessionIdPathParam],
            sessionActions: _desktopSessionActions,
            onOpenSession: ({required context, required project, required displayName, required session}) => _goRoute(
              context: context,
              route: AppRoute.sessionDetail(
                projectId: project.id,
                projectName: displayName,
                sessionId: session.id,
                sessionTitle: session.title,
                readOnly: session.time?.archived != null,
                fromLaunch: false,
              ),
            ),
            onOpenSesori: () => _goRoute(context: context, route: const AppRoute.sesori()),
            onNewSession: ({required context, required project, required displayName}) => _pushRoute(
              context: context,
              route: AppRoute.newSession(
                projectId: project.id,
                projectName: displayName,
                entry: const NewSessionEntry.platform(),
              ),
            ),
            onManageComputers: () => unawaited(
              showDesktopComputersSettings(
                context: context,
                onLogoutCompleted: _goDesktopHome,
              ),
            ),
            onOpenBridgeSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.bridge),
            onOpenSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.general),
            onOpenArchived: () => _openPage(context: context, route: const AppRoute.archivedSessions()),
            onOpenScheduled: () => _openPage(context: context, route: const AppRoute.scheduledTasks()),
            onOpenPullRequests: () => _openPage(context: context, route: const AppRoute.pullRequests()),
            onNewTask: () => _pushRoute(context: context, route: const AppRoute.scheduledTaskEditor(taskId: null)),
            onGoBack: () => _goBack(context: context),
            // A route over the page, such as a file preview, keeps its top bar
            // clear of what a hidden sidebar leaves in the corner, as pages do.
            child: TopBarLeadingClearance(
              wrap: DesktopSidebarRestoreInset.new,
              child: Builder(
                builder: (context) => SessionDetailRouteVisibility(
                  isVisible: ModalRoute.isCurrentOf(context) ?? false,
                  child: _withPageFade(context: context, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    routes: <RouteBase>[
      GoRoute(
        path: AppRouteDef.splash.path,
        redirect: (_, _) => const AppRoute.sesori().buildPath(),
      ),
      GoRoute(
        path: AppRouteDef.sesori.path,
        builder: (BuildContext context, GoRouterState state) => DesktopSesoriScreen(
          chatBuilder: ({required projectId, required sessionId}) => DesktopSessionDetailScreen(
            projectId: projectId,
            projectName: null,
            sessionId: sessionId,
            sessionTitle: null,
            readOnly: false,
            // Sesori's chat is no subtask and no fork.
            onOpenParentSession: ({required parentSessionId}) {},
            onReturnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
            onOpenSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
                _pushRoute(
                  context: context,
                  route: AppRoute.sessionDetail(
                    projectId: projectId,
                    projectName: null,
                    sessionId: sessionId,
                    sessionTitle: sessionTitle,
                    readOnly: readOnly,
                    fromLaunch: false,
                  ),
                ),
            onOpenHarnessSettings: () => _openHarnessSettings(context: context),
            onOpenBridgeSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.bridge),
            sessionActions: _desktopSessionActions,
            // Sesori's chat is the home itself: there is nowhere to leave to,
            // so it offers no Mark unread.
            onMarkedUnread: null,
            expectedDetailRoute: AppRouteDef.sesori,
            hasToolbar: false,
          ),
          onOpenSessions: () => _goRoute(context: context, route: const AppRoute.home()),
          onOpenHarnessSettings: () => showDesktopHarnessSettings(context: context, onLogoutCompleted: _goDesktopHome),
          onNewProfile: () => _pushRoute(context: context, route: const AppRoute.sesoriNewProfile()),
        ),
      ),
      GoRoute(
        path: AppRouteDef.sesoriNewProfile.path,
        builder: (BuildContext context, GoRouterState state) => DesktopSesoriNewProfileScreen(
          onBack: () => _popRouteOrGo(context: context, fallback: const AppRoute.sesori()),
          onOpenHarnessSettings: () => showDesktopHarnessSettings(context: context, onLogoutCompleted: _goDesktopHome),
        ),
      ),
      GoRoute(
        path: AppRouteDef.home.path,
        builder: (BuildContext context, GoRouterState state) => DesktopHomePane(
          onOpenSession: ({required context, required project, required displayName, required session}) => _goRoute(
            context: context,
            route: AppRoute.sessionDetail(
              projectId: project.id,
              projectName: displayName,
              sessionId: session.id,
              sessionTitle: session.title,
              readOnly: false,
              fromLaunch: false,
            ),
          ),
          onOpenHarnessSettings: () => _openHarnessSettings(context: context),
        ),
      ),
      GoRoute(
        path: AppRouteDef.archivedSessions.path,
        // Archived reads the sidebar's shared filter (D6).
        builder: (BuildContext context, GoRouterState state) => ArchivedSessionsScope(
          createWindow: ({required projectInventory}) =>
              getIt<SessionWindowService>(param1: AllSessionsMode.archived, param2: projectInventory),
          createRefreshService: ({required projectInventory, required window}) =>
              getIt<SessionListRefreshService>(param1: projectInventory, param2: window),
          filterTracker: getIt<SessionListFilterTracker>(),
          sseEventTracker: getIt<SseEventTracker>(),
          sessionUnseenTracker: getIt<SessionUnseenTracker>(),
          sessionSendTracker: getIt<SessionSendTracker>(),
          child: ArchivedSessionsView(
            emptyState: const SessionArchivedEmptyState(artwork: null),
            // The connection pill and the sidebar's recovery card already say so.
            disconnectedBuilder: ({required context, required state}) => const SliverToBoxAdapter(),
            exit: ArchivedSessionsExit.close,
            onExit: () => _popRouteOrGo(context: context, fallback: const AppRoute.home()),
            onSessionTap: ({required row}) => _pushRoute(
              context: context,
              route: AppRoute.sessionDetail(
                projectId: row.project.id,
                projectName: projectDisplayName(loc: context.loc, project: row.project),
                sessionId: row.session.id,
                sessionTitle: row.session.title,
                readOnly: true,
                fromLaunch: false,
              ),
            ),
            actionDispatcher: const SessionListActionDispatcher(
              deleteConfirmation: SessionDeleteConfirmation.alert,
              onSessionArchived: null,
              onSessionDeleted: null,
              onSessionMarkedUnread: null,
              openSession: _openSentSession,
              createSessionSearch: _createSendSessionSearch,
              openTaskRuns: _openTaskRuns,
            ),
            createActions: ({required window}) => createSessionActionsCubit(locator: getIt, window: window),
          ),
        ),
      ),
      GoRoute(
        path: AppRouteDef.scheduledTasks.path,
        builder: (BuildContext context, GoRouterState state) => ScheduledTasksView(
          createCubit: () => ScheduledTasksCubit(
            repository: getIt<ScheduledTaskRepository>(),
            connectionService: getIt<ConnectionService>(),
            timeZoneSource: getIt<DeviceTimeZoneSource>(),
          ),
          exit: ScheduledPageExit.close,
          onExit: () => _popRouteOrGo(context: context, fallback: const AppRoute.home()),
          onOpenTask: ({required taskId}) => _pushRoute(
            context: context,
            route: AppRoute.scheduledTaskDetail(taskId: taskId),
          ),
          onNewTask: () => _pushRoute(context: context, route: const AppRoute.scheduledTaskEditor(taskId: null)),
        ),
      ),
      GoRoute(
        path: AppRouteDef.pullRequests.path,
        builder: (BuildContext context, GoRouterState state) => PullRequestWatchesPage(
          onExit: () => _popRouteOrGo(context: context, fallback: const AppRoute.home()),
          openExternalLink: openDesktopExternalLink,
          onOpenSession: ({required projectId, required projectName, required sessionId, required sessionTitle}) =>
              _pushRoute(
                context: context,
                route: AppRoute.sessionDetail(
                  projectId: projectId,
                  projectName: projectName,
                  sessionId: sessionId,
                  sessionTitle: sessionTitle,
                  readOnly: false,
                  fromLaunch: false,
                ),
              ),
        ),
      ),
      GoRoute(
        path: AppRouteDef.scheduledTaskEditor.path,
        builder: (BuildContext context, GoRouterState state) {
          final route = AppRouteScheduledTaskEditor.fromParams(queryParams: state.uri.queryParameters);
          void leave() => _popRouteOrGo(context: context, fallback: const AppRoute.scheduledTasks());
          return DesktopScheduledTaskEditorScreen(
            key: ValueKey("scheduled-task-editor-${route.taskId}"),
            taskId: route.taskId,
            onBack: leave,
            onSaved: leave,
            onOpenHarnessSettings: () => _openHarnessSettings(context: context),
          );
        },
      ),
      GoRoute(
        path: AppRouteDef.scheduledTaskDetail.path,
        builder: (BuildContext context, GoRouterState state) {
          final route = AppRouteScheduledTaskDetail.fromParams(pathParams: state.pathParameters);
          void leave() => _popRouteOrGo(context: context, fallback: const AppRoute.scheduledTasks());
          return ScheduledTaskDetailView(
            key: ValueKey("scheduled-task-detail-${route.taskId}"),
            createCubit: () => ScheduledTaskDetailCubit(
              repository: getIt<ScheduledTaskRepository>(),
              connectionService: getIt<ConnectionService>(),
              timeZoneSource: getIt<DeviceTimeZoneSource>(),
              taskId: route.taskId,
            ),
            onBack: leave,
            onDeleted: leave,
            onEdit: () => _pushRoute(
              context: context,
              route: AppRoute.scheduledTaskEditor(taskId: route.taskId),
            ),
            onOpenSession: ({required projectId, required projectName, required sessionId}) => _pushRoute(
              context: context,
              route: AppRoute.sessionDetail(
                projectId: projectId,
                projectName: projectName,
                sessionId: sessionId,
                sessionTitle: null,
                readOnly: false,
                fromLaunch: false,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRouteDef.newSession.path,
        // Every desktop entry names its project; one without goes home.
        redirect: (_, state) =>
            _decodeNewSessionRoute(state: state).projectId == null ? const AppRoute.home().buildPath() : null,
        builder: (BuildContext context, GoRouterState state) {
          final route = _decodeNewSessionRoute(state: state);
          final projectId = route.projectId ?? (throw StateError("A new session without a project redirects home"));
          return DesktopNewSessionScreen(
            projectId: projectId,
            projectName: route.projectName,
            onBack: () => _popRouteOrGo(context: context, fallback: const AppRoute.home()),
            onOpenHarnessSettings: () => _openHarnessSettings(context: context),
            onSessionCreated: ({required session, required project}) => _replaceRoute(
              context: context,
              route: AppRoute.sessionDetail(
                projectId: project.id,
                projectName: project.name,
                sessionId: session.id,
                sessionTitle: session.title,
                readOnly: false,
                fromLaunch: false,
              ),
            ),
          );
        },
      ),
      GoRoute(
        path: AppRouteDef.sessionDetail.path,
        builder: (BuildContext context, GoRouterState state) {
          final route = _decodeSessionDetailRoute(state: state);
          return DesktopSessionDetailScreen(
            key: ValueKey((projectId: route.projectId, sessionId: route.sessionId)),
            projectId: route.projectId,
            projectName: route.projectName,
            sessionId: route.sessionId,
            sessionTitle: route.sessionTitle,
            readOnly: route.readOnly,
            // A subtask pushed over its parent pops back there with the transcript kept; one reached
            // any other way (the sidebar, a notification) opens its parent.
            onOpenParentSession: ({required parentSessionId}) {
              final parent = AppRoute.sessionDetail(
                projectId: route.projectId,
                projectName: route.projectName,
                sessionId: parentSessionId,
                sessionTitle: null,
                readOnly: false,
                fromLaunch: false,
              );
              if (_pageBelowIs(context: context, route: parent)) {
                context.pop();
              } else {
                _goRoute(context: context, route: parent);
              }
            },
            // A fork opened over its origin goes back there; one reached any other way selects its origin.
            onReturnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {
              final origin = AppRoute.sessionDetail(
                projectId: projectId,
                projectName: projectId == route.projectId ? route.projectName : null,
                sessionId: sessionId,
                sessionTitle: sessionTitle,
                readOnly: readOnly,
                fromLaunch: false,
              );
              if (_pageBelowIs(context: context, route: origin)) {
                context.pop();
              } else {
                _goRoute(context: context, route: origin);
              }
            },
            onOpenHarnessSettings: () => _openHarnessSettings(context: context),
            onOpenBridgeSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.bridge),
            sessionActions: _desktopSessionActions,
            onMarkedUnread: () => _goRoute(context: context, route: const AppRoute.home()),
            expectedDetailRoute: AppRouteDef.sessionDetail,
            hasToolbar: true,
            onOpenSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
                _pushRoute(
                  context: context,
                  route: AppRoute.sessionDetail(
                    projectId: projectId,
                    // A handoff can name a session in another project.
                    projectName: projectId == route.projectId ? route.projectName : null,
                    sessionId: sessionId,
                    sessionTitle: sessionTitle,
                    readOnly: readOnly,
                    fromLaunch: false,
                  ),
                ),
          );
        },
      ),
    ],
  ),
];

/// Main-pane pages cross-fade in place, the way desktop apps swap content; the
/// sidebar never moves. Reduced motion switches instantly.
Widget _withPageFade({required BuildContext context, required Widget child}) {
  final fade = prefersReducedMotion(context)
      ? const _PageFade(transitionDuration: Duration.zero)
      : const _PageFade(transitionDuration: Duration(milliseconds: 120));
  return Theme(
    data: Theme.of(context).copyWith(
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {for (final platform in TargetPlatform.values) platform: fade},
      ),
    ),
    child: child,
  );
}

class const _PageFade({@override required final Duration transitionDuration}) extends PageTransitionsBuilder {
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation.drive(CurveTween(curve: pregoPointerEnterCurve)),
    child: child,
  );
}

AppRouteNewSession _decodeNewSessionRoute({required GoRouterState state}) {
  return AppRouteNewSession.fromParams(queryParams: state.uri.queryParameters);
}

AppRouteSessionDetail _decodeSessionDetailRoute({required GoRouterState state}) {
  return AppRouteSessionDetail.fromParams(pathParams: state.pathParameters, queryParams: state.uri.queryParameters);
}

void _openSettings({required BuildContext context, required DesktopSettingsTab initialTab}) {
  unawaited(
    showDesktopSettingsModal(
      context: context,
      initialTab: initialTab,
      onLogoutCompleted: _goDesktopHome,
    ),
  );
}

void _openHarnessSettings({required BuildContext context}) {
  unawaited(
    showDesktopHarnessSettings(
      context: context,
      onLogoutCompleted: _goDesktopHome,
    ),
  );
}

/// Pushes a page such as Archived or a task's page over the current page,
/// which its close returns to. Already on that page, it keeps the one page.
void _openPage({required BuildContext context, required AppRoute route}) {
  // ignore: no_slop_linter/avoid_raw_go_router, desktop router's typed route boundary
  final router = GoRouter.of(context);
  if (router.state.uri.path == route.buildPath()) return;
  // ignore: no_slop_linter/avoid_raw_go_router, desktop router's typed route boundary
  unawaited(router.push<void>(route.buildPath()));
}

void _closeDeletedSessionRoute({required BuildContext context, required String sessionId}) {
  // The list's context need not belong to the current detail route.
  // ignore: no_slop_linter/avoid_raw_go_router, reads current route state inside the typed routing boundary
  final routeState = GoRouter.of(context).state;
  if (routeState.pathParameters[sessionIdPathParam] != sessionId) return;
  _goRoute(context: context, route: const AppRoute.home());
}

/// Opens the session a send went into, from an alert that can outlive the
/// page that sent.
void _openSentSession({required String projectId, required String projectName, required Session session}) {
  final route = AppRoute.sessionDetail(
    projectId: projectId,
    projectName: projectName,
    sessionId: session.id,
    sessionTitle: session.title,
    readOnly: false,
    fromLaunch: false,
  );
  // ignore: no_slop_linter/avoid_raw_go_router, an alert's action has no route-local context
  desktopRouter.go(route.buildPath());
}

/// Opens a recurring task's page in the main pane.
void _openTaskRuns({required BuildContext context, required String taskId}) => _openPage(
  context: context,
  route: AppRoute.scheduledTaskDetail(taskId: taskId),
);

/// The send sheet's session search.
SessionSearchCubit _createSendSessionSearch({
  required SessionWindowService window,
  required ProjectInventoryService projectInventory,
  required String? excludedSessionId,
}) => createSessionSearchCubit(
  locator: getIt,
  window: window,
  projectInventory: projectInventory,
  excludedSessionId: excludedSessionId,
);

void _goDesktopHome() {
  // ignore: no_slop_linter/avoid_raw_go_router, desktop router's typed route boundary
  desktopRouter.go(const AppRoute.sesori().buildPath());
}

void _goRoute({required BuildContext context, required AppRoute route}) {
  // ignore: no_slop_linter/avoid_raw_go_router, desktop router's typed route boundary
  GoRouter.of(context).go(route.buildPath());
}

void _pushRoute({required BuildContext context, required AppRoute route}) {
  // ignore: no_slop_linter/avoid_raw_go_router, desktop router's typed route boundary
  unawaited(GoRouter.of(context).push<void>(route.buildPath()));
}

void _replaceRoute({required BuildContext context, required AppRoute route}) {
  // ignore: no_slop_linter/avoid_raw_go_router, desktop router's typed route boundary
  GoRouter.of(context).replace<void>(route.buildPath());
}

void _popRouteOrGo({required BuildContext context, required AppRoute fallback}) {
  if (context.canPop()) {
    context.pop();
    return;
  }
  _goRoute(context: context, route: fallback);
}

/// Whether the page under the current one is [route], so popping lands on it.
bool _pageBelowIs({required BuildContext context, required AppRoute route}) {
  Iterable<RouteMatchBase> pages(List<RouteMatchBase> matches) =>
      matches.expand((match) => match is ShellRouteMatch ? pages(match.matches) : [match]);
  // ignore: no_slop_linter/avoid_raw_go_router, desktop router's typed route boundary
  final stack = pages(GoRouter.of(context).routerDelegate.currentConfiguration.matches).toList();
  return stack.length >= 2 && stack[stack.length - 2].matchedLocation == Uri.parse(route.buildPath()).path;
}

/// Goes back as a system back would: the page is asked first, so one with a
/// screen open over it, such as Prompts, closes that screen instead of leaving.
void _goBack({required BuildContext context}) {
  // ignore: no_slop_linter/avoid_raw_go_router, desktop router's typed route boundary
  unawaited(GoRouter.of(context).routerDelegate.popRoute());
}
