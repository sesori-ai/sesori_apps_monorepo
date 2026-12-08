import "dart:async";

import "package:bloc/bloc.dart";

import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_profile_service.dart";
import "sesori_home_state.dart";

/// Sesori's home: follows Sesori on the computer the app works on, through
/// computer switches, profile switches and bridge updates.
class SesoriHomeCubit({required final SesoriProfileService _profileService}) extends Cubit<SesoriHomeState> {
  late final StreamSubscription<SesoriComputerState> _subscription;

  this : super(_toHomeState(computer: _profileService.computer.value)) {
    _subscription = _profileService.computer.skip(1).listen((computer) {
      if (!isClosed) emit(_toHomeState(computer: computer));
    });
  }

  /// Loads Sesori again after a failed load.
  Future<void> retry() => _profileService.refresh();

  @override
  Future<void> close() async {
    await _subscription.cancel();
    await super.close();
  }
}

SesoriHomeState _toHomeState({required SesoriComputerState computer}) => switch (computer) {
  SesoriComputerPending() => const SesoriHomeState.loading(),
  SesoriComputerBridgeOutdated(:final bridgeVersion, :final bridgeKind) => SesoriHomeState.bridgeUpdateRequired(
    bridgeVersion: bridgeVersion,
    bridgeKind: bridgeKind,
  ),
  SesoriComputerLoadFailed() => const SesoriHomeState.loadFailed(),
  SesoriComputerNotSetUp(:final eligibleHarnesses) => SesoriHomeState.firstRun(eligibleHarnesses: eligibleHarnesses),
  SesoriComputerReady(:final openProfile) => SesoriHomeState.chat(profile: openProfile),
};
