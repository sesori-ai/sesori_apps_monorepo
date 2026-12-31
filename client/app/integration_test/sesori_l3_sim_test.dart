import "package:flutter/widgets.dart";
import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

/// The release walk through Sesori's home that the other simulator walks
/// leave out. Needs a running 2.0 bridge signed in to the same account whose
/// open profile has:
/// - the answered page `SESORI_TEST_ANSWERED`, titled `SESORI_TEST_ANSWERED_TITLE`, whose saved answer picked
///   the option `SESORI_TEST_ANSWERED_OPTION`, low enough in the Inbox to sit under the tab bar;
/// - the urgent waiting page `SESORI_TEST_URGENT` and the normal waiting page `SESORI_TEST_NORMAL`;
/// - the waiting page `SESORI_TEST_REJECT`, titled `SESORI_TEST_REJECT_TITLE`;
/// - the open To-dos `SESORI_TEST_TODO_DONE` and `SESORI_TEST_TODO_REFINE`.
///
/// The wrapping script reacts to `SESORI_ACTION:` lines: `file-page` has
/// Sesori file a page titled `SESORI_TEST_LIVE_PAGE`, `complete-rejected` has
/// it complete the work item of the page rejected here, `stop-bridge` stops
/// the bridge and `start-bridge` starts it again.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _answered = String.fromEnvironment("SESORI_TEST_ANSWERED");
const _answeredTitle = String.fromEnvironment("SESORI_TEST_ANSWERED_TITLE");
const _answeredOption = String.fromEnvironment("SESORI_TEST_ANSWERED_OPTION");
const _urgent = String.fromEnvironment("SESORI_TEST_URGENT");
const _normal = String.fromEnvironment("SESORI_TEST_NORMAL");
const _reject = String.fromEnvironment("SESORI_TEST_REJECT");
const _rejectTitle = String.fromEnvironment("SESORI_TEST_REJECT_TITLE");
const _todoDone = String.fromEnvironment("SESORI_TEST_TODO_DONE");
const _todoRefine = String.fromEnvironment("SESORI_TEST_TODO_REFINE");
const _refinedTitle = String.fromEnvironment("SESORI_TEST_REFINED_TITLE", defaultValue: "Point blog DNS at Netlify");
const _livePage = String.fromEnvironment("SESORI_TEST_LIVE_PAGE", defaultValue: "Badge check");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "walks the Inbox, chat card, live badge and an offline computer",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final inboxTab = find.byKey(const Key("sesori-tab-inbox"));
      final chatTab = find.byKey(const Key("sesori-tab-chat"));
      await _pumpUntil(tester, () => _shows(signIn) || _shows(inboxTab), "login or Sesori's home");
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(tester, () => _shows(inboxTab), "Sesori's home");
      }

      // Inbox: urgent first, and an answered page below the tab bar
      // scrolls up far enough to open read-only.
      // The tab bar takes no tap in the first frames it is on screen.
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(inboxTab.first);
      final answered = find.byKey(const Key("sesori-question-$_answered"));
      final waiting = find.byKey(const Key("sesori-question-$_reject"));
      final urgentRow = find.byKey(const Key("sesori-question-$_urgent"));
      final normalRow = find.byKey(const Key("sesori-question-$_normal"));
      await _pumpUntil(tester, () => _shows(urgentRow) && _shows(normalRow), "the urgent and normal waiting pages");
      await _step("inbox");
      // Each page sits under its own priority heading, and only the urgent one has a leading bar.
      expect(_priorityTag(row: urgentRow), findsOneWidget, reason: "the urgent page says Urgent");
      expect(_priorityTag(row: normalRow), findsNothing, reason: "a normal page has no priority tag");
      expect(find.byKey(const Key("sesori-priority-bar-$_urgent")), findsOneWidget);
      expect(find.byKey(const Key("sesori-priority-bar-$_normal")), findsNothing);
      // Answered pages are under Done.
      await _showFilter(tester, name: "done");
      await tester.scrollUntilVisible(answered, 200, scrollable: _list);
      await tester.drag(_list, const Offset(0, -400));
      await tester.pump(const Duration(milliseconds: 500));
      await _step("inbox-scrolled");
      await tester.tap(answered);
      final close = find.byKey(const Key("question-page-close"));
      final settledBar = find.byKey(const Key("question-page-settled"));
      await _pumpUntil(tester, () => _shows(settledBar), "the answered page, read-only");
      _expectSettledPage(tester, title: _answeredTitle, settled: loc.questionPageAnswered);
      expect(
        find.descendant(
          of: find.byKey(const Key("question-page-option-$_answeredOption")),
          matching: find.byWidgetPredicate((widget) => widget is Semantics && (widget.properties.selected ?? false)),
        ),
        findsWidgets,
        reason: "the saved answer stays picked",
      );
      await _step("answered-reopened");
      await tester.tap(close);
      await _pumpUntil(tester, () => !_shows(close), "the page to close");

      // Reject a waiting page with a note.
      await _showFilter(tester, name: "open");
      await tester.scrollUntilVisible(waiting, 200, scrollable: _list);
      // Bring it clear of the pinned header before tapping.
      await tester.drag(_list, const Offset(0, 300), warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(waiting);
      final menu = find.byKey(const Key("question-page-menu"));
      await _pumpUntil(tester, () => _shows(menu.hitTestable()), "the waiting page");
      await tester.tap(menu);
      final dismiss = find.byKey(const Key("question-page-reject"));
      await _pumpUntil(tester, () => _shows(dismiss), "the page's menu");
      await tester.tap(dismiss);
      final note = find.byKey(const Key("question-page-reject-note"));
      await _pumpUntil(tester, () => _shows(note), "the reject sheet");
      await tester.enterText(find.descendant(of: note, matching: find.byType(EditableText)), "Fixture: not needed.");
      await _step("reject-note");
      await tester.tap(find.byKey(const Key("question-page-reject-confirm")));
      final rejected = find.byKey(const Key("sesori-question-$_reject"));
      await _pumpUntil(tester, () => !_shows(waiting), "the rejected page to leave Open");
      await _showFilter(tester, name: "withSesori");
      await _pumpUntil(tester, () => _shows(rejected), "the rejected page under With Sesori");
      await _step("rejected-with-sesori");
      _action("complete-rejected");
      await _pumpUntil(tester, () => !_shows(rejected), "the rejected page to leave With Sesori", seconds: 300);
      await _showFilter(tester, name: "done");
      await _pumpUntil(tester, () => _shows(rejected), "the rejected page under Done");
      await tester.scrollUntilVisible(rejected, 200, scrollable: _list);
      await _step("rejected");
      await _showFilter(tester, name: "open");

      // A page filed while the app is open shows at once and moves the badge.
      final badgeBefore = _badgeCount(tester, inboxTab);
      _action("file-page");
      final live = find.text(_livePage);
      // The list builds lazily, so search it from the top until the new page shows.
      final list = tester.state<ScrollableState>(_list);
      final deadline = DateTime.now().add(const Duration(seconds: 240));
      while (!_shows(live)) {
        if (DateTime.now().isAfter(deadline)) fail("timed out waiting for the page Sesori files while the app is open");
        await tester.pump(const Duration(seconds: 3));
        for (var offset = 0.0; offset <= list.position.maxScrollExtent && !_shows(live); offset += 300) {
          list.position.jumpTo(offset);
          await tester.pump(const Duration(milliseconds: 300));
        }
      }
      await _pumpUntil(
        tester,
        () => _badgeCount(tester, inboxTab) == badgeBefore + 1,
        "the Inbox badge to grow",
      );
      await _step("live-page");

      // To-dos: Done, Refine answered by Sesori, then Reject with a note.
      // Open To-dos share the list with the waiting pages.
      final doneRow = find.byKey(const Key("sesori-todo-$_todoDone"));
      await _scrollToOpenRow(tester, doneRow);
      await _pumpUntil(tester, () => _shows(doneRow), "the open To-dos");
      await _step("todos");
      await tester.tap(doneRow);
      final done = find.byKey(const Key("sesori-todo-done-$_todoDone"));
      await _pumpUntil(tester, () => _shows(done), "the To-do");
      await tester.tap(done);
      await _pumpUntil(tester, () => !_shows(done), "the done To-do to close");

      final refineRow = find.byKey(const Key("sesori-todo-$_todoRefine"));
      await _scrollToOpenRow(tester, refineRow);
      await _pumpUntil(tester, () => _shows(refineRow), "the To-do to refine");
      await tester.tap(refineRow);
      final refine = find.byKey(const Key("sesori-todo-refine-$_todoRefine"));
      await _pumpUntil(tester, () => _shows(refine), "the To-do to refine, open");
      await tester.enterText(
        find.descendant(of: find.byKey(const Key("sesori-todo-note")), matching: find.byType(EditableText)),
        'Please rename this To-do to "$_refinedTitle" with update_todo.',
      );
      await _closeKeyboard(tester);
      await tester.ensureVisible(refine);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(refine);
      await _pumpUntil(tester, () => _shows(find.textContaining("Refine ·", findRichText: true)), "the refine request");
      await _step("refine-sent");
      await _pumpUntil(
        tester,
        () => _shows(find.text(_refinedTitle, findRichText: true)),
        "Sesori's update_todo",
        seconds: 300,
      );
      await _step("refined");
      await tester.enterText(
        find.descendant(of: find.byKey(const Key("sesori-todo-note")), matching: find.byType(EditableText)),
        "Fixture: no longer needed.",
      );
      final reject = find.byKey(const Key("sesori-todo-reject-$_todoRefine"));
      await _closeKeyboard(tester);
      await tester.ensureVisible(reject);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(reject);
      await _pumpUntil(tester, () => !_shows(refine), "the rejected To-do to close");
      await _step("todo-rejected");
      await _pumpUntil(tester, () => !_shows(find.text(loc.sesoriTodoTitle)), "the To-do sheet to close");

      // Chat: the answered pages' cards.
      await tester.tap(chatTab.first);
      // Let the tabs finish sliding, or the next tap lands on the Inbox list.
      await tester.pump(const Duration(seconds: 1));

      // The card for the page rejected above reopens it read-only.
      final card = find.ancestor(
        of: find.textContaining("“$_rejectTitle”", findRichText: true),
        matching: find.byWidgetPredicate((widget) => widget is Semantics && (widget.properties.button ?? false)),
      );
      await _pumpUntil(tester, () => _shows(find.text(loc.sesoriNoticePagesAnswered)), "the answered-pages cards");
      // The chat builds lazily; the page's card sits above the To-do ones.
      final chat = tester.state<ScrollableState>(
        find.ancestor(of: find.text(loc.sesoriNoticePagesAnswered).first, matching: find.byType(Scrollable)).first,
      );
      for (var offset = 0.0; offset <= chat.position.maxScrollExtent && !_shows(card); offset += 300) {
        chat.position.jumpTo(offset);
        await tester.pump(const Duration(milliseconds: 300));
      }
      await _pumpUntil(tester, () => _shows(card), "a tappable answered-pages card");
      // Centre it, clear of the composer and the floating tab bar.
      await Scrollable.ensureVisible(tester.element(card.first), alignment: 0.5);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(card.first);
      await _pumpUntil(tester, () => _shows(settledBar), "the page the card names, read-only");
      _expectSettledPage(tester, title: _rejectTitle, settled: "${loc.questionPageRejected} · Fixture: not needed.");
      await _step("card-opened");
      await tester.tap(close);
      await _pumpUntil(tester, () => !_shows(close), "the page to close");

      // The computer goes offline and comes back.
      await tester.tap(chatTab.first);
      _action("stop-bridge");
      final offline = find.text(loc.bridgeDisconnectedTitle);
      await _pumpUntil(tester, () => _shows(offline), "the computer offline", seconds: 180);
      await _step("offline");
      _action("start-bridge");
      await _pumpUntil(tester, () => !_shows(offline) && _shows(chatTab), "the computer back", seconds: 240);
      await _step("back-online");
    },
    skip:
        !sesoriTestMode ||
        _email.isEmpty ||
        _password.isEmpty ||
        _answered.isEmpty ||
        _answeredTitle.isEmpty ||
        _urgent.isEmpty ||
        _normal.isEmpty,
  );
}

