import "dart:async";

import "package:cupertino_ui/cupertino_ui.dart" show CupertinoPage;
import "package:flutter_bloc/flutter_bloc.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../features/home/home_composer_pane.dart";
import "../../features/home/home_screen.dart";
import "../../features/home/home_sidebar_footer.dart";
import "../../features/home/onboarding/bridge_onboarding.dart";
import "../../features/login/login_screen.dart";
import "../../features/new_session/new_session_screen.dart";
import "../../features/scheduled_tasks/scheduled_tasks_screen.dart";
import "../../features/sesori/sesori_agents_screen.dart";
import "../../features/sesori/sesori_home_screen.dart";
import "../../features/sesori/sesori_new_profile_screen.dart";
import "../../features/session_detail/session_detail_screen.dart";
import "../../features/session_list/archived_sessions_artwork.dart";
import "../../features/settings/check_ins_settings_screen.dart";
import "../../features/settings/computers_screen.dart";
import "../../features/settings/default_input_settings_screen.dart";
import "../../features/settings/harnesses_settings_screen.dart";
import "../../features/settings/notification_settings_screen.dart";
import "../../features/settings/profile_screen.dart";
import "../../features/settings/projects_settings_screen.dart";
import "../../features/settings/settings_screen.dart";
import "../../features/settings/skills_settings_screen.dart";
import "../../features/splash/splash_screen.dart";
import "../di/injection.dart";
import "circular_reveal_page.dart";
import "imperative_pane_route.dart";

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _signedInNavigatorKey = GlobalKey<NavigatorState>();
final _sessionShellNavigatorKey = GlobalKey<NavigatorState>();

/// The root navigator hosting every app route. Used to present app-wide UI
/// (for example backend toast guidance) without a screen context.
GlobalKey<NavigatorState> get appRootNavigatorKey => _rootNavigatorKey;

/// The navigator inside [SessionScope] that hosts every signed-in route.
GlobalKey<NavigatorState> get appSignedInNavigatorKey => _signedInNavigatorKey;

const _newSessionRouteSegment = "new";
const _sessionDetailRouteSegment = ":$projectIdPathParam/:$sessionIdPathParam";
const _settingsDefaultInputRouteSegment = "default-input";
const _settingsNotificationsRouteSegment = "notifications";
const _settingsProfileRouteSegment = "profile";
const _settingsComputersRouteSegment = "computers";
const _settingsProjectsRouteSegment = "projects";
const _settingsCheckInsRouteSegment = "check-ins";
const _settingsSkillsRouteSegment = "skills";
const _sesoriAgentsRouteSegment = "agents";
const _sesoriCalendarRouteSegment = "calendar";
const _sesoriPullRequestsRouteSegment = "pull-requests";
const _sesoriNewProfileRouteSegment = "new-profile";

extension AppRouteToGoRoute on AppRouteDef {
  /// Returns the [GoRoute] for this route definition with an exhaustive
  /// screen switch over decoded [AppRoute] values.
  GoRoute toGoRoute({List<RouteBase> routes = const []}) {
    // The login screen gets a fade-in page instead of the platform slide so
    // the splash → login hand-off reads as one continuous motion — see
    // _loginTransitionPage.
    if (this == AppRouteDef.login) {
      return GoRoute(
        path: path,
        routes: routes,
        pageBuilder: (context, state) => _loginTransitionPage(
          context: context,
          state: state,
          child: _buildScreen(context: context, state: state),
        ),
      );
    }
    // Settings presents as a full-screen modal that slides up from the bottom
    // and is closed via its X button rather than a back chevron.
    //
    // A CupertinoPage — not a MaterialPage — because only the Cupertino route
    // honours `fullscreenDialog` with the bottom-up slide. Android's default
    // page transition ignores the flag, so a MaterialPage would push settings
    // in sideways like any other screen. CupertinoPageRoute ignores the
    // platform, giving both surfaces the same modal motion.
    if (this == AppRouteDef.settings) {
      return GoRoute(
        path: path,
        routes: routes,
        pageBuilder: (context, state) => CupertinoPage<void>(
          key: state.pageKey,
          fullscreenDialog: true,
          child: _buildScreen(context: context, state: state),
        ),
      );
    }
    return GoRoute(
      path: path,
      routes: routes,
      builder: (context, state) => _buildScreen(context: context, state: state),
    );
  }

