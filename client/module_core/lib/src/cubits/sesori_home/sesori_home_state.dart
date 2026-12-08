import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "sesori_home_state.freezed.dart";

/// What Sesori's home shows for the computer the app works on.
@Freezed()
sealed class SesoriHomeState with _$SesoriHomeState {
  /// The computer has not answered yet.
  const factory loading() = SesoriHomeLoading;

  /// The computer's bridge, at [bridgeVersion], must be updated before it can
  /// run Sesori; [bridgeKind] decides how.
  const factory bridgeUpdateRequired({required String bridgeVersion, required BridgeKind bridgeKind}) =
      SesoriHomeBridgeUpdateRequired;

  /// Sesori could not be loaded; `retry` tries again.
  const factory loadFailed() = SesoriHomeLoadFailed;

  /// Sesori is not set up on the computer; the first run picks one of
  /// [eligibleHarnesses].
  const factory firstRun({required List<SesoriEligibleHarness> eligibleHarnesses}) = SesoriHomeFirstRun;

  /// Sesori's chat for the open [profile].
  const factory chat({required SesoriProfileSummary profile}) = SesoriHomeChat;
}
