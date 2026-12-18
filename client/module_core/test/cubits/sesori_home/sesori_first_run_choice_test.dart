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
/// [signedOut] needing sign-in; the rest are not installed.
List<SesoriEligibleHarness> _harnesses({Set<String> ready = const {}, Set<String> signedOut = const {}}) => [
  for (final id in const ["cursor", "codex", "opencode", "pi", "claude", "hermes"])
    _harness(
      pluginId: id,
      available: ready.contains(id),
      reason: signedOut.contains(id)
          ? SesoriHarnessUnavailableReason.signInRequired
          : SesoriHarnessUnavailableReason.notInstalled,
    ),
];

List<String> _ids(List<SesoriEligibleHarness> harnesses) => [for (final harness in harnesses) harness.pluginId];

void main() {
  test("with nothing ready, the best picks and OpenCode have cards and the rest are other options", () {
    final choice = SesoriFirstRunChoice.of(harnesses: _harnesses());

    expect(choice, isA<SesoriFirstRunNothingReady>().having((choice) => choice.signedOut, "signedOut", isNull));
    expect(_ids(choice.others), ["cursor", "pi", "hermes"]);
  });

  test("a signed-out best tool is found, and the other best tool joins the other options", () {
    final choice = SesoriFirstRunChoice.of(harnesses: _harnesses(signedOut: {"codex", "claude"}));

    expect(
      choice,
      isA<SesoriFirstRunNothingReady>().having((choice) => choice.signedOut?.pluginId, "signedOut", "claude"),
    );
    expect(_ids(choice.others), ["codex", "cursor", "pi", "hermes"]);
  });

  test("a signed-out OpenCode keeps its own card", () {
    final choice = SesoriFirstRunChoice.of(harnesses: _harnesses(signedOut: {"opencode"}));

    expect(choice, isA<SesoriFirstRunNothingReady>().having((choice) => choice.signedOut, "signedOut", isNull));
    expect(_ids(choice.others), isNot(contains("opencode")));
  });

  test("a signed-out tool that is not a best pick is found too", () {
    final choice = SesoriFirstRunChoice.of(harnesses: _harnesses(signedOut: {"pi"}));

    expect(choice, isA<SesoriFirstRunNothingReady>().having((choice) => choice.signedOut?.pluginId, "signedOut", "pi"));
    // With the found tool on the left card, the best picks move to the other options.
    expect(_ids(choice.others), ["claude", "codex", "cursor", "hermes"]);
  });

  test("one ready tool is offered alone, with every other tool behind other options", () {
    final choice = SesoriFirstRunChoice.of(harnesses: _harnesses(ready: {"pi"}));

    expect(choice, isA<SesoriFirstRunOneReady>().having((choice) => choice.ready.pluginId, "ready", "pi"));
    expect(_ids(choice.others), ["claude", "codex", "opencode", "cursor", "hermes"]);
  });

  test("several ready tools come best first", () {
    final choice = SesoriFirstRunChoice.of(harnesses: _harnesses(ready: {"cursor", "opencode", "claude"}));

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
}
