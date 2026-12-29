import "package:bloc/bloc.dart";

import "../../foundation/models/voice/voice_input_state.dart";

/// One text's voice input, as its microphone uses it.
abstract interface class VoiceInput() implements StateStreamable<VoiceInputState> {
  Stream<double> get amplitudeStream;

  /// Whether a start still waits for the microphone, so it can be cancelled.
  bool get isWaiting;

  Future<void> startRecording();

  Future<void> stopAndTranscribe({required bool limitReached});

  Future<void> cancel();
}
