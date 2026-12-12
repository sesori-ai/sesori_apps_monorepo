import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

/// Proposal-only walk of the first run, from a fresh install to Sesori's first
/// chat. A wrapper script screenshots on every SESORI_STEP line and starts the
/// bridge on "start-bridge".
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _harness = String.fromEnvironment("SESORI_TEST_HARNESS", defaultValue: "opencode");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "first-run audit",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restore = () => FlutterError.onError = testErrorHandler;
      app.main();
      await _step("launch", hold: 1);
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final use = find.byKey(const Key("sesori-first-run-use-$_harness"));
      final chatTab = find.byKey(const Key("sesori-tab-chat"));
      final waiting = find.text(loc.projectsOnboardingWaitingForComputer);
      final offline = find.text(loc.projectsBridgeOfflineStartBridge);
      await _pumpUntil(
        tester,
        () => _shows(signIn) || _shows(offline) || _shows(waiting) || _shows(use) || _shows(chatTab),
        "login",
      );
      _restore();
      await _step("login");
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await _step("email-form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(
          tester,
          () => _shows(waiting) || _shows(offline) || _shows(use) || _shows(chatTab),
          "post-login",
        );
      }
      if (!_shows(use) && !_shows(chatTab)) {
        await _pumpUntil(tester, () => _shows(waiting) || _shows(offline) || _shows(use) || _shows(chatTab), "home");
      }
      if (_shows(waiting) || _shows(offline)) {
        await _step("no-bridge");
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -500));
        await _step("no-bridge-scrolled");
        await _step("start-bridge", hold: 0);
        await _pumpUntil(tester, () => _shows(use) || _shows(chatTab), "bridge connected", seconds: 240);
      }
      if (_shows(use)) {
        await _step("first-run");
        await tester.tap(use);
        await _step("chat-0s", hold: 1);
        await _pumpUntil(tester, () => _shows(chatTab), "the chat after the first run");
      }
      await _step("chat-3s", hold: 10);
      await _step("chat-15s", hold: 30);
      await _step("chat-45s", hold: 60);
      await _step("chat-105s");
    },
    skip: !sesoriTestMode || _email.isEmpty || _password.isEmpty,
    timeout: const Timeout(Duration(minutes: 15)),
  );
}

Future<void> _step(String name, {int hold = 4}) async {
  // ignore: avoid_print
  print("SESORI_STEP: $name");
  await Future<void>.delayed(Duration(seconds: hold));
}

late void Function() _restore;

bool _shows(Finder finder) => finder.evaluate().isNotEmpty;

Future<void> _pumpUntil(WidgetTester tester, bool Function() condition, String what, {int seconds = 120}) async {
  final deadline = DateTime.now().add(Duration(seconds: seconds));
  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      _restore();
      final texts = find.byType(Text).evaluate().map((e) => e.widget).whereType<Text>().map((t) => t.data);
      await _step("timeout-$what; on screen: ${texts.nonNulls.join(" | ")}");
      fail("timed out waiting for $what");
    }
    await Future<void>.delayed(const Duration(milliseconds: 250));
    await tester.pump();
  }
}
