import "dart:async";

import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:theme_prego/module_prego.dart";

import "../../features/auth_gate/auth_gate.dart";
import "../../features/sesori/desktop_sesori_chat_opening.dart";
import "../../features/sesori/desktop_sesori_screen.dart";
import "../../features/sessions/desktop_session_detail_screen.dart";
import "../../features/settings/desktop_settings_modal.dart";
import "../../features/settings/desktop_update_check_request_listener.dart";
import "../widgets/desktop_cockpit_shell.dart";
import "../widgets/desktop_title_line.dart";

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

/// One routed main pane under a single authenticated shell, whose title-line
/// controls stay mounted across navigation.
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
        // Root overlays must capture AuthGate and the cockpit's session
        // scope from inside their providers.
        child: DesktopUpdateCheckRequestListener(
          onRequested: ({required context}) =>
              showDesktopUpdateSettings(context: context, onLogoutCompleted: _goDesktopHome),
          child: Builder(
            builder: (context) => DesktopCockpitShell(
              onSesoriHome: state.uri.path == AppRouteDef.sesori.path,
              onManageComputers: () => unawaited(
                showDesktopComputersSettings(
                  context: context,
                  onLogoutCompleted: _goDesktopHome,
                ),
              ),
              onOpenBridgeSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.bridge),
              onOpenSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.general),
              onGoBack: () => _goBack(context: context),
              onOpenSesori: () => _goRoute(context: context, route: const AppRoute.sesori()),
              // A route over the page, such as a file preview, keeps its top bar
              // clear of the title line's controls, as pages do.
              child: TopBarLeadingClearance(
                wrap: DesktopTitleLineInset.new,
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
    ),
    routes: <RouteBase>[
      GoRoute(
        path: AppRouteDef.splash.path,
        redirect: (_, _) => const AppRoute.sesori().buildPath(),
      ),
      GoRoute(
        path: AppRouteDef.sesori.path,
        builder: (BuildContext context, GoRouterState state) => DesktopSesoriScreen(
          chatBuilder: ({required projectId, required sessionId}) => DesktopSesoriChatOpening(
            sessionId: sessionId,
            child: DesktopSessionDetailScreen(
              projectId: projectId,
              projectName: null,
              sessionId: sessionId,
              sessionTitle: null,
              readOnly: false,
              // Sesori's chat is no subtask and no fork, and has no toolbar to
              // lead back to itself.
              onOpenSesori: () {},
              onOpenParentSession: ({required parentSessionId}) {},
              onReturnToSession: ({
                required projectId,
                required sessionId,
                required sessionTitle,
                required readOnly,
              }) {},
              onOpenSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
                  _pushRoute(
                    context: context,
                    route: AppRoute.sessionDetail(
                      projectId: projectId,
                      projectName: null,
                      sessionId: sessionId,
                      sessionTitle: sessionTitle,
                      readOnly: readOnly,
                    ),
                  ),
              onOpenHarnessSettings: () => _openHarnessSettings(context: context),
              onOpenBridgeSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.bridge),
              expectedDetailRoute: AppRouteDef.sesori,
              hasToolbar: false,
            ),
          ),
          onOpenSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.general),
          onOpenAccountSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.account),
          onOpenHarness: ({required pluginId}) =>
              showDesktopHarnessSettings(context: context, pluginId: pluginId, onLogoutCompleted: _goDesktopHome),
          onNewProfile: () => _pushRoute(context: context, route: const AppRoute.sesoriNewProfile()),
          onOpenSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
              _pushRoute(
                context: context,
                route: AppRoute.sessionDetail(
                  projectId: projectId,
                  projectName: null,
                  sessionId: sessionId,
                  sessionTitle: sessionTitle,
                  readOnly: readOnly,
                ),
              ),
        ),
      ),
      GoRoute(
        path: AppRouteDef.sesoriNewProfile.path,
        builder: (BuildContext context, GoRouterState state) => DesktopSesoriNewProfileScreen(
          onBack: () => _popRouteOrGo(context: context, fallback: const AppRoute.sesori()),
          onOpenHarnessSettings: () =>
              showDesktopHarnessSettings(context: context, pluginId: null, onLogoutCompleted: _goDesktopHome),
        ),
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
            // A session reached from its notification or a handoff goes back
            // to Sesori's chat from its toolbar.
            onOpenSesori: () => _goRoute(context: context, route: const AppRoute.sesori()),
            // A subtask pushed over its parent pops back there with the transcript kept; one reached
            // any other way (a notification) opens its parent.
            onOpenParentSession: ({required parentSessionId}) {
              final parent = AppRoute.sessionDetail(
                projectId: route.projectId,
                projectName: route.projectName,
                sessionId: parentSessionId,
                sessionTitle: null,
                readOnly: false,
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
              );
              if (_pageBelowIs(context: context, route: origin)) {
                context.pop();
              } else {
                _goRoute(context: context, route: origin);
              }
            },
            onOpenHarnessSettings: () => _openHarnessSettings(context: context),
            onOpenBridgeSettings: () => _openSettings(context: context, initialTab: DesktopSettingsTab.bridge),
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
                  ),
                ),
          );
        },
      ),
    ],
  ),
];

/// Main-pane pages cross-fade in place, the way desktop apps swap content; the
/// title line's controls never move. Reduced motion switches instantly.
Widget _withPageFade({required BuildContext context, required Widget child}) {
  final fade = prefersReducedMotion(context)
      ? const DesktopPageFade(transitionDuration: Duration.zero)
      : const DesktopPageFade(transitionDuration: Duration(milliseconds: 120));
  return Theme(
    data: Theme.of(context).copyWith(
      pageTransitionsTheme: PageTransitionsTheme(
        builders: {for (final platform in TargetPlatform.values) platform: fade},
      ),
    ),
    child: child,
  );
}

/// A desktop page's transition: a fade, and the page's text selectable.
@visibleForTesting
class const DesktopPageFade({@override required final Duration transitionDuration}) extends PageTransitionsBuilder {
  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => FadeTransition(
    opacity: animation.drive(CurveTween(curve: pregoPointerEnterCurve)),
    // A desktop page's text is selectable, as in desktop apps; its controls
    // keep their clicks and stay out of the selection. One area per page, so
    // Select All and Copy never reach a page hidden under it.
    child: PregoRouteSelectionArea(route: route, child: child),
  );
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
      pluginId: null,
      onLogoutCompleted: _goDesktopHome,
    ),
  );
}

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
