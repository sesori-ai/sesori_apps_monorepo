import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "sesori_computer_state.freezed.dart";

/// What Sesori looks like on the computer the app works on.
@Freezed()
sealed class const SesoriComputerState._() with _$SesoriComputerState {
  /// Not known yet: no computer is connected, or the one being switched to
  /// has not answered.
  const factory pending() = SesoriComputerPending;

  /// The computer's bridge, at [bridgeVersion], predates Sesori 2.0 and must
  /// be updated first. [bridgeKind] decides how the user updates it.
  const factory bridgeOutdated({
    required String bridgeId,
    required String bridgeVersion,
    required BridgeKind bridgeKind,
  }) = SesoriComputerBridgeOutdated;

  /// Sesori's state could not be loaded from the computer.
  const factory loadFailed({required String bridgeId}) = SesoriComputerLoadFailed;

  /// Sesori is not set up on the computer yet; it can run on one of
  /// [eligibleHarnesses].
  const factory notSetUp({
    required String bridgeId,
    required List<SesoriEligibleHarness> eligibleHarnesses,
  }) = SesoriComputerNotSetUp;

  /// Sesori is set up on the computer as [sesori], and [openProfile], one of
  /// its profiles, is the one the app shows.
  const factory ready({
    required String bridgeId,
    required SesoriState sesori,
    required SesoriProfileSummary openProfile,
  }) = SesoriComputerReady;

  /// The computer this state describes, or `null` while none is known.
  String? get bridgeId => switch (this) {
    SesoriComputerPending() => null,
    SesoriComputerBridgeOutdated(:final bridgeId) ||
    SesoriComputerLoadFailed(:final bridgeId) ||
    SesoriComputerNotSetUp(:final bridgeId) ||
    SesoriComputerReady(:final bridgeId) => bridgeId,
  };
}

/// The Sesori profile open on a computer.
@Freezed()
sealed class SesoriProfileSelection with _$SesoriProfileSelection {
  const factory({required String bridgeId, required String profileId}) = _SesoriProfileSelection;
}
