import "dart:async";

import "package:cupertino_ui/cupertino_ui.dart" show CupertinoPage;
import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/routing/app_router.dart";
import "package:sesori_mobile/features/login/login_screen.dart";
import "package:sesori_mobile/features/session_detail/session_detail_screen.dart";
import "package:sesori_mobile/features/settings/harnesses_settings_screen.dart";
import "package:sesori_mobile/features/settings/settings_screen.dart";
import "package:sesori_mobile/features/splash/splash_screen.dart";

import "../../helpers/test_helpers.dart";

void main() {
  setUpAll(registerAllFallbackValues);

  group("AppRoute", () {
    test("each value has a non-empty path starting with /", () {
      for (final def in AppRouteDef.values) {
        expect(def.path, isNotEmpty, reason: "${def.name} should have a path");
        expect(def.path.startsWith("/"), isTrue, reason: "${def.name} path should start with /");
      }
    });
  });

  group("deep-link routing diagnostics", () {
    for (final scheme in ["https", bundleId]) {
      test("retains origin without the incoming payload ($scheme)", () {
        TestWidgetsFlutterBinding.ensureInitialized();
        final previousLevel = logLevel;
        addTearDown(() => setLogLevel(previousLevel));
        setLogLevel(scheme == bundleId ? LogLevel.debug : LogLevel.info);
        final uri = Uri.parse("$scheme://sesori.com/link/private-path?token=private-token#private-fragment");
        final unmatched = appRouter.configuration.findMatch(uri);
        expect(unmatched.isError, isTrue);
        final previousRoutes = appRouter.routerDelegate.currentConfiguration;
        final logs = <String>[];
        final result = runZoned(
          () => (appRouter.routeInformationParser.onParserException ?? fail("no parser exception handler"))(
            _FakeBuildContext(),
            unmatched,
          ),
          zoneSpecification: ZoneSpecification(print: (_, _, _, message) => logs.add(message)),
        );
        // Nothing is committed in this test, so go_router (18.2+) lets the
        // parser's error result establish the configuration; with a committed
        // route it keeps that route and does not navigate.
        expect(previousRoutes.isEmpty, isTrue);
        expect(result, same(unmatched));
        expect(unmatched.uri, uri);
        expect(logs, hasLength(1));
        expect(logs.single, contains("scheme=$scheme, host=sesori.com"));
        expect(logs.single, contains(scheme == bundleId ? "ignoring deep link" : "could not match route"));
        expect(logs.single, isNot(contains("private-")));
      });
    }
  });

  group("unmatched locations", () {
    GoRouter buildRouter({required String initialLocation}) {
      late final GoRouter router;
      router = GoRouter(
        initialLocation: initialLocation,
        redirect: (context, state) => redirectUnmatchedColdStart(state: state, router: router),
        onException: (context, state, router) => logUnmatchedRoute(uri: state.uri),
        routes: [
          GoRoute(path: AppRouteDef.splash.path, builder: (_, _) => const Text("splash")),
          GoRoute(path: AppRouteDef.sesori.path, builder: (_, _) => const Text("sesori")),
        ],
      );
      addTearDown(router.dispose);
      return router;
    }

    testWidgets("a cold start from an unmatched deep link starts at splash, not an error page", (tester) async {
      final router = buildRouter(initialLocation: "/link/private-path?token=private-token");

      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      expect(find.text("Page Not Found"), findsNothing);
      await tester.pumpAndSettle();

      expect(find.text("Page Not Found"), findsNothing);
      expect(find.text("splash"), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, AppRouteDef.splash.path);
    });

    testWidgets("an unmatched link while a route is shown keeps that route", (tester) async {
      final router = buildRouter(initialLocation: AppRouteDef.sesori.path);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      router.go("/link/private-path?token=private-token");
      await tester.pumpAndSettle();

      expect(find.text("Page Not Found"), findsNothing);
      expect(find.text("sesori"), findsOneWidget);
      expect(router.routerDelegate.currentConfiguration.uri.path, AppRouteDef.sesori.path);
    });
  });

  group("AppRoute.buildPath", () {
    test("returns raw path for parameterless routes", () {
      expect(const AppRoute.splash().buildPath(), "/splash");
      expect(const AppRoute.login().buildPath(), "/login");
      expect(const AppRoute.sesori().buildPath(), AppRouteDef.sesori.path);
      expect(const AppRoute.settings().buildPath(), "/settings");
    });

    test("carries the presentation for settingsHarnesses", () {
      expect(
        const AppRoute.settingsHarnesses(presentation: HarnessSettingsPresentation.modal).buildPath(),
        "/settings/harnesses?presentation=modal",
      );
      expect(
        const AppRoute.settingsHarnesses(presentation: HarnessSettingsPresentation.pushed).buildPath(),
        "/settings/harnesses?presentation=pushed",
      );
    });

    test("substitutes path params for sessionDetail", () {
      final result = const AppRoute.sessionDetail(
        projectId: "proj-123",
        projectName: null,
        sessionId: "ses-456",
        sessionTitle: null,
        readOnly: false,
      ).buildPath();
      expect(result, "/sessions/proj-123/ses-456?readOnly=false");
    });

    test("includes title and readOnly as query params for sessionDetail", () {
      final result = const AppRoute.sessionDetail(
        projectId: "proj-1",
        projectName: "Project One",
        sessionId: "ses-1",
        sessionTitle: "hello world & more",
        readOnly: true,
      ).buildPath();
      expect(result, contains("/sessions/proj-1/ses-1?"));
      expect(result, isNot(contains("& more")));
      expect(result, contains("name=Project+One"));
      expect(result, contains("readOnly=true"));
    });

    test("always includes readOnly in query when false", () {
      final result = const AppRoute.sessionDetail(
        projectId: "proj-1",
        projectName: null,
        sessionId: "ses-1",
        sessionTitle: null,
        readOnly: false,
      ).buildPath();
      expect(result, "/sessions/proj-1/ses-1?readOnly=false");
    });

    test("encodes path params with special characters", () {
      final result = const AppRoute.sessionDetail(
        projectId: "project/with?special&chars",
        projectName: null,
        sessionId: "id/with?special&chars",
        sessionTitle: null,
        readOnly: false,
      ).buildPath();
      expect(
        result,
        "/sessions/project%2Fwith%3Fspecial%26chars/id%2Fwith%3Fspecial%26chars?readOnly=false",
      );
    });
  });

  group("flat routes", () {
    test("splash route builds SplashScreen", () {
      final widget = (AppRouteDef.splash.toGoRoute().builder ?? fail("no builder"))(
        _FakeBuildContext(),
        _FakeGoRouterState(),
      );
      expect(widget, isA<SplashScreen>());
    });

    test("login route builds LoginScreen behind a fade transition page", () {
      final goRoute = AppRouteDef.login.toGoRoute();
      final page = (goRoute.pageBuilder ?? fail("no page builder"))(
        _FakeBuildContext(),
        _FakeGoRouterState(),
      );
      expect(page, isA<CustomTransitionPage<void>>());
      expect((page as CustomTransitionPage<void>).child, isA<LoginScreen>());
    });

    // A CupertinoPage, so the bottom-up modal slide is the same on Android,
    // whose default page transition ignores fullscreenDialog.
    test("settings route builds SettingsScreen inside a fullscreen-dialog page", () {
      final page = (AppRouteDef.settings.toGoRoute().pageBuilder ?? fail("no page builder"))(
        _FakeBuildContext(),
        _FakeGoRouterState(),
      );
      expect(page, isA<CupertinoPage<void>>());
      final settingsPage = page as CupertinoPage<void>;
      expect(settingsPage.fullscreenDialog, isTrue);
      expect(settingsPage.child, isA<SettingsScreen>());
    });

    test("harness-only shell is a sibling of Settings with overview ancestry", () {
      final settingsRoute = _signedInRoutes().whereType<GoRoute>().singleWhere(
        (route) => route.path == AppRouteDef.settings.path,
      );
      final children = settingsRoute.routes;
      expect((children[0] as GoRoute).path, "default-input");
      expect((children[1] as GoRoute).path, "notifications");
      expect((children[2] as GoRoute).path, "profile");
      expect((children[3] as GoRoute).path, "computers");
      expect((children[4] as GoRoute).path, "projects");
      expect((children[5] as GoRoute).path, "check-ins");
      expect((children[6] as GoRoute).path, "skills");
      expect(children, hasLength(7));
      final harnessShell = _signedInRoutes().whereType<ShellRoute>().singleWhere(
        (shell) => shell.routes.whereType<GoRoute>().any((route) => route.path == AppRouteDef.settingsHarnesses.path),
      );
      final overview = harnessShell.routes.single as GoRoute;
      expect(overview.path, AppRouteDef.settingsHarnesses.path);
      expect((overview.routes.single as GoRoute).path, ":$pluginIdPathParam");
      const child = SizedBox();
      final modal = (harnessShell.pageBuilder ?? fail("no page builder"))(
        _FakeBuildContext(),
        _FakeGoRouterState(queryParameters: {harnessSettingsPresentationQueryParam: "modal"}),
        child,
      ) as CupertinoPage<void>;
      expect(modal.fullscreenDialog, isTrue);
      expect((modal.child as NavigatorPopHandler<void>).child, isA<HarnessesSettingsScreen>());
      final pushed = (harnessShell.pageBuilder ?? fail("no page builder"))(
        _FakeBuildContext(),
        _FakeGoRouterState(queryParameters: {harnessSettingsPresentationQueryParam: "pushed"}),
        child,
      ) as MaterialPage<void>;
      final pushedScreen = (pushed.child as NavigatorPopHandler<void>).child as HarnessesSettingsScreen;
      expect(pushedScreen.child, same(child));
    });
  });

  group("buildAppRoutes", () {
    test("explicit route table covers every phone AppRouteDef exactly once", () {
      final routes = buildAppRoutes();
      final registeredPaths = _collectAbsoluteRoutePaths(routes: routes);
      // The phone shows pull requests in a sheet; only the desktop has the page.
      final phoneDefs = AppRouteDef.values.where((def) => def != AppRouteDef.pullRequests);

      expect(registeredPaths, hasLength(phoneDefs.length));
      expect(registeredPaths.toSet(), equals(phoneDefs.map((def) => def.path).toSet()));
    });

    test("keeps live sessions nested and modal flows in signed-in shells", () {
      final routes = buildAppRoutes();
      final flatPaths = routes.whereType<GoRoute>().map((route) => route.path).toList();
      final signedInPaths = _signedInRoutes().whereType<GoRoute>().map((route) => route.path).toList();
      final allPaths = _collectAbsoluteRoutePaths(routes: routes);

      expect(flatPaths, equals([AppRouteDef.splash.path, AppRouteDef.login.path]));
      expect(
        signedInPaths,
        equals([
          AppRouteDef.sessionDetail.path,
          AppRouteDef.sesori.path,
          AppRouteDef.scheduledTasks.path,
          AppRouteDef.scheduledTaskEditor.path,
          AppRouteDef.settings.path,
        ]),
      );
      expect(
        allPaths,
        equals([
          AppRouteDef.splash.path,
          AppRouteDef.login.path,
          AppRouteDef.sessionDetail.path,
          AppRouteDef.sesori.path,
          AppRouteDef.sesoriAgents.path,
          AppRouteDef.sesoriAgent.path,
          AppRouteDef.sesoriCalendar.path,
          AppRouteDef.sesoriNewProfile.path,
          AppRouteDef.scheduledTasks.path,
          AppRouteDef.scheduledTaskDetail.path,
          AppRouteDef.scheduledTaskEditor.path,
          AppRouteDef.settingsHarnesses.path,
          AppRouteDef.settingsHarnessDetail.path,
          AppRouteDef.settings.path,
          AppRouteDef.settingsDefaultInput.path,
          AppRouteDef.settingsNotifications.path,
          AppRouteDef.settingsProfile.path,
          AppRouteDef.settingsComputers.path,
          AppRouteDef.settingsProjects.path,
          AppRouteDef.settingsCheckIns.path,
          AppRouteDef.settingsSkills.path,
        ]),
      );
    });

    test("detail route preserves typed route decoding and stable key", () {
      final detailRoute = _sessionDetailRoute();

      final page = (detailRoute.pageBuilder ?? fail("no page builder"))(
        _FakeBuildContext(),
        _FakeGoRouterState(
          pathParameters: {"projectId": "proj-42", "sessionId": "ses-99"},
          queryParameters: {"name": "My Project", "title": "Debug session", "readOnly": "true"},
        ),
      );
      final otherSessionPage = (detailRoute.pageBuilder ?? fail("no page builder"))(
        _FakeBuildContext(),
        _FakeGoRouterState(
          pathParameters: {"projectId": "proj-42", "sessionId": "ses-100"},
          queryParameters: {"name": "My Project", "title": "Other session", "readOnly": "false"},
        ),
      );
      final widget = (page as CustomTransitionPage<void>).child;

      expect(page.key, isNot(otherSessionPage.key));
      expect(widget, isA<SessionDetailScreen>());
      final screen = widget as SessionDetailScreen;
      expect(screen.key, const ValueKey("session-detail-ses-99"));
      expect(screen.projectId, "proj-42");
      expect(screen.projectName, "My Project");
      expect(screen.sessionId, "ses-99");
      expect(screen.sessionTitle, "Debug session");
      expect(screen.readOnly, isTrue);
    });

    group("nested route tree invariants", () {
      test("registers separate signed-in and harness shell routes", () {
        expect(_collectShellRoutes(routes: buildAppRoutes()), hasLength(2));
      });

      test("only splash and login sit outside the signed-in shell", () {
        expect(buildAppRoutes().whereType<GoRoute>().map((route) => route.path), [
          AppRouteDef.splash.path,
          AppRouteDef.login.path,
        ]);
        expect(_signedInRoutes().whereType<GoRoute>().map((route) => route.path), [
          AppRouteDef.sessionDetail.path,
          AppRouteDef.sesori.path,
          AppRouteDef.scheduledTasks.path,
          AppRouteDef.scheduledTaskEditor.path,
          AppRouteDef.settings.path,
        ]);
      });

      test("detail route has no nested child", () {
        expect(_sessionDetailRoute().routes, isEmpty);
      });
    });
  });
}

