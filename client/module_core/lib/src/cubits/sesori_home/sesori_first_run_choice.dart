import "package:sesori_shared/sesori_shared.dart";

/// What Sesori's first run offers to run on, from the harnesses the computer
/// reports, and which tools sit behind "Other options" ([others]).
///
/// Tools are in pick order: Claude Code, Codex, OpenCode, then the rest as the
/// bridge lists them.
sealed class const SesoriFirstRunChoice({required final List<SesoriEligibleHarness> others}) {
  factory of({required List<SesoriEligibleHarness> harnesses}) {
    final ordered = [
      for (var rank = 0; rank <= _otherRank; rank++) ...harnesses.where((harness) => _rankOf(harness) == rank),
    ];
    final ready = ordered.where((harness) => harness.available).toList();
    final unavailable = ordered.where((harness) => !harness.available).toList();
    if (ready.length > 1) return SesoriFirstRunSeveralReady(ready: ready, others: unavailable);
    if (ready.singleOrNull case final single?) return SesoriFirstRunOneReady(ready: single, others: unavailable);
    // OpenCode keeps its own card, so a signed-out OpenCode is not "found".
    final signedOut = unavailable
        .where(
          (harness) =>
              harness.unavailableReason == SesoriHarnessUnavailableReason.signInRequired && !isOpenCode(harness),
        )
        .firstOrNull;
    return SesoriFirstRunNothingReady(
      signedOut: signedOut,
      others: [
        for (final harness in unavailable)
          // The cards already offer these: the found tool or the best pick, and OpenCode.
          if (harness != signedOut && !isOpenCode(harness) && (signedOut != null || !isBest(harness))) harness,
      ],
    );
  }

  /// Whether [harness] is one of the best picks, Claude Code or Codex.
  static bool isBest(SesoriEligibleHarness harness) => _rankOf(harness) < _openCodeRank;

  static bool isOpenCode(SesoriEligibleHarness harness) => _rankOf(harness) == _openCodeRank;
}

/// No tool is ready. [signedOut] is the best tool that is installed but signed
/// out, if any: it takes the best pick's place.
final class const SesoriFirstRunNothingReady({
  required final SesoriEligibleHarness? signedOut,
  required super.others,
}) extends SesoriFirstRunChoice;

final class const SesoriFirstRunOneReady({required final SesoriEligibleHarness ready, required super.others})
    extends SesoriFirstRunChoice;

/// Two or more tools are ready, best first.
final class const SesoriFirstRunSeveralReady({required final List<SesoriEligibleHarness> ready, required super.others})
    extends SesoriFirstRunChoice;

const _openCodeRank = 2;
const _otherRank = 3;

int _rankOf(SesoriEligibleHarness harness) => switch (harness.pluginId) {
  final id when id == Harness.claude.name => 0,
  final id when id == Harness.codex.name => 1,
  final id when id == Harness.opencode.name => _openCodeRank,
  _ => _otherRank,
};