  Widget _buildScreen({required BuildContext context, required GoRouterState state}) {
    return AppRoute.fromDef(
      def: this,
      pathParams: state.pathParameters,
      queryParams: state.uri.queryParameters,
    ).screen;
  }
}

extension on AppRoute {
  /// The screen this decoded route shows. Separate from [AppRouteToGoRoute._buildScreen]
  /// so a page builder that already resolved its route — to choose a page type
  /// from the route's own parameters — builds the screen from that same
  /// instance instead of decoding the URL a second time.
  Widget get screen {
    return switch (this) {
      AppRouteArchivedSessions() ||
      AppRouteArchivedSessionDetail() => throw StateError("Archive pages belong to their flow shell"),
      AppRoutePullRequests() => throw StateError("The phone shows pull requests in a sheet, not a route"),
      AppRouteSplash() => const SplashScreen(),
      AppRouteLogin() => const LoginScreen(),
      AppRouteHome() => const HomeScreen(),
      AppRouteSesori() => SesoriHomeScreen(
        chatBuilder: ({required projectId, required sessionId}) =>
            SesoriChatSession(projectId: projectId, sessionId: sessionId),
        onSwitchComputer: switchComputer,
        onManageComputers: manageComputers,
      ),
      AppRouteSesoriAgents() => const SesoriAgentsScreen(),
      AppRouteSesoriAgent(:final agentId, :final name) => SesoriAgentScreen(agentId: agentId, name: name),
      AppRouteSesoriCalendar() => const SesoriCalendarScreen(),
      AppRouteSesoriPullRequests() => const SesoriPullRequestsScreen(),
      AppRouteSesoriNewProfile() => const SesoriNewProfileScreen(),
      AppRouteSettings() => const SettingsScreen(),
      AppRouteSettingsDefaultInput() => const DefaultInputSettingsScreen(),
      AppRouteSettingsNotifications() => const NotificationSettingsScreen(),
      AppRouteSettingsHarnesses() ||
      AppRouteSettingsHarnessDetail() => throw StateError("Harness pages belong to their flow shell"),
      AppRouteSettingsProfile() => const ProfileScreen(),
      AppRouteSettingsComputers() => const ComputersScreen(),
      AppRouteSettingsProjects() => const ProjectsSettingsScreen(),
      AppRouteSettingsCheckIns() => const CheckInsSettingsScreen(),
      AppRouteSettingsSkills() => const SkillsSettingsScreen(),
      AppRouteScheduledTasks() => const ScheduledTasksScreen(),
      AppRouteScheduledTaskDetail(:final taskId) => ScheduledTaskDetailScreen(
        key: ValueKey("scheduled-task-detail-$taskId"),
        taskId: taskId,
      ),
      AppRouteScheduledTaskEditor(:final taskId) => ScheduledTaskEditorScreen(taskId: taskId),
      AppRouteNewSession(:final projectId, :final projectName, :final entry) => NewSessionScreen(
        projectId: projectId,
        projectName: projectName,
        entry: entry,
      ),
      AppRouteSessionDetail(
        :final projectId,
        :final projectName,
        :final sessionId,
        :final sessionTitle,
        :final readOnly,
      ) =>
        SessionDetailScreen(
          auditView: false,
          onBack: null,
          projectId: projectId,
          projectName: projectName,
          sessionId: sessionId,
          sessionTitle: sessionTitle,
          readOnly: readOnly,
        ),
    };
  }
}

Page<void> buildSessionPaneTransitionPage({
  required BuildContext context,
  required GoRouterState state,
  required LocalKey pageKey,

  /// Enters with no transition, for a page that replaces one already showing
  /// its content in place. Leaving still animates.
  required bool skipsEntryTransition,
  required Widget child,
}) {
  final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 220);
  final isImperative = isImperativePaneState(context: context, state: state);
  return _SessionPanePage(
    key: pageKey,
    transitionDuration: skipsEntryTransition ? Duration.zero : duration,
    reverseTransitionDuration: duration,
    child: ImperativePaneRouteScope(isImperative: isImperative, child: child),
  );
}

