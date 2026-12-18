import "dart:async";

import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

ProviderInfo _provider({required String id, required List<String> modelIDs}) => ProviderInfo(
  id: id,
  name: id,
  defaultModelID: modelIDs.first,
  models: {
    for (final modelID in modelIDs)
      modelID: ProviderModel(
        id: modelID,
        providerID: id,
        name: modelID,
        variants: const ["low", "high"],
        defaultVariant: "low",
        family: null,
        fastMode: null,
        releaseDate: null,
      ),
  },
);

final _catalogs = {
  "codex": [
    _provider(id: "openai", modelIDs: ["a", "b", "c"]),
  ],
  "claude": [
    _provider(id: "anthropic", modelIDs: ["opus"]),
  ],
};

const _harnesses = [
  SesoriEligibleHarness(pluginId: "codex", name: "Codex", available: true, unavailableReason: null),
  SesoriEligibleHarness(pluginId: "claude", name: "Claude Code", available: true, unavailableReason: null),
  SesoriEligibleHarness(
    pluginId: "pi",
    name: "Pi",
    available: false,
    unavailableReason: SesoriHarnessUnavailableReason.notInstalled,
  ),
];

AgentModel _model(String modelID, {String providerID = "openai", String? variant = "high"}) =>
    AgentModel(providerID: providerID, modelID: modelID, variant: variant);

/// A cubit on Codex model "a" at high effort, with every call recorded and
/// answered from the hooks given.
class _Fixture() {
  final List<String> loaded = [];
  final List<AgentModel> saves = [];
  final List<({String pluginId, AgentModel? model, String? accountId})> switches = [];
  final Map<AgentModel, Completer<bool>> pendingSaves = {};
  Completer<AgentHarnessSwitchOutcome>? pendingSwitch;
  Completer<List<ProviderInfo>?>? pendingClaude;

  SesoriAiCubit build({bool canSwitch = true}) => SesoriAiCubit(
    current: (pluginId: "codex", model: _model("a"), accountId: null),
    harnesses: _harnesses,
    loadModels: ({required pluginId}) {
      loaded.add(pluginId);
      final pending = pendingClaude;
      if (pluginId == "claude" && pending != null) return pending.future;
      return Future.value(_catalogs[pluginId]);
    },
    setModel: ({required model}) {
      saves.add(model);
      return (pendingSaves[model] = Completer<bool>()).future;
    },
    setAccount: ({required accountId}) async => AgentAccountSwitchOutcome.done,
    switchHarness: canSwitch
        ? ({required pluginId, required model, required accountId}) {
            switches.add((pluginId: pluginId, model: model, accountId: accountId));
            return (pendingSwitch = Completer<AgentHarnessSwitchOutcome>()).future;
          }
        : null,
  );
}

Future<void> _settle() => Future<void>.delayed(Duration.zero);