/// The Inbox's list, not its row of filters, which scrolls sideways.
final Finder _list = find
    .descendant(
      of: find.byType(SesoriInboxView),
      matching: find.byWidgetPredicate((widget) => widget is Scrollable && widget.axis == Axis.vertical),
    )
    .first;

/// Chooses the Inbox's filter [name], back in view at the list's top.
Future<void> _showFilter(WidgetTester tester, {required String name}) async {
  tester.state<ScrollableState>(_list).position.jumpTo(0);
  await tester.pump(const Duration(milliseconds: 500));
  await tester.tap(find.byKey(Key("sesori-inbox-filter-$name")));
  await tester.pump(const Duration(milliseconds: 500));
}

/// The open question page is [title], settled as [settled], with nothing left to submit.
void _expectSettledPage(WidgetTester tester, {required String title, required String settled}) {
  expect(tester.widget<Text>(find.byKey(const Key("question-page-title"))).data, title);
  expect(tester.widget<Text>(find.byKey(const Key("question-page-settled"))).data, settled);
  expect(find.byKey(const Key("question-page-submit")), findsNothing);
}

/// The Urgent tag of the open [row].
Finder _priorityTag({required Finder row}) =>
    find.descendant(of: row, matching: find.text(AppLocalizationsEn().sesoriPriorityUrgent));

