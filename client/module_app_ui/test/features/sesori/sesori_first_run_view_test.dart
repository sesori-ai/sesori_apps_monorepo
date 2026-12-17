import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

SesoriEligibleHarness _harness({
  required String pluginId,
  required String name,
  SesoriHarnessUnavailableReason? reason = SesoriHarnessUnavailableReason.notInstalled,
  bool available = false,
}) => SesoriEligibleHarness(
  pluginId: pluginId,
  name: name,
  available: available,
  unavailableReason: available ? null : reason,
);

/// Every harness the bridge lists, none set up, in the bridge's own order.
List<SesoriEligibleHarness> _harnesses({
  Set<String> ready = const {},
  Set<String> signedOut = const {},
}) => [
  for (final (id, name) in const [
    ("codex", "Codex"),
    ("cursor", "Cursor"),
    ("opencode", "OpenCode"),
    ("claude", "Claude Code"),
    ("copilot", "GitHub Copilot"),
    ("pi", "Pi"),
    ("hermes", "Hermes Agent"),
    ("grok", "Grok Build"),
  ])
    _harness(
      pluginId: id,
      name: name,
      available: ready.contains(id),
      reason: signedOut.contains(id)
          ? SesoriHarnessUnavailableReason.signInRequired
          : SesoriHarnessUnavailableReason.notInstalled,
    ),
];

class _Taps() {
  final List<String> uses = [];
  int harnessSettings = 0;
  int settings = 0;
}

Widget _view({
  required List<SesoriEligibleHarness> harnesses,
  required _Taps taps,
  SesoriFirstRunSetup setup = const SesoriFirstRunSetup.idle(),
  String? computerName = "Studio Mac",
  SesoriOtherToolsPresentation otherTools = SesoriOtherToolsPresentation.sheet,
}) => MaterialApp(
  theme: ThemeData(extensions: [PregoDesignSystem.light]),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: Scaffold(
    body: SesoriFirstRunView(
      harnesses: harnesses,
      setup: setup,
      computerName: computerName,
      otherTools: otherTools,
      onUse: ({required pluginId}) => taps.uses.add(pluginId),
      onOpenHarnessSettings: () => taps.harnessSettings++,
      onOpenSettings: () => taps.settings++,
    ),
  ),
);

