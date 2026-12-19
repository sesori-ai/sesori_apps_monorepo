import "package:flutter/gestures.dart";
import "package:flutter/rendering.dart";
import "package:flutter/services.dart" show FontLoader, rootBundle;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/buttons/prego_buttons_solid.dart";
import "package:theme_prego/interactions/prego_tappable.dart";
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

  /// The tools whose own settings page a tap opened, in order.
  final List<String> harnessPages = [];

  /// Taps that opened the harness list.
  int harnessSettings = 0;
  int settings = 0;
}

Widget _view({
  required List<SesoriEligibleHarness> harnesses,
  required _Taps taps,
  SesoriFirstRunSetup setup = const SesoriFirstRunSetup.idle(),
  String? computerName = "Studio Mac",
  SesoriOtherToolsPresentation otherTools = SesoriOtherToolsPresentation.sheet,
  PregoInteractionMode mode = PregoInteractionMode.touch,
  bool reduceMotion = false,
  SesoriFileAccessAsk? fileAccess,
}) => PregoInteractionScope(
  mode: mode,
  child: MaterialApp(
    theme: ThemeData(extensions: [PregoDesignSystem.light]),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) => MediaQuery(
      data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
      child: child ?? const SizedBox.shrink(),
    ),
    home: Scaffold(
      body: SesoriFirstRunView(
        harnesses: harnesses,
        setup: setup,
        computerName: computerName,
        otherTools: otherTools,
        onUse: ({required pluginId}) => taps.uses.add(pluginId),
        onOpenHarness: ({required pluginId}) => taps.harnessPages.add(pluginId),
        onOpenHarnessSettings: () => taps.harnessSettings++,
        onOpenSettings: () => taps.settings++,
        fileAccess: fileAccess,
      ),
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

/// A phone screen of [width]×[height] points.
void _screen(WidgetTester tester, {required double width, required double height}) {
  tester.view
    ..physicalSize = Size(width * 3, height * 3)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
}

/// Checks that the control [finder] finds has a hit area of at least 44 pt
/// that shows the click cursor, and taps the hit area's corner, outside the
/// control as drawn.
Future<void> _expectTapTarget(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump();
  // A tappable is its own hit area; a small button sits in a wider one.
  final area = tester.widget(finder) is PregoTappable
      ? finder
      : find.ancestor(of: finder, matching: find.byType(MouseRegion)).first;
  final rect = tester.getRect(area);
  expect(rect.width, greaterThanOrEqualTo(44), reason: "hit area width of $finder");
  expect(rect.height, greaterThanOrEqualTo(44), reason: "hit area height of $finder");
  final corner = rect.topLeft + const Offset(1, 1);
  final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse, pointer: 1);
  await mouse.addPointer(location: corner);
  await tester.pump();
  expect(RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1), SystemMouseCursors.click);
  await mouse.removePointer();
  await tester.tapAt(corner);
  await tester.pump();
}

