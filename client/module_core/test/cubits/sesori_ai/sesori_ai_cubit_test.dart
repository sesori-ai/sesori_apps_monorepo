import "dart:async";

import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

import "../agents/sesori_agents_fixtures.dart" show agentSummary;

ProviderInfo _provider({
  required String id,
  required List<String> modelIDs,
  String Function(String modelID)? nameOf,
}) => ProviderInfo(
  id: id,
  name: id,
  defaultModelID: modelIDs.first,
  models: {
    for (final modelID in modelIDs)
      modelID: ProviderModel(
        id: modelID,
        providerID: id,
        name: nameOf?.call(modelID) ?? modelID,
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

  /// Every write the computer got, in order.
  final List<String> log = [];
  final List<({String pluginId, AgentModel? model, String? accountId})> switches = [];
  final Map<AgentModel, Completer<bool>> pendingSaves = {};

  /// The model the computer runs on after the writes that landed.
  AgentModel? stored = _model("a");
  Completer<AgentHarnessSwitchOutcome>? pendingSwitch;

  /// Account saves in the order asked; while [holdAccounts], each waits for
  /// its completer.
  final List<String?> accountSaves = [];
  final List<Completer<AgentAccountSwitchOutcome>> pendingAccounts = [];
  bool holdAccounts = false;

  /// The account the computer runs on after the writes that landed.
  String? storedAccount;
  Completer<List<ProviderInfo>?>? pendingClaude;

  /// The harness the computer runs the agent on.
  String storedPlugin = "codex";

  /// The agent's AI state and write queue, shared by every cubit this fixture
  /// builds, as the service shares it across sheets. It reads what the
  /// computer runs on.
  late final SesoriAiWrites writes = SesoriAiWrites(
    loadModels: ({required projectId, required pluginId}) async => const [],
    read: ({required known}) async => (
      sessionId: "seo-session",
      sessionNumber: 1,
      projectId: "project-1",
      pluginId: storedPlugin,
      model: stored,
      accountId: storedAccount,
    ),
    setModel: ({required model}) async {
      saves.add(model);
      log.add("model ${model.modelID}");
      final saved = await (pendingSaves[model] = Completer<bool>()).future;
      // The computer keeps the last model it took, in the order writes land.
      if (saved) stored = model;
      return saved;
    },
    setAccount: ({required accountId}) async {
      accountSaves.add(accountId);
      log.add("account $accountId");
      var outcome = AgentAccountSwitchOutcome.done;
      if (holdAccounts) {
        final pending = Completer<AgentAccountSwitchOutcome>();
        pendingAccounts.add(pending);
        outcome = await pending.future;
      }
      if (outcome == AgentAccountSwitchOutcome.done) storedAccount = accountId;
      return outcome;
    },
    move: ({required pluginId, required model, required accountId}) async {
      switches.add((pluginId: pluginId, model: model, accountId: accountId));
      log.add("switch $pluginId $accountId");
      final outcome = await (pendingSwitch = Completer<AgentHarnessSwitchOutcome>()).future;
      if (outcome != AgentHarnessSwitchOutcome.done) return AgentHarnessSwitchNotDone(outcome: outcome);
      storedPlugin = pluginId;
      stored = model;
      storedAccount = accountId;
      return AgentHarnessSwitched(
        // A move always starts the agent's next session.
        agent: agentSummary(id: "seo", pause: null).copyWith(pluginId: pluginId, sessionNumber: 2),
      );
    },
  );

  /// A sheet opened from the agent's page, whose load has the queue read
  /// what the computer runs on.
  SesoriAiCubit build({bool canSwitch = true}) {
    unawaited(writes.reload());
    return SesoriAiCubit(
      opened:
          writes.shown ??
          (
            current: (pluginId: storedPlugin, model: stored, accountId: storedAccount),
            modelName: null,
            accountPending: false,
            moving: false,
          ),
      writes: writes,
      harnesses: _harnesses,
      loadModels: ({required pluginId}) {
        loaded.add(pluginId);
        final pending = pendingClaude;
        if (pluginId == "claude" && pending != null) return pending.future;
        return Future.value(_catalogs[pluginId]);
      },
      canSwitch: canSwitch,
    );
  }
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

  /// Picks b then c from a and answers each write as it is made, b's with
  /// [b] and c's with [c]; returns what the sheet shows and the computer
  /// stores.
  Future<(AgentModel?, AgentModel?)> pickTwice({required bool b, required bool c}) async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();
    cubit.pickModel(providerID: "openai", modelID: "b", variant: null);
    cubit.pickModel(providerID: "openai", modelID: "c", variant: null);
    expect(fixture.saves, [_model("b")], reason: "one write at a time");
    expect(cubit.state.model, _model("c"), reason: "the newest pick shows while it waits");
    fixture.pendingSaves[_model("b")]?.complete(b);
    await _settle();
    expect(cubit.state.model, _model("c"), reason: "a newer pick still waits");
    fixture.pendingSaves[_model("c")]?.complete(c);
    await _settle();
    final result = (cubit.state.model, fixture.stored);
    await cubit.close();
    return result;
  }

  test("two picks write one at a time and the sheet ends on what the computer stores", () async {
    expect(await pickTwice(b: false, c: false), (_model("a"), _model("a")));
    expect(await pickTwice(b: true, c: false), (_model("b"), _model("b")));
    expect(await pickTwice(b: false, c: true), (_model("c"), _model("c")));
    expect(await pickTwice(b: true, c: true), (_model("c"), _model("c")));
  });

  test("a later pick's write can't land before an earlier one's: the computer and the sheet end on it", () async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();

    cubit.pickModel(providerID: "openai", modelID: "b", variant: null);
    final c = cubit.pickModel(providerID: "openai", modelID: "c", variant: null);
    // Answer in the reverse order: c's write first, where it was sent, then b's.
    fixture.pendingSaves[_model("c")]?.complete(true);
    await _settle();
    fixture.pendingSaves[_model("b")]?.complete(true);
    await _settle();
    if (fixture.pendingSaves[_model("c")] case final save? when !save.isCompleted) save.complete(true);
    await _settle();

    expect(fixture.saves, [_model("b"), _model("c")]);
    expect(fixture.stored, _model("c"));
    expect(cubit.state.model, _model("c"));
    expect(await switch (c) {
      SesoriAiModelPicked(:final saved?) => saved,
      _ => Future.value(false),
    }, isTrue);
    await cubit.close();
  });

  test("model and account writes share one queue", () async {
    final fixture = _Fixture()..holdAccounts = true;
    final cubit = fixture.build();
    await _settle();

    cubit.pickModel(providerID: "openai", modelID: "b", variant: null);
    final account = cubit.pickAccount(accountId: "work");
    await _settle();
    expect(fixture.saves, [_model("b")]);
    expect(fixture.accountSaves, isEmpty, reason: "the account waits for the model's write");
    fixture.pendingSaves[_model("b")]?.complete(true);
    await _settle();
    expect(fixture.accountSaves, ["work"]);
    fixture.pendingAccounts[0].complete(AgentAccountSwitchOutcome.done);
    expect(await account, isA<SesoriAiAccountApplied>());
    expect((cubit.state.model, cubit.state.accountId, cubit.state.accountPending), (_model("b"), "work", false));
    await cubit.close();
  });

  test("writes still land after the sheet closes", () async {
    final fixture = _Fixture();
    final cubit = fixture.build();
    await _settle();

    cubit.pickModel(providerID: "openai", modelID: "b", variant: null);
    cubit.pickModel(providerID: "openai", modelID: "c", variant: null);
    await cubit.close();
    fixture.pendingSaves[_model("b")]?.complete(true);
    await _settle();
    fixture.pendingSaves[_model("c")]?.complete(true);
    await _settle();

    expect(fixture.stored, _model("c"));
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

  test("an account picked while a save runs waits for it, then saves: the newest pick wins", () async {
    final fixture = _Fixture()..holdAccounts = true;
    final cubit = fixture.build();
    await _settle();

    // On the computer's login: Work, then back to the computer's login and
    // on to Personal before Work's save answers.
    final work = cubit.pickAccount(accountId: "work");
    await _settle();
    final computer = cubit.pickAccount(accountId: null);
    final personal = cubit.pickAccount(accountId: "personal");
    expect(await computer, isA<SesoriAiAccountKept>(), reason: "replaced before it was written");
    expect((cubit.state.accountId, cubit.state.accountPending), ("personal", true));
    expect(fixture.accountSaves, ["work"], reason: "one save at a time");

    fixture.pendingAccounts[0].complete(AgentAccountSwitchOutcome.done);
    await _settle();
    expect(fixture.accountSaves, ["work", "personal"], reason: "the newest pick, not the one it replaced");
    expect(await work, isA<SesoriAiAccountKept>(), reason: "a newer pick answers instead");
    expect((cubit.state.accountId, cubit.state.accountPending), ("personal", true));

    fixture.pendingAccounts[1].complete(AgentAccountSwitchOutcome.done);
    expect(
      await personal,
      isA<SesoriAiAccountApplied>()
          .having((it) => it.accountId, "accountId", "personal")
          .having((it) => it.outcome, "outcome", AgentAccountSwitchOutcome.done),
    );
    expect((cubit.state.accountId, cubit.state.accountPending), ("personal", false));
    await cubit.close();
  });

  test("going back to the account it runs on while a save runs saves it again once that one lands", () async {
    final fixture = _Fixture()..holdAccounts = true;
    final cubit = fixture.build();
    await _settle();

    final work = cubit.pickAccount(accountId: "work");
    await _settle();
    final computer = cubit.pickAccount(accountId: null);
    fixture.pendingAccounts[0].complete(AgentAccountSwitchOutcome.done);
    await _settle();
    expect(fixture.accountSaves, ["work", null]);
    fixture.pendingAccounts[1].complete(AgentAccountSwitchOutcome.done);
    expect(await work, isA<SesoriAiAccountKept>());
    expect(await computer, isA<SesoriAiAccountApplied>());

    expect((cubit.state.accountId, cubit.state.accountPending), (null, false));
    await cubit.close();
  });

  test("a failed save puts back the account it runs on", () async {
    final fixture = _Fixture()..holdAccounts = true;
    final cubit = fixture.build();
    await _settle();

    final first = cubit.pickAccount(accountId: "work");
    await _settle();
    fixture.pendingAccounts[0].complete(AgentAccountSwitchOutcome.failed);
    await first;

    expect((cubit.state.accountId, cubit.state.accountPending), (null, false));
    await cubit.close();
  });

  test("a pick after closing and reopening the sheet still lands after the one before", () async {
    final fixture = _Fixture();
    // A level pick saves and closes the sheet while its write is held.
    final first = fixture.build();
    await _settle();
    first.pickModel(providerID: "openai", modelID: "b", variant: null);
    await first.close();

    // Reopened on what the agent ran on, and picked again.
    final second = fixture.build();
    await _settle();
    second.pickModel(providerID: "openai", modelID: "c", variant: null);
    await _settle();

    // Answer in the reverse order: c's write first, where it was sent, then b's.
    fixture.pendingSaves[_model("c")]?.complete(true);
    await _settle();
    fixture.pendingSaves[_model("b")]?.complete(true);
    await _settle();
    if (fixture.pendingSaves[_model("c")] case final save? when !save.isCompleted) save.complete(true);
    await _settle();

    expect(fixture.saves, [_model("b"), _model("c")]);
    expect(fixture.stored, _model("c"));
    expect(second.state.model, _model("c"));
    await second.close();
  });

  test("the reviewer's case: A at low held, sheet closed, C at high saved first, then A lands: C/high stays", () async {
    final fixture = _Fixture();
    final first = fixture.build();
    await _settle();
    first.pickModel(providerID: "openai", modelID: "a", variant: "low");
    await first.close();

    final second = fixture.build();
    await _settle();
    second.pickModel(providerID: "openai", modelID: "c", variant: "high");
    await _settle();

    // C first, where it was sent, then the earlier A/low; both succeed.
    final aLow = _model("a", variant: "low");
    final cHigh = _model("c");
    fixture.pendingSaves[cHigh]?.complete(true);
    await _settle();
    fixture.pendingSaves[aLow]?.complete(true);
    await _settle();
    if (fixture.pendingSaves[cHigh] case final save? when !save.isCompleted) save.complete(true);
    await _settle();

    expect(fixture.stored, cHigh);
    expect(second.state.model, cHigh);
    await second.close();
  });

  for (final (label, outcome, saves) in [
    ("lands", AgentAccountSwitchOutcome.done, <String?>["work", null]),
    ("fails", AgentAccountSwitchOutcome.failed, <String?>["work"]),
  ]) {
    test("the reviewer's case: a reopened sheet takes back a held switch to Work, which then $label", () async {
      final fixture = _Fixture()..holdAccounts = true;
      // On the computer's login, Work picked and held, the sheet closed.
      final first = fixture.build();
      await _settle();
      unawaited(first.pickAccount(accountId: "work"));
      await _settle();
      await first.close();

      // Reopened: it shows Work pending, and takes the computer's login back.
      final second = fixture.build();
      await _settle();
      expect((second.state.accountId, second.state.accountPending), ("work", true));
      final back = second.pickAccount(accountId: null);
      await _settle();
      expect((second.state.accountId, second.state.accountPending), (null, true));
      expect(fixture.accountSaves, ["work"], reason: "it waits for Work's write");

      fixture.pendingAccounts[0].complete(outcome);
      await _settle();
      if (fixture.pendingAccounts case [_, final computer]) computer.complete(AgentAccountSwitchOutcome.done);
      await back;
      await _settle();

      expect(fixture.accountSaves, saves);
      expect(fixture.storedAccount, isNull, reason: "the computer ends on its own login");
      expect((second.state.accountId, second.state.accountPending), (null, false));
      await second.close();
    });
  }

  for (final reopened in [false, true]) {
    test(
      "the reviewer's case${reopened ? ", reopened" : ""}: a move waits for the held model write and the reset "
      "queued before it, so the destination account stays",
      () async {
        final fixture = _Fixture()..storedAccount = "codex-work";
        // On a named Codex account: model b held, then the computer's login queued behind it.
        var cubit = fixture.build();
        await _settle();
        cubit.pickModel(providerID: "openai", modelID: "b", variant: null);
        final reset = cubit.pickAccount(accountId: null);
        await _settle();
        if (reopened) {
          await cubit.close();
          cubit = fixture.build();
          await _settle();
        }

        // Moved to Claude on a named account while b is still held.
        expect(cubit.pickHarness(pluginId: "claude"), isNull);
        await _settle();
        await cubit.pickAccount(accountId: "claude-work");
        final ended = cubit.switchHarness();
        await _settle();
        expect(fixture.switches, isEmpty, reason: "the move waits for b's write");

        fixture.pendingSaves[_model("b")]?.complete(true);
        await _settle();
        fixture.pendingSwitch?.complete(AgentHarnessSwitchOutcome.done);
        expect(await ended, isA<SesoriAiSwitchEnded>());
        await _settle();

        expect(await reset, isA<SesoriAiAccountApplied>(), reason: "the reset was picked on Codex, so it ran there");
        expect(fixture.log, ["model b", "account null", "switch claude claude-work"], reason: "nothing after the move");
        expect(fixture.storedAccount, "claude-work");
        expect((cubit.state.currentPluginId, cubit.state.accountId), ("claude", "claude-work"));
        await cubit.close();
      },
    );
  }

  test("the reviewer's case: a sheet reopened during a switch turns picks down and shows where it moved", () async {
    final fixture = _Fixture()..storedAccount = "codex-work";
    final first = fixture.build();
    await _settle();
    first.pickHarness(pluginId: "claude");
    await _settle();
    await first.pickAccount(accountId: "claude-work");
    final ended = first.switchHarness();
    await _settle();
    await first.close();

    // Reopened on what the page still shows, Codex on Work, before the move answers.
    final reopened = fixture.build();
    await _settle();
    expect(reopened.state.switching, isTrue);
    expect(
      await reopened.pickAccount(accountId: null),
      isA<SesoriAiAccountRefused>().having((it) => it.refusal, "refusal", SesoriAiRefusal.switching),
    );

    fixture.pendingSwitch?.complete(AgentHarnessSwitchOutcome.done);
    expect(await ended, isA<SesoriAiSwitchEnded>());
    await _settle();

    expect(fixture.log, ["switch claude claude-work"]);
    expect(fixture.storedAccount, "claude-work");
    final state = reopened.state;
    expect(
      (state.currentPluginId, state.pluginId, state.accountId, state.switching),
      (
        "claude",
        "claude",
        "claude-work",
        false,
      ),
    );
    await reopened.close();
  });

  test("the reviewer's case: a second sheet can't queue another switch, and the first one answers", () async {
    final fixture = _Fixture();
    final first = fixture.build();
    await _settle();
    first.pickModel(providerID: "openai", modelID: "b", variant: null);
    first.pickHarness(pluginId: "claude");
    await _settle();
    final ended = first.switchHarness();
    await first.close();

    final reopened = fixture.build();
    await _settle();
    expect(reopened.pickHarness(pluginId: "claude"), SesoriAiRefusal.switching);
    final second = reopened.switchHarness();

    fixture.pendingSaves[_model("b")]?.complete(true);
    await _settle();
    fixture.pendingSwitch?.complete(AgentHarnessSwitchOutcome.done);
    expect(
      await second,
      isA<SesoriAiSwitchRefused>().having((it) => it.refusal, "refusal", SesoriAiRefusal.switching),
    );
    expect(await ended, isA<SesoriAiSwitchEnded>());
    expect(fixture.switches, hasLength(1));
    await reopened.close();
  });

  test("the reviewer's case: after a refused move, Codex shows the account it runs on, with no spinner", () async {
    final fixture = _Fixture()..storedAccount = "codex-work";
    final cubit = fixture.build();
    await _settle();
    cubit.pickModel(providerID: "openai", modelID: "b", variant: null);
    unawaited(cubit.pickAccount(accountId: null));
    cubit.pickHarness(pluginId: "claude");
    await _settle();
    final ended = cubit.switchHarness();

    fixture.pendingSaves[_model("b")]?.complete(true);
    await _settle();
    fixture.pendingSwitch?.complete(AgentHarnessSwitchOutcome.refused);
    await ended;
    await _settle();
    expect(cubit.pickHarness(pluginId: "codex"), isNull);

    final state = cubit.state;
    expect((state.currentPluginId, state.accountId, state.accountPending), ("codex", fixture.storedAccount, false));
    await cubit.close();
  });

  group("SesoriAiWrites", () {
    final moved = AgentHarnessSwitched(agent: agentSummary(id: "seo", pause: null).copyWith(sessionNumber: 2));

    /// A queue that read the agent on Codex, the computer's login and no model.
    Future<SesoriAiWrites> writes({
      Future<bool> Function({required AgentModel model})? setModel,
      Future<AgentAccountSwitchOutcome> Function({required String? accountId})? setAccount,
      SesoriHarnessSwitch? move,
    }) async {
      final queue = SesoriAiWrites(
        setModel: setModel ?? ({required model}) async => true,
        setAccount: setAccount ?? ({required accountId}) async => AgentAccountSwitchOutcome.done,
        move: move ?? ({required pluginId, required model, required accountId}) async => moved,
        loadModels: ({required projectId, required pluginId}) async => const [],
        read: ({required known}) async => (
          sessionId: "seo-session",
          sessionNumber: 1,
          projectId: "project-1",
          pluginId: "codex",
          model: null,
          accountId: null,
        ),
      );
      await queue.reload();
      return queue;
    }

    test("every write answers: a second move queued from the harness the first left is dropped", () async {
      final held = Completer<bool>();
      final sent = <String>[];
      final queue = await writes(
        setModel: ({required model}) => held.future,
        move: ({required pluginId, required model, required accountId}) async {
          sent.add(pluginId);
          return moved;
        },
      );
      unawaited(queue.writeModel(pluginId: "codex", model: _model("b")));
      final a = queue.writeMove(pluginId: "codex", to: (pluginId: "claude", model: null, accountId: null));
      final b = queue.writeMove(pluginId: "codex", to: (pluginId: "pi", model: null, accountId: null));

      held.complete(true);
      expect(await a, AgentHarnessSwitchOutcome.done);
      expect(await b, isNull);
      expect(sent, ["claude"]);
    });

    test("a pick for the harness a move left is dropped, whichever sheet queued it", () async {
      final switched = Completer<AgentHarnessSwitch>();
      final accounts = <String?>[];
      final queue = await writes(
        setAccount: ({required accountId}) async {
          accounts.add(accountId);
          return AgentAccountSwitchOutcome.done;
        },
        move: ({required pluginId, required model, required accountId}) => switched.future,
      );
      final shown = <SesoriAiShown>[];
      queue.changes.listen(shown.add);
      final move = queue.writeMove(pluginId: "codex", to: (pluginId: "claude", model: null, accountId: "claude-work"));
      final reset = queue.writeAccount(pluginId: "codex", accountId: "codex-work");

      switched.complete(moved);
      expect(await move, AgentHarnessSwitchOutcome.done);
      expect(await reset, isNull);
      expect(accounts, isEmpty);
      expect(shown.last, (
        current: (pluginId: "claude", model: null, accountId: "claude-work"),
        modelName: null,
        accountPending: false,
        moving: false,
      ));
    });

    test("a write that throws answers its caller as failed and frees the queue", () async {
      final shown = <SesoriAiShown>[];
      final queue = await writes(
        move: ({required pluginId, required model, required accountId}) async => throw StateError("bridge gone"),
      );
      queue.changes.listen(shown.add);

      expect(
        await queue.writeMove(pluginId: "codex", to: (pluginId: "claude", model: null, accountId: null)),
        AgentHarnessSwitchOutcome.failed,
      );
      expect(shown.last.moving, isFalse);
      expect(await queue.writeModel(pluginId: "codex", model: _model("b")), isTrue);
    });

    test("the reviewer's case: a slower older read never lands over a newer one, unless the newer failed", () async {
      final reads = <Completer<SesoriAiRead?>>[];
      final queue = SesoriAiWrites(
        loadModels: ({required projectId, required pluginId}) async => const [],
        read: ({required known}) => (reads..add(Completer())).last.future,
        setModel: ({required model}) async => true,
        setAccount: ({required accountId}) async => AgentAccountSwitchOutcome.done,
        move: ({required pluginId, required model, required accountId}) async => moved,
      );
      const codexWork = (
        sessionId: "codex-session",
        sessionNumber: 1,
        projectId: "project-1",
        pluginId: "codex",
        model: null,
        accountId: "work",
      );
      const claudeWork = (
        sessionId: "claude-session",
        sessionNumber: 1,
        projectId: "project-1",
        pluginId: "claude",
        model: null,
        accountId: "claude-work",
      );

      // The first read hangs; a reconnect's read lands first.
      final first = queue.reload();
      final second = queue.reload();
      reads[1].complete(claudeWork);
      await second;
      reads[0].complete(codexWork);
      await first;
      expect(queue.shown?.current, (pluginId: "claude", model: null, accountId: "claude-work"));

      // A newer read that fails lets the older one through.
      final older = queue.reload();
      final newer = queue.reload();
      reads[3].complete(null);
      await newer;
      reads[2].complete(codexWork);
      await older;
      expect(queue.shown?.current, (pluginId: "codex", model: null, accountId: "work"));
    });

    test("the reviewer's case: a model the bridge reports while an account write runs stays", () async {
      final account = Completer<AgentAccountSwitchOutcome>();
      final queue = SesoriAiWrites(
        loadModels: ({required projectId, required pluginId}) async => const [],
        read: ({required known}) async => (
          sessionId: "s",
          sessionNumber: 1,
          projectId: "project-1",
          pluginId: "codex",
          model: _model("a"),
          accountId: null,
        ),
        setModel: ({required model}) async => true,
        setAccount: ({required accountId}) => account.future,
        move: ({required pluginId, required model, required accountId}) async => moved,
      );
      await queue.reload();

      final written = queue.writeAccount(pluginId: "codex", accountId: "work");
      await _settle();
      queue.modelChanged(sessionId: "s", model: _model("b"));
      account.complete(AgentAccountSwitchOutcome.done);
      expect(await written, AgentAccountSwitchOutcome.done);

      expect(queue.shown?.current, (pluginId: "codex", model: _model("b"), accountId: "work"));
    });

    test("a read that a pick or a change overtook reads again rather than land over it", () async {
      final reads = <Completer<SesoriAiRead?>>[];
      final queue = SesoriAiWrites(
        loadModels: ({required projectId, required pluginId}) async => const [],
        read: ({required known}) => (reads..add(Completer())).last.future,
        setModel: ({required model}) async => true,
        setAccount: ({required accountId}) async => AgentAccountSwitchOutcome.done,
        move: ({required pluginId, required model, required accountId}) async => moved,
      );
      expect(queue.shown, isNull, reason: "nothing until the first read lands");
      final first = queue.reload();
      reads[0].complete((
        sessionId: "s",
        sessionNumber: 1,
        projectId: "project-1",
        pluginId: "codex",
        model: null,
        accountId: "work",
      ));
      await first;
      expect(queue.shown?.current, (pluginId: "codex", model: null, accountId: "work"));

      // A read still out while the login is set back reads again.
      final stale = queue.reload();
      await queue.writeAccount(pluginId: "codex", accountId: null);
      reads[1].complete((
        sessionId: "s",
        sessionNumber: 1,
        projectId: "project-1",
        pluginId: "codex",
        model: null,
        accountId: "work",
      ));
      await _settle();
      expect(queue.shown?.current.accountId, isNull);
      reads[2].complete((
        sessionId: "s",
        sessionNumber: 1,
        projectId: "project-1",
        pluginId: "codex",
        model: null,
        accountId: null,
      ));
      await stale;

      // So does one out while the model changes.
      final late = queue.reload();
      queue.modelChanged(sessionId: "s", model: _model("b"));
      reads[3].complete((
        sessionId: "s",
        sessionNumber: 1,
        projectId: "project-1",
        pluginId: "codex",
        model: null,
        accountId: null,
      ));
      await _settle();
      expect(queue.shown?.current.model, _model("b"));
      reads[4].complete((
        sessionId: "s",
        sessionNumber: 1,
        projectId: "project-1",
        pluginId: "codex",
        model: _model("b"),
        accountId: null,
      ));
      await late;

      expect(reads, hasLength(5));
      expect(queue.shown?.current, (pluginId: "codex", model: _model("b"), accountId: null));
    });

    test(
      "a model has no name until its harness's catalog lands, then the catalog's, or its id when unlisted",
      () async {
        final catalogs = <Completer<List<ProviderInfo>?>>[];
        final queue = SesoriAiWrites(
          loadModels: ({required projectId, required pluginId}) {
            expect((projectId, pluginId), ("project-1", "codex"));
            return (catalogs..add(Completer())).last.future;
          },
          read: ({required known}) async => (
            sessionId: "s",
            sessionNumber: 1,
            projectId: "project-1",
            pluginId: "codex",
            model: _model("b"),
            accountId: null,
          ),
          setModel: ({required model}) async => true,
          setAccount: ({required accountId}) async => AgentAccountSwitchOutcome.done,
          move: ({required pluginId, required model, required accountId}) async => moved,
        );
        await queue.reload();
        expect((queue.shown?.current.model, queue.shown?.modelName), (_model("b"), null));

        catalogs.single.complete(null);
        await _settle();
        expect(queue.shown?.modelName, "b", reason: "the catalog could not load");

        // The next read asks for the catalog again.
        await queue.reload();
        catalogs.last.complete([
          _provider(id: "openai", modelIDs: ["b"], nameOf: (_) => "Model B"),
        ]);
        await _settle();
        expect(queue.shown?.modelName, "Model B");

        // A named model needs no further read; an unlisted one shows its id.
        await queue.reload();
        expect(catalogs, hasLength(2));
        queue.modelChanged(sessionId: "s", model: _model("c"));
        expect(queue.shown?.modelName, "c");
      },
    );
  });
}
