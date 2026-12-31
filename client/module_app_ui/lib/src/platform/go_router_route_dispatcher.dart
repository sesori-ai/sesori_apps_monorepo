import "dart:async";

import "package:flutter/widgets.dart";
import "package:go_router/go_router.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Surface-neutral [RouteDispatcher] backed by a product shell's [GoRouter].
///
/// The shell injects its router, its mounted-readiness fence and the navigators
/// whose popups a notification open closes; shared core code sees only
/// [RouteDispatcher] and [RouteStack].
class GoRouterRouteDispatcher implements RouteDispatcher {
  final void Function(String route) _goRoute;
  final Future<void> Function(String route) _pushRoute;
  final VoidCallback _dismissPopups;
  final VoidCallback _closeAllOverFirst;
  final Future<void> _routerReady;
  @override
  final String homePath;
  final String _signInPath;
  Future<void> _pendingNavigation = Future<void>.value();

  new({
    required GoRouter router,
    required Future<void> routerReady,
    required List<GlobalKey<NavigatorState>> popupNavigatorKeys,
    required AppRoute home,
    required AppRoute signIn,
  })
    // ignore: no_slop_linter/avoid_raw_go_router, typed RouteStack boundary
    : _goRoute = router.go,
       // ignore: no_slop_linter/avoid_raw_go_router, typed RouteStack boundary
       _pushRoute = ((route) => router.push<void>(route)),
       _dismissPopups = (() {
         for (final navigatorKey in popupNavigatorKeys) {
           navigatorKey.currentState?.popUntil((route) => !_isPopupRoute(route: route));
         }
       }),
       _closeAllOverFirst = (() {
         // The home stays the same page across a move, so replacing the stack
         // alone would leave open what was pushed over it without an address.
         final shells = router.configuration.routes.whereType<ShellRoute>().map((shell) => shell.navigatorKey);
         for (final navigatorKey in {...shells, router.routerDelegate.navigatorKey}) {
           navigatorKey.currentState?.popUntil((route) => route.isFirst);
         }
       }),
       _routerReady = routerReady,
       homePath = home.buildPath(),
       _signInPath = signIn.buildPath();

  @visibleForTesting
  new test({
    required void Function(String route) goRoute,
    required Future<void> Function(String route) pushRoute,
    required VoidCallback dismissPopups,
    required VoidCallback closeAllOverFirst,
    required Future<void> routerReady,
    required AppRoute home,
    required AppRoute signIn,
  }) : _goRoute = goRoute,
       _pushRoute = pushRoute,
       _dismissPopups = dismissPopups,
       _closeAllOverFirst = closeAllOverFirst,
       _routerReady = routerReady,
       homePath = home.buildPath(),
       _signInPath = signIn.buildPath();

  @override
  void dismissPopups() => _enqueue(
    action: _dismissPopups,
    failureMessage: "Failed to dismiss notification popups",
  );

  @override
  void returnHome() => _leaveEverythingFor(path: homePath);

  @override
  void returnToSignIn() => _leaveEverythingFor(path: _signInPath);

  void _leaveEverythingFor({required String path}) {
    _enqueue(action: _closeAllOverFirst, failureMessage: "Failed to close what was open over the pages");
    replaceStack(stack: RouteStack(paths: [path]));
  }

  @override
  void replaceStack({required RouteStack stack}) {
    if (stack.paths.isEmpty) return;
    _enqueue(
      action: () {
        _goRoute(stack.paths.first);
        for (final routePath in stack.paths.skip(1)) {
          // Awaiting a push waits until that route is popped, so later stack
          // entries must be dispatched without awaiting completion.
          unawaited(_pushRoute(routePath));
        }
      },
      failureMessage: "Failed to replace the notification route stack",
    );
  }

  void _enqueue({required VoidCallback action, required String failureMessage}) {
    _pendingNavigation = _pendingNavigation
        .then((_) async {
          await _routerReady;
          action();
        })
        .catchError((Object error, StackTrace stackTrace) {
          logw(failureMessage, error, stackTrace);
        });
  }

  @visibleForTesting
  Future<void> flushPendingForTesting() => _pendingNavigation;
}

bool _isPopupRoute<T>({required Route<T> route}) => route is PopupRoute<T>;