/// Scrolls the Inbox list from the top until the open [row] shows, then centres
/// it, clear of the pinned header and the floating tab bar.
Future<void> _scrollToOpenRow(WidgetTester tester, Finder row) async {
  tester.state<ScrollableState>(_list).position.jumpTo(0);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.scrollUntilVisible(row, 200, scrollable: _list);
  await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
  await tester.pump(const Duration(milliseconds: 500));
}

/// The count on the Inbox tab's badge, or 0 when it shows none.
int _badgeCount(WidgetTester tester, Finder inboxTab) {
  final badge = find.descendant(of: inboxTab.first, matching: find.byType(SesoriCountBadge));
  return _shows(badge) ? tester.widget<SesoriCountBadge>(badge.first).count : 0;
}

void _action(String name) {
  // ignore: avoid_print
  print("SESORI_ACTION: $name");
}

/// Prints a line a wrapping script can react to, such as by taking a
/// simulator screenshot, and holds the screen still long enough for it.
Future<void> _step(String name) async {
  // ignore: avoid_print
  print("SESORI_STEP: $name");
  await Future<void>.delayed(const Duration(seconds: 4));
}

late void Function() _restoreTestErrorHandler;

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

/// Pumps real frames until [condition] holds.
Future<void> _pumpUntil(WidgetTester tester, bool Function() condition, String what, {int seconds = 120}) async {
  final deadline = DateTime.now().add(Duration(seconds: seconds));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      _restoreTestErrorHandler();
      final texts = find
          .byType(Text)
          .evaluate()
          .map((element) => element.widget)
          .whereType<Text>()
          .map((text) => text.data);
      await _step("timed out waiting for $what; on screen: ${texts.nonNulls.join(" | ")}");
      fail("timed out waiting for $what");
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}

/// Closes the keyboard and waits for the layout to settle, so a tap lands
/// where the button rests rather than mid-animation.
Future<void> _closeKeyboard(WidgetTester tester) async {
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump(const Duration(seconds: 1));
}
