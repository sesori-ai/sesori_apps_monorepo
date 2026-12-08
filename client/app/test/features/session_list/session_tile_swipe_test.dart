import "package:bloc_test/bloc_test.dart";
import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:mocktail/mocktail.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/test_helpers.dart";

/// Swiping a session row toward its start edge reveals the delete and archive
/// pills ([PregoSwipeActions]); a full swipe commits the archive. The opposite
/// swipe reveals the mail-style read toggle, committed by a full swipe
/// likewise. The callbacks run through the real [SessionListActionDispatcher],
/// so this covers the wiring from the row to the actions it dispatches; the
/// long-press menu stays the assistive path to the same actions.
///
/// Drag distances assume the 800px default test surface: the trailing strip
/// settles open comfortably past ~200px of drag, the leading one past ~150px,
/// and the full-swipe commit threshold is 480px. ~20px of every drag is spent
/// on touch slop.
class _MockSessionActionsCubit() extends MockCubit<void> implements SessionActionsCubit {
  @override
  bool canFork({required Session session}) => false;
}

void main() {
  late _MockSessionActionsCubit actions;
  final markedUnread = <String>[];

  setUp(() {
    markedUnread.clear();
    actions = _MockSessionActionsCubit();
  });

  /// Renders the real list. [AllSessionsList] wires the swipe actions to the
  /// real [SessionListActionDispatcher] itself, using its own context above
  /// the rows, so they keep working after an action unmounts its row.
  Future<void> pumpRow(WidgetTester tester, {required Session session}) async {
    await tester.pumpWidget(
      sessionRowApp(
        actions: actions,
        dispatcher: SessionListActionDispatcher(
          deleteConfirmation: SessionDeleteConfirmation.sheet,
          onSessionArchived: null,
          onSessionDeleted: null,
          onSessionMarkedUnread: ({required context, required session}) => markedUnread.add(session.id),
          openSession: _openNothing,
          createSessionSearch: _searchNothing,
          openTaskRuns: _openNoTaskRuns,
        ),
        session: session,
        taskFold: null,
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder tile(String title) => find.widgetWithText(SessionTile, title);

  /// Swipes the row far enough to settle open; negative [dx] reveals the
  /// trailing pills, positive the read toggle.
  Future<void> swipeOpen(WidgetTester tester, {required String title, required double dx}) async {
    await tester.drag(tile(title), Offset(dx, 0));
    await tester.pumpAndSettle();
  }

  testWidgets("swiping toward the start edge reveals Delete and Archive without acting", (tester) async {
    final session = testSession(title: "My Session");

    await pumpRow(tester, session: session);

    // A row at rest builds no pills.
    expect(find.text("Archive"), findsNothing);
    expect(find.text("Delete"), findsNothing);

    await swipeOpen(tester, title: "My Session", dx: -220);

    // Delete sits between the content and the archive pill at the row's end.
    final deleteRect = tester.getRect(find.text("Delete"));
    final archiveRect = tester.getRect(find.text("Archive"));
    expect(archiveRect.left, lessThan(800));
    expect(deleteRect.right, lessThan(archiveRect.left));

    // Still the list — the swipe is not a tap — and nothing was acted on.
    expect(tile("My Session"), findsOneWidget);
    expect(
      tester.element(find.byType(AllSessionsList)).read<PendingSessionArchiveCubit>().state.hiddenIds,
      isEmpty,
    );
    verifyNever(
      () => actions.deleteSession(
        sessionId: any(named: "sessionId"),
        deleteWorktree: any(named: "deleteWorktree"),
        deleteSessionFolder: any(named: "deleteSessionFolder"),
        force: any(named: "force"),
      ),
    );
  });

  testWidgets("the revealed Archive pill hides the row inside the Undo window without asking", (tester) async {
    final session = testSession(title: "My Session");
    await pumpRow(tester, session: session);
    await swipeOpen(tester, title: "My Session", dx: -220);

    await tester.tap(find.text("Archive"));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(FilledButton, "Archive"), findsNothing);
    expect(tile("My Session"), findsNothing);
    final archives = tester.element(find.byType(AllSessionsList)).read<PendingSessionArchiveCubit>();
    expect(archives.state.hiddenIds, {session.id});
    // Closing inside the window cancels its timer and sends nothing.
    await archives.close();
  });

  testWidgets("a full swipe archives the same way", (tester) async {
    final session = testSession(title: "My Session");
    await pumpRow(tester, session: session);

    await tester.drag(tile("My Session"), const Offset(-520, 0));
    await tester.pumpAndSettle();

    expect(tile("My Session"), findsNothing);
    final archives = tester.element(find.byType(AllSessionsList)).read<PendingSessionArchiveCubit>();
    expect(archives.state.hiddenIds, {session.id});
    await archives.close();
  });

  testWidgets("an archived row offers delete only — archiving is permanent", (tester) async {
    final session = testSession(title: "Old Session").copyWith(
      time: const SessionTime(created: 1700000000000, updated: 1700000000000, archived: 1700000001000),
    );

    await pumpRow(tester, session: session);
    await swipeOpen(tester, title: "Old Session", dx: -220);

    expect(find.text("Archive"), findsNothing);
    expect(find.text("Unarchive"), findsNothing);
    expect(find.text("Delete"), findsOneWidget);
  });

  testWidgets("an archived row's full swipe confirms before deleting", (tester) async {
    // Delete is the archived row's full-swipe commit, and archiving is now
    // one-way — an accidental swipe must never destroy the session outright.
    final session = testSession(title: "Old Session").copyWith(
      time: const SessionTime(created: 1700000000000, updated: 1700000000000, archived: 1700000001000),
    );

    await pumpRow(tester, session: session);
    await tester.drag(tile("Old Session"), const Offset(-520, 0));
    await tester.pumpAndSettle();

    expect(find.text("Delete session?"), findsOneWidget);
    verifyNever(
      () => actions.deleteSession(
        sessionId: any(named: "sessionId"),
        deleteWorktree: any(named: "deleteWorktree"),
        deleteSessionFolder: any(named: "deleteSessionFolder"),
        force: any(named: "force"),
      ),
    );
  });

  testWidgets("the Delete pill opens the confirmation sheet for a worktree session without acting", (tester) async {
    final session = testSession(title: "My Session").copyWith(hasWorktree: true);

    await pumpRow(tester, session: session);
    await swipeOpen(tester, title: "My Session", dx: -220);

    await tester.tap(find.text("Delete"));
    await tester.pumpAndSettle();

    // The same deliberate flow as the menu entry: confirm first, and nothing
    // is deleted until the sheet says so.
    expect(find.text("Delete session?"), findsOneWidget);
    verifyNever(
      () => actions.deleteSession(
        sessionId: any(named: "sessionId"),
        deleteWorktree: any(named: "deleteWorktree"),
        deleteSessionFolder: any(named: "deleteSessionFolder"),
        force: any(named: "force"),
      ),
    );
  });

  testWidgets("the leading swipe reveals the read toggle, which marks a read row unread", (tester) async {
    final session = testSession(title: "My Session");
    when(
      () => actions.markSessionSeen(
        projectId: any(named: "projectId"),
        sessionId: any(named: "sessionId"),
        read: any(named: "read"),
      ),
    ).thenAnswer((_) async {});

    await pumpRow(tester, session: session);

    // A row at rest builds no toggle.
    expect(find.text("Mark as unread"), findsNothing);

    await swipeOpen(tester, title: "My Session", dx: 200);

    expect(tester.getRect(find.text("Mark as unread")).left, greaterThanOrEqualTo(0));
    await tester.tap(find.text("Mark as unread"));
    await tester.pumpAndSettle();

    verify(() => actions.markSessionSeen(projectId: session.projectID, sessionId: session.id, read: false)).called(1);
    expect(markedUnread, [session.id]);
  });

  testWidgets("a full leading swipe marks an unseen row read", (tester) async {
    final session = testSession(title: "My Session").copyWith(unseen: true);
    when(
      () => actions.markSessionSeen(
        projectId: any(named: "projectId"),
        sessionId: any(named: "sessionId"),
        read: any(named: "read"),
      ),
    ).thenAnswer((_) async {});

    await pumpRow(tester, session: session);

    // The unseen row offers the other direction of the toggle.
    await tester.drag(tile("My Session"), const Offset(520, 0));
    await tester.pumpAndSettle();

    verify(() => actions.markSessionSeen(projectId: session.projectID, sessionId: session.id, read: true)).called(1);
    expect(markedUnread, isEmpty);
  });

  testWidgets("the long-press menu still works after a swipe-open-close cycle", (tester) async {
    final session = testSession(title: "My Session");

    await pumpRow(tester, session: session);
    await swipeOpen(tester, title: "My Session", dx: -220);

    // The tap lands on the row's close-catcher, not the content underneath.
    await tester.tap(tile("My Session"), warnIfMissed: false);
    await tester.pumpAndSettle();

    await tester.longPress(tile("My Session"));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(InkWell, "Rename"), findsOneWidget);
    expect(find.widgetWithText(InkWell, "Delete"), findsOneWidget);
  });
}

void _openNothing({required String projectId, required String projectName, required Session session}) {}

SessionSearchCubit _searchNothing({
  required SessionWindowService window,
  required ProjectInventoryService projectInventory,
  required String? excludedSessionId,
}) => throw UnimplementedError("These tests do not send sessions");

void _openNoTaskRuns({required BuildContext context, required String taskId}) {}
