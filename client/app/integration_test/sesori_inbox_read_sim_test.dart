import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

/// Simulator walk through the Inbox's read state: an unread To-do reads once
/// opened and Mark as unread brings its dot back; a snooze moves a page under
/// Snoozed until the bridge wakes it. Needs a running bridge that keeps read
/// state, signed in to the same account, whose open profile has the unread
/// open To-do `SESORI_TEST_TODO` and the unread, most urgent waiting page
/// `SESORI_TEST_PAGE`. After the `snoozed` step, a wrapping script sets that
/// page's `snoozed_until` in the past; the bridge's check-in pass then brings
/// it back unread within 30 s.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _todo = String.fromEnvironment("SESORI_TEST_TODO", defaultValue: "uir-todo-1");
const _page = String.fromEnvironment("SESORI_TEST_PAGE", defaultValue: "uir-page-1");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized()
    ..framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive
    // A menu's route cancels the finger that opened it. That cancel comes from
    // the framework, which a live binding counts as a device event and, by
    // default, keeps from the app; the long-press then waits for that finger
    // forever and the row's menu never opens again.
    ..shouldPropagateDevicePointerEvents = true;

  testWidgets(
    "reads a To-do on open, marks it unread, snoozes it and sees it come back",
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
      final row = find.byKey(const Key("sesori-todo-$_todo"));
      bool unread() => _shows(
        find.descendant(of: row, matching: find.byKey(const Key("prego-grouped-row-icon-dot"))),
      );
      await _pumpUntil(tester, () => _shows(row) && unread(), "the unread To-do");
      await _step("unread");

      await tester.tap(row);
      final refine = find.byKey(const Key("sesori-todo-refine-$_todo"));
      await _pumpUntil(tester, () => _shows(refine), "the To-do");
      await Navigator.of(tester.element(refine)).maybePop();
      await _pumpUntil(tester, () => _shows(row) && !unread(), "the To-do read");
      await _step("read");

      await _hold(tester, row);
      final markUnread = find.byKey(const Key("sesori-inbox-mark-unread"));
      await _pumpUntil(tester, () => _shows(markUnread), "the row's menu");
      await _step("menu");
      await tester.tap(markUnread);
      await _pumpUntil(tester, () => !_shows(markUnread) && unread(), "the To-do unread again");
      await _step("marked-unread");

      // The same row's menu opens again after it was used.
      await _hold(tester, row);
      final tomorrow = find.byKey(const Key("sesori-inbox-snooze-tomorrow"));
      await _pumpUntil(tester, () => _shows(tomorrow), "the row's menu again");
      await _step("menu-again");
      await tester.tapAt(const Offset(5, 400));
      await _pumpUntil(tester, () => !_shows(tomorrow), "the menu closed");

      // The urgent page sits first, in view, so its snooze needs no scrolling.
      final page = find.byKey(const Key("sesori-question-$_page"));
      await _hold(tester, page);
      final inAnHour = find.byKey(const Key("sesori-inbox-snooze-inAnHour"));
      await _pumpUntil(tester, () => _shows(inAnHour), "the page's menu");
      await tester.tap(inAnHour);
      await _pumpUntil(tester, () => !_shows(page), "the page to leave Open");
      await _showFilter(tester, name: "snoozed");
      await _pumpUntil(tester, () => _shows(page), "the snoozed page");
      await Scrollable.ensureVisible(tester.element(page), alignment: 0.5);
      await tester.pump(const Duration(milliseconds: 500));
      await _step("snoozed");

      await _showFilter(tester, name: "open");
      bool pageUnread() => _shows(
        find.descendant(of: page, matching: find.byKey(const Key("prego-grouped-row-icon-dot"))),
      );
      await _pumpUntil(tester, () => _shows(page) && pageUnread(), "the page back from its snooze");
      await Scrollable.ensureVisible(tester.element(page), alignment: 0.5);
      await tester.pump(const Duration(milliseconds: 500));
      await _step("woken");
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

/// Holds a finger on [finder] for a second of real time: a live binding's
/// timers run on the wall clock, so `longPress`'s pumped time may not reach
/// the long-press timeout.
Future<void> _hold(WidgetTester tester, Finder finder) async {
  final gesture = await tester.startGesture(tester.getCenter(finder));
  await Future<void>.delayed(const Duration(seconds: 1));
  await tester.pump();
  await gesture.up();
  await tester.pump();
}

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
