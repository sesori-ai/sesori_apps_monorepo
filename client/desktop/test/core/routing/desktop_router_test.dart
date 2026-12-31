import "dart:async";

import "package:flutter/services.dart";
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_desktop/core/routing/desktop_router.dart";
import "package:sesori_desktop/core/widgets/desktop_cockpit_shell.dart";
import "package:sesori_desktop/core/widgets/desktop_command_palette.dart";
import "package:sesori_desktop/features/auth_gate/auth_gate.dart";
import "package:sesori_desktop/features/sesori/desktop_sesori_screen.dart";
import "package:sesori_desktop/features/sessions/desktop_session_detail_screen.dart";
import "package:sesori_desktop/features/settings/desktop_update_check_request_listener.dart";
import "package:theme_prego/module_prego.dart";

void main() {
  test("main-pane routes are siblings and Sesori is the home", () {
    final shell = buildDesktopRoutes().single as ShellRoute;
    final pages = shell.routes.whereType<GoRoute>().toList();
    for (final def in [
      AppRouteDef.sesori,
      AppRouteDef.sesoriNewProfile,
      AppRouteDef.sessionDetail,
    ]) {
      final page = pages.singleWhere((page) => page.path == def.path);
      expect(page.routes, isEmpty);
    }
    expect(
      (_routeWithPath(AppRouteDef.sesori.path).builder ?? fail("no builder"))(
        _FakeBuildContext(),
        _FakeGoRouterState(),
      ),
      isA<DesktopSesoriScreen>(),
    );
  });

  testWidgets("the actual cockpit boundary tracks root popups above retained nested pages", (tester) async {
    final router = GoRouter(
      initialLocation: AppRouteDef.sesori.path,
      routes: [
        ShellRoute(
          builder: (context, state, child) => _paneBoundary(context: context, state: state, child: child),
          routes: [
            GoRoute(
              path: AppRouteDef.sesori.path,
              builder: (context, _) => Text("visible:${SessionDetailRouteVisibility.isVisibleOf(context: context)}"),
            ),
          ],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    final element = tester.element(find.text("visible:true"));
    showDialog<void>(
      context: element,
      builder: (_) => const Dialog(child: Text("popup")),
    );
    await tester.pumpAndSettle();
    expect(find.text("visible:false"), findsOneWidget);
    expect(ModalRoute.of(element)?.isCurrent, isTrue);
    final dispatcher = GoRouterRouteDispatcher(
      router: router,
      routerReady: Future<void>.value(),
      home: const AppRoute.sesori(),
      signIn: const AppRoute.sesori(),
      popupNavigatorKeys: [router.routerDelegate.navigatorKey],
    );
    dispatcher.dismissPopups();
    await dispatcher.flushPendingForTesting();
    await tester.pumpAndSettle();
    expect(find.text("popup"), findsNothing);
    expect(tester.element(find.text("visible:true")), same(element));
  });

  testWidgets("returning home closes the pages over it in the pane and the popups above", (tester) async {
    final shell = buildDesktopRoutes().single as ShellRoute;
    final router = GoRouter(
      initialLocation: AppRouteDef.sesori.path,
      routes: [
        ShellRoute(
          navigatorKey: shell.navigatorKey,
          builder: (context, state, child) => _paneBoundary(context: context, state: state, child: child),
          routes: [GoRoute(path: AppRouteDef.sesori.path, builder: (_, _) => const Text("home"))],
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    // ignore: no_slop_linter/avoid_navigator_of, no_slop_linter/avoid_raw_go_router, as the home opens an agent's page
    Navigator.of(tester.element(find.text("home"))).push(
      MaterialPageRoute<void>(builder: (_) => const Text("agent page")),
    );
    await tester.pumpAndSettle();
    showDialog<void>(
      context: tester.element(find.text("agent page")),
      builder: (_) => const Dialog(child: Text("popup")),
    );
    await tester.pumpAndSettle();
    expect(find.text("popup"), findsOneWidget);

    final dispatcher = GoRouterRouteDispatcher(
      router: router,
      routerReady: Future<void>.value(),
      home: const AppRoute.sesori(),
      signIn: const AppRoute.sesori(),
      popupNavigatorKeys: [router.routerDelegate.navigatorKey],
    );
    dispatcher.returnHome();
    await dispatcher.flushPendingForTesting();
    await tester.pumpAndSettle();

    expect(find.text("popup"), findsNothing);
    expect(find.text("agent page"), findsNothing);
    expect(find.text("home"), findsOneWidget);
  });

  for (final reducedMotion in [false, true]) {
    testWidgets(
      reducedMotion ? "main-pane pages switch at once under reduced motion" : "main-pane pages cross-fade in 120 ms",
      (tester) async {
        if (reducedMotion) {
          tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
            disableAnimations: true,
          );
          addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
        }
        final router = GoRouter(
          initialLocation: "/a",
          routes: [
            ShellRoute(
              builder: (context, state, child) => _paneBoundary(context: context, state: state, child: child),
              routes: [
                GoRoute(path: "/a", builder: (_, _) => const Text("a")),
                GoRoute(path: "/b", builder: (_, _) => const Text("b")),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(MaterialApp.router(routerConfig: router));
        unawaited(router.push<void>("/b"));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 75));

        final page = tester.element(find.text("b"));
        expect(ModalRoute.of(page)?.transitionDuration, Duration(milliseconds: reducedMotion ? 0 : 120));
        final fade = tester.widget<FadeTransition>(
          find.ancestor(of: find.text("b"), matching: find.byType(FadeTransition)).first,
        );
        expect(fade.opacity.value, reducedMotion ? 1 : closeTo(pregoPointerEnterCurve.transform(75 / 120), 0.01));
        // Mid-fade the page underneath still shows; reduced motion has already hidden it.
        expect(find.text("a"), reducedMotion ? findsNothing : findsOneWidget);
        await tester.pumpAndSettle();
        expect(find.text("a"), findsNothing);
      },
    );
  }

  testWidgets("notification opens dismiss popups while preserving or replacing the canonical stack", (tester) async {
    final router = _callbackRouter(initialRoute: const AppRoute.splash());
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRouteDef.sesori.path);
    final dispatcher = GoRouterRouteDispatcher(
      router: router,
      routerReady: Future<void>.value(),
      home: const AppRoute.sesori(),
      signIn: const AppRoute.sesori(),
      popupNavigatorKeys: [router.routerDelegate.navigatorKey],
    );
    dispatcher.replaceStack(
      stack: RouteStack(
        paths: [
          const AppRoute.sesori(),
          _detail(readOnly: false),
        ].map((route) => route.buildPath()).toList(),
      ),
    );
    await dispatcher.flushPendingForTesting();
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), _detail(readOnly: false).buildPath());
    final opener = tester.element(find.text("main session"));
    showDialog<void>(
      context: opener,
      builder: (_) => const Dialog(child: Text("popup")),
    );
    await tester.pumpAndSettle();
    // Same-session reveal, then a no-popup reveal, retain the page and Back stack.
    for (var attempt = 0; attempt < 2; attempt++) {
      dispatcher.dismissPopups();
      await dispatcher.flushPendingForTesting();
      await tester.pumpAndSettle();
      expect(find.text("popup"), findsNothing);
      expect(tester.element(find.text("main session")), same(opener));
      expect(router.canPop(), isTrue);
    }
    const other = AppRoute.sessionDetail(
      projectId: "p",
      projectName: null,
      sessionId: "other",
      sessionTitle: null,
      readOnly: false,
    );
    showDialog<void>(
      context: opener,
      builder: (_) => const Dialog(child: Text("popup")),
    );
    await tester.pumpAndSettle();
    dispatcher.dismissPopups();
    dispatcher.replaceStack(
      stack: RouteStack(
        paths: [const AppRoute.sesori(), other].map((route) => route.buildPath()).toList(),
      ),
    );
    await dispatcher.flushPendingForTesting();
    await tester.pumpAndSettle();
    expect(find.text("popup"), findsNothing);
    expect(router.state.uri.toString(), other.buildPath());
    router.pop();
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRouteDef.sesori.path);
    expect(find.text("home"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets("Cmd/Ctrl+[ returns a pushed child to its parent and does nothing on a direct page", (tester) async {
    final router = _callbackRouter(initialRoute: _detail(readOnly: true));
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text("open child"));
    await tester.pumpAndSettle();
    expect(router.state.pathParameters[sessionIdPathParam], "child");
    await _commandBracket(tester);
    expect(router.state.uri.toString(), _detail(readOnly: true).buildPath());
    await _commandBracket(tester);
    expect(router.state.uri.toString(), _detail(readOnly: true).buildPath());
  });

  testWidgets("Cmd/Ctrl+[ closes what a page has open before it leaves the page", (tester) async {
    final router = _callbackRouter(initialRoute: _detail(readOnly: true));
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text("open overlay"));
    await tester.pumpAndSettle();
    await _commandBracket(tester);
    expect(find.text("overlay open"), findsNothing, reason: "a direct page closes its screen");

    await tester.tap(find.text("open child"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("open overlay").last);
    await tester.pumpAndSettle();
    await _commandBracket(tester);
    expect(router.state.pathParameters[sessionIdPathParam], "child");
    expect(find.text("overlay open"), findsNothing);
    await _commandBracket(tester);
    expect(router.state.uri.toString(), _detail(readOnly: true).buildPath());
  });

  testWidgets("Main session pops to the parent under it and otherwise opens the parent", (tester) async {
    final router = _callbackRouter(initialRoute: _detail(readOnly: false));
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text("open child"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("main session"));
    await tester.pumpAndSettle();
    expect(router.state.uri.toString(), _detail(readOnly: false).buildPath());
    expect(router.canPop(), isFalse);

    // A child stacked over the home (a notification's stack) opens its parent instead.
    router.go(const AppRoute.sesori().buildPath());
    await tester.pumpAndSettle();
    unawaited(
      router.push<void>(
        const AppRoute.sessionDetail(
          projectId: "p",
          projectName: "UI / Core",
          sessionId: "child",
          sessionTitle: "Child",
          readOnly: true,
        ).buildPath(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text("main session"));
    await tester.pumpAndSettle();
    expect(router.state.pathParameters[sessionIdPathParam], "s");
  });

  testWidgets("a session's Sesori breadcrumb lands on Sesori's home, however the session was reached", (
    tester,
  ) async {
    final router = _callbackRouter(initialRoute: _detail(readOnly: false));
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text("open child"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("sesori").last);
    await tester.pumpAndSettle();
    expect(router.state.uri.path, const AppRoute.sesori().buildPath());
    expect(find.text("home"), findsOneWidget);
    expect(router.canPop(), isFalse);
  });

  testWidgets("a fork returns to the origin under it and otherwise selects the origin", (tester) async {
    final router = _callbackRouter(initialRoute: const AppRoute.sesori());
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    unawaited(router.push<void>(_detail(readOnly: false).buildPath()));
    await tester.pumpAndSettle();
    unawaited(router.push<void>(_fork.buildPath()));
    await tester.pumpAndSettle();
    await tester.tap(find.text("fork origin"));
    await tester.pumpAndSettle();
    // Popped: the home is still under the origin.
    expect(router.state.uri.toString(), _detail(readOnly: false).buildPath());
    expect(router.canPop(), isTrue);

    // A fork reached from the home selects its origin, replacing the stack.
    router.go(const AppRoute.sesori().buildPath());
    await tester.pumpAndSettle();
    unawaited(router.push<void>(_fork.buildPath()));
    await tester.pumpAndSettle();
    await tester.tap(find.text("fork origin"));
    await tester.pumpAndSettle();
    expect(router.state.pathParameters[sessionIdPathParam], "s");
    expect(router.canPop(), isFalse);
  });
}

Iterable<_RouteRegistration> _routeRegistrations({
  List<RouteBase>? routes,
  String parentPath = "",
}) sync* {
  for (final route in routes ?? buildDesktopRoutes()) {
    switch (route) {
      case GoRoute(:final path, :final routes):
        final fullPath = path.startsWith("/") ? path : "${parentPath.endsWith("/") ? parentPath : "$parentPath/"}$path";
        yield _RouteRegistration(path: fullPath, route: route);
        yield* _routeRegistrations(routes: routes, parentPath: fullPath);
      case ShellRoute(:final routes):
        yield* _routeRegistrations(routes: routes, parentPath: parentPath);
      case StatefulShellRoute():
        throw UnsupportedError("Desktop routing does not use StatefulShellRoute");
    }
  }
}

/// The production main-pane boundary, without production DI.
Widget _paneBoundary({required BuildContext context, required GoRouterState state, required Widget child}) {
  final shell = buildDesktopRoutes().single as ShellRoute;
  final gate = shell.builder?.call(context, state, child);
  if (gate is! AuthGate) fail("The desktop shell must start with its AuthGate");
  final provider = gate.child as DesktopCockpitCubitProvider;
  return (((provider.child as DesktopUpdateCheckRequestListener).child as Builder).builder(
    context,
  ) as DesktopCockpitShell).child;
}

GoRoute _routeWithPath(String path) {
  return _routeRegistrations().singleWhere((registration) => registration.path == path).route;
}

class const _RouteRegistration({required final String path, required final GoRoute route});

class _FakeBuildContext() extends Fake implements BuildContext;

class _FakeGoRouterState() extends Fake implements GoRouterState {
  @override
  final Uri uri = Uri(path: "/");
}

const _fork = AppRoute.sessionDetail(
  projectId: "p",
  projectName: "UI / Core",
  sessionId: "fork",
  sessionTitle: "A session (fork)",
  readOnly: false,
);
AppRoute _detail({required bool readOnly}) => AppRoute.sessionDetail(
  projectId: "p",
  projectName: "UI / Core",
  sessionId: "s",
  sessionTitle: "A session",
  readOnly: readOnly,
);

/// Exercise production route decoders/callbacks without constructing auth,
/// transport, or backend-owning screen providers. Content is tested separately.
GoRouter _callbackRouter({required AppRoute initialRoute}) {
  final shell = buildDesktopRoutes().single as ShellRoute;
  return GoRouter(
    initialLocation: initialRoute.buildPath(),
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          final cockpit = _cockpit(context: context, state: state);
          return CallbackShortcuts(
            bindings: {desktopShortcut(key: LogicalKeyboardKey.bracketLeft): cockpit.onGoBack},
            child: Focus(autofocus: true, child: child),
          );
        },
        routes: [
          for (final page in shell.routes.whereType<GoRoute>())
            GoRoute(
              path: page.path,
              redirect: page.redirect,
              builder: (context, state) {
                final screen = (page.builder ?? fail("no builder"))(context, state);
                Widget button({required String label, required VoidCallback action}) =>
                    TextButton(onPressed: action, child: Text(label));
                return Scaffold(
                  body: Column(
                    children: switch (screen) {
                      DesktopSessionDetailScreen() => [
                        const _OverlayOnPage(),
                        button(
                          label: "open child",
                          action: () => screen.onOpenSession(
                            projectId: "p",
                            sessionId: "child",
                            sessionTitle: "Child",
                            readOnly: true,
                          ),
                        ),
                        button(label: "sesori", action: screen.onOpenSesori),
                        button(
                          label: "main session",
                          action: () => screen.onOpenParentSession(parentSessionId: "s"),
                        ),
                        button(
                          label: "fork origin",
                          action: () => screen.onReturnToSession(
                            projectId: "p",
                            sessionId: "s",
                            sessionTitle: "A session",
                            readOnly: false,
                          ),
                        ),
                      ],
                      _ => [const Text("home")],
                    },
                  ),
                );
              },
            ),
        ],
      ),
    ],
  );
}

/// The production cockpit's callbacks, bound to [context].
DesktopCockpitShell _cockpit({required BuildContext context, required GoRouterState state}) {
  final shell = buildDesktopRoutes().single as ShellRoute;
  final gate = shell.builder?.call(context, state, const SizedBox());
  if (gate is! AuthGate) fail("The desktop shell must start with its AuthGate");
  final provider = gate.child as DesktopCockpitCubitProvider;
  return ((provider.child as DesktopUpdateCheckRequestListener).child as Builder).builder(context)
      as DesktopCockpitShell;
}

/// A screen a page opens over itself, as the session page opens Prompts:
/// while it is open, the page closes it instead of being popped.
class const _OverlayOnPage() extends StatefulWidget {
  @override
  State<_OverlayOnPage> createState() => _OverlayOnPageState();
}

class _OverlayOnPageState() extends State<_OverlayOnPage> {
  bool _open = false;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_open,
    onPopInvokedWithResult: (didPop, _) => didPop ? null : setState(() => _open = false),
    child: _open
        ? const Text("overlay open")
        : TextButton(onPressed: () => setState(() => _open = true), child: const Text("open overlay")),
  );
}

Future<void> _commandBracket(WidgetTester tester) async {
  await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
  await tester.sendKeyEvent(LogicalKeyboardKey.bracketLeft);
  await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
  await tester.pumpAndSettle();
}

// ignore_for_file: avoid_implementing_value_types, tests use lightweight framework fakes
