import "dart:async";

import "package:bloc/bloc.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../logging/logging.dart";
import "../../services/models/sesori_computer_state.dart";
import "../../services/models/sesori_profile_add.dart";
import "../../services/sesori_profile_service.dart";
import "../sesori_home/sesori_home_state.dart";
import "sesori_new_profile_state.dart";

/// Adds a Sesori profile to the computer the app works on: its own first run,
/// on one of the harnesses Sesori can run on there. The new profile opens
/// once it is added, and the state turns [SesoriNewProfileAdded].
class SesoriNewProfileCubit({required final SesoriProfileService _profileService})
    extends Cubit<SesoriNewProfileState> {
  late final StreamSubscription<SesoriComputerState> _computerSubscription;
  late final StreamSubscription<SesoriKeptProfileAdd> _keptSubscription;

  /// This screen's latest pick, which the service may still answer after a
  /// reconnect.
  SesoriProfileAddAttempt? _attempt;

  this : super(_toState(computer: _profileService.computer.value, previous: null)) {
    _computerSubscription = _profileService.computer.skip(1).listen((computer) {
      emit(_toState(computer: computer, previous: state));
    });
    // An add whose answer the connection lost opens its profile once the
    // bridge lists it after the reconnect, whatever the picker shows by then.
    _keptSubscription = _profileService.keptProfileAdds.listen((kept) {
      if (!identical(kept.attempt, _attempt)) {
        logw("Ignoring kept profile ${kept.profile.id}: it belongs to another screen's add");
        return;
      }
      _emitAdded(pluginId: kept.profile.pluginId);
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
    final setup = SesoriFirstRunSetup.settingUp(pluginId: pluginId);
    emit(current.copyWith(setup: setup));
    final attempt = SesoriProfileAddAttempt(profileName: profileName.trim(), pluginId: pluginId);
    _attempt = attempt;
    final response = await _profileService.addProfile(attempt: attempt);
    if (isClosed) return;
    switch (response) {
      case SuccessResponse():
        _emitAdded(pluginId: pluginId);
      case ErrorResponse(:final error):
        logw("Could not add a Sesori profile on $pluginId", error);
        // Only the pick still shown fails; a computer switch may have reset
        // the picker since.
        final now = state;
        if (now is SesoriNewProfilePicking && now.setup == setup) {
          emit(now.copyWith(setup: SesoriFirstRunSetup.failed(pluginId: pluginId)));
        }
    }
  }

  void _emitAdded({required String pluginId}) {
    final harnesses = switch (state) {
      SesoriNewProfilePicking(:final eligibleHarnesses) ||
      SesoriNewProfileAdded(:final eligibleHarnesses) => eligibleHarnesses,
      SesoriNewProfileUnavailable() => const <SesoriEligibleHarness>[],
    };
    emit(SesoriNewProfileState.added(eligibleHarnesses: harnesses, pluginId: pluginId));
  }

  @override
  Future<void> close() async {
    // A profile that shows up after the screen closed is not opened for it.
    if (_attempt case final attempt?) _profileService.forgetAdd(attempt: attempt);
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
          null || SesoriNewProfileUnavailable() || SesoriNewProfileAdded() => const SesoriFirstRunSetup.idle(),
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
