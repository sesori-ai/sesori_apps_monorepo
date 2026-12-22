import "dart:async";

import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";

/// Drives the app against `tool/local_bridge/`, with no live server: signs in, opens the session
/// `SESORI_TEST_SESSION` of the folder `SESORI_TEST_PROJECT`, sends a prompt and waits for the scripted answer.
/// See `tool/local_bridge/README.md` for the command.
const _project = String.fromEnvironment("SESORI_TEST_PROJECT");
const _session = String.fromEnvironment("SESORI_TEST_SESSION");
// The local login server takes any email and password.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL", defaultValue: "local@example.test");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD", defaultValue: "any-password");
const _firstAnswer = "Ready for the phone";
const _answer = "Answered over the local relay";

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "signs in, opens a session and gets an answer over the local relay",
    (tester) async {
      // The app installs its own crash reporter; hand failures back to the
      // test framework so they report instead of tripping its assertion.
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();

      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      // A new bridge has no Sesori yet, so the app offers to set it up. That screen
      // needs the bridge's answer: it proves the encrypted connection works.
      final setup = find.textContaining("Claude Code is ready", findRichText: true);
      await _pumpUntil(tester, () => _shows(signIn) || _shows(setup), "the login or Sesori's setup screen");
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await _step("signed out");
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
      }
      await _pumpUntil(tester, () => _shows(setup), "Sesori's setup screen");
      await _step("connected");

      const route = AppRoute.sessionDetail(
        projectId: _project,
        projectName: null,
        sessionId: _session,
        sessionTitle: null,
        readOnly: false,
      );
      unawaited(GoRouter.of(tester.element(setup.first)).push(route.buildPath()));
      // Exact matches: the prompts on screen say "SAY" first.
      await _pumpUntil(tester, () => _shows(find.text(_firstAnswer, findRichText: true)), "the session's first answer");
      await _step("session");

      final startTyping = find.byKey(PromptInput.startTypingKey).hitTestable();
      await _pumpUntil(tester, () => _shows(startTyping), "the session's composer");
      await tester.tap(startTyping);
      final field = find.byKey(PromptInput.textFieldKey).hitTestable();
      await _pumpUntil(tester, () => _shows(field), "the composer's text field");
      await tester.enterText(field, "SAY $_answer");
      final send = find
          .descendant(of: find.byKey(PromptInput.sendButtonKey), matching: find.byType(PregoButtonsSolid))
          .hitTestable();
      await _pumpUntil(tester, () => _shows(send) && tester.widget<PregoButtonsSolid>(send).onPressed != null, "Send");
      await tester.tap(send);
      await _pumpUntil(tester, () => _shows(find.text(_answer, findRichText: true)), "the answer");
      await _step("answered");
    },
    skip: !sesoriTestMode || _project.isEmpty || _session.isEmpty,
  );
}

/// Prints a line a wrapping script can react to, such as by taking a
/// simulator screenshot, and holds the screen still long enough for it.
Future<void> _step(String name) async {
  // ignore: avoid_print
  print("LOCAL_STEP: $name");
  await Future<void>.delayed(const Duration(seconds: 3));
}

late void Function() _restoreTestErrorHandler;

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

/// Pumps real frames until [condition] holds.
Future<void> _pumpUntil(WidgetTester tester, bool Function() condition, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 90));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      _restoreTestErrorHandler();
      final texts = find.byType(Text).evaluate().map((element) => element.widget).whereType<Text>();
      await _step("timed out waiting for $what; on screen: ${texts.map((text) => text.data).nonNulls.join(" | ")}");
      fail("timed out waiting for $what");
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}
