import "package:flutter_test/flutter_test.dart";
import "package:go_router/go_router.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;
import "package:theme_prego/module_prego.dart";

/// Simulator walk through Agents, an agent's page and the Calendar. Needs a
/// running 2.0 bridge signed in to the same account whose open profile has
/// the agent `SESORI_TEST_AGENT` with the open work item `SESORI_TEST_WORK`, the skill
/// `SESORI_TEST_SKILL` and the script duty `SESORI_TEST_CHECK`, owned by an
/// agent rather than Sesori.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _agent = String.fromEnvironment("SESORI_TEST_AGENT", defaultValue: "agent-fixture-seo");
const _work = String.fromEnvironment("SESORI_TEST_WORK", defaultValue: "w-compare");
const _skill = String.fromEnvironment("SESORI_TEST_SKILL", defaultValue: "blog-titles");
const _check = String.fromEnvironment("SESORI_TEST_CHECK", defaultValue: "d-uptime");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "walks an agent's tabs and filters the Calendar",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final more = find.byKey(const Key("sesori-header-more"));
      Future<void> openFromMenu({required String page}) async {
        await tester.tap(more);
        final row = find.byKey(Key("sesori-header-$page"));
        await _pumpUntil(tester, () => _shows(row), "the header's menu");
        await tester.pump(const Duration(milliseconds: 500));
        await tester.tap(row);
      }

      await _pumpUntil(tester, () => _shows(signIn) || _shows(more), "login or Sesori's home");
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(tester, () => _shows(more), "Sesori's home");
      }
      await _step("home");

      await openFromMenu(page: "agents");
      final agentRow = find.byKey(const Key("sesori-agent-$_agent"));
      await _pumpUntil(tester, () => _shows(agentRow), "the agents");
      await _step("agents");

      await tester.tap(agentRow);
      final work = find.byKey(const Key("sesori-agent-work-$_work"));
      await _pumpUntil(tester, () => _shows(work), "the agent's page on its Work tab");
      await _step("agent-work");

      // The chip under its name opens the AI sheet: harnesses, accounts and models.
      await tester.tap(find.byKey(const Key("sesori-agent-ai-chip")));
      final aiSheet = find.textContaining(loc.sesoriAiTitle(""));
      await _pumpUntil(tester, () => _shows(aiSheet) && !_shows(find.byType(PregoActivityIndicator)), "the AI sheet");
      await _step("agent-ai-sheet");
      Navigator.of(tester.element(aiSheet)).pop();
      await _pumpUntil(tester, () => !_shows(aiSheet), "the agent's page again");

      final showDone = find.text(loc.sesoriWorkShowDone);
      await tester.ensureVisible(showDone);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(showDone);
      await _pumpUntil(tester, () => _shows(find.text(loc.sesoriWorkHideDone)), "the done work");
      await _step("agent-work-done");

      await tester.tap(find.text(loc.sesoriAgentTabSkills));
      final skill = find.byKey(const Key("sesori-agent-skill-$_skill"));
      await _pumpUntil(tester, () => _shows(skill), "the agent's skills");
      await _step("agent-skills");

      GoRouter.of(tester.element(skill)).pop();
      await _pumpUntil(tester, () => _shows(agentRow) && !_shows(skill), "the agents again");
      GoRouter.of(tester.element(agentRow)).pop();
      await _pumpUntil(tester, () => _shows(more) && !_shows(agentRow), "Sesori's home again");

      await openFromMenu(page: "calendar");
      final check = find.byKey(const Key("sesori-calendar-check-$_check"));
      final sesori = find.byKey(const Key("sesori-calendar-owner-sesori"));
      // It opens on Sesori's duties, which leave out the agent's check.
      await _pumpUntil(tester, () => _shows(sesori) && !_shows(check), "the calendar of Sesori's duties");
      await _step("calendar-sesori");
      await tester.tap(find.byKey(const Key("sesori-calendar-filter-all")));
      await _pumpUntil(tester, () => _shows(check), "everyone's calendar");
      await _step("calendar");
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