/// A session pane page. A page pushed over it moves it aside as the platform's
/// pages do, but one that leaves it showing below, such as a question page
/// sliding up over it, leaves it where it is.
class const _SessionPanePage({
  required super.key,
  required super.transitionDuration,
  required super.reverseTransitionDuration,
  required super.child,
}) extends CustomTransitionPage<void> {
  this : super(transitionsBuilder: _sessionPaneTransitions);

  @override
  Route<void> createRoute(BuildContext context) => _SessionPaneRoute(settings: this);
}

class _SessionPaneRoute({required super.settings}) extends PageRoute<void> {
  _SessionPanePage get _page => switch (settings) {
    final _SessionPanePage page => page,
    _ => throw StateError("A session pane route shows a _SessionPanePage"),
  };

  @override
  Duration get transitionDuration => _page.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _page.reverseTransitionDuration;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  /// Only a page that covers this one moves it aside: a translucent route
  /// shows it, so moving it would shift it under the user's eyes and bare the
  /// strip it slid away from.
  @override
  bool canTransitionTo(TransitionRoute<dynamic> nextRoute) => nextRoute is PageRoute && nextRoute.opaque;

  @override
  Widget buildPage(BuildContext context, Animation<double> animation, Animation<double> secondaryAnimation) {
    return Semantics(scopesRoute: true, explicitChildNodes: true, child: _page.child);
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _page.transitionsBuilder(context, animation, secondaryAnimation, child);
}

/// Beside the sidebar a pane page fades; as a page of its own it moves as the
/// platform's pages do.
// ignore: no_slop_linter/prefer_required_named_parameters, matches Flutter's RouteTransitionsBuilder
Widget _sessionPaneTransitions(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (SessionSidebarShell.layoutOf(context) == SessionShellLayout.pane) {
    return FadeTransition(
      opacity: CurveTween(curve: Curves.easeInOut).animate(animation),
      child: child,
    );
  }
  final modalRoute = ModalRoute.of(context);
  if (modalRoute is! PageRoute<void>) {
    throw StateError("Session pane transitions require a PageRoute");
  }
  return Theme.of(context).pageTransitionsTheme.buildTransitions<void>(
    modalRoute,
    context,
    animation,
    secondaryAnimation,
    child,
  );
}

/// Fade-only page transition for every navigation into the login screen.
///
/// When coming from the splash screen, the splash stays visible underneath
/// while the login screen — which shares the same background — fades in on
/// top. The splash title appears to dissolve, the login text and buttons
/// fade in, and the [SesoriLogo] hero glides from the screen center to its
/// login position. Other entry points (logout, session expiry) get the same
/// fade without a hero flight.
Page<void> _loginTransitionPage({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  // Reduced motion only zeroes the duration: returning a different Page
  // subclass here would fail Page.canUpdate and recreate the login route —
  // dropping in-flight login state — if the OS setting flips while the
  // screen is shown.
  final duration = context.isReducedMotion ? Duration.zero : const Duration(milliseconds: 500);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    transitionDuration: duration,
    reverseTransitionDuration: duration,
    transitionsBuilder: (context, animation, secondaryAnimation, child) => FadeTransition(
      opacity: CurveTween(curve: Curves.easeInOut).animate(animation),
      child: child,
    ),
    child: child,
  );
}

// ---------------------------------------------------------------------------
// Type-safe navigation extensions
// ---------------------------------------------------------------------------

/// Keeps system back inside [navigatorKey]'s shell while that navigator can pop.
///
/// go_router only blocks popping a shell's outer page while the shell holds
/// more than one page, so a sheet over a shell's only page left that page
/// poppable. Android's predictive back then popped the whole shell, sheet and
/// screen together. [NavigatorPopHandler] tracks every route on the shell's
/// navigator, pageless sheets included, and hands back to it instead.
Widget _shellBackHandler({required GlobalKey<NavigatorState> navigatorKey, required Widget child}) {
  return NavigatorPopHandler<void>(
    onPopWithResult: (_) => navigatorKey.currentState?.maybePop(),
    child: child,
  );
}

extension BuildContextNavigation on BuildContext {
  void goRoute(AppRoute route) {
    // ignore: no_slop_linter/avoid_raw_go_router, typed wrapper implementation
    GoRouter.of(this).go(route.buildPath());
  }

