import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

/// Simulator walk through Sesori's home: the first run on a computer without
/// Sesori, the hand-off to the chat, and the Inbox tab. Needs
/// a running 2.0 bridge signed in to the same account, with an available
/// harness whose plugin id is `SESORI_TEST_HARNESS` (default `codex`).
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _harness = String.fromEnvironment("SESORI_TEST_HARNESS", defaultValue: "codex");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "walks Sesori's first run into the chat and its tabs",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final use = find.byKey(const Key("sesori-first-run-use-$_harness"));
      // With several tools ready, the harness is picked from a list first.
      final pick = find.byKey(const Key("sesori-first-run-pick-$_harness"));
      final chatTab = find.byKey(const Key("sesori-tab-chat"));
      await _pumpUntil(
        tester,
        () => _shows(signIn) || _shows(use) || _shows(pick) || _shows(chatTab),
        "login or Sesori's home",
      );
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(tester, () => _shows(use) || _shows(pick) || _shows(chatTab), "Sesori's home");
      }
      // A long list of ready tools runs below the screen: scroll each control
      // into view before tapping it.
      if (_shows(pick)) {
        await tester.ensureVisible(pick);
        await tester.pump();
        await tester.tap(pick);
        await _pumpUntil(tester, () => _shows(use), "the Use button for the picked harness");
      }
      if (_shows(use)) {
        await tester.ensureVisible(use);
        await tester.pump();
        await _step("first-run");
        await tester.tap(use);
        await _pumpUntil(tester, () => _shows(chatTab), "the chat after the first run");
      }
      await _pumpUntil(
        tester,
        () => _shows(find.byKey(PromptInput.startTypingKey)) || _shows(find.byKey(PromptInput.textFieldKey)),
        "the chat composer",
      );
      await _step("chat");
      await tester.tap(find.byKey(const Key("sesori-tab-inbox")).first);
      await _step("inbox");
      await tester.tap(chatTab.first);
      await _step("chat-again");
      final startTyping = find.byKey(PromptInput.startTypingKey);
      await tester.tap(_shows(startTyping) ? startTyping : find.byKey(PromptInput.textFieldKey));
      await _step("keyboard");
    },
    skip: !sesoriTestMode || _email.isEmpty || _password.isEmpty,
  );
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
