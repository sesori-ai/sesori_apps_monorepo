import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;
import "package:theme_prego/module_prego.dart";

/// Simulator walk through Sesori's profiles: open the profile sheet, add a
/// profile with its own first run, then switch between it and the first
/// profile. Needs a running 2.0 bridge, already set up, signed in to the same
/// account, with an available harness whose plugin id is
/// `SESORI_TEST_HARNESS` (default `codex`).
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _harness = String.fromEnvironment("SESORI_TEST_HARNESS", defaultValue: "codex");
const _newProfile = String.fromEnvironment("SESORI_TEST_PROFILE", defaultValue: "Game idea");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "adds a profile and switches between profiles",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final header = find.byKey(const Key("sesori-header-profiles"));
      await _pumpUntil(tester, () => _shows(signIn) || _shows(header), "login or Sesori's chat");
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(tester, () => _shows(header), "Sesori's chat");
      }
      // The header shows plain "Sesori" until the profiles load, then the
      // profile's own title beside it.
      final titlePrefix = loc.sesoriHomeTitle("");
      String? headerProfile() => tester
          .widgetList<Text>(find.descendant(of: header, matching: find.byType(Text)))
          .map((text) => text.data)
          .nonNulls
          .where((title) => title.startsWith(titlePrefix) && title.length > titlePrefix.length)
          .map((title) => title.substring(titlePrefix.length))
          .firstOrNull;
      await _pumpUntil(tester, () => headerProfile() != null, "the profile's name in the header");
      final firstProfile = headerProfile() ?? fail("The header names no profile");
      await _awaitComposer(tester);
      await _step("chat");

      await tester.tap(header);
      await _pumpUntil(tester, () => _shows(find.byKey(const ValueKey("sesori-profile-new"))), "the profile sheet");
      await _step("sheet");
      await tester.tap(find.byKey(const ValueKey("sesori-profile-new")));
      final name = find.byKey(const Key("sesori-new-profile-name"));
      await _pumpUntil(tester, () => _shows(name), "the new profile's first run");
      await _step("new-profile");

      final use = find.byKey(const Key("sesori-first-run-use-$_harness"));
      // The harness rows can start below the fold.
      await tester.ensureVisible(use);
      await _pumpFor(tester, const Duration(milliseconds: 500));
      await tester.tap(use);
      await _pumpUntil(tester, () => _shows(find.text(loc.sesoriNewProfileNameRequired)), "the name prompt");
      await _step("name-required");
      await tester.enterText(find.descendant(of: name, matching: find.byType(EditableText)), _newProfile);
      await _pumpFor(tester, const Duration(milliseconds: 500));
      await _step("name-typed");
      // With the keyboard up, the harness rows scroll into reach.
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await _pumpFor(tester, const Duration(seconds: 1));
      await _step("scrolled-with-keyboard");
      // Done closes the keyboard, leaving "Use" in reach.
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await _pumpFor(tester, const Duration(seconds: 1));
      await _step("keyboard-closed");
      await tester.tap(use);
      await _pumpUntil(tester, () => _shows(find.text(loc.sesoriHomeTitle(_newProfile))), "the new profile's chat");
      await _awaitComposer(tester);
      await _step("new-profile-chat");

      await _switchTo(tester, header: header, profile: firstProfile, loc: loc);
      await _step("back-to-first");
      await _switchTo(tester, header: header, profile: _newProfile, loc: loc);
      await _step("back-to-new");
      await tester.tap(header);
      await _pumpUntil(tester, () => _shows(find.byKey(const ValueKey("sesori-profile-new"))), "the profile sheet");
      await _step("sheet-with-two");

      // Leave the app on the profile it started on, so later walks find it there.
      final firstRow = find.ancestor(of: find.text(firstProfile), matching: find.byType(PregoGroupedRow));
      await tester.tap(firstRow.first);
      await _pumpUntil(tester, () => _shows(find.text(loc.sesoriHomeTitle(firstProfile))), "$firstProfile's chat");
      await _awaitComposer(tester);
      await _step("restored-first");
    },
    skip: !sesoriTestMode || _email.isEmpty || _password.isEmpty,
  );
}

/// Opens the profile sheet and picks [profile] in it.
Future<void> _switchTo(
  WidgetTester tester, {
  required Finder header,
  required String profile,
  required AppLocalizationsEn loc,
}) async {
  await tester.tap(header);
  final row = find.ancestor(of: find.text(profile), matching: find.byType(PregoGroupedRow));
  await _pumpUntil(tester, () => _shows(row), "the profile sheet listing $profile");
  await _step("sheet-before-$profile");
  await tester.tap(row.first);
  await _pumpUntil(tester, () => _shows(find.text(loc.sesoriHomeTitle(profile))), "$profile's chat");
  await _awaitComposer(tester);
}

Future<void> _awaitComposer(WidgetTester tester) => _pumpUntil(
  tester,
  () => _shows(find.byKey(PromptInput.startTypingKey)) || _shows(find.byKey(PromptInput.textFieldKey)),
  "the chat composer",
);

/// Prints a line a wrapping script can react to, such as by taking a
/// simulator screenshot, and holds the screen still long enough for it.
Future<void> _step(String name) async {
  // ignore: avoid_print
  print("SESORI_STEP: $name");
  await Future<void>.delayed(const Duration(seconds: 3));
}

late void Function() _restoreTestErrorHandler;

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

/// Pumps real frames until [condition] holds.
Future<void> _pumpUntil(WidgetTester tester, bool Function() condition, String what) async {
  final deadline = DateTime.now().add(const Duration(seconds: 180));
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
    await _pumpFor(tester, const Duration(milliseconds: 250));
  }
}

Future<void> _pumpFor(WidgetTester tester, Duration duration) async {
  await Future<void>.delayed(duration);
  await tester.pump();
}
