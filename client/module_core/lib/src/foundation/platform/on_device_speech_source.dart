import "dart:typed_data";

import "../models/voice/advanced_model.dart";
import "../models/voice/voice_realtime.dart";

/// Which of the device's speech engines runs a dictation.
enum OnDeviceSpeechEngine() {
  /// The operating system's own recognizer.
  recognizer,

  /// Android's downloadable ML Kit model, on the few phones that support it.
  advancedModel,
}

/// The advanced model can't run a dictation yet, or not here at all, as [use] says.
/// [innerError] is the platform's original failure, kept for the logs.
final class const AdvancedModelNotReady({
  required final AdvancedModelUse use,
  required final Object innerError,
}) implements Exception {
  @override
  String toString() => "AdvancedModelNotReady(${use.name}): ${innerError.toString()}";
}

/// The operating system's own speech engine, which keeps audio on the device.
abstract interface class OnDeviceSpeechSource() {
  /// Whether to try a dictation on the device. On iOS, when only the language
  /// model is missing, this starts its download and answers false. On Android,
  /// an available recognizer may reject a missing model and request it for later.
  Future<bool> prepare();

  /// Downloads the [OnDeviceSpeechEngine.advancedModel] in the background when this
  /// phone supports it, lacks it and is on an unmetered network.
  Future<void> prepareAdvancedModel();

  /// Starts the engine, which then accepts PCM16 mono audio at [sampleRate]. Only
  /// one session runs at a time, so this throws while another is open.
  ///
  /// Throws when [engine] can't run here, with an [AdvancedModelNotReady] when the
  /// advanced model isn't available or downloaded.
  ///
  /// The engine should lean towards [preferredWords], where it can. They name the
  /// user's own agents and profiles, so they never leave the device or reach a log.
  Future<OnDeviceSpeechSession> open({
    required OnDeviceSpeechEngine engine,
    required VoiceRealtimeSampleRate sampleRate,
    required List<String> preferredWords,
  });
}

abstract interface class OnDeviceSpeechSession() {
  /// Ends with [OnDeviceSpeechCompleted] or [OnDeviceSpeechFailed], and is silent
  /// after [cancel].
  Stream<OnDeviceSpeechEvent> get events;

  /// A delivery that fails arrives as [OnDeviceSpeechFailed]. A frame sent after the
  /// session ended is dropped.
  void sendAudio({required Uint8List frame});

  /// No more audio is coming.
  void finish();

  /// Stops the engine and discards what it has. Safe to call more than once.
  Future<void> cancel();
}

sealed class const OnDeviceSpeechEvent();

/// The engine's words, without any spacing between events. Empty strings are real
/// values here, as in [VoiceRealtimeWords].
final class const OnDeviceSpeechWords({
  /// New final words, to add to those before.
  required final String confirmedDelta,

  /// Replaces the previous tentative words.
  required final String provisional,
}) extends OnDeviceSpeechEvent;

final class const OnDeviceSpeechCompleted() extends OnDeviceSpeechEvent;

/// [cause] is the original failure, kept for the logs.
final class const OnDeviceSpeechFailed({required final Object cause}) extends OnDeviceSpeechEvent;