  Future<T?> pushRoute<T extends Object?>(AppRoute route) {
    // ignore: no_slop_linter/avoid_raw_go_router, typed wrapper implementation
    return GoRouter.of(this).push<T>(route.buildPath());
  }

  void replaceRoute(AppRoute route) {
    // ignore: no_slop_linter/avoid_raw_go_router, typed wrapper implementation
    GoRouter.of(this).replace<void>(route.buildPath());
  }
}

List<RouteBase> buildAppRoutes() {
  return _buildAppRoutes(
    signedInNavigatorKey: _signedInNavigatorKey,
    sessionShellNavigatorKey: _sessionShellNavigatorKey,
  );
}

List<RouteBase> buildAppRoutesForTesting() {
  return _buildAppRoutes(
    signedInNavigatorKey: GlobalKey<NavigatorState>(),
    sessionShellNavigatorKey: GlobalKey<NavigatorState>(),
  );
}

List<RouteBase> _buildAppRoutes({
  required GlobalKey<NavigatorState> signedInNavigatorKey,
  required GlobalKey<NavigatorState> sessionShellNavigatorKey,
}) {
  return [
    AppRouteDef.splash.toGoRoute(),
    AppRouteDef.login.toGoRoute(),
    ShellRoute(
      navigatorKey: signedInNavigatorKey,
      // One scope for every signed-in route: opened with the account's first
      // route and disposed when sign-out leaves them all.
      builder: (context, state, child) => _shellBackHandler(
        navigatorKey: signedInNavigatorKey,
        child: SessionScope(
          createProjectInventory: getIt.call<ProjectInventoryService>,
          createSessionWindow: ({required mode, required projectInventory}) =>
              getIt<SessionWindowService>(param1: mode, param2: projectInventory),
          createRefreshService: ({required projectInventory, required window}) =>
              getIt<SessionListRefreshService>(param1: projectInventory, param2: window),
          sessionCleanupService: getIt<SessionCleanupService>(),
          sessionLaunchService: getIt<SessionLaunchService>(),
          connectionService: getIt<ConnectionService>(),
          filterTracker: getIt<SessionListFilterTracker>(),
          sseEventTracker: getIt<SseEventTracker>(),
          sessionUnseenTracker: getIt<SessionUnseenTracker>(),
          sessionSendTracker: getIt<SessionSendTracker>(),
          pullRequestWatchRepository: getIt<PullRequestWatchRepository>(),
          sessionRepository: getIt<SessionRepository>(),
          // Above that navigator, so its alerts join the pages' alert slot.
          alertNavigatorKey: signedInNavigatorKey,
          // The home and Archived both name the computer they reach.
          child: MultiBlocProvider(
            providers: [
              BlocProvider(
                create: (_) => BridgeIdentityCubit(
                  registeredBridgesService: getIt<RegisteredBridgesService>(),
                  connectionService: getIt<ConnectionService>(),
                  selectedComputerService: getIt<SelectedComputerService>(),
                ),
              ),
              BlocProvider(
                create: (_) => ComputerSwitcherCubit(
                  registeredBridgesService: getIt<RegisteredBridgesService>(),
                  connectionService: getIt<ConnectionService>(),
                  selectedComputerService: getIt<SelectedComputerService>(),
                  activeBridgeLocality: getIt<ActiveBridgeLocality>(),
                ),
              ),
            ],
            child: child,
          ),
        ),
      ),
      routes: _buildSignedInRoutes(sessionShellNavigatorKey: sessionShellNavigatorKey),
    ),
  ];
}

List<RouteBase> _buildSignedInRoutes({required GlobalKey<NavigatorState> sessionShellNavigatorKey}) {
  return [
    ShellRoute(
      navigatorKey: sessionShellNavigatorKey,
      // From 700 pt the home is the sidebar beside the open page; below it is
      // the first page.
      builder: (context, state, child) => _shellBackHandler(
        navigatorKey: sessionShellNavigatorKey,
        child: SessionSidebarShell(
          sidebar: HomeSidebar(selectedSessionId: state.pathParameters[sessionIdPathParam]),
          footer: ({required onCollapse}) => HomeSidebarFooter(onCollapse: onCollapse),
          child: child,
        ),
      ),
      routes: [
        GoRoute(
          path: AppRouteDef.home.path,
          pageBuilder: (context, state) => buildSessionPaneTransitionPage(
            context: context,
            state: state,
            pageKey: state.pageKey,
            skipsEntryTransition: false,
            child: Builder(
              builder: (context) => switch (SessionSidebarShell.layoutOf(context)) {
                SessionShellLayout.pane => const HomeComposerPane(),
                SessionShellLayout.pages => const HomeScreen(),
              },
            ),
          ),
          routes: [
            GoRoute(
              path: _newSessionRouteSegment,
              pageBuilder: (context, state) {
                final route = AppRouteNewSession.fromParams(queryParams: state.uri.queryParameters);
                final screen = NewSessionScreen(
                  projectId: route.projectId,
                  projectName: route.projectName,
                  entry: route.entry,
                );
                return switch (route.entry) {
                  NewSessionPlatformEntry() => buildSessionPaneTransitionPage(
                    context: context,
                    state: state,
                    pageKey: state.pageKey,
                    skipsEntryTransition: false,
                    child: screen,
                  ),
                  // Only the phone's + opens it this way, out of itself.
                  NewSessionRevealEntry(:final x, :final y) => CircularRevealPage(
                    key: state.pageKey,
                    origin: FractionalOffset(x, y),
                    fallbackTransitionsBuilder: _sessionPaneTransitions,
                    child: screen,
                  ),
                };
              },
            ),
            GoRoute(
              path: _sessionDetailRouteSegment,
              pageBuilder: (context, state) {
                final route = AppRouteSessionDetail.fromParams(
                  pathParams: state.pathParameters,
                  queryParams: state.uri.queryParameters,
                );
                return buildSessionPaneTransitionPage(
                  context: context,
                  state: state,
                  pageKey: ValueKey((state.pageKey, route.projectId, route.sessionId)),
                  skipsEntryTransition: route.fromLaunch,
                  child: SessionDetailScreen(
                    auditView: false,
                    onBack: null,
                    key: ValueKey("session-detail-${route.sessionId}"),
                    projectId: route.projectId,
                    projectName: route.projectName,
                    sessionId: route.sessionId,
                    sessionTitle: route.sessionTitle,
                    readOnly: route.readOnly,
                  ),
                );
              },
            ),
          ],
        ),
      ],
    ),
    AppRouteDef.sesori.toGoRoute(
      routes: [
        GoRoute(
          path: _sesoriAgentsRouteSegment,
          builder: (context, state) => AppRouteDef.sesoriAgents._buildScreen(context: context, state: state),
          routes: [
            GoRoute(
              path: ":$agentIdPathParam",
              builder: (context, state) => AppRouteDef.sesoriAgent._buildScreen(context: context, state: state),
            ),
          ],
        ),
        GoRoute(
          path: _sesoriCalendarRouteSegment,
          builder: (context, state) => AppRouteDef.sesoriCalendar._buildScreen(context: context, state: state),
        ),
        GoRoute(
          path: _sesoriPullRequestsRouteSegment,
          builder: (context, state) => AppRouteDef.sesoriPullRequests._buildScreen(context: context, state: state),
        ),
        GoRoute(
          path: _sesoriNewProfileRouteSegment,
          builder: (context, state) => AppRouteDef.sesoriNewProfile._buildScreen(context: context, state: state),
        ),
      ],
    ),
    buildArchivedSessionsRoute(),
    AppRouteDef.scheduledTasks.toGoRoute(
      routes: [
        GoRoute(
          path: ":$taskIdPathParam",
          builder: (context, state) => AppRouteDef.scheduledTaskDetail._buildScreen(context: context, state: state),
        ),
      ],
    ),
    AppRouteDef.scheduledTaskEditor.toGoRoute(),
    buildHarnessSettingsRoute(),
    AppRouteDef.settings.toGoRoute(
      routes: [
        GoRoute(
          path: _settingsDefaultInputRouteSegment,
          builder: (context, state) => AppRouteDef.settingsDefaultInput._buildScreen(context: context, state: state),
        ),
        GoRoute(
          path: _settingsNotificationsRouteSegment,
          builder: (context, state) => AppRouteDef.settingsNotifications._buildScreen(context: context, state: state),
        ),
        GoRoute(
          path: _settingsProfileRouteSegment,
          builder: (context, state) => AppRouteDef.settingsProfile._buildScreen(context: context, state: state),
        ),
        GoRoute(
          path: _settingsComputersRouteSegment,
          builder: (context, state) => AppRouteDef.settingsComputers._buildScreen(context: context, state: state),
        ),
        GoRoute(
          path: _settingsProjectsRouteSegment,
          builder: (context, state) => AppRouteDef.settingsProjects._buildScreen(context: context, state: state),
        ),
        GoRoute(
          path: _settingsCheckInsRouteSegment,
          builder: (context, state) => AppRouteDef.settingsCheckIns._buildScreen(context: context, state: state),
        ),
        GoRoute(
          path: _settingsSkillsRouteSegment,
          builder: (context, state) => AppRouteDef.settingsSkills._buildScreen(context: context, state: state),
        ),
      ],
    ),
  ];
}

final GoRouter appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  initialLocation: AppRouteDef.splash.path,
  redirect: (context, state) => redirectUnmatchedColdStart(state: state, router: appRouter),
  // With a route committed, go_router keeps it, so the link is ignored.
  onException: (context, state, router) => logUnmatchedRoute(uri: state.uri),
  routes: buildAppRoutes(),
);

