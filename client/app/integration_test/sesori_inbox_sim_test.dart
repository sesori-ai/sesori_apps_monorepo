import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

/// Simulator walk through Sesori's Inbox. Needs a running 2.0
/// bridge signed in to the same account whose open profile has three waiting
/// question pages; the second most urgent, `SESORI_TEST_PAGE`, has a choice
/// question with option `SESORI_TEST_OPTION` and at
/// least one more question, left unanswered. It also needs
/// an open To-do `SESORI_TEST_TODO`.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _page = String.fromEnvironment("SESORI_TEST_PAGE", defaultValue: "qp-compare");
const _option = String.fromEnvironment("SESORI_TEST_OPTION", defaultValue: "this-week");
const _todo = String.fromEnvironment("SESORI_TEST_TODO", defaultValue: "td-dns");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "answers page 2 of 3 in part and reopens it from With Sesori",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final inboxTab = find.byKey(const Key("sesori-tab-inbox"));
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

      // The tab bar takes no tap in the first frames it is on screen.
      await tester.pump(const Duration(seconds: 1));
      await tester.tap(inboxTab.first);
      final card = find.byKey(const Key("sesori-question-$_page"));
      await _pumpUntil(tester, () => _shows(card), "the waiting questions");
      await _step("inbox");

      await tester.tap(card);
      final option = find.byKey(const Key("question-page-option-$_option"));
      await _pumpUntil(tester, () => _shows(option), "the page's first question");
      await _step("page-open");
      expect(
        find.byKey(const Key("question-page-menu")).hitTestable(),
        findsOneWidget,
        reason: "a Sesori page can be rejected",
      );

      await tester.tap(option);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(find.byKey(const Key("question-page-submit")));
      // Sesori's page takes some of its answers without asking first.

      await _pumpUntil(tester, () => !_shows(card), "the answered page to leave Open");
      await _showFilter(tester, name: "withSesori");
      await _pumpUntil(tester, () => _shows(card), "the page under With Sesori");
      await _step("answered");

      // Centre the row, clear of the floating tab bar, before tapping it.
      await Scrollable.ensureVisible(tester.element(card), alignment: 0.5);
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(card);
      final close = find.byKey(const Key("question-page-close"));
      await _pumpUntil(
        tester,
        () => _shows(close) && _shows(option),
        "the answered page",
      );
      await _step("reopened");
      await tester.tap(close);
      await _pumpUntil(tester, () => !_shows(close), "the page to close");

      // Open To-dos share the list with the waiting pages.
      await _showFilter(tester, name: "open");
      final row = find.byKey(const Key("sesori-todo-$_todo"));
      await tester.scrollUntilVisible(row, 200, scrollable: _list);
      // Centre the row, clear of the pinned header and the tab bar, before tapping it.
      await Scrollable.ensureVisible(tester.element(row), alignment: 0.5);
      await tester.pump(const Duration(milliseconds: 500));
      await _pumpUntil(tester, () => _shows(row), "the open To-do");
      await _step("todos");
      await tester.tap(row);
      final refine = find.byKey(const Key("sesori-todo-refine-$_todo"));
      await _pumpUntil(tester, () => _shows(refine), "the To-do");
      await _step("todo");
      await tester.enterText(find.byKey(const Key("sesori-todo-note")), "Which zone holds the blog?");
      await tester.pump(const Duration(milliseconds: 500));
      await _step("todo-note");
    },
    skip: !sesoriTestMode || _email.isEmpty || _password.isEmpty,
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
Future<void> _pumpUntil(WidgetTester tester, bool Function() condition, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 120));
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
