import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_profile_service.dart";
import "../sesori_home/sesori_home_state.dart";
import "sesori_new_profile_state.dart";

/// Adds a Sesori profile to the computer the app works on: its own first run,
/// on one of the harnesses Sesori can run on there. The new profile opens
/// once it is added, and the state turns [SesoriNewProfileAdded].
class SesoriNewProfileCubit({required final SesoriProfileService _profileService})
    extends Cubit<SesoriNewProfileState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<SesoriProfileSummary> _keptSubscription;

  this : super(_toState(computer: _profileService.computer.value, previous: null)) {
    _computerSubscription = _profileService.computer.skip(1).listen((computer) {
      emit(_toState(computer: computer, previous: state));
    });
    // An add whose answer the connection lost opens its profile once the
    // bridge lists it after the reconnect.
    _keptSubscription = _profileService.keptProfileAdds.listen((profile) {
      final now = state;
      if (now is! SesoriNewProfilePicking) return;
      switch (now.setup) {
        case SesoriFirstRunSettingUp(:final pluginId) || SesoriFirstRunFailed(:final pluginId)
            when pluginId == profile.pluginId:
          emit(SesoriNewProfileState.added(eligibleHarnesses: now.eligibleHarnesses, pluginId: pluginId));
        case _:
          break;
      }
    });
  }

  /// Loads Sesori's state on the computer again, such as once harness
  /// settings close, so a harness set up there can be picked.
  Future<void> refresh() => _profileService.refresh();

  /// Adds the profile [profileName] with its orchestrator on [pluginId]; it
  /// is then the open profile and the state turns [SesoriNewProfileAdded]. A
  /// failure is shown on the picker, where another pick tries again.
  Future<void> create({required String profileName, required String pluginId}) async {
    final current = state;
    if (current is! SesoriNewProfilePicking || current.setup is SesoriFirstRunSettingUp) return;
    final attempt = SesoriFirstRunSetup.settingUp(pluginId: pluginId);
    emit(current.copyWith(setup: attempt));
    final response = await _profileService.addProfile(profileName: profileName.trim(), pluginId: pluginId);
    if (isClosed) return;
    final now = state;
    switch (response) {
      case SuccessResponse():
        final harnesses = switch (now) {
          SesoriNewProfilePicking(:final eligibleHarnesses) ||
          SesoriNewProfileAdded(:final eligibleHarnesses) => eligibleHarnesses,
          SesoriNewProfileUnavailable() => const <SesoriEligibleHarness>[],
        };
        emit(SesoriNewProfileState.added(eligibleHarnesses: harnesses, pluginId: pluginId));
      case ErrorResponse(:final error):
        logw("Could not add a Sesori profile on $pluginId", error);
        // Only the attempt still shown fails; a computer switch may have
        // reset the picker since.
        if (now is SesoriNewProfilePicking && now.setup == attempt) {
          emit(now.copyWith(setup: SesoriFirstRunSetup.failed(pluginId: pluginId)));
        }
    }
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await _keptSubscription.cancel();
    await super.close();
  }
}

/// Keeps a pick in flight, or an added profile, across computer updates.
SesoriNewProfileState _toState({required SesoriComputerState computer, required SesoriNewProfileState? previous}) =>
    switch ((computer, previous)) {
      (_, final SesoriNewProfileAdded added) => added,
      (SesoriComputerReady(:final sesori), _) => SesoriNewProfileState.picking(
        eligibleHarnesses: sesori.eligibleHarnesses,
        setup: switch (previous) {
          SesoriNewProfilePicking(:final setup) => setup,
          _ => const SesoriFirstRunSetup.idle(),
        },
      ),
      (
        SesoriComputerPending() ||
            SesoriComputerBridgeOutdated() ||
            SesoriComputerLoadFailed() ||
            SesoriComputerNotSetUp(),
        _,
      ) =>
        const SesoriNewProfileState.unavailable(),
    };
