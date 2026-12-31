import "dart:async";

import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

/// Mirrors the production route tree's shape — the signed-in routes nested
/// under a [ShellRoute] — with placeholder screens, so navigation needs no DI.
GoRouter _router() {
  return GoRouter(
    initialLocation: AppRouteDef.splash.path,
    routes: [
      GoRoute(path: AppRouteDef.splash.path, builder: (_, _) => const Text("splash")),
      ShellRoute(
        builder: (_, _, child) => child,
        routes: [
          GoRoute(path: AppRouteDef.sessionDetail.path, builder: (_, _) => const Text("session detail")),
          GoRoute(path: AppRouteDef.sesori.path, builder: (_, _) => const Text("sesori")),
        ],
      ),
      GoRoute(
        path: AppRouteDef.settings.path,
        builder: (_, _) => const Text("settings"),
        routes: [
          GoRoute(path: "profile", builder: (_, _) => const Text("profile")),
        ],
      ),
    ],
  );
}

void main() {
  late GoRouter router;
  late GoRouterRouteSource routeSource;

  setUp(() {
    router = _router();
    routeSource = GoRouterRouteSource(router: router);
  });

  tearDown(() async {
    await routeSource.dispose();
    router.dispose();
  });

  Future<void> pumpRouter(WidgetTester tester) async {
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
  }

  testWidgets("reports declaratively navigated screens", (tester) async {
    await pumpRouter(tester);

    router.go(const AppRoute.sesori().buildPath());
    await tester.pumpAndSettle();

    expect(routeSource.currentRouteStream.value, AppRouteDef.sesori);
  });

  testWidgets("reports imperatively pushed screens", (tester) async {
    await pumpRouter(tester);
    router.go(const AppRoute.sesori().buildPath());
    await tester.pumpAndSettle();

    // A push leaves RouteMatchList.uri on /sesori, so only walking the match
    // tree reveals settings as the screen the user is actually on.
    unawaited(router.push<void>(const AppRoute.settings().buildPath()));
    await tester.pumpAndSettle();

    expect(routeSource.currentRouteStream.value, AppRouteDef.settings);
  });

  testWidgets("currentLocation keeps the query of a pushed route", (tester) async {
    await pumpRouter(tester);
    router.go(const AppRoute.sesori().buildPath());
    await tester.pumpAndSettle();

    unawaited(
      router.push<void>(
        const AppRoute.sessionDetail(
          projectId: "p1",
          projectName: null,
          sessionId: "s1",
          sessionTitle: null,
          readOnly: true,
        ).buildPath(),
      ),
    );
    await tester.pumpAndSettle();

    // `readOnly` lives in the query and is the only thing separating the
    // read-only session screen from the editable one, so a location that drops
    // the query cannot tell them apart.
    final location = Uri.parse(routeSource.currentLocation ?? fail("The route source has no location."));
    expect(location.path, "/sessions/p1/s1");
    expect(location.queryParameters["readOnly"], "true");
  });

  testWidgets("reports pushed screens nested in the signed-in shell", (tester) async {
    await pumpRouter(tester);
    router.go(const AppRoute.sesori().buildPath());
    await tester.pumpAndSettle();

    unawaited(
      router.push<void>(
        const AppRoute.sessionDetail(
          projectId: "p1",
          projectName: null,
          sessionId: "s1",
          sessionTitle: null,
          readOnly: false,
        ).buildPath(),
      ),
    );
    await tester.pumpAndSettle();

    expect(routeSource.currentRouteStream.value, AppRouteDef.sessionDetail);
  });

  testWidgets("reports the revealed screen after popping a pushed screen", (tester) async {
    await pumpRouter(tester);
    router.go(const AppRoute.sesori().buildPath());
    await tester.pumpAndSettle();
    unawaited(router.push<void>(const AppRoute.settings().buildPath()));
    await tester.pumpAndSettle();
    unawaited(router.push<void>(const AppRoute.settingsProfile().buildPath()));
    await tester.pumpAndSettle();
    expect(routeSource.currentRouteStream.value, AppRouteDef.settingsProfile);

    router.pop<void>();
    await tester.pumpAndSettle();

    expect(routeSource.currentRouteStream.value, AppRouteDef.settings);
  });

  testWidgets("matches every route in the table to its own definition", (tester) async {
    // Concrete locations for the whole table, so a new route cannot silently
    // be swallowed by a sibling's parameter segment.
    const locations = {
      AppRouteDef.splash: "/splash",
      AppRouteDef.login: "/login",
      AppRouteDef.sesori: "/sesori",
      AppRouteDef.sesoriAgents: "/sesori/agents",
      AppRouteDef.sesoriAgent: "/sesori/agents/a1",
      AppRouteDef.sesoriWork: "/sesori/work",
      AppRouteDef.sesoriCalendar: "/sesori/calendar",
      AppRouteDef.sesoriNewProfile: "/sesori/new-profile",
      AppRouteDef.settings: "/settings",
      AppRouteDef.settingsDefaultInput: "/settings/default-input",
      AppRouteDef.settingsNotifications: "/settings/notifications",
      AppRouteDef.settingsHarnesses: "/settings/harnesses",
      AppRouteDef.settingsHarnessDetail: "/settings/harnesses/codex",
      AppRouteDef.settingsProfile: "/settings/profile",
      AppRouteDef.settingsComputers: "/settings/computers",
      AppRouteDef.settingsCheckIns: "/settings/check-ins",
      AppRouteDef.settingsSkills: "/settings/skills",
      AppRouteDef.settingsMcpServers: "/settings/mcp-servers",
      AppRouteDef.settingsSecrets: "/settings/secrets",
      AppRouteDef.settingsReportIssue: "/settings/report-issue",
      AppRouteDef.sessionDetail: "/sessions/p1/s1",
    };
    expect(locations.keys, unorderedEquals(AppRouteDef.values));

    for (final MapEntry(key: route, value: location) in locations.entries) {
      expect(
        GoRouterRouteSource.matchRouteForTesting(location),
        route,
        reason: "$location should match ${route.name}",
      );
    }
  });

  testWidgets("the sheet of a session's own request does not cover its route", (tester) async {
    await pumpRouter(tester);
    router.go("/sessions/p1/s1");
    await tester.pumpAndSettle();

    showDialog<void>(
      context: tester.element(find.text("session detail")),
      routeSettings: GoRouterRouteSource.sessionRequestSheet,
      builder: (_) => const Text("question"),
    );
    await tester.pumpAndSettle();
    expect(find.text("question"), findsOneWidget);
    expect(routeSource.isRouteCovered, isFalse);
  });

  for (final useRootNavigator in [true, false]) {
    testWidgets("a dialog over a session covers its route (root navigator: $useRootNavigator)", (tester) async {
      await pumpRouter(tester);
      router.go("/sessions/p1/s1");
      await tester.pumpAndSettle();
      expect(routeSource.isRouteCovered, isFalse);

      showDialog<void>(
        context: tester.element(find.text("session detail")),
        useRootNavigator: useRootNavigator,
        builder: (_) => const Text("dialog"),
      );
      await tester.pumpAndSettle();
      expect(routeSource.isRouteCovered, isTrue);
      expect(find.text("dialog"), findsOneWidget);

      Navigator.of(tester.element(find.text("dialog"))).pop();
      await tester.pumpAndSettle();
      expect(routeSource.isRouteCovered, isFalse);
    });
  }

  testWidgets("names the open Inbox item only while nothing covers it", (tester) async {
    await pumpRouter(tester);
    router.go("/sessions/p1/s1");
    await tester.pumpAndSettle();
    expect(routeSource.inboxItemInFront, isNull);

    showDialog<void>(
      context: tester.element(find.text("session detail")),
      routeSettings: const InboxItemRouteSettings(itemId: "td_1"),
      builder: (_) => const Text("to-do"),
    );
    await tester.pumpAndSettle();
    expect(routeSource.inboxItemInFront, "td_1");
    expect(routeSource.isRouteCovered, isTrue);

    showDialog<void>(context: tester.element(find.text("to-do")), builder: (_) => const Text("editor"));
    await tester.pumpAndSettle();
    expect(routeSource.inboxItemInFront, isNull);

    Navigator.of(tester.element(find.text("editor"))).pop();
    await tester.pumpAndSettle();
    expect(routeSource.inboxItemInFront, "td_1");
  });
}
