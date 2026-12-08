import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";

import "../../logging/logging.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/sesori_profile_service.dart";
import "../sesori_home/sesori_home_state.dart";
import "sesori_new_profile_state.dart";

/// Adds a Sesori profile to the computer the app works on: its own first run,
/// on one of the harnesses Sesori can run on there. The new profile opens
/// once it is added.
class SesoriNewProfileCubit({required final SesoriProfileService _profileService})
    extends Cubit<SesoriNewProfileState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;

  this : super(_toState(computer: _profileService.computer.value, previous: null)) {
    _computerSubscription = _profileService.computer.skip(1).listen((computer) {
      emit(_toState(computer: computer, previous: state));
    });
  }

  /// Loads Sesori's state on the computer again, such as once harness
  /// settings close, so a harness set up there can be picked.
  Future<void> refresh() => _profileService.refresh();

  /// Adds the profile [profileName] with its orchestrator on [pluginId], and
  /// answers whether it was added; it is then the open profile. A failure is
  /// shown on the picker, where another pick tries again. The pick stays
  /// under way after success, so the picker holds still while it closes.
  Future<bool> create({required String profileName, required String pluginId}) async {
    final current = state;
    if (current is! SesoriNewProfilePicking || current.setup is SesoriFirstRunSettingUp) return false;
    final attempt = SesoriFirstRunSetup.settingUp(pluginId: pluginId);
    emit(current.copyWith(setup: attempt));
    final response = await _profileService.addProfile(profileName: profileName.trim(), pluginId: pluginId);
    switch (response) {
      case SuccessResponse():
        return true;
      case ErrorResponse(:final error):
        logw("Could not add a Sesori profile on $pluginId", error);
        // Only the attempt still shown fails; a computer switch may have
        // reset the picker since.
        final now = state;
        if (!isClosed && now is SesoriNewProfilePicking && now.setup == attempt) {
          emit(now.copyWith(setup: SesoriFirstRunSetup.failed(pluginId: pluginId)));
        }
        return false;
    }
  }

  @override
  Future<void> close() async {
    await _computerSubscription.cancel();
    await super.close();
  }
}

/// Keeps a pick in flight across computer updates.
SesoriNewProfileState _toState({required SesoriComputerState computer, required SesoriNewProfileState? previous}) =>
    switch (computer) {
      SesoriComputerReady(:final sesori) => SesoriNewProfileState.picking(
        eligibleHarnesses: sesori.eligibleHarnesses,
        setup: switch (previous) {
          SesoriNewProfilePicking(:final setup) => setup,
          _ => const SesoriFirstRunSetup.idle(),
        },
      ),
      SesoriComputerPending() ||
      SesoriComputerBridgeOutdated() ||
      SesoriComputerLoadFailed() ||
      SesoriComputerNotSetUp() => const SesoriNewProfileState.unavailable(),
    };
