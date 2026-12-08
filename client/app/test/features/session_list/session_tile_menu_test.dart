import "package:bloc_test/bloc_test.dart";
import "package:flutter/gestures.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/test_helpers.dart";

/// Long-pressing a session row opens its actions in an anchored popover
/// ([PregoAnchorMenu]) rather than a bottom sheet, so the row stays visible
/// beside the menu — the same treatment project rows get. The entries come
/// from the real [SessionListActionDispatcher], so this covers the wiring from
/// the row all the way to the actions it dispatches.
class _MockSessionActionsCubit() extends MockCubit<void> implements SessionActionsCubit {
  /// Whether the session's harness forks it; a test sets it before opening the menu.
  bool forks = false;

  @override
  bool canFork({required Session session}) => forks;
}

void main() {
  late _MockSessionActionsCubit actions;

  setUp(() {
    actions = _MockSessionActionsCubit();
    _openedTaskRuns.clear();
  });

  /// Renders the real list with the real action dispatcher behind the row.
  Future<void> pumpRow(WidgetTester tester, {required Session session, AllSessionsTaskFold? taskFold}) async {
    await tester.pumpWidget(
      sessionRowApp(
        actions: actions,
        dispatcher: const SessionListActionDispatcher(
          deleteConfirmation: SessionDeleteConfirmation.sheet,
          onSessionArchived: null,
          onSessionDeleted: null,
          onSessionMarkedUnread: null,
          openSession: _openNothing,
          createSessionSearch: _searchNothing,
          openTaskRuns: _openTaskRuns,
        ),
        session: session,
        taskFold: taskFold,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> longPressTile(WidgetTester tester, {required String title}) async {
    await tester.longPress(find.widgetWithText(SessionTile, title));
    await tester.pumpAndSettle();
  }

  testWidgets("long-pressing a session opens its actions in an anchored menu, not a bottom sheet", (tester) async {
    final session = testSession(title: "My Session");

    await pumpRow(tester, session: session);

    expect(find.text("Rename"), findsNothing);

    await longPressTile(tester, title: "My Session");

    // Every action lands in the flat anchored panel's InkWell rows…
    expect(find.widgetWithText(InkWell, "Rename"), findsOneWidget);
    expect(find.widgetWithText(InkWell, "Mark as unread"), findsOneWidget);
    expect(find.widgetWithText(InkWell, "Merge into…"), findsOneWidget);
    expect(find.widgetWithText(InkWell, "Archive"), findsOneWidget);
    expect(find.widgetWithText(InkWell, "Delete"), findsOneWidget);
    expect(find.byType(PregoBottomSheet), findsNothing);

    // …and the row it is anchored to stays on screen behind the menu.
    expect(find.widgetWithText(SessionTile, "My Session"), findsOneWidget);
  });

  testWidgets("right-clicking a session opens the same anchored menu", (tester) async {
    final session = testSession(title: "My Session");

    await pumpRow(tester, session: session);

    // The mouse counterpart of the long-press, for the desktop app.
    await tester.tap(find.widgetWithText(SessionTile, "My Session"), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(InkWell, "Rename"), findsOneWidget);
    expect(find.widgetWithText(InkWell, "Delete"), findsOneWidget);
  });

  testWidgets("right-clicking a session whose harness forks offers Fork", (tester) async {
    actions.forks = true;

    await pumpRow(tester, session: testSession(title: "My Session"));
    await tester.tap(find.widgetWithText(SessionTile, "My Session"), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(InkWell, "Fork"), findsOneWidget);
  });

  testWidgets("right-clicking a session whose harness cannot fork leaves Fork out", (tester) async {
    await pumpRow(tester, session: testSession(title: "My Session"));
    await tester.tap(find.widgetWithText(SessionTile, "My Session"), buttons: kSecondaryMouseButton);
    await tester.pumpAndSettle();

    expect(find.widgetWithText(InkWell, "Rename"), findsOneWidget);
    expect(find.widgetWithText(InkWell, "Fork"), findsNothing);
  });

  testWidgets("Delete is the only entry tinted as destructive", (tester) async {
    final session = testSession(title: "My Session");

    await pumpRow(tester, session: session);
    await longPressTile(tester, title: "My Session");

    // Delete destroys the audit record, so only Delete shouts. If every
    // row were tinted, none of them would carry a warning. Hit-testable scopes
    // the finders to the open menu — the row's swipe pills reuse the same
    // labels but rest clipped off-row.
    final error = PregoDesignSystem.light.colors.fgErrorPrimary;
    expect(tester.widget<Text>(find.text("Delete").hitTestable()).style?.color, equals(error));
    expect(tester.widget<Text>(find.text("Archive").hitTestable()).style?.color, isNot(equals(error)));
  });

  testWidgets("Mark as unread dismisses the menu and marks the session", (tester) async {
    final session = testSession(title: "My Session");
    when(
      () => actions.markSessionSeen(
        projectId: any(named: "projectId"),
        sessionId: any(named: "sessionId"),
        read: any(named: "read"),
      ),
    ).thenAnswer(
      (_) async {},
    );

    await pumpRow(tester, session: session);
    await longPressTile(tester, title: "My Session");

    await tester.tap(find.widgetWithText(InkWell, "Mark as unread"));
    await tester.pumpAndSettle();

    verify(() => actions.markSessionSeen(projectId: session.projectID, sessionId: session.id, read: false)).called(1);
    // The menu is gone; the row's off-row swipe pill is the only remaining
    // "Mark as unread", and it is not reachable.
    expect(find.text("Mark as unread").hitTestable(), findsNothing);
  });

  testWidgets("an archived session offers no archive action — archiving is permanent", (tester) async {
    final session = testSession(title: "Old Session").copyWith(
      time: const SessionTime(created: 1700000000000, updated: 1700000000000, archived: 1700000001000),
    );

    await pumpRow(tester, session: session);
    await longPressTile(tester, title: "Old Session");

    expect(find.widgetWithText(InkWell, "Rename"), findsNothing);
    expect(find.widgetWithText(InkWell, "Unarchive"), findsNothing);
    expect(find.widgetWithText(InkWell, "Archive"), findsNothing);
    expect(find.widgetWithText(InkWell, "Merge into…"), findsNothing);
    expect(find.widgetWithText(InkWell, "Delete"), findsOneWidget);
  });

  testWidgets("a sub-agent's session cannot be sent on its own", (tester) async {
    final session = testSession(title: "Sub-agent", parentID: "parent");

    await pumpRow(tester, session: session);
    await longPressTile(tester, title: "Sub-agent");

    expect(find.widgetWithText(InkWell, "Rename"), findsOneWidget);
    expect(find.widgetWithText(InkWell, "Merge into…"), findsNothing);
  });

  testWidgets("archiving a recurring task's row archives the runs folded into it too", (tester) async {
    final session = testSession(id: "newest", title: "Daily check");
    final older = testSession(id: "older", title: "Daily check");

    await pumpRow(
      tester,
      session: session,
      taskFold: AllSessionsTaskFold(taskId: "daily", foldedRuns: [older]),
    );
    await longPressTile(tester, title: "Daily check");
    await tester.tap(find.widgetWithText(InkWell, "Archive"));
    await tester.pumpAndSettle();

    final archives = tester.element(find.byType(AllSessionsList)).read<PendingSessionArchiveCubit>();
    expect(archives.state.hiddenIds, {"newest", "older"});
    // Undo takes back the whole row.
    archives.undo(sessionId: "newest");
    expect(archives.state.hiddenIds, isEmpty);
  });

  testWidgets("archiving hides the row at once, and Undo brings it back", (tester) async {
    final session = testSession(title: "My Session");

    await pumpRow(tester, session: session);
    await longPressTile(tester, title: "My Session");

    await tester.tap(find.widgetWithText(InkWell, "Archive"));
    await tester.pumpAndSettle();

    // No sheet asks first: the row leaves inside the shell's Undo window.
    expect(find.widgetWithText(FilledButton, "Archive"), findsNothing);
    expect(find.widgetWithText(SessionTile, "My Session"), findsNothing);

    tester.element(find.byType(AllSessionsList)).read<PendingSessionArchiveCubit>().undo(sessionId: session.id);
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SessionTile, "My Session"), findsOneWidget);
  });

  testWidgets("a recurring task's run offers Past runs, which opens its task", (tester) async {
    final session = testSession(title: "Daily review").copyWith(
      scheduledTask: const SessionScheduledTaskMark(
        taskId: "daily",
        name: "Daily review",
        kind: ScheduledTaskKind.recurring,
      ),
    );

    await pumpRow(tester, session: session);
    await longPressTile(tester, title: "Daily review");
    await tester.tap(find.widgetWithText(InkWell, "Past runs"));
    await tester.pumpAndSettle();

    expect(_openedTaskRuns, ["daily"]);
  });

  testWidgets("a one-off task's run offers no Past runs", (tester) async {
    final session = testSession(title: "Once").copyWith(
      scheduledTask: const SessionScheduledTaskMark(taskId: "once", name: "Once", kind: ScheduledTaskKind.once),
    );

    await pumpRow(tester, session: session);
    await longPressTile(tester, title: "Once");

    expect(find.text("Past runs"), findsNothing);
  });

  testWidgets("tapping outside dismisses the menu without acting on the session", (tester) async {
    final session = testSession(title: "My Session");

    await pumpRow(tester, session: session);
    await longPressTile(tester, title: "My Session");

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();

    expect(find.text("Delete").hitTestable(), findsNothing);
    verifyNever(
      () => actions.markSessionSeen(
        projectId: any(named: "projectId"),
        sessionId: any(named: "sessionId"),
        read: any(named: "read"),
      ),
    );
  });
}

void _openNothing({required String projectId, required String projectName, required Session session}) {}

SessionSearchCubit _searchNothing({
  required SessionWindowService window,
  required ProjectInventoryService projectInventory,
  required String? excludedSessionId,
}) => throw UnimplementedError("These tests do not send sessions");

/// The tasks whose runs the menu asked to open, newest last.
final List<String> _openedTaskRuns = [];

void _openTaskRuns({required BuildContext context, required String taskId}) => _openedTaskRuns.add(taskId);
