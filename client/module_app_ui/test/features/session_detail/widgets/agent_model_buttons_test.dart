import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/model_effort/model_effort_chip.dart";
import "package:sesori_app_ui/src/features/session_detail/widgets/model_effort/model_level_strip.dart";
import "package:sesori_dart_core/sesori_dart_core.dart"
    show
        FastModeControl,
        FastModeToggleApply,
        FastModeToggleConfirmCacheReset,
        FastModeToggleDecision,
        FastModeToggleUnavailable;
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

/// The agents a real project reports — a handful, each with a description long
/// enough to run past the row and ellipsize.
final _agents = [
  _agent(name: "build", description: "The default agent. Executes tools and edits files."),
  _agent(name: "plan", description: "Plan mode. Disallows all edit tools."),
  _agent(name: "aristotle-plan-review", description: "Reviews architecture-bearing development plans."),
  _agent(name: "aristotle-impl-review", description: "Reviews architecture-bearing production changes."),
];

AgentInfo _agent({required String name, required String description}) =>
    AgentInfo(name: name, description: description, model: null, mode: AgentMode.all);

Finder _menuItem(String label) => find.descendant(
  of: find.byType(PregoSingleChildScrollView),
  matching: find.widgetWithText(InkWell, label),
);

/// The composer's tune control.
final _tune = find.byIcon(TablerRegular.adjustments_horizontal);

final _modelRow = find.byKey(AgentModelButtons.modelRowKey);
final _modeRow = find.byKey(AgentModelButtons.modeRowKey);

Future<void> _openOptions(WidgetTester tester) async {
  await tester.tap(_tune);
  await tester.pumpAndSettle();
}

/// Opens the model list through the options menu's Model row.
Future<void> _openModelList(WidgetTester tester) async {
  await _openOptions(tester);
  await tester.tap(_modelRow);
  await tester.pumpAndSettle();
}

/// Opens the agent list through the options menu's Mode row.
Future<void> _openModes(WidgetTester tester) async {
  await _openOptions(tester);
  await tester.tap(_modeRow);
  await tester.pumpAndSettle();
}

Widget _buildApp({
  required List<AgentInfo> agents,
  required void Function(String) onAgentSelected,
  required bool readOnly,
  required bool compact,
  FastModeControl fastModeControl = FastModeControl.hidden,
}) {
  return MaterialApp(
    theme: ThemeData(extensions: [PregoDesignSystem.light]),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      // Bottom-aligned, like the composer the pickers actually live in.
      body: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AgentModelButtons(
            readOnly: readOnly,
            surfaceStyle: PregoComposerSurfaceStyle.subtle,
            agents: agents,
            selectedAgent: "aristotle-impl-review",
            onAgentSelected: onAgentSelected,
            providers: const [],
            selectedAgentModel: null,
            onModelSelected: ({required providerID, required modelID, required variant}) => null,
            modelOrbits: null,
            fastModeControl: fastModeControl,
            decideFastModeToggle: () => null,
            onFastModeChanged: (_) {},
            compact: compact,
            trailing: const [],
            transientTrailing: null,
            account: null,
          ),
        ],
      ),
    ),
  );
}

ProviderModel _providerModel({required String id, required String name, required List<String> variants}) =>
    ProviderModel(
      id: id,
      providerID: "example",
      name: name,
      // Strongest first, as every plugin catalog lists them.
      variants: variants,
      defaultVariant: null,
      family: null,
      fastMode: null,
      releaseDate: null,
    );

/// A catalog the orbits picker cannot draw: Oh My Pi's `auto` is off the
/// shared ladder, and one model has no effort at all.
final _effortProviders = [
  ProviderInfo(
    id: "example",
    name: "Example",
    models: {
      "alpha": _providerModel(
        id: "alpha",
        name: "Alpha",
        variants: const ["max", "xhigh", "high", "medium", "low", "minimal"],
      ),
      "beta": _providerModel(id: "beta", name: "Beta", variants: const []),
      "gamma": _providerModel(
        id: "gamma",
        name: "Gamma",
        variants: const ["xhigh", "high", "medium", "low", "minimal", "off", "auto"],
      ),
    },
    defaultModelID: "alpha",
  ),
];

typedef _Pick = ({String modelID, String? variant});

