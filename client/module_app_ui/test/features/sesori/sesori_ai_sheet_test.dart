import "dart:async";

import "package:flutter_bloc/flutter_bloc.dart";
import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_dart_core/testing.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/components/menus/more_below_fade.dart";
import "package:theme_prego/module_prego.dart";

import "../../helpers/app_font.dart";

const _harnesses = [
  SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null),
  SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true, unavailableReason: null),
  SesoriEligibleHarness(
    pluginId: "pi",
    name: "Pi",
    available: false,
    unavailableReason: SesoriHarnessUnavailableReason.signInRequired,
  ),
];

const _work = HarnessAccountSummary(id: "acc-work", label: "Work", email: null);

ProviderInfo _provider({required String id, required String modelID, required String name}) => ProviderInfo(
  id: id,
  name: id,
  defaultModelID: modelID,
  models: {
    modelID: ProviderModel(
      id: modelID,
      providerID: id,
      name: name,
      variants: const ["low", "high"],
      defaultVariant: "low",
      family: null,
      fastMode: null,
      releaseDate: null,
    ),
  },
);

final _providers = {
  "codex": [_provider(id: "openai", modelID: "gpt-astra", name: "GPT-6.3 Astra")],
  "claude": [_provider(id: "anthropic", modelID: "opus", name: "Opus 5.5")],
};

const _astraHigh = AgentModel(providerID: "openai", modelID: "gpt-astra", variant: "high");

/// Records what the sheet hands its callbacks.
class _Calls() {
  final List<String> loaded = [];
  final List<AgentModel> models = [];
  final List<String?> accounts = [];
  final List<({String pluginId, AgentModel? model, String? accountId})> switches = [];
}

Future<_Calls> _open(
  WidgetTester tester, {
  SesoriAiCurrent current = (pluginId: "codex", model: _astraHigh, accountId: null),
  bool busy = false,
  ValueStream<bool>? busyChanges,
  bool canSwitch = true,
  Future<AgentHarnessSwitchOutcome> Function() switchOutcome = _done,
  Future<List<ProviderInfo>?> Function({required String pluginId})? loadModels,
  List<HarnessAccountSummary> accounts = const [_work],
  Size screen = const Size(390, 844),
  Future<AgentAccountSwitchOutcome> Function()? accountOutcome,
  Future<bool> Function({required AgentModel model})? modelOutcome,
  PregoInteractionMode mode = PregoInteractionMode.touch,
  Brightness brightness = Brightness.light,
}) async {
  tester.view
    ..physicalSize = screen * 3
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final calls = _Calls();
  // One queue for the agent however often the sheet opens.
  final writes = testAiWrites(
    read: (
      sessionId: "sesori-session",
      sessionNumber: 1,
      projectId: "project-1",
      pluginId: current.pluginId,
      model: current.model,
      accountId: current.accountId,
    ),
    setModel: ({required model}) {
      calls.models.add(model);
      return modelOutcome?.call(model: model) ?? Future.value(true);
    },
    setAccount: ({required accountId}) {
      calls.accounts.add(accountId);
      return accountOutcome?.call() ?? Future.value(AgentAccountSwitchOutcome.done);
    },
    move: ({required pluginId, required model, required accountId}) async {
      calls.switches.add((pluginId: pluginId, model: model, accountId: accountId));
      return switch (await switchOutcome()) {
        AgentHarnessSwitchOutcome.done => AgentHarnessSwitched(
          agent: SesoriAgentSummary(
            id: "sesori",
            name: "Sesori",
            label: null,
            pluginId: pluginId,
            sessionNumber: 1,
            sessionId: "moved",
            pause: null,
            retiredAt: null,
            outage: null,
          ),
        ),
        final outcome => AgentHarnessSwitchNotDone(outcome: outcome),
      };
    },
  );
  await tester.pumpWidget(
    MaterialApp(
      theme: buildPregoThemeData(brightness: brightness),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) => PregoInteractionScope(mode: mode, child: child ?? const SizedBox.shrink()),
      // The sheet opens from a page pushed over a base page, so a stray pop
      // of that page shows.
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (context) => Scaffold(
                  body: TextButton(
                    onPressed: () => showSesoriAiSheet(
                      context: context,
                      name: "Sesori",
                      harnesses: _harnesses,
                      opened: writes.shown ?? (current: current, modelName: null, accountPending: false, moving: false),
                      busy: busyChanges ?? BehaviorSubject.seeded(busy),
                      loadModels: ({required pluginId}) {
                        calls.loaded.add(pluginId);
                        return loadModels?.call(pluginId: pluginId) ?? Future.value(_providers[pluginId]);
                      },
                      accountsOf: ({required pluginId}) => pluginId == "claude" ? accounts : const [],
                      writes: writes,
                      canSwitch: canSwitch,
                    ),
                    child: const Text("open"),
                  ),
                ),
              ),
            ),
            child: const Text("base"),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text("base"));
  await tester.pumpAndSettle();
  await tester.tap(find.text("open"));
  await tester.pumpAndSettle();
  return calls;
}