/// A tall phone, so every case and the sheet fit without scrolling.
void _phone(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(1206, 4200)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Lets springs and fades finish. The ring never settles, so no pumpAndSettle.
Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 40; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets("with nothing ready, suggests the best pick, OpenCode and the other tools", (tester) async {
    _phone(tester);
    final taps = _Taps();
    await tester.pumpWidget(_view(harnesses: _harnesses(), taps: taps));
    await _settle(tester);

    expect(find.text("Hi, I'm Sesori."), findsOneWidget);
    expect(find.text("Studio Mac is connected. To work there, I need an AI tool on it."), findsOneWidget);
    expect(find.text("Claude Code or Codex"), findsOneWidget);
    expect(find.text("Free models, no account needed."), findsOneWidget);
    // Claude Code, Codex and OpenCode have cards of their own.
    expect(find.text("5 more AI tools"), findsOneWidget);
    expect(find.text("Anything you pick installs on Studio Mac from here."), findsOneWidget);
    expect(find.byType(PregoPresence), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-first-run-set-up-best")));
    await tester.tap(find.byKey(const Key("sesori-first-run-set-up-opencode")));
    await tester.tap(find.byKey(const Key("sesori-first-run-open-settings")));

    expect(taps.harnessSettings, 2);
    expect(taps.settings, 1);
  });

  testWidgets("states the locked privacy wording", (tester) async {
    _phone(tester);
    await tester.pumpWidget(_view(harnesses: _harnesses(), taps: _Taps()));

    expect(
      find.text(
        "Sesori doesn't collect or store your session histories. The AI providers you choose process what your "
        "agents send them.",
      ),
      findsOneWidget,
    );
    expect(find.textContaining("nothing leaves your computer"), findsNothing);
  });

  testWidgets("says your computer while the computer has no name", (tester) async {
    _phone(tester);
    await tester.pumpWidget(_view(harnesses: _harnesses(), taps: _Taps(), computerName: null));

    expect(find.text("Your computer is connected. To work there, I need an AI tool on it."), findsOneWidget);
    expect(find.text("Anything you pick installs on your computer from here."), findsOneWidget);
  });

  testWidgets("a signed-out best tool takes the best card, with Sign in", (tester) async {
    _phone(tester);
    final taps = _Taps();
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(signedOut: {"claude"}),
        taps: taps,
      ),
    );
    await _settle(tester);

    expect(find.text("Claude Code is on Studio Mac, but it isn't signed in."), findsOneWidget);
    expect(find.text("FOUND"), findsOneWidget);
    expect(find.text("Claude Code or Codex"), findsNothing);
    // Codex joins the other tools.
    expect(find.text("6 more AI tools"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-first-run-sign-in-claude")));

    expect(taps.harnessSettings, 1);
  });

  testWidgets("with one tool ready, offers it and keeps the rest behind Other options", (tester) async {
    _phone(tester);
    final taps = _Taps();
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"claude"}, signedOut: {"codex"}),
        taps: taps,
      ),
    );
    await _settle(tester);

    expect(find.text("Claude Code is ready on Studio Mac."), findsOneWidget);
    expect(find.text("Ready · uses your Claude plan"), findsOneWidget);
    expect(find.text("Free models, no account needed."), findsNothing);

    await tester.tap(find.byKey(const Key("sesori-first-run-use-claude")));
    expect(taps.uses, ["claude"]);

    // The sheet lists each tool with its setup state.
    await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
    await _settle(tester);
    expect(find.text("Other AI tools"), findsOneWidget);
    expect(find.text("Sesori sets up any of these on Studio Mac."), findsOneWidget);
    expect(find.text("Installed · needs sign-in"), findsOneWidget);
    expect(find.text("Free models · Not installed"), findsOneWidget);
    expect(
      find.descendant(of: find.byKey(const Key("sesori-first-run-other-codex")), matching: find.text("Sign in")),
      findsOneWidget,
    );
    expect(
      find.descendant(of: find.byKey(const Key("sesori-first-run-other-cursor")), matching: find.text("Install")),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byKey(const Key("sesori-first-run-other-codex")));
    await tester.tap(find.byKey(const Key("sesori-first-run-other-codex")));
    await _settle(tester);

    expect(taps.harnessSettings, 1);
    expect(find.text("Other AI tools"), findsNothing);
  });

  testWidgets("with several ready, preselects the best and uses the one picked", (tester) async {
    _phone(tester);
    final taps = _Taps();
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"codex", "opencode", "claude"}),
        taps: taps,
      ),
    );
    await _settle(tester);

    expect(find.text("3 AI tools are ready on Studio Mac."), findsOneWidget);
    expect(find.text("BEST"), findsOneWidget);
    expect(find.text("Use Claude Code"), findsOneWidget);
    // Claude Code first, whatever order the bridge lists them in.
    expect(
      tester.getTopLeft(find.text("Claude Code")).dy,
      lessThan(tester.getTopLeft(find.text("Codex")).dy),
    );

    await tester.tap(find.byKey(const Key("sesori-first-run-pick-opencode")));
    await tester.pump();
    expect(find.text("Use OpenCode"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-first-run-use-opencode")));
    expect(taps.uses, ["opencode"]);
  });

  testWidgets("on desktop, Other options opens a menu under its card", (tester) async {
    _phone(tester);
    tester.view
      ..physicalSize = const Size(1280, 960)
      ..devicePixelRatio = 1;
    final taps = _Taps();
    await tester.pumpWidget(
      _view(harnesses: _harnesses(), taps: taps, otherTools: SesoriOtherToolsPresentation.menu),
    );
    await _settle(tester);

    await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
    await _settle(tester);

    expect(find.byType(BottomSheet), findsNothing);
    expect(find.text("Other AI tools"), findsOneWidget);
    expect(find.text("FREE"), findsOneWidget);

    await tester.tap(find.byKey(const Key("sesori-first-run-other-cursor")));
    await _settle(tester);

    expect(taps.harnessSettings, 1);
    expect(find.text("Other AI tools"), findsNothing);
  });

  testWidgets("getting ready waits with the ring in place of the choices", (tester) async {
    _phone(tester);
    final taps = _Taps();
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"codex", "claude"}),
        taps: taps,
        setup: const SesoriFirstRunSetup.settingUp(pluginId: "codex"),
      ),
    );
    await _settle(tester);

    expect(find.text("Getting Codex ready on Studio Mac…"), findsOneWidget);
    expect(find.text("This can take a minute the first time."), findsOneWidget);
    expect(tester.widget<PregoPresence>(find.byType(PregoPresence)).phase, PregoPresencePhase.waiting);
    expect(find.byKey(const Key("sesori-first-run-use-claude")), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets("names the tool a failed pick was for", (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"codex"}),
        taps: _Taps(),
        setup: const SesoriFirstRunSetup.failed(pluginId: "codex"),
      ),
    );
    await _settle(tester);

    expect(find.text("Couldn't start Sesori on Codex. Try again or pick another."), findsOneWidget);
    expect(find.byKey(const Key("sesori-first-run-use-codex")), findsOneWidget);
  });
}