/// Starts at splash, like a normal launch, when the app cold-starts from a
/// deep link no route matches. Nothing is committed yet, so go_router would
/// otherwise show its error page.
@visibleForTesting
String? redirectUnmatchedColdStart({required GoRouterState state, required GoRouter router}) {
  if (state.error == null || router.routerDelegate.currentConfiguration.isNotEmpty) return null;
  logUnmatchedRoute(uri: state.uri);
  return AppRouteDef.splash.path;
}

@visibleForTesting
void logUnmatchedRoute({required Uri uri}) {
  if (uri.scheme == bundleId) {
    logd("GoRouter ignoring deep link: ${uri.diagnosticOrigin}");
  } else {
    loge("GoRouter could not match route: ${uri.diagnosticOrigin}");
  }
}

/// Harness-only navigator and provider shared by overview and URL detail pages.
@visibleForTesting
ShellRoute buildHarnessSettingsRoute() {
  final navigatorKey = GlobalKey<NavigatorState>();
  void close({required BuildContext context}) {
    // The nested Navigator's context belongs to the stable outer flow page.
    final flowContext = navigatorKey.currentContext ?? (throw StateError("Harness flow is not mounted"));
    final flowRoute = ModalRoute.of(flowContext) ?? (throw StateError("Harness flow has no owning route"));
    final outerNavigator = flowRoute.navigator ?? (throw StateError("Harness flow has no navigator"));
    // Remove owned pageless sheets first, without touching the opener.
    outerNavigator.popUntil((route) => route == flowRoute);
    if (flowRoute.isFirst) {
      context.goRoute(const AppRoute.home());
    } else {
      outerNavigator.pop();
    }
  }

  return ShellRoute(
    navigatorKey: navigatorKey,
    pageBuilder: (context, state, child) {
      final presentation = AppRouteSettingsHarnesses.fromParams(queryParams: state.uri.queryParameters).presentation;
      final content = _shellBackHandler(
        navigatorKey: navigatorKey,
        child: HarnessesSettingsScreen(child: child),
      );
      return presentation == HarnessSettingsPresentation.modal
          ? CupertinoPage<void>(key: state.pageKey, fullscreenDialog: true, child: content)
          : MaterialPage<void>(key: state.pageKey, child: content);
    },
    routes: [
      GoRoute(
        path: AppRouteDef.settingsHarnesses.path,
        builder: (context, state) {
          final presentation = AppRouteSettingsHarnesses.fromParams(queryParams: state.uri.queryParameters)
              .presentation;
          return HarnessesSettingsView(
            chrome: _harnessChrome(presentation: presentation),
            connectionBanner: ConnectionBanner.maybeFor(context),
            onClose: () => close(context: context),
            onBack: () => close(context: context),
            onOpenHarness: ({required pluginId}) => context.pushRoute(
              AppRoute.settingsHarnessDetail(pluginId: pluginId, presentation: presentation),
            ),
          );
        },
        routes: [
          GoRoute(
            path: ":$pluginIdPathParam",
            builder: (context, state) {
              final route = AppRouteSettingsHarnessDetail.fromParams(
                pathParams: state.pathParameters,
                queryParams: state.uri.queryParameters,
              );
              return HarnessSettingsDetailView(
                pluginId: route.pluginId,
                onShowMcp: () => showMcpInventory(
                  context: context,
                  request: McpInventoryRequest(pluginId: route.pluginId, scope: const McpHarnessScope()),
                  createService: getIt.call<McpService>,
                  authenticationService: getIt.call<McpAuthenticationService>,
                  mutationsAllowed: true,
                ),
                chrome: _harnessChrome(presentation: route.presentation),
                connectionBanner: ConnectionBanner.maybeFor(context),
                onBack: () => context.pop(),
                onClose: () => close(context: context),
              );
            },
          ),
        ],
      ),
    ],
  );
}

