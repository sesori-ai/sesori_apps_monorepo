import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_mobile/core/sesori_test_mode.dart";
import "package:sesori_mobile/main.dart" as app;

/// Simulator walk through Agents, an agent's page and the Calendar. Needs a
/// running 2.0 bridge signed in to the same account whose open profile has
/// the agent `SESORI_TEST_AGENT` (named `SESORI_TEST_AGENT_NAME`) with
/// messages, the open work item `SESORI_TEST_WORK`, the skill
/// `SESORI_TEST_SKILL`, the script duty `SESORI_TEST_CHECK` and a duty of
/// the category `SESORI_TEST_CATEGORY`.
const _email = String.fromEnvironment("SESORI_TEST_EMAIL");
const _password = String.fromEnvironment("SESORI_TEST_PASSWORD");
const _agent = String.fromEnvironment("SESORI_TEST_AGENT", defaultValue: "agent-fixture-seo");
const _agentName = String.fromEnvironment("SESORI_TEST_AGENT_NAME", defaultValue: "SEO");
const _work = String.fromEnvironment("SESORI_TEST_WORK", defaultValue: "w-compare");
const _skill = String.fromEnvironment("SESORI_TEST_SKILL", defaultValue: "blog-titles");
const _check = String.fromEnvironment("SESORI_TEST_CHECK", defaultValue: "d-uptime");
const _category = String.fromEnvironment("SESORI_TEST_CATEGORY", defaultValue: "Shop");

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets(
    "walks an agent's tabs, asks Sesori about it and filters the Calendar",
    (tester) async {
      final testErrorHandler = FlutterError.onError;
      _restoreTestErrorHandler = () => FlutterError.onError = testErrorHandler;
      app.main();
      final loc = AppLocalizationsEn();
      final signIn = find.text(loc.signInWithEmail);
      final agentsButton = find.byKey(const Key("sesori-header-agents"));
      await _pumpUntil(tester, () => _shows(signIn) || _shows(agentsButton), "login or Sesori's home");
      _restoreTestErrorHandler();
      if (_shows(signIn)) {
        await tester.tap(signIn);
        await _pumpUntil(tester, () => _shows(find.byType(EditableText)), "the email form");
        await tester.enterText(find.byType(EditableText).at(0), _email);
        await tester.enterText(find.byType(EditableText).at(1), _password);
        await tester.tap(find.text(loc.signIn));
        await _pumpUntil(tester, () => _shows(agentsButton), "Sesori's home");
      }
      await _step("home");

      await tester.tap(agentsButton);
      final agentRow = find.byKey(const Key("sesori-agent-$_agent"));
      await _pumpUntil(tester, () => _shows(agentRow), "the agents");
      await _step("agents");

      await tester.tap(agentRow);
      final ask = find.byKey(const Key("sesori-agent-ask"));
      await _pumpUntil(tester, () => _shows(ask), "the agent's Talk tab");
      await _step("agent-talk");

      await tester.tap(find.text(loc.sesoriAgentTabWork));
      final work = find.byKey(const Key("sesori-agent-work-$_work"));
      await _pumpUntil(tester, () => _shows(work), "the agent's work");
      await _step("agent-work");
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

      await tester.tap(find.text(loc.sesoriAgentTabMessages));
      await _pumpUntil(tester, () => _shows(ask), "the agent's Talk tab again");
      await tester.ensureVisible(ask);
      await tester.pump(const Duration(milliseconds: 300));
      await tester.tap(ask);
      final draft = find.textContaining(loc.sesoriAskAboutDraft(_agentName).trim(), findRichText: true);
      await _pumpUntil(tester, () => !_shows(ask) && _shows(draft), "Sesori's chat holding the question");
      await _step("asked");

      await tester.tap(find.byKey(const Key("sesori-header-calendar")));
      final check = find.byKey(const Key("sesori-calendar-check-$_check"));
      final category = find.byKey(const Key("sesori-calendar-category-$_category"));
      await _pumpUntil(tester, () => _shows(category), "the calendar");
      await _step("calendar");
      await tester.tap(category);
      await _pumpUntil(tester, () => !_shows(check), "the calendar of one category");
      await _step("calendar-category");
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
