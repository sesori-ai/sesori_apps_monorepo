import "package:flutter/services.dart" show SystemChannels;
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/model_effort/model_effort_chip.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/model_effort/model_level_strip.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/model_effort/orbit_geometry.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/model_effort/orbits_picker.dart";
import "package:sesori_dart_core/sesori_dart_core.dart" show EffortLevel, FastModeControl, ModelOrbits, OrbitRing;
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

import "orbits_fixture.dart";

const _screen = Size(393, 700);

typedef _Pick = ({String providerID, String modelID, SessionVariant? variant});

ProviderModel _model(OrbitRing ring, {String? family}) => ProviderModel(
  id: ring.modelID,
  providerID: ring.providerID,
  name: ring.name,
  variants: [for (final level in ring.levels) level.variant.id],
  defaultVariant: null,
  family: family,
  fastMode: ring.fastMode,
  releaseDate: null,
);

final _providers = [
  ProviderInfo(
    id: "anthropic",
    name: "Anthropic",
    models: {
      fable.modelID: _model(fable),
      opus.modelID: _model(opus, family: "Opus"),
      // An older Opus, which the model list folds into its family by default.
      "opus-4-1": _model(opus, family: "Opus").copyWith(id: "opus-4-1", name: "Opus 4.1"),
      sonnet.modelID: _model(sonnet),
      haiku.modelID: _model(haiku),
    },
    defaultModelID: "opus",
  ),
];

Future<List<_Pick>> _pump(
  WidgetTester tester, {
  required ModelOrbits? orbits,
  PregoInteractionMode mode = PregoInteractionMode.touch,
  bool readOnly = false,
  FastModeControl fastModeControl = FastModeControl.off,
  Size screen = _screen,
  bool settle = true,
  double textScale = 1,
  List<AgentInfo> agents = const [],
  List<Widget> trailing = const [],
}) async {
  tester.view
    ..physicalSize = screen
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final picks = <_Pick>[];
  await tester.pumpWidget(
    PregoInteractionScope(
      mode: mode,
      child: MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
                  child: AgentModelButtons(
                    surfaceStyle: PregoComposerSurfaceStyle.subtle,
                    agents: agents,
                    selectedAgent: agents.firstOrNull?.name,
                    onAgentSelected: (_) {},
                    providers: _providers,
                    selectedAgentModel: const AgentModel(providerID: "anthropic", modelID: "opus", variant: "high"),
                    onModelSelected: ({required providerID, required modelID, required variant}) {
                      picks.add((providerID: providerID, modelID: modelID, variant: variant));
                      return null;
                    },
                    modelOrbits: orbits,
                    fastModeControl: fastModeControl,
                    decideFastModeToggle: () => null,
                    onFastModeChanged: (_) {},
                    compact: mode == PregoInteractionMode.pointer,
                    readOnly: readOnly,
                    trailing: trailing,
                    transientTrailing: null,
                    account: null,
                  ),
                ),
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    ),
  );
  if (settle) await tester.pumpAndSettle();
  return picks;
}

/// Records each haptic the app plays, by its `HapticFeedbackType`.
List<String> _recordHaptics(WidgetTester tester) {
  final haptics = <String>[];
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    if (call.method == "HapticFeedback.vibrate") haptics.add("${call.arguments}");
    return null;
  });
  addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
  return haptics;
}

const _openHaptic = "HapticFeedbackType.lightImpact";

/// The composer's tune control, which the options menu and the orbits open from.
final _tune = find.byIcon(TablerRegular.adjustments_horizontal);

/// Opens the orbits through the options menu's Model row.
Future<void> _openOrbits(WidgetTester tester) async {
  await tester.tap(_tune);
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(AgentModelButtons.modelRowKey));
  await tester.pumpAndSettle();
}

/// The geometry the picker lays out over the whole screen from the tune
/// control.
OrbitGeometry _geometry(WidgetTester tester, {required ModelOrbits orbits}) {
  final tune = tester.getRect(find.bySemanticsLabel("Model"));
  return OrbitGeometry(
    orbits: orbits,
    origin: Offset(tune.left + tune.height / 2, tune.center.dy),
    size: _screen,
    fastToggleRect: null,
    accountRect: null,
    // Only dots are located through this geometry.
    nameLengths: [for (final _ in orbits.rings) 0],
    wordLengths: [for (final _ in orbits.levels) 23],
  );
}

