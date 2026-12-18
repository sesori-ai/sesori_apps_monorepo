import "dart:async";

import "package:flutter_test/flutter_test.dart";
import "package:material_ui/material_ui.dart";
import "package:sesori_app_ui/sesori_app_ui.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:theme_prego/module_prego.dart";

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
  bool canSwitch = true,
  Future<AgentHarnessSwitchOutcome> Function() switchOutcome = _done,
  Future<List<ProviderInfo>?> Function({required String pluginId})? loadModels,
  List<HarnessAccountSummary> accounts = const [_work],
}) async {
  // A phone's height, so the sheet's footer is on screen.
  tester.view
    ..physicalSize = const Size(1170, 2532)
    ..devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final calls = _Calls();
  await tester.pumpWidget(
    MaterialApp(
      theme: buildPregoThemeData(brightness: Brightness.light),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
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
                      current: current,
                      busy: busy,
                      loadModels: ({required pluginId}) {
                        calls.loaded.add(pluginId);
                        return loadModels?.call(pluginId: pluginId) ?? Future.value(_providers[pluginId]);
                      },
                      accountsOf: ({required pluginId}) => pluginId == "claude" ? accounts : const [],
                      setModel: ({required model}) async {
                        calls.models.add(model);
                        return true;
                      },
                      setAccount: ({required accountId}) async {
                        calls.accounts.add(accountId);
                        return AgentAccountSwitchOutcome.done;
                      },
                      switchHarness: canSwitch
                          ? ({required pluginId, required model, required accountId}) {
                              calls.switches.add((pluginId: pluginId, model: model, accountId: accountId));
                              return switchOutcome();
                            }
                          : null,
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

  testWidgets("another harness applies nothing on tap and switches with its model, effort and account", (
    tester,
  ) async {
    final calls = await _open(tester, busy: true);

    await tester.tap(find.byKey(const Key("sesori-ai-harness-claude")));
    await tester.pumpAndSettle();
    expect(calls.loaded, ["codex", "claude"]);
    expect(
      find.text(
        "Sesori continues in a new conversation on Claude Code, with a summary of this one. Its running turn stops.",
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

  testWidgets("a tap near a chip's edge picks it", (tester) async {
    final calls = await _open(tester);
    final chip = find.byKey(const Key("sesori-ai-harness-claude"));
    expect(tester.getSize(chip).height, greaterThanOrEqualTo(44));

    await tester.tapAt(tester.getCenter(chip) - const Offset(0, 21));
    await tester.pumpAndSettle();

    expect(calls.loaded, ["codex", "claude"]);
  });
}