/// The composer over [_effortProviders], applying each pick as the cubits do:
/// the picked level, else the previous one when the model offers it, else the
/// model's first level.
class const _EffortHarness({
  required final AgentModel initial,
  required final List<_Pick> picks,
  required final bool compact,
}) extends StatefulWidget {
  @override
  State<_EffortHarness> createState() => _EffortHarnessState();
}

class _EffortHarnessState() extends State<_EffortHarness> {
  late AgentModel _selected = widget.initial;

  AgentModel? _select({required String providerID, required String modelID, required SessionVariant? variant}) {
    widget.picks.add((modelID: modelID, variant: variant?.id));
    final offered = _effortProviders.single.models[modelID]?.variants ?? const <String>[];
    final level = [variant?.id, _selected.variant].firstWhere(offered.contains, orElse: () => offered.firstOrNull);
    final applied = AgentModel(providerID: providerID, modelID: modelID, variant: level);
    setState(() => _selected = applied);
    return applied;
  }

  @override
  Widget build(BuildContext context) => AgentModelButtons(
    readOnly: false,
    surfaceStyle: PregoComposerSurfaceStyle.subtle,
    agents: const [],
    selectedAgent: null,
    onAgentSelected: (_) {},
    providers: _effortProviders,
    selectedAgentModel: _selected,
    onModelSelected: _select,
    modelOrbits: null,
    fastModeControl: FastModeControl.hidden,
    decideFastModeToggle: () => null,
    onFastModeChanged: (_) {},
    compact: widget.compact,
    trailing: const [],
    transientTrailing: null,
    account: null,
  );
}

Future<List<_Pick>> _pumpEffort(
  WidgetTester tester, {
  required AgentModel initial,
  PregoInteractionMode mode = PregoInteractionMode.touch,
}) async {
  tester.view
    ..physicalSize = const Size(393, 852)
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
              _EffortHarness(initial: initial, picks: picks, compact: mode == PregoInteractionMode.pointer),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    ),
  );
  return picks;
}

Finder _strip() => find.byType(ModelLevelStrip);

/// The level segments left to right.
List<String> _stripLevels(WidgetTester tester) {
  final words = find.descendant(of: _strip(), matching: find.byType(Text)).evaluate().toList()
    ..sort(
      (a, b) => tester.getCenter(find.byWidget(a.widget)).dx.compareTo(tester.getCenter(find.byWidget(b.widget)).dx),
    );
  return [
    for (final word in words)
      if (word.widget case Text(:final data?)) data,
  ];
}

/// The list row showing [name].
Finder _row(String name) => find
    .ancestor(
      of: find.descendant(of: find.byType(ModelPicker), matching: find.text(name)),
      matching: find.byType(InkWell),
    )
    .first;

Widget _buildFastModeApp({
  required PregoDesignSystem designSystem,
  required FastModeControl control,
  required FastModeToggleDecision decision,
  required ValueChanged<bool> onFastModeChanged,
  bool readOnly = false,
}) {
  return MaterialApp(
    theme: ThemeData(extensions: [designSystem]),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(
      body: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          AgentModelButtons(
            readOnly: readOnly,
            surfaceStyle: PregoComposerSurfaceStyle.subtle,
            agents: const [],
            selectedAgent: null,
            onAgentSelected: (_) {},
            providers: const [],
            selectedAgentModel: const AgentModel(providerID: "anthropic", modelID: "opus", variant: "high"),
            onModelSelected: ({required providerID, required modelID, required variant}) => null,
            modelOrbits: null,
            fastModeControl: control,
            decideFastModeToggle: () => decision,
            onFastModeChanged: onFastModeChanged,
            compact: false,
            trailing: const [],
            transientTrailing: null,
            account: null,
          ),
        ],
      ),
    ),
  );
}