/// Lets springs and fades finish. The ring never settles, so no pumpAndSettle.
Future<void> _settle(WidgetTester tester) async {
  for (var frame = 0; frame < 40; frame++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

/// How far [content]'s entrance has come, from 0 (hidden) to 1 (in place).
double _shown(WidgetTester tester, Finder content) => tester
    .widget<Opacity>(
      find
          .descendant(
            of: find.ancestor(of: content, matching: find.byType(PregoStagger)).first,
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  testWidgets("reveals the ring, the greeting, what it found, then the choices, one after another", (tester) async {
    _phone(tester);
    await tester.pumpWidget(_view(harnesses: _harnesses(), taps: _Taps()));
    final ring = find.byType(PregoPresence);
    final greeting = find.text("Hi, I'm Sesori.");
    final found = find.text("Studio Mac is connected. To work there, I need an AI tool on it.");
    final choices = find.text("Claude Code or Codex");
    final footer = find.byKey(const Key("sesori-first-run-open-settings"));
    for (final content in [ring, greeting, found, choices, footer]) {
      expect(_shown(tester, content), 0);
    }

    await tester.pump(const Duration(milliseconds: 400));
    expect(_shown(tester, ring), greaterThan(_shown(tester, greeting)));
    expect(_shown(tester, greeting), greaterThan(0));
    expect(_shown(tester, found), 0);
    expect(_shown(tester, choices), 0);

    await tester.pump(const Duration(milliseconds: 200));
    expect(_shown(tester, found), greaterThan(0));
    expect(_shown(tester, choices), 0);

    await _settle(tester);
    for (final content in [ring, greeting, found, choices, footer]) {
      expect(_shown(tester, content), 1);
    }
    // The ring is as large as in the opening the first run hands off to.
    expect(tester.getSize(ring), const Size.square(SesoriRingHost.centredDiameter));
  });

  testWidgets("under reduced motion, shows everything in place at once", (tester) async {
    _phone(tester);
    await tester.pumpWidget(_view(harnesses: _harnesses(), taps: _Taps(), reduceMotion: true));

    for (final content in [
      find.byType(PregoPresence),
      find.text("Hi, I'm Sesori."),
      find.text("Studio Mac is connected. To work there, I need an AI tool on it."),
      find.text("Claude Code or Codex"),
    ]) {
      expect(_shown(tester, content), 1);
    }
  });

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

    // The best pick names two tools, so it opens the list; OpenCode its own page.
    expect(taps.harnessSettings, 1);
    expect(taps.harnessPages, ["opencode"]);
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

  testWidgets("asks for file access under the choices, and each answer reaches its callback", (tester) async {
    _phone(tester);
    var opened = 0;
    var putAway = 0;
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"claude"}),
        taps: _Taps(),
        fileAccess: (onOpenSettings: () => opened++, onNotNow: () => putAway++),
      ),
    );
    await _settle(tester);

    final ask = find.byKey(const Key("sesori-first-run-file-access"));
    expect(find.descendant(of: ask, matching: find.textContaining("Full Disk Access")), findsOneWidget);
    // Under the choices, above the privacy footer.
    expect(
      tester.getRect(ask).top,
      greaterThan(tester.getRect(find.byKey(const Key("sesori-first-run-use-claude"))).bottom),
    );
    expect(
      tester.getRect(ask).bottom,
      lessThan(tester.getRect(find.byKey(const Key("sesori-first-run-open-settings"))).top),
    );
    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-file-access-open")));
    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-file-access-not-now")));

    // The tap-target checks tap each control at its edge once.
    expect((opened, putAway), (1, 1));
    await tester.tap(find.byKey(const Key("sesori-first-run-file-access-open")));
    await tester.tap(find.byKey(const Key("sesori-first-run-file-access-not-now")));
    expect((opened, putAway), (2, 2));
  });

  testWidgets("asks nothing without an ask, or once a pick is getting ready", (tester) async {
    _phone(tester);
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"claude"}),
        taps: _Taps(),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key("sesori-first-run-file-access")), findsNothing);

    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"claude"}),
        taps: _Taps(),
        setup: const SesoriFirstRunSetup.settingUp(pluginId: "claude"),
        fileAccess: (onOpenSettings: () {}, onNotNow: () {}),
      ),
    );
    await _settle(tester);
    expect(find.byKey(const Key("sesori-first-run-file-access")), findsNothing);
  });

  for (final reduceMotion in [false, true]) {
    testWidgets(
      reduceMotion
          ? "drops the ask at once under reduced motion"
          : "eases what sits below the ask up when the ask goes away",
      (tester) async {
        _phone(tester);
        Widget view({required SesoriFileAccessAsk? fileAccess}) => _view(
          harnesses: _harnesses(ready: {"claude"}),
          taps: _Taps(),
          reduceMotion: reduceMotion,
          fileAccess: fileAccess,
        );
        final privacy = find.textContaining("Sesori doesn't collect or store");
        await tester.pumpWidget(view(fileAccess: (onOpenSettings: () {}, onNotNow: () {})));
        await _settle(tester);
        final withAsk = tester.getTopLeft(privacy).dy;

        await tester.pumpWidget(view(fileAccess: null));
        await tester.pump(const Duration(milliseconds: 16));
        final firstFrame = tester.getTopLeft(privacy).dy;
        await _settle(tester);
        final withoutAsk = tester.getTopLeft(privacy).dy;

        expect(find.byKey(const Key("sesori-first-run-file-access")), findsNothing);
        expect(withoutAsk, lessThan(withAsk));
        if (reduceMotion) {
          expect(firstFrame, withoutAsk);
        } else {
          expect(firstFrame, greaterThan(withoutAsk));
          expect(firstFrame, lessThanOrEqualTo(withAsk));
        }
      },
    );
  }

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

    expect(taps.harnessPages, ["claude"]);
    expect(taps.harnessSettings, 0);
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
    expect(find.text("Ready"), findsOneWidget);
    // The bridge reports no plan or account, so the card claims none.
    expect(find.textContaining("plan"), findsNothing);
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

    expect(taps.harnessPages, ["codex"]);
    expect(find.text("Other AI tools"), findsNothing);
  });

  testWidgets("each Install, Sign in and Set up behind Other options opens that tool's own page", (tester) async {
    _phone(tester);
    final taps = _Taps();
    final harnesses = [
      ..._harnesses(ready: {"claude"}, signedOut: {"codex"}),
      _harness(pluginId: "kiro", name: "Kiro", reason: SesoriHarnessUnavailableReason.outdated),
    ];
    await tester.pumpWidget(_view(harnesses: harnesses, taps: taps));
    await _settle(tester);

    final others = ["codex", "cursor", "opencode", "copilot", "pi", "hermes", "grok", "kiro"];
    for (final pluginId in others) {
      await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
      await _settle(tester);
      final action = find.byKey(Key("sesori-first-run-other-$pluginId"));
      await tester.ensureVisible(action);
      await tester.pump();
      await tester.tap(action);
      await _settle(tester);
    }

    expect(
      find.descendant(of: find.byKey(const Key("sesori-first-run-other-kiro")), matching: find.text("Set up")),
      findsNothing,
      reason: "the sheet closed",
    );
    expect(taps.harnessPages, others);
    expect(taps.harnessSettings, 0);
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

    expect(taps.harnessPages, ["cursor"]);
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

  testWidgets("trying again after a failed pick keeps the tool the user picked", (tester) async {
    _phone(tester);
    final taps = _Taps();
    final harnesses = _harnesses(ready: {"claude", "opencode", "cursor"});
    await tester.pumpWidget(_view(harnesses: harnesses, taps: taps));
    await _settle(tester);
    await tester.tap(find.byKey(const Key("sesori-first-run-pick-opencode")));
    await tester.pump();
    await tester.tap(find.byKey(const Key("sesori-first-run-use-opencode")));

    await tester.pumpWidget(
      _view(
        harnesses: harnesses,
        taps: taps,
        setup: const SesoriFirstRunSetup.settingUp(pluginId: "opencode"),
      ),
    );
    await _settle(tester);
    await tester.pumpWidget(
      _view(
        harnesses: harnesses,
        taps: taps,
        setup: const SesoriFirstRunSetup.failed(pluginId: "opencode"),
      ),
    );
    await _settle(tester);

    expect(find.text("Couldn't start Sesori on OpenCode. Try again or pick another."), findsOneWidget);
    expect(find.text("Use OpenCode"), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-first-run-use-opencode")));
    expect(taps.uses, ["opencode", "opencode"]);
  });

  testWidgets("many ready tools on a small phone scroll, and the last one can be picked and used", (tester) async {
    _screen(tester, width: 375, height: 667);
    final taps = _Taps();
    final all = {"codex", "cursor", "opencode", "claude", "copilot", "pi", "hermes", "grok"};
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: all),
        taps: taps,
      ),
    );
    await _settle(tester);

    final pick = find.byKey(const Key("sesori-first-run-pick-grok"));
    expect(tester.getRect(pick).top, greaterThan(667), reason: "the last tool starts below the screen");
    await tester.ensureVisible(pick);
    await tester.pump();
    await tester.tap(pick);
    await tester.pump();
    final use = find.byKey(const Key("sesori-first-run-use-grok"));
    await tester.ensureVisible(use);
    await tester.pump();
    await tester.tap(use);

    expect(taps.uses, ["grok"]);
  });

  for (final (width, height, scale) in const [(393.0, 852.0, 1.5), (375.0, 667.0, 2.0)]) {
    for (final ready in const [
      <String>{},
      {"claude"},
    ]) {
      testWidgets(
        "Other options opens without overflow at ${scale}x text on $width×$height with ${ready.length} ready",
        (tester) async {
          _screen(tester, width: width, height: height);
          tester.platformDispatcher.textScaleFactorTestValue = scale;
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          await tester.pumpWidget(
            _view(
              harnesses: _harnesses(ready: ready),
              taps: _Taps(),
            ),
          );
          await _settle(tester);

          final trigger = find.byKey(const Key("sesori-first-run-other-options"));
          await tester.ensureVisible(trigger);
          await tester.pump();
          await tester.tap(trigger);
          await _settle(tester);

          // An overflow fails the test on its own; these show the sheet opened.
          expect(find.text("Other AI tools"), findsOneWidget);
          expect(find.text("Sesori sets up any of these on Studio Mac."), findsOneWidget);
        },
      );
    }
  }

  testWidgets("on the phone, small controls have 44 pt hit areas", (tester) async {
    _phone(tester);
    final taps = _Taps();
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"claude"}, signedOut: {"codex"}),
        taps: taps,
      ),
    );
    await _settle(tester);

    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-open-settings")));
    expect(taps.settings, 1);
    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-use-claude")));
    expect(taps.uses, ["claude"]);
    // The quiet Other options line opens the sheet from the edge of its area too.
    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-other-options")));
    await _settle(tester);
    expect(find.text("Other AI tools"), findsOneWidget);
    // ignore: no_slop_linter/avoid_navigator_of, closes the sheet the line opened
    Navigator.of(tester.element(find.text("Other AI tools"))).pop();
    await _settle(tester);

    await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
    await _settle(tester);
    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-other-cursor")));
    await _settle(tester);
    expect(taps.harnessPages, ["cursor"]);
  });

  testWidgets("on desktop, every control has a 44 pt hit area with the click cursor", (tester) async {
    tester.view
      ..physicalSize = const Size(1280, 960)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final taps = _Taps();
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(),
        taps: taps,
        otherTools: SesoriOtherToolsPresentation.menu,
        mode: PregoInteractionMode.pointer,
      ),
    );
    await _settle(tester);

    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-set-up-best")));
    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-set-up-opencode")));
    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-open-settings")));
    expect((taps.harnessSettings, taps.settings), (1, 1));
    expect(taps.harnessPages, ["opencode"]);

    await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
    await _settle(tester);
    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-other-cursor")));
    await _settle(tester);
    expect(taps.harnessPages, ["opencode", "cursor"]);
  });

  testWidgets("on desktop, the Other options line under a ready tool has a 44 pt area with the click cursor", (
    tester,
  ) async {
    tester.view
      ..physicalSize = const Size(1280, 960)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      _view(
        harnesses: _harnesses(ready: {"claude"}),
        taps: _Taps(),
        otherTools: SesoriOtherToolsPresentation.menu,
        mode: PregoInteractionMode.pointer,
      ),
    );
    await _settle(tester);

    await _expectTapTarget(tester, find.byKey(const Key("sesori-first-run-other-options")));
    await _settle(tester);

    expect(find.text("Other AI tools"), findsOneWidget);
  });

  group("with the real font on a 320×568 phone", () {
    setUpAll(() async {
      final font = FontLoader(PregoTextTheme.fontFamily);
      for (final weight in ["Regular", "Medium", "Bold"]) {
        font.addFont(rootBundle.load("packages/theme_prego/assets/fonts/SatoshiPrego/SatoshiPrego-$weight.otf"));
      }
      await font.load();
    });

    // Each picker case: nothing ready, a signed-out best tool, one ready, several ready.
    const labelCases = [
      (<String>{}, <String>{}),
      (<String>{}, {"claude"}),
      ({"claude"}, <String>{}),
      ({"claude", "codex"}, <String>{}),
    ];
    for (final scale in const [1.0, 1.3, 2.0]) {
      for (final (ready, signedOut) in labelCases) {
        testWidgets(
          "at ${scale}x text, every button label shows in full (ready $ready, signed out $signedOut)",
          (tester) async {
            _screen(tester, width: 320, height: 568);
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
            await tester.pumpWidget(
              _view(
                harnesses: _harnesses(ready: ready, signedOut: signedOut),
                taps: _Taps(),
              ),
            );
            await _settle(tester);

            final labels = _buttonLabels(tester);
            expect(labels, isNotEmpty);
            for (final label in labels) {
              final text = label.text.toPlainText();
              expect(label.didExceedMaxLines, isFalse, reason: "'$text' is cut off");
              // At normal size each label keeps to one line, so the buttons keep their size.
              if (scale == 1.0) {
                expect(
                  label.getMaxIntrinsicWidth(double.infinity),
                  lessThanOrEqualTo(label.size.width),
                  reason: "'$text' wraps",
                );
              }
            }
          },
        );
      }
    }
  });
}

/// The label of every button on screen.
List<RenderParagraph> _buttonLabels(WidgetTester tester) => tester
    .renderObjectList<RenderParagraph>(
      find.descendant(of: find.byType(PregoButtonsSolid), matching: find.byType(RichText)),
    )
    .toList();
