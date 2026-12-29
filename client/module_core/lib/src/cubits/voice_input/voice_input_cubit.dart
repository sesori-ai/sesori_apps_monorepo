import "dart:async";

import "package:bloc/bloc.dart";

import "../../foundation/models/voice/voice_input_state.dart";
import "../../services/voice_dictation.dart";
import "../../services/voice_transcription_service.dart";
import "voice_input.dart";

/// The voice input of one text, which ends with whoever shows it.
class VoiceInputCubit({
  required VoiceTranscriptionService service,
  required VoiceTranscriptionSession session,
}) extends Cubit<VoiceInputState> implements VoiceInput {
  final VoiceDictation _dictation = VoiceDictation(service: service, session: session);

  this : super(const VoiceInputState.idle()) {
    _dictation.states.listen(emit);
  }

  @override
  Stream<double> get amplitudeStream => _dictation.amplitudeStream;

  @override
  bool get isWaiting => _dictation.isWaiting;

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