void main() {
  testWidgets("each pill has its own halo, so the row's gaps stay open", (tester) async {
    await tester.pumpWidget(
      _buildApp(
        agents: _agents,
        onAgentSelected: (_) {},
        readOnly: false,
        compact: false,
        fastModeControl: FastModeControl.off,
      ),
    );

    final halos = find.byType(PregoPageHalo);
    expect(halos, findsNWidgets(2));
    final haloWidths = [for (final halo in halos.evaluate()) tester.getSize(find.byWidget(halo.widget)).width];
    expect(haloWidths.reduce((a, b) => a + b), lessThan(tester.getSize(find.byType(AgentModelButtons)).width));
  });

  group("Fast mode pill", () {
    Finder pill() => find.bySemanticsLabel("Fast mode");

    testWidgets("is hidden when the model has no fast mode", (tester) async {
      await tester.pumpWidget(
        _buildFastModeApp(
          designSystem: PregoDesignSystem.light,
          control: FastModeControl.hidden,
          decision: const FastModeToggleApply(fastMode: true),
          onFastModeChanged: (_) {},
        ),
      );

      expect(find.byIcon(TablerRegular.bolt), findsNothing);
      expect(find.byIcon(TablerRegular.bolt_off), findsNothing);
    });

    for (final (mode, side) in [(PregoInteractionMode.pointer, 28.0), (PregoInteractionMode.touch, 36.0)]) {
      testWidgets("is a $side point square under ${mode.name}, like the tune control", (tester) async {
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: mode,
            child: _buildFastModeApp(
              designSystem: PregoDesignSystem.light,
              control: FastModeControl.off,
              decision: const FastModeToggleApply(fastMode: true),
              onFastModeChanged: (_) {},
            ),
          ),
        );

        expect(tester.getSize(pill()), Size.square(side));
        expect(tester.getSize(find.bySemanticsLabel("Model")), Size.square(side));
      });
    }

    for (final (name, designSystem, expected) in [
      ("dark", PregoDesignSystem.dark, const Color(0xFFFEC84B)),
      ("light", PregoDesignSystem.light, const Color(0xFFF79009)),
    ]) {
      testWidgets("is tinted yellow while on in $name theme and applies a cold switch directly", (tester) async {
        final changes = <bool>[];
        await tester.pumpWidget(
          _buildFastModeApp(
            designSystem: designSystem,
            control: FastModeControl.on,
            decision: const FastModeToggleApply(fastMode: false),
            onFastModeChanged: changes.add,
          ),
        );

        final icon = tester.widget<Icon>(find.byIcon(TablerRegular.bolt));
        expect(icon.color, expected);
        expect(tester.getSemantics(pill()), isSemantics(isButton: true, isToggled: true));

        await tester.tap(pill());
        await tester.pumpAndSettle();
        expect(changes, [false]);
      });
    }

    testWidgets("is dimmed when unavailable and a tap explains why", (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        _buildFastModeApp(
          designSystem: PregoDesignSystem.light,
          control: FastModeControl.unavailable,
          decision: const FastModeToggleUnavailable(reason: FastModeUnavailableReason.notOnPlan),
          onFastModeChanged: changes.add,
        ),
      );
      final context = tester.element(find.byType(AgentModelButtons));
      final loc = context.loc;

      expect(tester.widget<Icon>(find.byIcon(TablerRegular.bolt_off)).color, context.prego.colors.fgDisabled);

      await tester.tap(pill());
      await tester.pump();
      expect(find.text(loc.sessionDetailFastModeUnavailableTitle), findsOneWidget);
      expect(find.text(loc.sessionDetailFastModeUnavailableNotOnPlan), findsOneWidget);
      expect(changes, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 4));
    });

    testWidgets("while launch is locked a tap explains once and leaves the speed", (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        _buildFastModeApp(
          designSystem: PregoDesignSystem.light,
          control: FastModeControl.on,
          decision: const FastModeToggleApply(fastMode: false),
          onFastModeChanged: changes.add,
          readOnly: true,
        ),
      );
      final loc = tester.element(find.byType(AgentModelButtons)).loc;

      await tester.tap(pill());
      await tester.pump();
      expect(find.text(loc.sessionDetailOptionsLocked), findsOneWidget);
      expect(changes, isEmpty);
      await tester.pumpAndSettle(const Duration(seconds: 4));
    });

    testWidgets("asks before dropping a warm prompt cache", (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        _buildFastModeApp(
          designSystem: PregoDesignSystem.light,
          control: FastModeControl.off,
          decision: const FastModeToggleConfirmCacheReset(fastMode: true),
          onFastModeChanged: changes.add,
        ),
      );
      final loc = tester.element(find.byType(AgentModelButtons)).loc;

      await tester.tap(pill());
      await tester.pumpAndSettle();
      expect(find.text(loc.sessionDetailFastModeConfirmTitle), findsOneWidget);
      expect(find.text(loc.sessionDetailFastModeConfirmEnableBody), findsOneWidget);
      expect(changes, isEmpty);
    });

    for (final (answer, respond, expected) in [
      ("confirmed", (WidgetTester tester) => tester.tap(find.byKey(const Key("fast_mode_confirm"))), [true]),
      ("cancelled", (WidgetTester tester) => tester.tap(find.byKey(const Key("fast_mode_cancel"))), <bool>[]),
      ("dismissed", (WidgetTester tester) => tester.tapAt(const Offset(10, 10)), <bool>[]),
    ]) {
      testWidgets("a cache-reset prompt that is $answer switches only on confirm", (tester) async {
        final changes = <bool>[];
        await tester.pumpWidget(
          _buildFastModeApp(
            designSystem: PregoDesignSystem.light,
            control: FastModeControl.off,
            decision: const FastModeToggleConfirmCacheReset(fastMode: true),
            onFastModeChanged: changes.add,
          ),
        );
        await tester.tap(pill());
        await tester.pumpAndSettle();

        await respond(tester);
        await tester.pumpAndSettle();

        expect(find.byKey(const Key("fast_mode_confirm")), findsNothing);
        expect(changes, expected);
      });
    }
  });

  group("Options menu", () {
    for (final mode in PregoInteractionMode.values) {
      testWidgets("the tune control stands in for the model and agent pills under ${mode.name}", (tester) async {
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: mode,
            child: _buildApp(
              agents: _agents,
              onAgentSelected: (_) {},
              readOnly: false,
              compact: mode == PregoInteractionMode.pointer,
            ),
          ),
        );

        expect(_tune, findsOneWidget);
        expect(find.bySemanticsLabel("Model and mode"), findsOneWidget);
        expect(find.byType(ModelEffortChip), findsNothing);
        expect(find.byType(PregoPickerButton), findsNothing);
        expect(find.text("aristotle-impl-review"), findsNothing);
      });
    }

    testWidgets("Sesori chat shows no Mode row", (tester) async {
      // The session's cubit offers no agents in Sesori's own chat.
      await tester.pumpWidget(_buildApp(agents: const [], onAgentSelected: (_) {}, readOnly: false, compact: false));
      expect(find.bySemanticsLabel("Model"), findsOneWidget);

      await _openOptions(tester);

      expect(_modelRow, findsOneWidget);
      expect(_modeRow, findsNothing);
    });

    testWidgets("one agent shows no Mode row", (tester) async {
      await tester.pumpWidget(
        _buildApp(
          agents: [_agent(name: "aristotle-impl-review", description: "Reviews")],
          onAgentSelected: (_) {},
          readOnly: false,
          compact: false,
        ),
      );

      await _openOptions(tester);

      expect(_modelRow, findsOneWidget);
      expect(_modeRow, findsNothing);
    });

    testWidgets("more than one agent shows a Mode row reading the selected agent", (tester) async {
      await tester.pumpWidget(_buildApp(agents: _agents, onAgentSelected: (_) {}, readOnly: false, compact: false));

      await _openOptions(tester);

      expect(_modelRow, findsOneWidget);
      expect(find.descendant(of: _modeRow, matching: find.text("Mode")), findsOneWidget);
      expect(find.descendant(of: _modeRow, matching: find.text("aristotle-impl-review")), findsOneWidget);
    });

    testWidgets("the Model row reads the model and its level", (tester) async {
      await _pumpEffort(
        tester,
        initial: const AgentModel(providerID: "example", modelID: "alpha", variant: "high"),
      );
      await _openOptions(tester);

      expect(find.descendant(of: _modelRow, matching: find.text("Alpha · High")), findsOneWidget);
    });

    testWidgets("the Model row reads only the name of a model without effort", (tester) async {
      await _pumpEffort(
        tester,
        initial: const AgentModel(providerID: "example", modelID: "beta", variant: null),
      );
      await _openOptions(tester);

      expect(find.descendant(of: _modelRow, matching: find.text("Beta")), findsOneWidget);
    });

    testWidgets("read-only says why instead of opening the menu", (tester) async {
      await tester.pumpWidget(_buildApp(agents: _agents, onAgentSelected: (_) {}, readOnly: true, compact: false));
      final loc = tester.element(find.byType(AgentModelButtons)).loc;

      await tester.tap(_tune);
      await tester.pump();

      expect(find.text(loc.sessionDetailOptionsLocked), findsOneWidget);
      expect(_modelRow, findsNothing);
      await tester.pumpAndSettle(const Duration(seconds: 4));
    });

    testWidgets("on touch a tap off a pill's edge still lands within its 44 pt target", (tester) async {
      final changes = <bool>[];
      await tester.pumpWidget(
        PregoInteractionScope(
          mode: PregoInteractionMode.touch,
          child: _buildFastModeApp(
            designSystem: PregoDesignSystem.light,
            control: FastModeControl.off,
            decision: const FastModeToggleApply(fastMode: true),
            onFastModeChanged: changes.add,
          ),
        ),
      );
      final tune = tester.getRect(find.bySemanticsLabel("Model"));
      final fast = tester.getRect(find.bySemanticsLabel("Fast mode"));
      expect(tune.height, 36);

      // 20 pt above each centre: outside the 36 pt pill, inside its target.
      await tester.tapAt(fast.center - const Offset(0, 20));
      await tester.pumpAndSettle();
      expect(changes, [true]);

      await tester.tapAt(tune.center - const Offset(0, 20));
      await tester.pumpAndSettle();
      expect(_modelRow, findsOneWidget);
    });

    for (final (width, chips, compact) in [(320.0, 2, false), (390.0, 0, false), (240.0, 2, true)]) {
      final shell = compact ? "pointer" : "touch";
      testWidgets("a $shell strip at $width points with $chips status chips fits", (tester) async {
        tester.view.physicalSize = Size(width, 800);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        Widget square(String label) => PregoComposerChip(
          key: ValueKey(label),
          icon: TablerRegular.clock,
          label: label,
          showLabel: false,
          isWarning: false,
          surfaceStyle: PregoComposerSurfaceStyle.subtle,
          onPressed: () {},
        );
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: compact ? PregoInteractionMode.pointer : PregoInteractionMode.touch,
            child: MaterialApp(
              theme: ThemeData(extensions: [PregoDesignSystem.light]),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Padding(
                  // The composer's own inset on a phone.
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: AgentModelButtons(
                    readOnly: false,
                    surfaceStyle: PregoComposerSurfaceStyle.subtle,
                    agents: [
                      _agent(name: "build", description: "Build"),
                      _agent(name: "plan", description: "Plan"),
                    ],
                    selectedAgent: "build",
                    onAgentSelected: (_) {},
                    providers: const [],
                    selectedAgentModel: const AgentModel(providerID: "example", modelID: "sonnet", variant: "high"),
                    onModelSelected: ({required providerID, required modelID, required variant}) => null,
                    modelOrbits: null,
                    fastModeControl: FastModeControl.off,
                    decideFastModeToggle: () => null,
                    onFastModeChanged: (_) {},
                    compact: compact,
                    trailing: [square("YOLO"), square("Auto-continue")].take(chips).toList(),
                    transientTrailing: null,
                    account: null,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(tester.takeException(), isNull);
        final row = tester.getRect(find.byType(AgentModelButtons));
        final tune = tester.getRect(find.bySemanticsLabel("Model and mode"));
        final fast = tester.getRect(find.bySemanticsLabel("Fast mode"));
        // The tune control leads, the fast-mode pill beside it. On touch each
        // sits centred in its 44 pt hit area.
        expect(tune.left, row.left + (compact ? 0 : 4));
        expect(fast.left, tune.right + 8);
        if (chips > 0) {
          final last = tester.getRect(find.byKey(const ValueKey("Auto-continue")));
          // On touch the status chips sit at the strip's end; under a pointer
          // they follow the pills.
          expect(last.right, compact ? lessThan(row.right) : row.right);
        }
      });
    }
  });

  group("Model and effort", () {
    const alpha = AgentModel(providerID: "example", modelID: "alpha", variant: "high");

    testWidgets("the selected row shows its levels weakest to strongest", (tester) async {
      await _pumpEffort(tester, initial: alpha);
      await _openModelList(tester);

      expect(_strip(), findsOneWidget);
      expect(find.descendant(of: _row("Alpha"), matching: _strip()), findsOneWidget);
      expect(_stripLevels(tester), ["Minimal", "Low", "Medium", "High", "Xhigh", "Max"]);
      final selected = find.descendant(of: _strip(), matching: find.bySemanticsLabel("High effort"));
      expect(tester.getSemantics(selected), isSemantics(isSelected: true));
    });

    testWidgets("another row takes the strip with a size animation and the list stays open", (tester) async {
      final picks = await _pumpEffort(tester, initial: alpha);
      await _openModelList(tester);
      final alphaOpen = tester.getSize(_row("Alpha")).height;
      final gammaClosed = tester.getSize(_row("Gamma")).height;

      await tester.tap(_row("Gamma"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 125));

      // Halfway, the old row is shrinking while the new one grows.
      expect(tester.getSize(_row("Alpha")).height, inExclusiveRange(gammaClosed, alphaOpen));
      expect(tester.getSize(_row("Gamma")).height, inExclusiveRange(gammaClosed, alphaOpen));

      await tester.pumpAndSettle();
      expect(picks, [(modelID: "gamma", variant: null)]);
      expect(find.byType(ModelPicker), findsOneWidget);
      expect(find.descendant(of: _row("Alpha"), matching: _strip()), findsNothing);
      expect(find.descendant(of: _row("Gamma"), matching: _strip()), findsOneWidget);
      // Every level the harness reports, `auto` in its catalog place, and the
      // level the switch kept.
      expect(_stripLevels(tester), ["Auto", "Off", "Minimal", "Low", "Medium", "High", "Xhigh"]);
      expect(
        tester.getSemantics(find.descendant(of: _strip(), matching: find.bySemanticsLabel("High effort"))),
        isSemantics(isSelected: true),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets("a model without effort says so in the strip's place", (tester) async {
      await _pumpEffort(tester, initial: alpha);
      await _openModelList(tester);
      final loc = tester.element(find.byType(ModelPicker)).loc;

      await tester.tap(_row("Beta"));
      await tester.pumpAndSettle();

      expect(_strip(), findsNothing);
      expect(find.descendant(of: _row("Beta"), matching: find.text(loc.modelPickerNoEffort)), findsOneWidget);
      expect(find.byType(ModelPicker), findsOneWidget);
    });

    for (final mode in PregoInteractionMode.values) {
      testWidgets("the list keeps its edges as the strip moves to a model without effort (${mode.name})", (
        tester,
      ) async {
        await _pumpEffort(tester, initial: alpha, mode: mode);
        await _openModelList(tester);
        await tester.tap(_row("Gamma"));
        await tester.pumpAndSettle();
        final withLevels = tester.getRect(find.byType(ModelPicker));
        final gammaOpen = tester.getSize(_row("Gamma")).height;

        await tester.tap(_row("Beta"));
        await tester.pump();
        // Through the swap, as the old row shrinks and the new one grows.
        for (var elapsed = 0; elapsed < 250; elapsed += 25) {
          await tester.pump(const Duration(milliseconds: 25));
          expect(tester.getRect(find.byType(ModelPicker)).top, moreOrLessEquals(withLevels.top), reason: "$elapsed ms");
        }
        await tester.pumpAndSettle();
        expect(_strip(), findsNothing);
        expect(tester.getRect(find.byType(ModelPicker)), withLevels);
        expect(tester.getSize(_row("Beta")).height, gammaOpen);
        // A collapsed row keeps the row's minimum height, its name centred.
        expect(tester.getSize(_row("Gamma")).height, mode == PregoInteractionMode.pointer ? 30 : 54);
        expect(
          tester.getCenter(find.descendant(of: _row("Gamma"), matching: find.text("Gamma"))).dy,
          moreOrLessEquals(tester.getCenter(_row("Gamma")).dy),
        );
      });
    }

    testWidgets("a level commits the model and level together and closes the list", (tester) async {
      final picks = await _pumpEffort(tester, initial: alpha);
      await _openModelList(tester);
      await tester.tap(_row("Gamma"));
      await tester.pumpAndSettle();

      await tester.tap(find.descendant(of: _strip(), matching: find.text("Auto")));
      await tester.pumpAndSettle();

      expect(picks.last, (modelID: "gamma", variant: "auto"));
      expect(find.byType(ModelPicker), findsNothing);
      await _openOptions(tester);
      expect(find.descendant(of: _modelRow, matching: find.text("Gamma · Auto")), findsOneWidget);
    });

    testWidgets("a tap on the selected row keeps its choice and closes the list", (tester) async {
      final picks = await _pumpEffort(tester, initial: alpha);
      await _openModelList(tester);

      await tester.tap(find.descendant(of: _row("Alpha"), matching: find.text("Alpha")));
      await tester.pumpAndSettle();

      expect(picks, isEmpty);
      expect(find.byType(ModelPicker), findsNothing);
    });

    testWidgets("under a pointer the Model row opens the same list", (tester) async {
      final picks = await _pumpEffort(tester, initial: alpha, mode: PregoInteractionMode.pointer);
      await _openModelList(tester);

      await tester.tap(find.descendant(of: _strip(), matching: find.text("Low")));
      await tester.pumpAndSettle();
      expect(picks, [(modelID: "alpha", variant: "low")]);
    });

    for (final mode in PregoInteractionMode.values) {
      testWidgets("read-only shows the model and level together under ${mode.name}", (tester) async {
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: mode,
            child: MaterialApp(
              theme: ThemeData(extensions: [PregoDesignSystem.light]),
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ReadOnlyAgentModelPills(
                  agents: const [],
                  agent: null,
                  providers: _effortProviders,
                  model: alpha,
                  compact: mode == PregoInteractionMode.pointer,
                ),
              ),
            ),
          ),
        );

        switch (mode) {
          case PregoInteractionMode.touch:
            expect(find.byType(ModelEffortChip), findsOneWidget);
            expect(find.text(" · High"), findsOneWidget);
          case PregoInteractionMode.pointer:
            expect(find.widgetWithText(PregoPickerButton, "Alpha · High"), findsOneWidget);
        }
        expect(find.byIcon(TablerRegular.gauge), findsNothing);
      });
    }
  });

  group("Mode", () {
    for (final mode in PregoInteractionMode.values) {
      testWidgets("the read-only agent pill leads with the robot under ${mode.name}", (tester) async {
        await tester.pumpWidget(
          PregoInteractionScope(
            mode: mode,
            child: MaterialApp(
              theme: ThemeData(extensions: [PregoDesignSystem.light]),
              home: Scaffold(
                body: ReadOnlyAgentModelPills(
                  agents: _agents,
                  agent: "aristotle-impl-review",
                  providers: const [],
                  model: null,
                  compact: true,
                ),
              ),
            ),
          ),
        );

        final pill = tester.widget<PregoPickerButton>(
          find.ancestor(of: find.text("aristotle-impl-review"), matching: find.byType(PregoPickerButton)),
        );
        expect(pill.leadingIcon, TablerRegular.robot);
      });
    }

    testWidgets("the Mode row lists every agent, with none clipped out of reach", (tester) async {
      await tester.pumpWidget(_buildApp(agents: _agents, onAgentSelected: (_) {}, readOnly: false, compact: false));

      await _openModes(tester);

      // Each agent is on screen, and the popup hides nothing below its fold —
      // the picker used to under-size itself around its subtitled rows, clipping
      // the last agent with no way to scroll to it.
      for (final agent in _agents) {
        expect(_menuItem(agent.name), findsOneWidget);
      }
      final popup = tester.state<ScrollableState>(find.byType(Scrollable)).position;
      expect(popup.maxScrollExtent, equals(0.0));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("selects the agent the tap landed on", (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(
        _buildApp(agents: _agents, onAgentSelected: selected.add, readOnly: false, compact: false),
      );

      await _openModes(tester);

      // Aimed at the lower edge of a row, where the popup's tap arithmetic used
      // to have drifted far enough to select the agent below it.
      final row = _menuItem("plan");
      await tester.tapAt(tester.getRect(row).bottomCenter - const Offset(0, 4));
      await tester.pumpAndSettle();

      expect(selected, equals(["plan"]));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

    testWidgets("scrolls when a project brings more agents than fit", (tester) async {
      final agents = [
        for (var i = 0; i < 14; i++) _agent(name: "agent-$i", description: "Agent number $i."),
        _agent(name: "aristotle-impl-review", description: "Reviews"),
      ];
      await tester.pumpWidget(_buildApp(agents: agents, onAgentSelected: (_) {}, readOnly: false, compact: false));

      await _openModes(tester);

      // Past the cap the rows scroll rather than being cut off.
      final popup = tester.state<ScrollableState>(find.byType(Scrollable)).position;
      expect(popup.maxScrollExtent, greaterThan(0.0));
    }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
  });
}
