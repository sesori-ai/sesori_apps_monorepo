// PROPOSAL PROTOTYPE, NOT FOR MERGE.
//
// Renders the round-4 review page's material on a headless simulator, with
// fixture data only:
//   - the real first-run view (`SesoriFirstRunView` from main) in its no-AI and
//     partly set up states, and the "Other options" sheet opened;
//   - the ring speaking a few lines, round 4's motion above the smoother
//     proposal below, from the same clock.
// A wrapper script screenshots on each SESORI_SHOT line and records the
// simulator between SESORI_REC_START and SESORI_REC_STOP.
import "dart:math" as math;
import "dart:ui" as ui;

import "package:flutter_test/flutter_test.dart";
import "package:integration_test/integration_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_mobile/proto_first_run/presence.dart";
import "package:sesori_mobile/proto_first_run/proto_kit.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

enum _Scene(final String name, final Set<String> readyIds, final Set<String> signedOutIds) {
  nothingReady("no-ai", {}, {}),
  signedOut("signed-out", {}, {"claude"}),
  oneReady("one-ready", {"claude"}, {}),
  mix("mix", {"codex", "opencode"}, {"claude"}),
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().framePolicy =
      LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets("round-4 review page material", (tester) async {
    final shaders = await ProtoShaders.load();
    _mark(line: "SESORI_SIZE: ${tester.view.physicalSize} @${tester.view.devicePixelRatio} ${tester.view.padding}");
    for (final brightness in [Brightness.light, Brightness.dark]) {
      final theme = brightness.name;
      // The wrapper sets the simulator's appearance, so the status bar matches.
      _mark(line: "SESORI_APPEARANCE: $theme");
      await _hold(seconds: 1.5);
      for (final scene in _Scene.values) {
        await tester.pumpWidget(
          _app(
            brightness: brightness,
            child: _FirstRun(scene: scene),
          ),
        );
        await _hold(seconds: 2.5);
        _mark(line: "SESORI_SHOT: ${scene.name}-$theme");
        await _hold(seconds: 1.5);
      }
      await tester.pumpWidget(
        _app(
          brightness: brightness,
          child: const _FirstRun(scene: _Scene.nothingReady),
        ),
      );
      await _hold(seconds: 2);
      await tester.tap(find.byKey(const Key("sesori-first-run-other-options")));
      await _hold(seconds: 2);
      _mark(line: "SESORI_SHOT: other-options-sheet-$theme");
      await _hold(seconds: 1.5);

      await tester.pumpWidget(
        _app(
          brightness: brightness,
          child: _VoiceCompare(shaders: shaders),
        ),
      );
      await _hold(seconds: 1);
      _mark(line: "SESORI_REC_START: voice-$theme");
      await _hold(seconds: _VoiceCompare.loop + 2);
      _mark(line: "SESORI_REC_STOP: voice-$theme");
      await _hold(seconds: 2);
    }
  }, timeout: const Timeout(Duration(minutes: 10)));
}

void _mark({required String line}) {
  // ignore: avoid_print, the wrapper script reads these markers
  print(line);
}

Future<void> _hold({required double seconds}) => Future<void>.delayed(Duration(milliseconds: (seconds * 1000).round()));

/// A fresh app per scene, so a sheet left open never carries into the next one.
Widget _app({required Brightness brightness, required Widget child}) => MaterialApp(
  key: UniqueKey(),
  // A phone-shaped layout: the simulator's foldable reports a side inset for
  // its camera cutout, which no regular iPhone has.
  builder: (context, child) => MediaQuery.removePadding(
    context: context,
    removeLeft: true,
    removeRight: true,
    child: child ?? const SizedBox.shrink(),
  ),
  debugShowCheckedModeBanner: false,
  theme: buildPregoThemeData(brightness: brightness),
  localizationsDelegates: AppLocalizations.localizationsDelegates,
  supportedLocales: AppLocalizations.supportedLocales,
  home: child,
);

/// Every harness the bridge lists, in the bridge's own order.
List<SesoriEligibleHarness> _harnesses({required _Scene scene}) => [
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
    SesoriEligibleHarness(
      pluginId: id,
      name: name,
      available: scene.readyIds.contains(id),
      unavailableReason: scene.readyIds.contains(id)
          ? null
          : scene.signedOutIds.contains(id)
          ? SesoriHarnessUnavailableReason.signInRequired
          : SesoriHarnessUnavailableReason.notInstalled,
    ),
];

