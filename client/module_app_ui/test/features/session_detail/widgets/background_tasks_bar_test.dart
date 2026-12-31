import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

/// The sub-agents pill reads by symbol: a spinner beside the running count,
/// the sub-agent glyph beside the total. A session that has used many
/// disposable sub-agents must not look as if all of them were running.
void main() {
  Session child(int index) => Session(
    approvalOverride: null,
    autoContinuation: null,
    branchName: null,
    id: "child-$index",
    pluginId: "opencode",
    projectID: "project-1",
    directory: "/project",
    parentID: "session-1",
    title: "Sub-agent $index",
    time: const SessionTime(created: 1700000000000, updated: 1700000000000, archived: null),
    promptDefaults: null,
    lastUserActivityAt: null,
    pinOrder: null,
    scheduledTask: null,
    interruption: null,
    forkedFrom: null,
    accountId: null,
  );

  final openedSessionIds = <String>[];
  setUp(openedSessionIds.clear);

  Future<void> pump(
    WidgetTester tester, {
    required int total,
    required int running,
    Alignment alignment = Alignment.bottomRight,
  }) async {
    final children = [for (var i = 1; i <= total; i++) child(i)];
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: SessionDetailPresentationScope(
          messageImageRepository: () => throw UnimplementedError(),
          sessionRepository: () => throw UnimplementedError("Prompt search is not under test"),
          createPendingPageCubit: ({required requestId, required sessionId}) => throw StateError("Unused fixture page"),
          createPendingFormCubit: ({required computer, required requestId, required sessionId}) =>
              throw StateError("Unused fixture form"),
          createFilePreviewCubit: ({required reference}) =>
              throw UnimplementedError("File previews are not under test"),
          createExternalActionCubit: ({required computer, required requestId, required sessionId}) =>
              throw UnimplementedError("External actions are not under test"),
          openExternalLink: ({required url, required mode}) async => true,
          openSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) =>
              openedSessionIds.add(sessionId),
          returnToSession: ({required projectId, required sessionId, required sessionTitle, required readOnly}) {},
          openHarnessSettings: () {},
          openBridgeSettings: () {},
          openSideChat: null,
          child: Scaffold(
            body: Align(
              alignment: alignment,
              child: BackgroundTasksBar(
                surfaceStyle: PregoComposerSurfaceStyle.subtle,
                projectId: "project-1",
                children: children,
                childStatuses: {
                  for (final (index, session) in children.indexed)
                    session.id: index < running ? const SessionStatus.busy(since: null) : const SessionStatus.idle(),
                },
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets("while sub-agents work, the running count leads and the total follows", (tester) async {
    await pump(tester, total: 28, running: 3);

    expect(find.byType(PregoActivityIndicator), findsOneWidget);
    expect(find.text("3"), findsOneWidget);
    expect(find.byIcon(TablerRegular.subtask), findsOneWidget);
    expect(find.text("28"), findsOneWidget);
    // Reading order: spinner, running count, glyph, total.
    expect(tester.getRect(find.text("3")).right, lessThan(tester.getRect(find.byIcon(TablerRegular.subtask)).left));
    // A screen reader can open the list from the summary it reads out.
    expect(
      tester.getSemantics(find.bySemanticsLabel("28 sub-agents, 3 working")),
      isSemantics(tooltip: "", isButton: true, hasTapAction: true),
    );
  });

  testWidgets("the pill grows with its counts at large text", (tester) async {
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    for (final scale in [1.0, 3.12]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      await pump(tester, total: 28, running: 3);
      final height = tester.getSize(find.byKey(const ValueKey("sub_agents_pill"))).height;
      expect(height, scale == 1 ? 36 : greaterThan(36));
      final count = tester.renderObject<RenderBox>(find.text("28"));
      expect(count.getMaxIntrinsicHeight(double.infinity), lessThanOrEqualTo(count.size.height));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets("idle, only the total shows behind the sub-agent glyph", (tester) async {
    await pump(tester, total: 28, running: 0);

    expect(find.byType(PregoActivityIndicator), findsNothing);
    expect(find.text("0"), findsNothing);
    expect(find.byIcon(TablerRegular.subtask), findsOneWidget);
    expect(find.text("28"), findsOneWidget);
  });

  testWidgets("tapping the pill opens the list above it, and a tap elsewhere closes it", (tester) async {
    await pump(tester, total: 3, running: 1);
    await tester.tap(find.byKey(const ValueKey("sub_agents_pill")));
    await tester.pumpAndSettle();

    expect(find.text("Sub-agents"), findsOneWidget);
    expect(find.text("Sub-agent 3"), findsOneWidget);
    expect(
      tester.getRect(find.text("Sub-agents")).bottom,
      lessThan(tester.getRect(find.byKey(const ValueKey("sub_agents_pill"))).top),
    );

    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(find.text("Sub-agents"), findsNothing);
  });

  testWidgets("opening a sub-agent closes the list", (tester) async {
    await pump(tester, total: 3, running: 1);
    await tester.tap(find.byKey(const ValueKey("sub_agents_pill")));
    await tester.pumpAndSettle();

    await tester.tap(find.text("Sub-agent 2"));
    await tester.pumpAndSettle();

    expect(openedSessionIds, ["child-2"]);
    // A list left shown under the pushed session would assert on the next
    // window resize (flutter/flutter#192030).
    expect(find.text("Sub-agents"), findsNothing);
  });

  testWidgets("with little room above, the list opens below the pill and stays on screen", (tester) async {
    tester.view.physicalSize = const Size(400, 300);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await pump(tester, total: 28, running: 3, alignment: Alignment.topRight);
    await tester.tap(find.byKey(const ValueKey("sub_agents_pill")));
    await tester.pumpAndSettle();

    final pill = tester.getRect(find.byKey(const ValueKey("sub_agents_pill")));
    final list = tester.getRect(find.byType(PregoCard));
    expect(tester.takeException(), isNull);
    expect(list.top, greaterThan(pill.bottom));
    // Twenty-eight rows do not fit in 300 points: the list scrolls instead.
    expect(list.bottom, lessThanOrEqualTo(300));
  });
}
