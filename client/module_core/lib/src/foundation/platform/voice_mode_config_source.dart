import "../models/voice/advanced_model.dart";

abstract interface class VoiceModeConfigSource() {
  /// The voice mode switch: whether dictation runs live.
  Future<bool> fetchLiveEnabled();

  /// Whether transcribing on the device is allowed. False sends every dictation to
  /// the server.
  Future<bool> fetchOnDeviceEnabled();

  /// Whether a dictation may run on Android's downloadable speech model. On only
  /// while the console has recently said so, so turning it off reaches everybody.
  Future<AdvancedModelSwitch> fetchAdvancedModelSwitch();
}
