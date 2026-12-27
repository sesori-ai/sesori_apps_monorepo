import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../repositories/models/inbox_counts.dart";

part "sesori_home_state.freezed.dart";

/// What Sesori's home shows for the computer the app works on.
@Freezed()
sealed class SesoriHomeState with _$SesoriHomeState {
  /// The computer has not answered yet. While [setupUnconfirmed], the first
  /// setup may still be ahead, so nothing says yet that the chat comes next.
  const factory loading({required bool setupUnconfirmed}) = SesoriHomeLoading;

  /// The computer's bridge, at [bridgeVersion], must be updated before it can
  /// run Sesori; [bridgeKind] decides how.
  const factory bridgeUpdateRequired({required String bridgeVersion, required BridgeKind bridgeKind}) =
      SesoriHomeBridgeUpdateRequired;

  /// Sesori could not be loaded; `retry` tries again.
  const factory loadFailed() = SesoriHomeLoadFailed;

  /// Sesori is not set up on the computer; the first run picks one of
  /// [eligibleHarnesses], and [setup] is how far that pick got.
  const factory firstRun({
    required List<SesoriEligibleHarness> eligibleHarnesses,
    required SesoriFirstRunSetup setup,
  }) = SesoriHomeFirstRun;

  /// Sesori's chat for the open [profile], with the counts of its tabs once
  /// they have loaded.
  const factory chat({required SesoriProfileSummary profile, required InboxCounts? counts}) = SesoriHomeChat;
}

/// The first run's setup, started by picking a harness.
@Freezed()
sealed class SesoriFirstRunSetup with _$SesoriFirstRunSetup {
  /// Nothing picked yet.
  const factory idle() = SesoriFirstRunIdle;

  /// Sesori is starting on [pluginId]. It can take a while: the harness may
  /// have to start first.
  const factory settingUp({required String pluginId}) = SesoriFirstRunSettingUp;

  /// Sesori could not start on [pluginId]; another pick tries again.
  const factory failed({required String pluginId}) = SesoriFirstRunFailed;
}