void main() {
  test("loads the current harness's models on open", () async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();

    expect(fixture.loaded, ["codex"]);
    expect(cubit.state.catalogs["codex"], isA<SesoriAiCatalogLoaded>());
    expect(cubit.state.selectedModel, _model("a"));
    await cubit.close();
  });

  test("two unsaved picks fall back to the last saved model, whatever order they fail in", () async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();

    cubit.pickModel(providerID: "openai", modelID: "b", variant: null);
    cubit.pickModel(providerID: "openai", modelID: "c", variant: null);
    expect(cubit.state.model, _model("c"));

    fixture.pendingSaves[_model("b")]?.complete(false);
    await _settle();
    expect(cubit.state.model, _model("c"), reason: "an older save's failure leaves the newer pick");
    fixture.pendingSaves[_model("c")]?.complete(false);
    await _settle();

    expect(cubit.state.model, _model("a"));
    await cubit.close();
  });

  test("a failed pick after a saved one falls back to the saved one", () async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();

    cubit.pickModel(providerID: "openai", modelID: "b", variant: null);
    fixture.pendingSaves[_model("b")]?.complete(true);
    await _settle();
    cubit.pickModel(providerID: "openai", modelID: "c", variant: "low");
    fixture.pendingSaves[_model("c", variant: "low")]?.complete(false);
    await _settle();

    expect(cubit.state.model, _model("b"));
    await cubit.close();
  });

  test("another harness starts on its default model at the current effort and switches with the picks", () async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();

    expect(cubit.pickHarness(pluginId: "claude"), isNull);
    await _settle();
    expect(cubit.state.onOther, isTrue);
    expect(cubit.state.selectedModel, _model("opus", providerID: "anthropic"));

    expect(await cubit.pickAccount(accountId: "work"), isA<SesoriAiAccountKept>());
    final ended = cubit.switchHarness();
    fixture.pendingSwitch?.complete(AgentHarnessSwitchOutcome.done);

    expect(await ended, isA<SesoriAiSwitchEnded>());
    expect(fixture.switches, [(pluginId: "claude", model: _model("opus", providerID: "anthropic"), accountId: "work")]);
    expect(fixture.saves, isEmpty);
    await cubit.close();
  });

  test("one switch at a time: a second tap is refused while the first runs", () async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();
    cubit.pickHarness(pluginId: "claude");
    await _settle();

    final first = cubit.switchHarness();
    final second = await cubit.switchHarness();

    expect(second, isA<SesoriAiSwitchRefused>().having((it) => it.refusal, "refusal", SesoriAiRefusal.switching));
    expect(cubit.pickHarness(pluginId: "codex"), SesoriAiRefusal.switching);
    expect(
      cubit.pickModel(providerID: "anthropic", modelID: "opus", variant: null),
      isA<SesoriAiModelRefused>(),
    );
    fixture.pendingSwitch?.complete(AgentHarnessSwitchOutcome.refused);
    expect(
      await first,
      isA<SesoriAiSwitchEnded>().having((it) => it.outcome, "outcome", AgentHarnessSwitchOutcome.refused),
    );
    expect(fixture.switches, hasLength(1));
    expect(cubit.state.switching, isFalse);
    await cubit.close();
  });

  test("a switch waits for the harness's models", () async {
    final fixture = _Fixture()..pendingClaude = Completer<List<ProviderInfo>?>();
    final cubit = fixture.build();
    await _settle();
    cubit.pickHarness(pluginId: "claude");
    await _settle();

    final refused = await cubit.switchHarness();
    expect(
      refused,
      isA<SesoriAiSwitchRefused>().having((it) => it.refusal, "refusal", SesoriAiRefusal.loadingModels),
    );
    expect(fixture.switches, isEmpty);

    fixture.pendingClaude?.complete(_catalogs["claude"]);
    await _settle();
    final ended = cubit.switchHarness();
    fixture.pendingSwitch?.complete(AgentHarnessSwitchOutcome.done);
    await ended;
    expect(fixture.switches.single.model, _model("opus", providerID: "anthropic"));
    await cubit.close();
  });

  test("a harness that cannot start, or an older computer, turns the pick down", () async {
    final fixture = _Fixture();
    final cubit = fixture.build(canSwitch: false);
    await _settle();

    expect(cubit.pickHarness(pluginId: "pi"), SesoriAiRefusal.harnessUnavailable);
    expect(cubit.pickHarness(pluginId: "claude"), SesoriAiRefusal.olderBridge);
    expect(cubit.state.pluginId, "codex");
    expect(fixture.loaded, ["codex"]);
    await cubit.close();
  });

  test("an account pick on the current harness applies at once", () async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();

    final pick = await cubit.pickAccount(accountId: "work");

    expect(
      pick,
      isA<SesoriAiAccountApplied>().having((it) => it.outcome, "outcome", AgentAccountSwitchOutcome.done),
    );
    expect(cubit.state.accountId, "work");
    await cubit.close();
  });
}