void main() {
  final orbits = claudeOrbits(totalModels: 6, current: opus, currentLevel: EffortLevel.high);
  final chip = find.byType(ModelEffortChip);
  final picker = find.byType(OrbitsPicker);

  group("from the options menu", () {
    testWidgets("an orbit catalog on touch opens the orbits from the Model row, and a tap picks", (tester) async {
      final picks = await _pump(tester, orbits: orbits);
      final geometry = _geometry(tester, orbits: orbits);

      await _openOrbits(tester);
      expect(picker, findsOneWidget);

      await tester.tapAt(geometry.dotCenter(ringIndex: 2, levelIndex: 0));
      await tester.pumpAndSettle();

      expect(picks, [(providerID: "anthropic", modelID: "sonnet", variant: const SessionVariant(id: "low"))]);
      expect(picker, findsNothing);
    });

    testWidgets("the orbits answer with one haptic as they open", (tester) async {
      await _pump(tester, orbits: orbits);
      final haptics = _recordHaptics(tester);

      await _openOrbits(tester);

      expect(picker, findsOneWidget);
      expect(haptics, [_openHaptic]);
    });

    testWidgets("a press on the open orbits slides to a level and picks on release", (tester) async {
      final picks = await _pump(tester, orbits: orbits);
      final geometry = _geometry(tester, orbits: orbits);
      await _openOrbits(tester);

      final gesture = await tester.startGesture(geometry.dotCenter(ringIndex: 2, levelIndex: 1));
      await tester.pump();
      await gesture.moveTo(geometry.dotCenter(ringIndex: 0, levelIndex: 3));
      await tester.pump();
      expect(picks, isEmpty);
      await gesture.up();
      await tester.pumpAndSettle();

      expect(picks, [(providerID: "anthropic", modelID: "fable", variant: const SessionVariant(id: "xhigh"))]);
      expect(picker, findsNothing);
    });

    testWidgets("under a pointer the Model row opens the model list, never the orbits", (tester) async {
      await _pump(tester, orbits: orbits, mode: PregoInteractionMode.pointer);

      await _openOrbits(tester);

      expect(picker, findsNothing);
      expect(find.byType(ModelPicker), findsOneWidget);
    });

    testWidgets("All models closes the orbits and opens the model list", (tester) async {
      await _pump(tester, orbits: orbits);
      final geometry = _geometry(tester, orbits: orbits);

      await _openOrbits(tester);
      await tester.tapAt(geometry.allModelsCenter);
      await tester.pumpAndSettle();

      expect(picker, findsNothing);
      expect(find.byType(ModelPicker), findsOneWidget);
      // Every model, not one per family.
      expect(find.descendant(of: find.byType(ModelPicker), matching: find.text("Opus 4.1")), findsOneWidget);
    });

    testWidgets("All models sets the effort too: a level commits model and level and closes", (tester) async {
      final picks = await _pump(tester, orbits: orbits);
      final geometry = _geometry(tester, orbits: orbits);
      await _openOrbits(tester);
      await tester.tapAt(geometry.allModelsCenter);
      await tester.pumpAndSettle();

      final strip = find.byType(ModelLevelStrip);
      expect(strip, findsOneWidget);
      await tester.tap(find.descendant(of: strip, matching: find.text("Low")));
      await tester.pumpAndSettle();

      expect(picks, [(providerID: "anthropic", modelID: "opus", variant: const SessionVariant(id: "low"))]);
      expect(find.byType(ModelPicker), findsNothing);
    });

    testWidgets("a catalog without orbits lists one model per family until a search", (tester) async {
      await _pump(tester, orbits: null);

      await _openOrbits(tester);

      expect(picker, findsNothing);
      expect(find.byType(ModelPicker), findsOneWidget);
      expect(find.descendant(of: find.byType(ModelPicker), matching: find.text("Opus 4.1")), findsNothing);
    });

    testWidgets("an orbit catalog keeps the fast-mode pill in the strip", (tester) async {
      await _pump(tester, orbits: orbits, fastModeControl: FastModeControl.on);

      expect(find.bySemanticsLabel("Fast mode"), findsOneWidget);
      expect(chip, findsNothing);
    });
  });

  group("the chip", () {
    Future<void> pumpChip(
      WidgetTester tester, {
      required String name,
      required EffortLevel? level,
      bool fast = false,
      bool showsCaret = true,
      double maxWidth = 393,
      double textScale = 1,
    }) => tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(extensions: [PregoDesignSystem.light]),
        home: MediaQuery(
          data: MediaQueryData(size: const Size(393, 700), textScaler: TextScaler.linear(textScale)),
          child: Align(
            alignment: Alignment.centerLeft,
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: maxWidth),
              child: ModelEffortChip(
                name: name,
                level: level?.wireId,
                fast: fast,
                showsCaret: showsCaret,
                surfaceStyle: PregoComposerSurfaceStyle.subtle,
              ),
            ),
          ),
        ),
      ),
    );

    testWidgets("keeps its height at normal text and holds its whole line at the largest", (tester) async {
      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high);
      expect(tester.getSize(chip).height, 36);

      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high, textScale: 3.12);
      await tester.pumpAndSettle();
      final line = const TextScaler.linear(3.12).lineHeightOf(style: PregoDesignSystem.light.textTheme.textXs.medium);
      expect(tester.getSize(chip).height, line + 2);
      expect(tester.getSize(find.text(" · High")).height, line);
    });

    testWidgets("reads the model and level, with a bolt only while fast", (tester) async {
      final bolt = find.descendant(of: chip, matching: find.byIcon(TablerRegular.bolt));
      final caret = find.descendant(of: chip, matching: find.byIcon(TablerRegular.selector));
      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high);

      expect(find.descendant(of: chip, matching: find.text("Opus 5.5")), findsOneWidget);
      expect(find.descendant(of: chip, matching: find.text(" · High")), findsOneWidget);
      expect(bolt, findsNothing);
      expect(caret, findsOneWidget);

      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high, fast: true);
      expect(bolt, findsOneWidget);

      await pumpChip(tester, name: "Haiku 4.5", level: null);
      await tester.pumpAndSettle();
      expect(find.descendant(of: chip, matching: find.text("Haiku 4.5")), findsOneWidget);
      expect(find.descendant(of: chip, matching: find.textContaining("·")), findsNothing);

      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.off);
      await tester.pumpAndSettle();
      expect(find.descendant(of: chip, matching: find.text(" · Off")), findsOneWidget);
    });

    testWidgets("hides its caret in place", (tester) async {
      double caretOpacity() =>
          tester.widget<AnimatedOpacity>(find.descendant(of: chip, matching: find.byType(AnimatedOpacity))).opacity;
      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high);
      expect(caretOpacity(), 1);

      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high, showsCaret: false);
      await tester.pumpAndSettle();
      expect(caretOpacity(), 0);
    });

    testWidgets("the largest reader text cuts both texts without overflowing", (tester) async {
      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.medium, fast: true, maxWidth: 180, textScale: 3);

      expect(tester.takeException(), isNull);
      final name = tester.getRect(find.descendant(of: chip, matching: find.text("Opus 5.5")));
      final level = tester.getRect(find.descendant(of: chip, matching: find.text(" · Medium")));
      // Both keep a share of the pill.
      expect(name.width, greaterThan(0));
      expect(level.width, greaterThan(0));
      expect(level.left, greaterThanOrEqualTo(name.right));
      expect(tester.getRect(chip).right, lessThanOrEqualTo(180));
    });

    testWidgets("a cut label stays inside the chip while a change cross-fades", (tester) async {
      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.medium, maxWidth: 150);
      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.low, maxWidth: 150);
      await tester.pump(const Duration(milliseconds: 110));

      final caret = tester.getRect(find.descendant(of: chip, matching: find.byIcon(TablerRegular.selector)));
      final labels = find.descendant(of: chip, matching: find.byWidgetPredicate((widget) => widget is Text));
      // The outgoing and the incoming face are both on screen.
      expect(labels, findsNWidgets(4));
      for (final label in labels.evaluate()) {
        final rect = tester.getRect(find.byWidget(label.widget));
        expect(rect.left, greaterThanOrEqualTo(tester.getRect(chip).left));
        expect(rect.right, lessThanOrEqualTo(caret.left));
      }
    });

    testWidgets("larger reader text grows the chip, at the pills' height", (tester) async {
      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high);
      final standard = tester.getSize(chip).width;

      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high, textScale: 1.3);
      await tester.pumpAndSettle();

      expect(tester.getSize(chip).width, greaterThan(standard));
      expect(tester.getSize(chip).height, 36);
    });

    testWidgets("a new model eases the pill to its width rather than snapping", (tester) async {
      await pumpChip(tester, name: "Opus 5.5", level: EffortLevel.high);
      final before = tester.getSize(chip).width;

      await pumpChip(tester, name: "Sonnet 5", level: EffortLevel.medium);
      await tester.pump(const Duration(milliseconds: 110));
      final midway = tester.getSize(chip).width;
      await tester.pumpAndSettle();
      final after = tester.getSize(chip).width;

      expect(after, greaterThan(before));
      expect(midway, inExclusiveRange(before, after));
    });
  });
}
