import "dart:async";

import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../core/routing/adaptive_session_router_test_harness.dart";
import "../../helpers/test_helpers.dart";

void main() {
  setUpAll(registerAllFallbackValues);

  testWidgets("child-session push from wide detail returns to parent detail on back", (tester) async {
    final harness = AdaptiveSessionRouterTestHarness();
    await tester.binding.setSurfaceSize(const Size(1024, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(harness.tearDown);
    final parent = adaptiveTestSession(projectId: "p1", id: "parent-1", title: "Parent Session");
    final child = adaptiveTestSession(projectId: "p1", id: "child-1", title: "Child Session");
    await harness.setUp(
      initialLocation: "/sessions/p1/parent-1?title=Parent+Session&readOnly=false",
      currentRouteDef: AppRouteDef.sessionDetail,
      sessionsByProject: {
        "p1": [parent, child],
      },
      childSessionsBySession: {
        "parent-1": [child],
      },
    );

    await tester.pumpWidget(harness.buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey("sub_agents_pill")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Child Session").last);
    await tester.pumpAndSettle();

    final childPage = find.byKey(const ValueKey("session-detail-child-1"));
    expect(childPage, findsOneWidget);
    final back = find.descendant(of: childPage, matching: find.byIcon(TablerRegular.chevron_left));
    expect(back, findsOneWidget);

    await tester.tap(back);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("session-detail-parent-1")), findsOneWidget);
  });

  testWidgets("covered session does not present an incoming question over the page above it", (tester) async {
    final harness = AdaptiveSessionRouterTestHarness();
    await tester.binding.setSurfaceSize(const Size(1024, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(harness.tearDown);
    await harness.setUp(
      initialLocation: "/sessions/p1/session-1?title=Session+One&readOnly=false",
      currentRouteDef: AppRouteDef.sessionDetail,
      sessionsByProject: {
        "p1": [adaptiveTestSession(projectId: "p1", id: "session-1", title: "Session One")],
      },
      extraRoutes: [adaptiveHomeRoute()],
    );

    await tester.pumpWidget(harness.buildApp());
    await tester.pumpAndSettle();

    unawaited(harness.router.push<void>(adaptiveHomeLocation));
    await tester.pumpAndSettle();
    harness.emitSessionEvent(
      event: const SesoriQuestionAsked(
        id: "question-1",
        sessionID: "session-1",
        displaySessionId: null,
        questions: [
          QuestionInfo(
            question: "Choose a release channel",
            header: "Release channel",
            options: [QuestionOption(label: "Stable", description: "Release to everyone")],
          ),
        ],
      ),
    );
    await tester.pumpAndSettle();

    expect(harness.router.state.uri.toString(), adaptiveHomeLocation);
    expect(find.text("Choose a release channel"), findsNothing);
  });

  testWidgets("a session page with nothing beneath it goes back to Sesori's home", (tester) async {
    final harness = AdaptiveSessionRouterTestHarness();
    await tester.binding.setSurfaceSize(const Size(400, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(harness.tearDown);
    await harness.setUp(
      initialLocation: "/sessions/p1/session-1?title=Session+One&readOnly=false",
      currentRouteDef: AppRouteDef.sessionDetail,
      sessionsByProject: {
        "p1": [adaptiveTestSession(projectId: "p1", id: "session-1", title: "Session One")],
      },
      // A stand-in for Sesori's home.
      extraRoutes: [
        GoRoute(
          path: AppRouteDef.sesori.path,
          builder: (_, _) => const Scaffold(key: Key("sesori-home")),
        ),
      ],
    );

    await tester.pumpWidget(harness.buildApp());
    await tester.pumpAndSettle();

    final page = find.byKey(const ValueKey("session-detail-session-1"));
    await tester.tap(find.descendant(of: page, matching: find.byIcon(TablerRegular.chevron_left)));
    await tester.pumpAndSettle();

    expect(harness.currentLocation, AppRouteDef.sesori.path);
    expect(find.byKey(const Key("sesori-home")), findsOneWidget);
  });

  testWidgets("cross-session navigation dismisses the previous session permission sheet", (tester) async {
    final harness = AdaptiveSessionRouterTestHarness();
    await tester.binding.setSurfaceSize(const Size(1024, 800));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    addTearDown(harness.tearDown);
    await harness.setUp(
      initialLocation: "/sessions/p1/session-1?title=Session+One&readOnly=false",
      currentRouteDef: AppRouteDef.sessionDetail,
      sessionsByProject: {
        "p1": [
          adaptiveTestSession(projectId: "p1", id: "session-1", title: "Session One"),
          adaptiveTestSession(projectId: "p1", id: "session-2", title: "Session Two"),
        ],
      },
    );

    await tester.pumpWidget(harness.buildApp());
    await tester.pumpAndSettle();

    harness.emitSessionEvent(
      event: const SesoriPermissionAsked(
        requestID: "permission-1",
        sessionID: "session-1",
        displaySessionId: null,
        tool: "write_file",
        description: "Allow writing the release notes",
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text("write_file"), findsOneWidget);

    harness.router.go("/sessions/p1/session-2?title=Session+Two&readOnly=false");
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey("session-detail-session-2")), findsOneWidget);
    expect(find.text("write_file"), findsNothing);
  });
}