/// The phone's first run as the home shows it: Halo's field with the ring's
/// light, and the real first-run view on top.
class const _FirstRun({required final _Scene scene}) extends StatelessWidget {
  @override
  Widget build(BuildContext context) => Scaffold(
    body: LayoutBuilder(
      builder: (context, constraints) {
        final centre = MediaQuery.paddingOf(context).top + SesoriFirstRunView.presenceCentreTop;
        return Stack(
          children: [
            Positioned.fill(
              child: PregoHaloField(
                arrived: false,
                settled: false,
                presenceAt: Alignment(0, 2 * centre / constraints.maxHeight - 1),
              ),
            ),
            // Only the top inset: the device's camera cutout is not part of the layout.
            SafeArea(
              bottom: false,
              left: false,
              right: false,
              child: SesoriFirstRunView(
                harnesses: _harnesses(scene: scene),
                setup: const SesoriFirstRunSetup.idle(),
                computerName: "Studio Mac",
                otherTools: SesoriOtherToolsPresentation.sheet,
                onUse: ({required pluginId}) {},
                onOpenHarness: ({required pluginId}) {},
                onOpenHarnessSettings: () {},
                onOpenSettings: () {},
              ),
            ),
          ],
        );
      },
    ),
  );
}

/// The ring speaking three lines, round 4's motion above the proposal, from
/// one clock so the two stay in step.
class const _VoiceCompare({required final ProtoShaders shaders}) extends StatefulWidget {
  static const loop = 8.0;

  @override
  State<_VoiceCompare> createState() => _VoiceCompareState();
}

class _VoiceCompareState() extends State<_VoiceCompare> with SingleTickerProviderStateMixin {
  static const _lines = [
    ("Hi, I'm Sesori.", 0.6),
    ("Claude Code and Codex are ready on Studio Mac. I see three projects: api-server, web and mobile-app.", 1.8),
    ("web has unfinished changes from yesterday. Want a quick recap of where you left off?", 4.9),
  ];
  static const _wordsPerSecond = 7.0;

  late final ui.FragmentShader _now = widget.shaders.presence.fragmentShader();
  late final ui.FragmentShader _calm = widget.shaders.presence.fragmentShader();
  late final _ticker = createTicker(
    (elapsed) => setState(() => _t = (elapsed.inMilliseconds / 1000) % _VoiceCompare.loop),
  );
  double _t = 0;

  @override
  void initState() {
    super.initState();
    _ticker.start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _now.dispose();
    _calm.dispose();
    super.dispose();
  }

  double _voice({required bool calm}) {
    var v = 0.0;
    for (final (text, at) in _lines) {
      v = math.max(
        v,
        calm
            ? calmVoice(text: text, t: _t, start: at, wordsPerSecond: _wordsPerSecond)
            : voice(text: text, t: _t, start: at, wordsPerSecond: _wordsPerSecond),
      );
    }
    return 0.7 * v;
  }

  @override
  Widget build(BuildContext context) {
    final prego = context.prego;
    final light = Theme.of(context).brightness == Brightness.light;
    final current = _lines.lastWhere((line) => _t >= line.$2, orElse: () => _lines.first);
    final text = streamed(text: current.$1, t: _t, start: current.$2, wordsPerSecond: _wordsPerSecond);
    Widget half({required String label, required ui.FragmentShader shader, required bool calm}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            textAlign: TextAlign.center,
            style: prego.textTheme.textXs.medium.copyWith(color: prego.colors.textTertiary),
          ),
          const SizedBox(height: 8),
          SizedBox.square(
            dimension: 150,
            child: OverflowBox(
              minWidth: 0,
              minHeight: 0,
              maxWidth: 320,
              maxHeight: 320,
              child: Presence(
                shader: shader,
                style: PresenceStyle.ring,
                light: light,
                t: _t,
                diameter: 80,
                signals: PresenceSignals(
                  ignite: prog(_t, 0, 0.6),
                  voice: _voice(calm: calm),
                  calm: calm ? 1 : 0,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 28),
              child: Text(
                text,
                textAlign: TextAlign.center,
                style: prego.textTheme.textSm.regular.copyWith(color: prego.colors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
    return Scaffold(
      body: SafeArea(
        left: false,
        right: false,
        child: Column(
          children: [
            half(label: "NOW", shader: _now, calm: false),
            half(label: "PROPOSED", shader: _calm, calm: true),
          ],
        ),
      ),
    );
  }
}