// ---------------------------------------------------------------------------
// Test helpers
// ---------------------------------------------------------------------------

List<String> _collectAbsoluteRoutePaths({required List<RouteBase> routes, String parentPath = ""}) {
  final paths = <String>[];
  for (final route in routes) {
    switch (route) {
      case GoRoute(:final path, :final routes):
        final absolutePath = _composeRoutePath(parentPath: parentPath, path: path);
        paths.add(absolutePath);
        paths.addAll(_collectAbsoluteRoutePaths(routes: routes, parentPath: absolutePath));
      case ShellRoute(:final routes):
        paths.addAll(_collectAbsoluteRoutePaths(routes: routes, parentPath: parentPath));
      default:
        throw StateError("Unsupported route type ${route.runtimeType}");
    }
  }
  return paths;
}

List<ShellRoute> _collectShellRoutes({required List<RouteBase> routes}) {
  final shells = <ShellRoute>[];
  for (final route in routes) {
    switch (route) {
      case GoRoute(:final routes):
        shells.addAll(_collectShellRoutes(routes: routes));
      case ShellRoute(:final routes):
        shells.add(route);
        shells.addAll(_collectShellRoutes(routes: routes));
      default:
        throw StateError("Unsupported route type ${route.runtimeType}");
    }
  }
  return shells;
}

