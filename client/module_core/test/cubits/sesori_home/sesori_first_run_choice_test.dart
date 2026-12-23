import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

SesoriEligibleHarness _harness({
  required String pluginId,
  required bool available,
  required SesoriHarnessUnavailableReason? reason,
}) => SesoriEligibleHarness(
  pluginId: pluginId,
  name: pluginId,
  available: available,
  unavailableReason: available ? null : reason,
);

/// The bridge's list, in its own order, with [ready] available and
/// [signedOut] needing sign-in; [checking] is still checked and the rest are
/// not installed.
List<SesoriEligibleHarness> _harnesses({
  Set<String> ready = const {},
  Set<String> signedOut = const {},
  Set<String> checking = const {},
}) => [
  for (final id in const ["cursor", "codex", "opencode", "pi", "claude", "hermes"])
    _harness(
      pluginId: id,
      available: ready.contains(id),
      reason: switch (id) {
        _ when signedOut.contains(id) => SesoriHarnessUnavailableReason.signInRequired,
        _ when checking.contains(id) => SesoriHarnessUnavailableReason.checking,
        _ => SesoriHarnessUnavailableReason.notInstalled,
      },
    ),
];

List<String> _ids(List<SesoriFirstRunTool> tools) => [for (final tool in tools) tool.pluginId];

SesoriFirstRunChoice _choiceOf({
  required List<SesoriEligibleHarness> harnesses,
  SesoriFirstRunSetup setup = const SesoriFirstRunSetup.idle(),
}) => SesoriFirstRunChoice.of(harnesses: harnesses, setup: setup);