Future<AgentHarnessSwitchOutcome> _done() async => AgentHarnessSwitchOutcome.done;

final _switchButton = find.byKey(const Key("sesori-ai-switch"));

void main() {
  testWidgets("on its own harness a level pick applies at once and closes the sheet", (tester) async {
    final calls = await _open(tester);
    expect(find.text("Sesori's AI"), findsOneWidget);
    expect(calls.loaded, ["codex"]);
    expect(_switchButton, findsNothing);

    await tester.tap(find.text("Low"));
    await tester.pumpAndSettle();

    expect(calls.models, [const AgentModel(providerID: "openai", modelID: "gpt-astra", variant: "low")]);
    expect(calls.switches, isEmpty);
    expect(find.text("Sesori's AI"), findsNothing);
  });

  group("the switch footer follows the running turn for the sheet's whole life", () {
    const note = "Sesori continues in a new conversation on Claude Code, with this one handed over.";
    const warned = "$note Its running turn stops.";

    // As the agent page passes it: shared from its cubit, dropped once no one listens.
    ({StreamController<bool> turns, ValueStream<bool> busy}) activity() {
      final turns = StreamController<bool>.broadcast();
      return (turns: turns, busy: turns.stream.shareValueSeeded(false));
    }

    Future<void> pick(WidgetTester tester, String pluginId) async {
      await tester.tap(find.byKey(Key("sesori-ai-harness-$pluginId")));
      await tester.pumpAndSettle();
    }

    testWidgets("a turn that starts before another harness is picked", (tester) async {
      final (:turns, :busy) = activity();
      addTearDown(turns.close);
      await _open(tester, busyChanges: busy);

      turns.add(true);
      await tester.pumpAndSettle();
      await pick(tester, "claude");
      expect(find.text(warned), findsOneWidget);

      turns.add(false);
      await tester.pumpAndSettle();
      expect(find.text(note), findsOneWidget);
    });

    testWidgets("a turn that starts after a round trip back to the current harness", (tester) async {
      final (:turns, :busy) = activity();
      addTearDown(turns.close);
      await _open(tester, busyChanges: busy);

      await pick(tester, "claude");
      expect(find.text(note), findsOneWidget);
      await pick(tester, "codex");
      await pick(tester, "claude");

      turns.add(true);
      await tester.pumpAndSettle();
      expect(find.text(warned), findsOneWidget);
    });
  });

  testWidgets("another harness applies nothing on tap and switches with its model, effort and account", (
    tester,
  ) async {
    final calls = await _open(tester, busy: true);

    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    expect(calls.loaded, ["codex", "claude"]);
    expect(
      find.text(
        "Sesori continues in a new conversation on Claude Code, with this one handed over. Its running turn stops.",
      ),
      findsOneWidget,
    );

    await tester.ensureVisible(find.byKey(const Key("sesori-ai-account-acc-work")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-ai-account-acc-work")));
    await tester.pumpAndSettle();
    await tester.tap(find.text("Low"));
    await tester.pumpAndSettle();
    expect(calls.models, isEmpty);
    expect(calls.accounts, isEmpty);
    // The level pick keeps the sheet open on another harness: the switch commits.
    expect(find.text("Sesori's AI"), findsOneWidget);

    expect(find.text("Switch to Claude Code"), findsOneWidget);
    await tester.tap(_switchButton);
    await tester.pumpAndSettle();

    expect(calls.switches, [
      (
        pluginId: "claude",
        model: const AgentModel(providerID: "anthropic", modelID: "opus", variant: "low"),
        accountId: "acc-work",
      ),
    ]);
    expect(find.text("Sesori's AI"), findsNothing);
    expect(find.text("Sesori moved to Claude Code"), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("another harness starts at its default model, at the effort the current one runs at", (tester) async {
    final calls = await _open(tester);

    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    expect(find.textContaining("Its running turn stops."), findsNothing);
    await tester.tap(_switchButton);
    await tester.pumpAndSettle();

    expect(calls.switches, [
      (
        pluginId: "claude",
        model: const AgentModel(providerID: "anthropic", modelID: "opus", variant: "high"),
        accountId: null,
      ),
    ]);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a harness that cannot start answers the tap with its reason", (tester) async {
    final calls = await _open(tester);

    await tester.ensureVisible(find.byKey(const Key("sesori-ai-harness-pi")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-ai-harness-pi")));
    await tester.pumpAndSettle();

    expect(find.text("Pi cannot start now. Check it in Settings > Harnesses."), findsOneWidget);
    expect(calls.loaded, ["codex"]);
    expect(_switchButton, findsNothing);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("an older computer answers a tap on another harness with an update hint", (tester) async {
    final calls = await _open(tester, canSwitch: false);

    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();

    expect(find.text("Update Sesori on this computer to switch harnesses."), findsOneWidget);
    expect(calls.loaded, ["codex"]);
    expect(_switchButton, findsNothing);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a refused switch says why and keeps the sheet open", (tester) async {
    final calls = await _open(tester, switchOutcome: () async => AgentHarnessSwitchOutcome.refused);

    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    await tester.tap(_switchButton);
    await tester.pumpAndSettle();

    expect(calls.switches, hasLength(1));
    expect(find.text("Couldn't switch to Claude Code"), findsOneWidget);
    expect(
      find.text("Its running turn didn't stop, or another switch is in progress. Try again in a moment."),
      findsOneWidget,
    );
    expect(find.text("Sesori's AI"), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a tap while a switch is in flight answers that it is still switching", (tester) async {
    final pending = Completer<AgentHarnessSwitchOutcome>();
    final calls = await _open(tester, switchOutcome: () => pending.future);
    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    // Two taps before a frame: one move.
    await tester.tap(_switchButton);
    await tester.tap(_switchButton);
    await tester.pump();
    expect(calls.switches, hasLength(1));
    expect(find.text("Still switching. Wait for it to finish."), findsWidgets);
    // The spinner never settles; the toast's time runs out.
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pump(const Duration(seconds: 1));

    // The spinning button answers too, as does another harness.
    await tester.tap(_switchButton);
    await tester.pump();
    expect(find.text("Still switching. Wait for it to finish."), findsWidgets);
    // The spinner never settles; the toast's time runs out.
    await tester.pump(PregoPopupAlertPresenter.defaultDuration);
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byKey(const Key("sesori-ai-harness-codex")));
    await tester.pump();
    expect(find.text("Still switching. Wait for it to finish."), findsWidgets);

    pending.complete(AgentHarnessSwitchOutcome.done);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    expect(calls.switches, hasLength(1));
    expect(calls.models, isEmpty);
  });

  testWidgets("an account pick on its own harness applies at once", (tester) async {
    final calls = await _open(tester, current: (pluginId: "claude", model: null, accountId: null));

    await tester.ensureVisible(find.byKey(const Key("sesori-ai-account-acc-work")));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key("sesori-ai-account-acc-work")));
    await tester.pumpAndSettle();

    expect(calls.accounts, ["acc-work"]);
    expect(find.text("Uses Claude Code (Work) from its next turn"), findsOneWidget);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("a switch that lands after the sheet was dismissed leaves the page under it", (tester) async {
    final pending = Completer<AgentHarnessSwitchOutcome>();
    await _open(tester, switchOutcome: () => pending.future);
    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    await tester.tap(_switchButton);
    await tester.pump();

    // ignore: no_slop_linter/avoid_navigator_of, dismisses the sheet as a swipe would
    Navigator.of(tester.element(_switchButton)).pop();
    await tester.pump(const Duration(milliseconds: 50));
    pending.complete(AgentHarnessSwitchOutcome.done);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);

    expect(find.text("Sesori's AI"), findsNothing);
    expect(find.text("open"), findsOneWidget);
  });

  testWidgets("a switch tapped while the harness's models load answers so and sends nothing", (tester) async {
    final catalog = Completer<List<ProviderInfo>?>();
    final calls = await _open(
      tester,
      loadModels: ({required pluginId}) => pluginId == "claude" ? catalog.future : Future.value(_providers[pluginId]),
    );
    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    // The footer grows in; the spinner keeps the sheet from settling.
    for (var i = 0; i < 20; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    await tester.tap(_switchButton);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text("Loading Claude Code models…"), findsOneWidget);
    expect(calls.switches, isEmpty);

    catalog.complete(_providers["claude"]);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    await tester.tap(_switchButton);
    await tester.pumpAndSettle();
    expect(calls.switches, [
      (
        pluginId: "claude",
        model: const AgentModel(providerID: "anthropic", modelID: "opus", variant: "high"),
        accountId: null,
      ),
    ]);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
  });

  testWidgets("accounts that share a label show their emails and each picks its own", (tester) async {
    final calls = await _open(
      tester,
      current: (pluginId: "claude", model: null, accountId: null),
      accounts: const [
        HarnessAccountSummary(id: "work-a", label: "Work", email: "a@example.com"),
        HarnessAccountSummary(id: "work-b", label: "Work", email: "b@example.com"),
      ],
    );
    expect(find.text("a@example.com"), findsOneWidget);
    expect(find.text("b@example.com"), findsOneWidget);

    for (final id in ["work-b", "work-a"]) {
      await tester.ensureVisible(find.byKey(Key("sesori-ai-account-$id")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(Key("sesori-ai-account-$id")));
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    }

    expect(calls.accounts, ["work-b", "work-a"]);
  });

  for (final mode in PregoInteractionMode.values) {
    testWidgets("a long model list fades into the sheet's own colour under $mode", (tester) async {
      await _open(
        tester,
        mode: mode,
        brightness: Brightness.dark,
        loadModels: ({required pluginId}) async => [
          for (var i = 0; i < 20; i++) _provider(id: "provider-$i", modelID: "model-$i", name: "Model $i"),
        ],
      );
      final fade = find.descendant(of: find.byType(MoreBelowFade), matching: find.byType(AnimatedOpacity));
      expect(tester.widget<AnimatedOpacity>(fade).opacity, 1);
      final gradient = find.descendant(of: fade, matching: find.byType(DecoratedBox));
      final colors = switch (tester.widget<DecoratedBox>(gradient).decoration) {
        BoxDecoration(gradient: LinearGradient(:final colors)) => colors,
        _ => const <Color>[],
      };
      expect(colors.last, tester.element(fade).prego.colors.bgSecondary);
    });
  }

  testWidgets("every model is one tap away when the list shows one per family", (tester) async {
    ProviderModel gpt({required String id, required String name, required String released}) => ProviderModel(
      id: id,
      providerID: "openai",
      name: name,
      variants: const ["low", "high"],
      defaultVariant: "low",
      family: "gpt",
      fastMode: null,
      releaseDate: DateTime.parse(released),
    );
    await _open(
      tester,
      loadModels: ({required pluginId}) async => [
        ProviderInfo(
          id: "openai",
          name: "openai",
          defaultModelID: "gpt-astra",
          models: {
            "gpt-astra": gpt(id: "gpt-astra", name: "GPT-6.3 Astra", released: "2026-11-01"),
            "gpt-old": gpt(id: "gpt-old", name: "GPT-6.2", released: "2026-01-01"),
          },
        ),
      ],
    );
    // On another harness, so the switch footer shows under the list.
    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    expect(find.text("GPT-6.2"), findsNothing);
    final harnessChip = find.byKey(const Key("sesori-ai-harness-claude"));
    final harnessAt = tester.getTopLeft(harnessChip);
    final switchAt = tester.getTopLeft(_switchButton);

    expect(find.text("All 2 models"), findsOneWidget);
    await tester.tap(find.byKey(const Key("sesori-ai-every-model")));
    await tester.pumpAndSettle();

    expect(find.text("GPT-6.2"), findsOneWidget);
    expect(find.text("All 2 models"), findsNothing);
    // The chip shares the list's fixed height: nothing under the finger moves.
    expect(tester.getTopLeft(harnessChip), harnessAt);
    expect(tester.getTopLeft(_switchButton), switchAt);
  });

  testWidgets(
    "a tap near either edge of a chip picks it",
    (tester) async {
      final calls = await _open(
        tester,
        current: (pluginId: "claude", model: null, accountId: null),
        accounts: const [
          HarnessAccountSummary(id: "work-a", label: "Work", email: "a@example.com"),
          HarnessAccountSummary(id: "work-b", label: "Work", email: "b@example.com"),
        ],
      );
      Future<void> tapEdge(String key, {required double dy}) async {
        final chip = find.byKey(Key(key));
        await tester.ensureVisible(chip);
        await tester.pumpAndSettle();
        expect(tester.getSize(chip).height, greaterThanOrEqualTo(44));
        await tester.tapAt(tester.getCenter(chip) + Offset(0, dy));
        await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
      }

      await tapEdge("sesori-ai-account-work-b", dy: 21);
      await tapEdge("sesori-ai-account-work-a", dy: -21);
      await tapEdge("sesori-ai-account-work-b", dy: -21);
      await tapEdge("sesori-ai-account-work-a", dy: 21);
      expect(calls.accounts, ["work-b", "work-a", "work-b", "work-a"]);

      await tapEdge("sesori-ai-harness-codex", dy: 21);
      expect(_switchButton, findsOneWidget);
      await tapEdge("sesori-ai-harness-claude", dy: -21);
      expect(_switchButton, findsNothing);
      await tapEdge("sesori-ai-harness-codex", dy: -21);
      expect(_switchButton, findsOneWidget);
      await tapEdge("sesori-ai-harness-claude", dy: 21);
      expect(_switchButton, findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS, TargetPlatform.android}),
  );

  testWidgets("at 1.5x text the two-line account chips grow to fit their label and email", (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await _open(
      tester,
      current: (pluginId: "claude", model: null, accountId: null),
      accounts: const [
        HarnessAccountSummary(id: "work-a", label: "Work", email: "a@example.com"),
        HarnessAccountSummary(id: "work-b", label: "Work", email: "b@example.com"),
      ],
    );

    // An overflow would fail the test on its own; each text also sits inside its chip.
    for (final (id, email) in [("work-a", "a@example.com"), ("work-b", "b@example.com")]) {
      final chip = tester.getRect(find.byKey(Key("sesori-ai-account-$id")));
      for (final text in ["Work", email]) {
        final rect = tester.getRect(
          find.descendant(of: find.byKey(Key("sesori-ai-account-$id")), matching: find.text(text)),
        );
        expect(chip.contains(rect.topLeft) && chip.contains(rect.bottomRight - const Offset(0.1, 0.1)), isTrue);
      }
    }
  });

  testWidgets("on a short phone the switch button shows and takes a tap without a scroll", (tester) async {
    final calls = await _open(tester, screen: const Size(375, 667));
    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();

    expect(tester.getRect(_switchButton).bottom, lessThanOrEqualTo(667));
    await tester.tap(_switchButton);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    expect(calls.switches, hasLength(1));
  });

  testWidgets("a harness without added accounts keeps the account row, so the chips above stay put", (tester) async {
    // Codex has no added accounts here; Claude Code has one.
    await _open(tester);
    final chip = find.byKey(const Key("sesori-ai-harness-claude"));
    final at = tester.getTopLeft(chip);
    expect(find.byKey(const Key("sesori-ai-account-computer")), findsOneWidget);

    await tester.tap(chip);
    await tester.pumpAndSettle();
    expect(find.byKey(Key("sesori-ai-account-${_work.id}")), findsOneWidget);
    expect(tester.getTopLeft(chip), at);

    await tester.tap(find.byKey(const Key("sesori-ai-harness-codex")));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(chip), at);
  });
  group("in the app's font", () {
    setUpAll(loadAppFont);

    testWidgets("at the largest text on the smallest phone the switch button scrolls into reach, and back", (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 3.1;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final calls = await _open(tester, busy: true, screen: const Size(320, 568));
      final claude = find.byKey(const Key("sesori-ai-harness-claude"));
      await tester.ensureVisible(claude);
      await tester.pumpAndSettle();
      await tester.tap(claude);
      await tester.pumpAndSettle();
      // An overflow would fail the test on its own.
      await tester.drag(claude, const Offset(0, -2000));
      await tester.pumpAndSettle();
      expect(tester.getRect(_switchButton).bottom, lessThanOrEqualTo(568));
      await tester.drag(_switchButton, const Offset(0, 2000));
      await tester.pumpAndSettle();
      expect(claude.hitTestable(), findsOneWidget);

      await tester.drag(claude, const Offset(0, -2000));
      await tester.pumpAndSettle();
      await tester.tap(_switchButton);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
      expect(calls.switches, hasLength(1));
    });

    testWidgets("the keyboard keeps the search field focused and in view when it makes the sheet scroll", (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _open(tester, busy: true, screen: const Size(375, 667));
      await tester.ensureVisible(find.byKey(const Key("sesori-ai-harness-claude")));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      tester.view.viewInsets = const FakeViewPadding(bottom: 253 * 3);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.hasAnyClients, isTrue);
      expect(tester.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(667 - 253));
      expect(find.byType(TextField).hitTestable(), findsOneWidget);
    });

    testWidgets("on its side with the keyboard open, the field shows and the switch button scrolls into reach", (
      tester,
    ) async {
      final calls = await _open(tester, busy: true, screen: const Size(667, 375));
      await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(TextField));
      // The keyboard slides in: the sheet passes through every height.
      for (final height in [50, 100, 150, 200]) {
        tester.view.viewInsets = FakeViewPadding(bottom: height * 3);
        await tester.pump(const Duration(milliseconds: 50));
      }
      await tester.pumpAndSettle();
      // An overflow would fail the test on its own.
      expect(tester.testTextInput.hasAnyClients, isTrue);
      expect(tester.getRect(find.byType(TextField)).bottom, lessThanOrEqualTo(375 - 200));
      expect(find.byType(TextField).hitTestable(), findsOneWidget);

      await tester.scrollUntilVisible(
        _switchButton,
        50,
        scrollable: find.descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable)).first,
      );
      await tester.pumpAndSettle();
      expect(tester.getRect(_switchButton).bottom, lessThanOrEqualTo(375 - 200));
      await tester.tap(_switchButton);
      await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
      expect(calls.switches, hasLength(1));
    });

    for (final textScale in [1.0, 3.1]) {
      testWidgets("the search field shows at any height a keyboard leaves at ${textScale}x text", (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        const screen = Size(956, 440);
        for (var left = 180; left <= 320; left += 2) {
          await tester.pumpWidget(const SizedBox.shrink());
          tester.view.viewInsets = FakeViewPadding.zero;
          await _open(tester, busy: true, screen: screen);
          await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
          await tester.pumpAndSettle();
          await tester.ensureVisible(find.byType(TextField));
          await tester.pumpAndSettle();
          await tester.tap(find.byType(TextField));
          for (var step = 1; step <= 4; step++) {
            tester.view.viewInsets = FakeViewPadding(bottom: (screen.height - left) * 3 * step / 4);
            await tester.pump(const Duration(milliseconds: 50));
          }
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull, reason: "$left points left");
          expect(find.byType(TextField).hitTestable(), findsOneWidget, reason: "$left points left");
          expect(tester.getCenter(find.byType(TextField)).dy, lessThan(left), reason: "$left points left");
        }
      });
    }

    for (final (label, screen, textScale) in [
      ("a short phone at 2x text", const Size(375, 667), 2.0),
      ("a landscape phone", const Size(667, 375), 1.0),
    ]) {
      testWidgets("on $label the model list scrolls into view and Switch stays visible", (tester) async {
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final calls = await _open(
          tester,
          busy: true,
          screen: screen,
          accounts: const [HarnessAccountSummary(id: "work", label: "Work", email: "work@example.com")],
        );
        final claude = find.byKey(const Key("sesori-ai-harness-claude"));
        await tester.ensureVisible(claude);
        await tester.pumpAndSettle();
        await tester.tap(claude);
        await tester.pumpAndSettle();

        // An overflow would fail the test on its own.
        final model = find.text("Opus 5.5");
        await tester.ensureVisible(model);
        await tester.pumpAndSettle();
        expect(model.hitTestable(), findsOneWidget);
        expect(tester.getRect(model).bottom, lessThanOrEqualTo(tester.getRect(_switchButton).top));

        expect(tester.getRect(_switchButton).bottom, lessThanOrEqualTo(screen.height));
        expect(_switchButton.hitTestable(), findsOneWidget);
        await tester.tap(_switchButton);
        await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
        expect(calls.switches, hasLength(1));
      });
    }
  });

  testWidgets("an account picked while a save runs shows as pending and is saved once that one lands", (tester) async {
    final saves = <Completer<AgentAccountSwitchOutcome>>[];
    final calls = await _open(
      tester,
      current: (pluginId: "claude", model: null, accountId: null),
      accountOutcome: () {
        final save = Completer<AgentAccountSwitchOutcome>();
        saves.add(save);
        return save.future;
      },
    );
    final work = find.byKey(Key("sesori-ai-account-${_work.id}"));
    final computer = find.byKey(const Key("sesori-ai-account-computer"));
    bool pending(Finder chip) =>
        find.descendant(of: chip, matching: find.byType(PregoActivityIndicator)).evaluate().isNotEmpty;
    bool selected(Finder chip) =>
        tester
            .widget<Semantics>(find.descendant(of: chip, matching: find.byType(Semantics)).first)
            .properties
            .selected ??
        false;

    await tester.ensureVisible(work);
    await tester.pumpAndSettle();
    await tester.tap(work);
    await tester.pump();
    // Back to the computer's login before Work's save answers.
    await tester.tap(computer);
    await tester.pump();
    expect(calls.accounts, [_work.id], reason: "one save at a time");
    expect((selected(computer), pending(computer), pending(work)), (true, true, false));

    saves[0].complete(AgentAccountSwitchOutcome.done);
    await tester.pump();
    expect(calls.accounts, [_work.id, null], reason: "the newest pick is saved, not dropped");

    saves[1].complete(AgentAccountSwitchOutcome.done);
    await tester.pumpAndSettle(PregoPopupAlertPresenter.defaultDuration);
    expect((selected(computer), pending(computer)), (true, false));
  });

  testWidgets("a pick after closing and reopening the sheet lands after the one before", (tester) async {
    final writes = <String, Completer<bool>>{};
    String? stored;
    final calls = await _open(
      tester,
      loadModels: ({required pluginId}) async => [
        ProviderInfo(
          id: "openai",
          name: "openai",
          defaultModelID: "gpt-astra",
          models: {
            for (final (id, name) in [("gpt-astra", "GPT-6.3 Astra"), ("gpt-mini", "GPT-6.3 Mini")])
              id: ProviderModel(
                id: id,
                providerID: "openai",
                name: name,
                variants: const ["low", "high"],
                defaultVariant: "low",
                family: id,
                fastMode: null,
                releaseDate: null,
              ),
          },
        ),
      ],
      // The computer keeps the last model it took, in the order writes land.
      modelOutcome: ({required model}) async {
        final saved = await (writes[model.modelID] = Completer<bool>()).future;
        if (saved) stored = model.modelID;
        return saved;
      },
    );

    // A level pick saves and closes the sheet while its write is held.
    await tester.tap(find.text("Low"));
    await tester.pumpAndSettle();
    expect(find.text("Sesori's AI"), findsNothing);

    // Reopened, another model picked.
    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();
    await tester.tap(find.text("GPT-6.3 Mini"));
    await tester.pumpAndSettle();

    // Answer in the reverse order: Mini's write first, where it was sent, then Astra's.
    writes["gpt-mini"]?.complete(true);
    await tester.pumpAndSettle();
    writes["gpt-astra"]?.complete(true);
    await tester.pumpAndSettle();
    if (writes["gpt-mini"] case final write? when !write.isCompleted) write.complete(true);
    await tester.pumpAndSettle();

    expect([for (final model in calls.models) model.modelID], ["gpt-astra", "gpt-mini"]);
    expect(stored, "gpt-mini");
    final shown = tester.element(find.byType(ModelPicker)).read<SesoriAiCubit>().state.model;
    expect(shown?.modelID, "gpt-mini");
  });
}
