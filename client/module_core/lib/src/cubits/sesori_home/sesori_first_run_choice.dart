import "package:sesori_shared/sesori_shared.dart";

import "sesori_home_state.dart";

/// Where Sesori's first run places a tool.
enum SesoriFirstRunTier() {
  /// Claude Code or Codex: the pick Sesori suggests most.
  best,

  /// OpenCode, which offers free models and needs no account.
  freeModels,

  /// Any other tool.
  other,
}

/// What a tool's button does on the first run.
enum SesoriFirstRunAction() {
  /// The tool is ready: Sesori starts on it.
  use,

  /// The tool is installed but signed out.
  signIn,

  /// The tool is not installed.
  install,

  /// The bridge still checks the tool: there is nothing to do until it knows.
  wait,

  /// Anything else keeps the tool from starting; its setup page says what.
  setUp,
}

/// What Sesori's first run knows about one AI tool. The view reads only these
/// facts, never the plugin ID.
///
/// It names no plan or account: the bridge reports none, and a ready Codex,
/// for one, may run on an API key rather than a ChatGPT plan.
final class const SesoriFirstRunTool({
  required final String pluginId,
  required final String name,
  required final SesoriFirstRunTier tier,
  required final SesoriFirstRunAction action,

  /// Why it cannot start now, as the bridge reported it; null while it is
  /// ready, and from an older bridge that gives no reason.
  required final SesoriHarnessUnavailableReason? unavailableReason,
}) {
  factory of({required SesoriEligibleHarness harness}) => SesoriFirstRunTool(
    pluginId: harness.pluginId,
    name: harness.name,
    tier: switch (harness.pluginId) {
      final id when SesoriFirstRunChoice.bestPluginIds.contains(id) => SesoriFirstRunTier.best,
      final id when id == SesoriFirstRunChoice.freeModelsPluginId => SesoriFirstRunTier.freeModels,
      _ => SesoriFirstRunTier.other,
    },
    action: harness.available
        ? SesoriFirstRunAction.use
        : switch (harness.unavailableReason) {
            SesoriHarnessUnavailableReason.signInRequired => SesoriFirstRunAction.signIn,
            SesoriHarnessUnavailableReason.notInstalled => SesoriFirstRunAction.install,
            SesoriHarnessUnavailableReason.checking => SesoriFirstRunAction.wait,
            SesoriHarnessUnavailableReason.installing ||
            SesoriHarnessUnavailableReason.outdated ||
            SesoriHarnessUnavailableReason.unusable ||
            SesoriHarnessUnavailableReason.failed ||
            SesoriHarnessUnavailableReason.stopping ||
            SesoriHarnessUnavailableReason.turnedOff ||
            SesoriHarnessUnavailableReason.setupUnknown ||
            SesoriHarnessUnavailableReason.unknown ||
            null => SesoriFirstRunAction.setUp,
          },
    unavailableReason: harness.available ? null : harness.unavailableReason,
  );

  bool get ready => action == SesoriFirstRunAction.use;
}

/// What Sesori's first run offers to run on, from the harnesses the computer
/// reports, and which tools sit behind "Other options" ([others]).
///
/// Tools are in pick order: Claude Code, Codex, OpenCode, then the rest as the
/// bridge lists them.
sealed class const SesoriFirstRunChoice({required final List<SesoriFirstRunTool> others}) {
  /// [setup] keeps a failed pick selected, so trying again uses it.
  factory of({required List<SesoriEligibleHarness> harnesses, required SesoriFirstRunSetup setup}) {
    final tools = [for (final harness in harnesses) SesoriFirstRunTool.of(harness: harness)];
    final ordered = [
      for (final tier in SesoriFirstRunTier.values)
        if (tier == SesoriFirstRunTier.best)
          for (final id in bestPluginIds) ...tools.where((tool) => tool.pluginId == id)
        else
          ...tools.where((tool) => tool.tier == tier),
    ];
    final ready = ordered.where((tool) => tool.ready).toList();
    final unavailable = ordered.where((tool) => !tool.ready).toList();
    if (ready.length > 1) {
      final lastPick = switch (setup) {
        SesoriFirstRunFailed(:final pluginId) || SesoriFirstRunSettingUp(:final pluginId) => pluginId,
        SesoriFirstRunIdle() => null,
      };
      return SesoriFirstRunSeveralReady(
        ready: ready,
        selected: ready.where((tool) => tool.pluginId == lastPick).firstOrNull ?? ready.first,
        others: unavailable,
      );
    }
    if (ready.singleOrNull case final single?) return SesoriFirstRunOneReady(ready: single, others: unavailable);
    // OpenCode keeps its own card, so a signed-out OpenCode is not "found".
    final signedOut = unavailable
        .where((tool) => tool.action == SesoriFirstRunAction.signIn && tool.tier != SesoriFirstRunTier.freeModels)
        .firstOrNull;
    return SesoriFirstRunNothingReady(
      signedOut: signedOut,
      checking: {
        for (final tool in unavailable)
          if (tool.action == SesoriFirstRunAction.wait) tool.tier,
      },
      others: [
        for (final tool in unavailable)
          // The cards already offer these: the found tool or the best pick, and OpenCode.
          if (tool != signedOut &&
              tool.tier != SesoriFirstRunTier.freeModels &&
              (signedOut != null || tool.tier != SesoriFirstRunTier.best))
            tool,
      ],
    );
  }

  /// The best picks, Claude Code then Codex, that the first card offers while
  /// nothing is ready.
  static final bestPluginIds = [Harness.claude.name, Harness.codex.name];

  /// OpenCode, which has its own card while nothing is ready.
  static final freeModelsPluginId = Harness.opencode.name;
}

/// No tool is ready. [signedOut] is the best tool that is installed but signed
/// out, if any: it takes the best pick's place. [checking] holds the tiers with
/// a tool the bridge still checks, which may turn out to be ready.
final class const SesoriFirstRunNothingReady({
  required final SesoriFirstRunTool? signedOut,
  required final Set<SesoriFirstRunTier> checking,
  required super.others,
}) extends SesoriFirstRunChoice;

final class const SesoriFirstRunOneReady({required final SesoriFirstRunTool ready, required super.others})
    extends SesoriFirstRunChoice;

/// Two or more tools are ready, best first. [selected] starts as the last
/// pick while it is still ready, otherwise the best one.
final class const SesoriFirstRunSeveralReady({
  required final List<SesoriFirstRunTool> ready,
  required final SesoriFirstRunTool selected,
  required super.others,
}) extends SesoriFirstRunChoice {
  /// The ready tool marked Best: the first, when it is a best pick.
  SesoriFirstRunTool? get recommended => switch (ready.first) {
    final tool when tool.tier == SesoriFirstRunTier.best => tool,
    _ => null,
  };
}
