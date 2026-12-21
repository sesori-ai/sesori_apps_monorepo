import "dart:async";

import "package:bloc/bloc.dart";

import "../../capabilities/voice/omnio_repository.dart";
import "omnio_voice_switch_state.dart";

/// The developer switch for the Omnio voice test. Settings shows it, and the
/// Sesori home shows its voice button while it is on. Both follow every
/// change, wherever it was made.
class OmnioVoiceSwitchCubit({required final OmnioRepository _repository}) extends Cubit<OmnioVoiceSwitchState> {
  StreamSubscription<bool>? _subscription;

  this : super(const OmnioVoiceSwitchChecking()) {
    unawaited(_load());
  }

  Future<void> _load() async {
    final allowed = await _repository.isAllowed();
    if (isClosed) return;
    if (!allowed) {
      emit(const OmnioVoiceSwitchHidden());
      return;
    }
    _subscription = _repository.watchEnabled().listen((enabled) => emit(OmnioVoiceSwitchShown(enabled: enabled)));
  }

  Future<void> setEnabled({required bool enabled}) => _repository.setEnabled(enabled: enabled);

  @override
  Future<void> close() async {
    await _subscription?.cancel();
    await super.close();
  }
}