void main() {
  test("with nothing ready, the best picks and OpenCode have cards and the rest are other options", () {
    final choice = _choiceOf(harnesses: _harnesses());

    expect(choice, isA<SesoriFirstRunNothingReady>().having((choice) => choice.signedOut, "signedOut", isNull));
    expect(_ids(choice.others), ["cursor", "pi", "hermes"]);
  });

  test("the tiers of tools still being checked are known, so their cards offer nothing yet", () {
    expect(
      _choiceOf(harnesses: _harnesses(checking: {"codex", "opencode"})),
      isA<SesoriFirstRunNothingReady>().having((choice) => choice.checking, "checking", {
        SesoriFirstRunTier.best,
        SesoriFirstRunTier.freeModels,
      }),
    );
    expect(
      _choiceOf(harnesses: _harnesses()),
      isA<SesoriFirstRunNothingReady>().having((choice) => choice.checking, "checking", isEmpty),
    );
  });

  test("a signed-out best tool is found, and the other best tool joins the other options", () {
    final choice = _choiceOf(harnesses: _harnesses(signedOut: {"codex", "claude"}));

    expect(
      choice,
      isA<SesoriFirstRunNothingReady>().having((choice) => choice.signedOut?.pluginId, "signedOut", "claude"),
    );
    expect(_ids(choice.others), ["codex", "cursor", "pi", "hermes"]);
  });

  test("a signed-out OpenCode keeps its own card", () {
    final choice = _choiceOf(harnesses: _harnesses(signedOut: {"opencode"}));

    expect(choice, isA<SesoriFirstRunNothingReady>().having((choice) => choice.signedOut, "signedOut", isNull));
    expect(_ids(choice.others), isNot(contains("opencode")));
  });

  test("a signed-out tool that is not a best pick is found too", () {
    final choice = _choiceOf(harnesses: _harnesses(signedOut: {"pi"}));

    expect(choice, isA<SesoriFirstRunNothingReady>().having((choice) => choice.signedOut?.pluginId, "signedOut", "pi"));
    // With the found tool on the left card, the best picks move to the other options.
    expect(_ids(choice.others), ["claude", "codex", "cursor", "hermes"]);
  });

  test("one ready tool is offered alone, with every other tool behind other options", () {
    final choice = _choiceOf(harnesses: _harnesses(ready: {"pi"}));

    expect(choice, isA<SesoriFirstRunOneReady>().having((choice) => choice.ready.pluginId, "ready", "pi"));
    expect(_ids(choice.others), ["claude", "codex", "opencode", "cursor", "hermes"]);
  });

  test("several ready tools come best first", () {
    final choice = _choiceOf(harnesses: _harnesses(ready: {"cursor", "opencode", "claude"}));

    expect(
      choice,
      isA<SesoriFirstRunSeveralReady>().having((choice) => _ids(choice.ready), "ready", [
        "claude",
        "opencode",
        "cursor",
      ]),
    );
    expect(_ids(choice.others), ["codex", "pi", "hermes"]);
  });
  test("several ready tools start on the best one, marked Best", () {
    final choice = _choiceOf(harnesses: _harnesses(ready: {"cursor", "codex"}));

    expect(
      choice,
      isA<SesoriFirstRunSeveralReady>()
          .having((choice) => choice.selected.pluginId, "selected", "codex")
          .having((choice) => choice.recommended?.pluginId, "recommended", "codex"),
    );
  });

  test("several ready tools without a best pick mark none as Best", () {
    final choice = _choiceOf(harnesses: _harnesses(ready: {"cursor", "opencode"}));

    expect(choice, isA<SesoriFirstRunSeveralReady>().having((choice) => choice.recommended, "recommended", isNull));
  });

  test("a failed pick stays selected, so trying again uses it", () {
    final choice = _choiceOf(
      harnesses: _harnesses(ready: {"claude", "opencode", "cursor"}),
      setup: const SesoriFirstRunSetup.failed(pluginId: "opencode"),
    );

    expect(
      choice,
      isA<SesoriFirstRunSeveralReady>().having((choice) => choice.selected.pluginId, "selected", "opencode"),
    );
  });

  test("a failed pick that is no longer ready falls back to the best one", () {
    final choice = _choiceOf(
      harnesses: _harnesses(ready: {"claude", "cursor"}),
      setup: const SesoriFirstRunSetup.failed(pluginId: "opencode"),
    );

    expect(
      choice,
      isA<SesoriFirstRunSeveralReady>().having((choice) => choice.selected.pluginId, "selected", "claude"),
    );
  });

  group("tool facts", () {
    SesoriFirstRunTool tool({
      required String pluginId,
      required bool available,
      required SesoriHarnessUnavailableReason? reason,
    }) => SesoriFirstRunTool.of(
      harness: _harness(pluginId: pluginId, available: available, reason: reason),
    );

    test("tiers come from the tool", () {
      expect(tool(pluginId: "claude", available: true, reason: null).tier, SesoriFirstRunTier.best);
      expect(tool(pluginId: "codex", available: true, reason: null).tier, SesoriFirstRunTier.best);
      expect(tool(pluginId: "opencode", available: true, reason: null).tier, SesoriFirstRunTier.freeModels);
      expect(tool(pluginId: "pi", available: true, reason: null).tier, SesoriFirstRunTier.other);
    });

    test("the action follows readiness and the bridge's reason", () {
      final ready = tool(pluginId: "codex", available: true, reason: null);
      expect((ready.action, ready.ready, ready.unavailableReason), (SesoriFirstRunAction.use, true, null));
      expect(
        tool(pluginId: "codex", available: false, reason: SesoriHarnessUnavailableReason.signInRequired).action,
        SesoriFirstRunAction.signIn,
      );
      expect(
        tool(pluginId: "pi", available: false, reason: SesoriHarnessUnavailableReason.notInstalled).action,
        SesoriFirstRunAction.install,
      );
      expect(
        tool(pluginId: "pi", available: false, reason: SesoriHarnessUnavailableReason.checking).action,
        SesoriFirstRunAction.wait,
      );
      final outdated = tool(pluginId: "pi", available: false, reason: SesoriHarnessUnavailableReason.outdated);
      expect(
        (outdated.action, outdated.ready, outdated.unavailableReason),
        (SesoriFirstRunAction.setUp, false, SesoriHarnessUnavailableReason.outdated),
      );
      // An older bridge gives no reason.
      expect(tool(pluginId: "pi", available: false, reason: null).action, SesoriFirstRunAction.setUp);
    });
  });
}
