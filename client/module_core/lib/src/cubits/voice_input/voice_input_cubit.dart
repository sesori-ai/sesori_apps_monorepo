import "package:bloc/bloc.dart";

import "../../foundation/models/voice/advanced_model.dart";
import "../../foundation/models/voice/voice_input_state.dart";
import "../../services/voice_dictation.dart";
import "voice_input.dart";

/// The voice input of one text, which ends with whoever shows it.
class VoiceInputCubit({
  required final VoiceDictation _dictation,
}) extends Cubit<VoiceInputState> implements VoiceInput {
  this : super(const VoiceInputState.idle()) {
    _dictation.states.listen(emit);
  }

  @override
  Stream<double> get amplitudeStream => _dictation.amplitudeStream;

  @override
  bool get isWaiting => _dictation.isWaiting;

  /// Which engine wrote the dictation that just completed, only for a try of the
  /// advanced model.
  AdvancedModelUse? get advancedModelUse => _dictation.advancedModelUse;

  @override
  Future<void> startRecording() => _dictation.startRecording();

  @override
  Future<void> stopAndTranscribe({required bool limitReached}) =>
      _dictation.stopAndTranscribe(limitReached: limitReached);

  Future<void> retry() => _dictation.retry();

  @override
  Future<void> cancel() => _dictation.cancel();

  Future<void> discard() => _dictation.discard();

  void acknowledgeOutcome() => _dictation.acknowledgeOutcome();

  @override
  Future<void> close() async {
    await _dictation.close();
    return await super.close();
  }
}