/// The routes inside the signed-in shell, whose builder mounts `SessionScope`.
List<RouteBase> _signedInRoutes() => buildAppRoutes().whereType<ShellRoute>().single.routes;

String _composeRoutePath({required String parentPath, required String path}) {
  if (path.startsWith("/")) return path;
  if (parentPath.endsWith("/")) return "$parentPath$path";
  return "$parentPath/$path";
}

GoRoute _sessionDetailRoute() =>
    _signedInRoutes().whereType<GoRoute>().singleWhere((route) => route.path == AppRouteDef.sessionDetail.path);

class _FakeBuildContext() extends Fake implements BuildContext {
  // No inherited widgets in this synthetic context: the MediaQuery and View
  // lookups in page builders (reduced-motion checks) resolve to null →
  // defaults. MediaQuery is an InheritedModel, so InheritedModel.inheritFrom
  // resolves it via getElementForInheritedWidgetOfExactType; View.maybeOf
  // crosses a LookupBoundary through dependOnInheritedWidgetOfExactType.
  @override
  InheritedElement? getElementForInheritedWidgetOfExactType<T extends InheritedWidget>() => null;

  @override
  T? dependOnInheritedWidgetOfExactType<T extends InheritedWidget>({Object? aspect}) => null;
}

class _FakeGoRouterState({
  @override final Map<String, String> pathParameters = const {},
  Map<String, String> queryParameters = const {},
}) extends Fake implements GoRouterState {
  @override
  final String? name = null;

  @override
  final String? path = "/";

  @override
  final Uri uri = Uri(path: "/", queryParameters: queryParameters.isEmpty ? null : queryParameters);

  @override
  ValueKey<String> get pageKey => const ValueKey<String>("/login");
}
// ignore_for_file: avoid_implementing_value_types, tests use a lightweight GoRouterState fake
