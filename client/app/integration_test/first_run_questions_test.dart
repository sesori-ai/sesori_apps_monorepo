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
    "first-run questions",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restore = () => FlutterError.onError = testErrorHandler;
      app.main();
      final chatTab = find.byKey(const Key("sesori-tab-chat"));
      await _pumpUntil(tester, () => _shows(chatTab), "chat");
      _restore();
      await _step("q-chat");
      await tester.tap(find.byKey(const Key("sesori-tab-questions")).first);
      await _step("q-questions");
      final open = find.byWidgetPredicate(
        (w) => switch (w.key) {
          ValueKey<String>(:final value) => value.startsWith("sesori-answer-"),
          _ => false,
        },
      );
      if (_shows(open)) {
        await tester.tap(open.first);
        await _step("q-page-loading", hold: 12);
        await _step("q-page");
      }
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
