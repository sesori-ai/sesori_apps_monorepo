import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../sesori_home/sesori_home_state.dart";

part "sesori_new_profile_state.freezed.dart";

/// A new Sesori profile's own first run: a name, then the harness its
/// orchestrator runs on.
@Freezed()
sealed class SesoriNewProfileState with _$SesoriNewProfileState {
  /// Sesori is not ready on the computer the app works on, so no profile can
  /// be added there now.
  const factory unavailable() = SesoriNewProfileUnavailable;

  /// Picking one of [eligibleHarnesses]; [setup] is how far that pick got.
  const factory picking({
    required List<SesoriEligibleHarness> eligibleHarnesses,
    required SesoriFirstRunSetup setup,
  }) = SesoriNewProfilePicking;
}
