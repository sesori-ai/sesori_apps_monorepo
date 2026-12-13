import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

/// PROTOTYPE ONLY (proposal/mcp-signin-ux): walks an MCP sign-in To-do end to end on a headless
/// simulator and prints SESORI_STEP markers for a screenshot script. Needs a local bridge with an open
/// To-do `SESORI_TEST_TODO` filed with mcp_server `SESORI_WALK_SERVER`.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _todo = String.fromEnvironment("SESORI_TEST_TODO");
const _server = String.fromEnvironment("SESORI_WALK_SERVER", defaultValue: "acme-issues");
const _prefix = String.fromEnvironment("SESORI_WALK_PREFIX", defaultValue: "a");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "walks the MCP sign-in To-do",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final todosTab = find.byKey(const Key("sesori-tab-todos"));
      await _pumpUntil(tester, () => _shows(signIn) || _shows(todosTab), "login or Sesori's home");
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(tester, () => _shows(todosTab), "Sesori's home");
      }
      await tester.pump(const Duration(seconds: 2));
      await _step("01-home");

      await tester.tap(todosTab.first);
      final row = find.byKey(const Key("sesori-todo-$_todo"));
      await _pumpUntil(tester, () => _shows(row), "the open To-dos");
      await _step("02-todos-list");
      await tester.tap(row);
      final todoSignIn = find.byKey(const Key("sesori-todo-mcp-sign-in"));
      await _pumpUntil(tester, () => _shows(todoSignIn), "the To-do");
      await _step("03-todo-detail");

      await tester.tap(todoSignIn);
      await tester.pump(const Duration(milliseconds: 150));
      await _step("04-after-sign-in-tap", hold: 0);
      final serverRow = find.text(_server);
      await _pumpUntil(tester, () => _shows(serverRow), "the MCP list");
      await tester.pump(const Duration(seconds: 2));
      await _step("05-mcp-list");

      await tester.tap(serverRow.last);
      final manage = find.text(loc.mcpManageConnection);
      await _pumpUntil(tester, () => _shows(manage), "the server details");
      await tester.pump(const Duration(seconds: 1));
      await _step("06-server-details");

      await tester.tap(manage.last);
      final nativeSignIn = find.text(loc.mcpSignIn);
      await _pumpUntil(tester, () => _shows(nativeSignIn), "Manage connection");
      await tester.pump(const Duration(seconds: 1));
      await _step("07-manage-connection");

      await tester.tap(nativeSignIn.last);
      await tester.pump(const Duration(milliseconds: 300));
      await _step("08-preparing", hold: 0);
      final openBrowser = find.text(loc.mcpOpenBrowser);
      await _pumpUntil(tester, () => _shows(openBrowser), "the browser challenge");
      await tester.pump(const Duration(seconds: 1));
      await _step("09-challenge-ready");

      await tester.tap(openBrowser.last);
      // The browser is native: the test keeps pumping and prints timed markers while it is up.
      for (var i = 1; i <= 4; i++) {
        await _pumpFor(tester, const Duration(seconds: 2));
        await _step("10-browser-$i", hold: 0);
      }
      final done = find.text(loc.mcpAuthCompleted);
      final declined = find.text(loc.mcpAuthDeclined);
      final failed = find.text(loc.mcpAuthFailed);
      final browserFailed = find.text(loc.mcpAuthBrowserFailed);
      final cancelled = find.text(loc.mcpAuthCancelled);
      final ready = find.text(loc.mcpAuthChallengeReady);
      var shot = 0;
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      while (DateTime.now().isBefore(deadline) &&
          !_shows(done) &&
          !_shows(declined) &&
          !_shows(failed) &&
          !_shows(cancelled)) {
        await _pumpFor(tester, const Duration(seconds: 2));
        if (shot < 6) await _step("11-waiting-${++shot}", hold: 0);
        if ((_shows(ready) || _shows(browserFailed)) && shot >= 3) break;
      }
      await tester.pump(const Duration(seconds: 1));
      await _step("12-result");
      await _pumpFor(tester, const Duration(seconds: 5));
      await _step("13-result-later");

      // Close the stacked sheets one by one, as the user would, to see what is left.
      for (var layer = 1; layer <= 3; layer++) {
        final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
        if (!navigator.canPop()) break;
        navigator.pop();
        await _pumpFor(tester, const Duration(seconds: 2));
        await _step("14-closed-$layer");
      }
      await _pumpFor(tester, const Duration(seconds: 3));
      await _step("15-final");
    },
    skip: !sesoriTestMode || _email.isEmpty || _password.isEmpty || _todo.isEmpty,
  );
}

Future<void> _step(String name, {int hold = 3}) async {
  // ignore: avoid_print
  print("SESORI_STEP: $_prefix-$name");
  await Future<void>.delayed(Duration(seconds: hold == 0 ? 1 : hold));
}

late void Function() _restoreTestErrorHandler;

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  final end = DateTime.now().add(duration);
  while (DateTime.now().isBefore(end)) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
    await tester.pump();
  }
}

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
      await _step("timeout-$what; on screen: ${texts.nonNulls.join(" | ")}");
      fail("timed out waiting for $what");
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}