/// The audit flow outside the adaptive live-session panes, pushed over Settings
/// like its other pages.
@visibleForTesting
ShellRoute buildArchivedSessionsRoute() {
  final navigatorKey = GlobalKey<NavigatorState>();
  void close({required BuildContext context}) {
    final flowContext = navigatorKey.currentContext ?? (throw StateError("Archive flow is not mounted"));
    final flowRoute = ModalRoute.of(flowContext) ?? (throw StateError("Archive flow has no owning route"));
    final outerNavigator = flowRoute.navigator ?? (throw StateError("Archive flow has no navigator"));
    outerNavigator.popUntil((route) => route == flowRoute);
    if (flowRoute.isFirst) {
      context.goRoute(const AppRoute.home());
    } else {
      outerNavigator.pop();
    }
  }

  return ShellRoute(
    navigatorKey: navigatorKey,
    pageBuilder: (context, state, child) => MaterialPage<void>(
      key: state.pageKey,
      child: _shellBackHandler(
        navigatorKey: navigatorKey,
        // Archived reads the home's shared filter (D6).
        child: ArchivedSessionsScope(
          createWindow: ({required projectInventory}) =>
              getIt<SessionWindowService>(param1: AllSessionsMode.archived, param2: projectInventory),
          createRefreshService: ({required projectInventory, required window}) =>
              getIt<SessionListRefreshService>(param1: projectInventory, param2: window),
          filterTracker: getIt<SessionListFilterTracker>(),
          sseEventTracker: getIt<SseEventTracker>(),
          sessionUnseenTracker: getIt<SessionUnseenTracker>(),
          sessionSendTracker: getIt<SessionSendTracker>(),
          child: child,
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: AppRouteDef.archivedSessions.path,
        builder: (context, state) => ArchivedSessionsView(
          emptyState: const SessionArchivedEmptyState(artwork: ArchivedSessionsArtwork()),
          disconnectedBuilder: ({required context, required state}) => DisconnectedComputerSlivers(state: state),
          exit: ArchivedSessionsExit.back,
          onExit: () => close(context: context),
          onSessionTap: ({required row}) => context.pushRoute(
            AppRoute.archivedSessionDetail(
              projectId: row.project.id,
              projectName: projectDisplayName(loc: context.loc, project: row.project),
              sessionId: row.session.id,
              sessionTitle: row.session.title,
            ),
          ),
          actionDispatcher: const SessionListActionDispatcher(
            deleteConfirmation: SessionDeleteConfirmation.sheet,
            onSessionArchived: null,
            onSessionDeleted: closeDeletedArchivedSessionRoute,
            onSessionMarkedUnread: null,
            openSession: openSentSession,
            createSessionSearch: createSendSessionSearch,
            openTaskRuns: openTaskRuns,
          ),
          createActions: ({required window}) => createSessionActionsCubit(locator: getIt, window: window),
        ),
        routes: [
          GoRoute(
            path: ":$projectIdPathParam/:$sessionIdPathParam",
            builder: (context, state) {
              final route = AppRouteArchivedSessionDetail.fromParams(
                pathParams: state.pathParameters,
                queryParams: state.uri.queryParameters,
              );
              return SessionDetailScreen(
                key: ValueKey("archived-detail-${route.sessionId}"),
                projectId: route.projectId,
                projectName: route.projectName,
                sessionId: route.sessionId,
                sessionTitle: route.sessionTitle,
                readOnly: true,
                auditView: true,
                // Back returns to the archived list, whose own Back leaves the
                // whole flow; a close control here only crowds the title.
                onBack: context.pop,
              );
            },
          ),
        ],
      ),
    ],
  );
}

/// Leaves a deleted session's detail route when that session is still
/// the current mobile location. In a narrow list route this is a no-op.
void closeDeletedSessionRoute({required BuildContext context, required String sessionId}) {
  // Deletion can finish outside a route-local context. Inspect the current
  // router location, including any navigation while the request was in flight.
  // ignore: no_slop_linter/avoid_raw_go_router, reads current route state; navigation below uses the typed extension
  final routeState = GoRouter.of(context).state;
  if (routeState.pathParameters[sessionIdPathParam] != sessionId) return;
  context.goRoute(const AppRoute.home());
}

/// A stale deletion must not move a different audit record or the live opener.
void closeDeletedArchivedSessionRoute({required BuildContext context, required String sessionId}) {
  // ignore: no_slop_linter/avoid_raw_go_router, current location identity check before typed navigation
  final state = GoRouter.of(context).state;
  if (state.fullPath != AppRouteDef.archivedSessionDetail.path) return;
  final route = AppRouteArchivedSessionDetail.fromParams(
    pathParams: state.pathParameters,
    queryParams: state.uri.queryParameters,
  );
  if (route.sessionId != sessionId) return;
  // Pop only the archive navigator; go() would discard the flow's opener.
  // ignore: no_slop_linter/avoid_navigator_of, pop owned audit pages without replacing the root stack
  Navigator.of(context).popUntil((route) => route.isFirst);
}

/// Goes back to the session a page came from, such as a fork's origin: back
/// when its page, live or archived, is the one below, so going there and back
/// never piles pages up; otherwise [route], that session's page, opens over
/// this one.
void returnToSessionRoute({
  required BuildContext context,
  required String projectId,
  required String sessionId,
  required AppRoute route,
}) {
  final locations = {
    for (final candidate in [
      AppRoute.sessionDetail(
        projectId: projectId,
        projectName: null,
        sessionId: sessionId,
        sessionTitle: null,
        readOnly: false,
        fromLaunch: false,
      ),
      AppRoute.archivedSessionDetail(projectId: projectId, projectName: null, sessionId: sessionId, sessionTitle: null),
    ])
      Uri.parse(candidate.buildPath()).path,
  };
  Iterable<RouteMatchBase> pages(List<RouteMatchBase> matches) =>
      matches.expand((match) => match is ShellRouteMatch ? pages(match.matches) : [match]);
  // ignore: no_slop_linter/avoid_raw_go_router, reads the page stack; navigation below uses the typed extension
  final router = GoRouter.of(context);
  final stack = pages(router.routerDelegate.currentConfiguration.matches).toList();
  if (stack.length >= 2 && locations.contains(stack[stack.length - 2].matchedLocation)) {
    router.pop();
  } else {
    unawaited(context.pushRoute<void>(route));
  }
}

/// Opens the session a send went into, from an alert that can outlive the
/// page that sent.
void openSentSession({required String projectId, required String projectName, required Session session}) {
  final route = AppRoute.sessionDetail(
    projectId: projectId,
    projectName: projectName,
    sessionId: session.id,
    sessionTitle: session.title,
    readOnly: false,
    fromLaunch: false,
  );
  // ignore: no_slop_linter/avoid_raw_go_router, an alert's action has no route-local context
  unawaited(appRouter.push<void>(route.buildPath()));
}

/// Opens a recurring task's page over the list or session it was asked from.
void openTaskRuns({required BuildContext context, required String taskId}) =>
    unawaited(context.pushRoute<void>(AppRoute.scheduledTaskDetail(taskId: taskId)));

/// The send sheet's session search.
SessionSearchCubit createSendSessionSearch({
  required SessionWindowService window,
  required ProjectInventoryService projectInventory,
  required String? excludedSessionId,
}) => createSessionSearchCubit(
  locator: getIt,
  window: window,
  projectInventory: projectInventory,
  excludedSessionId: excludedSessionId,
);

HarnessSettingsChrome _harnessChrome({required HarnessSettingsPresentation presentation}) => switch (presentation) {
  HarnessSettingsPresentation.modal => HarnessSettingsChrome.modal,
  HarnessSettingsPresentation.pushed => HarnessSettingsChrome.pushed,
};
