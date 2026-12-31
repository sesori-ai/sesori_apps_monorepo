import "package:injectable/injectable.dart";

import "../foundation/models/voice/voice_realtime.dart";
import "../foundation/platform/on_device_speech_source.dart";

@lazySingleton
class OnDeviceSpeechApi({required final OnDeviceSpeechSource _source}) {
  Future<bool> prepare() => _source.prepare();

  Future<void> prepareAdvancedModel() => _source.prepareAdvancedModel();

  Future<OnDeviceSpeechSession> open({
    required OnDeviceSpeechEngine engine,
    required VoiceRealtimeSampleRate sampleRate,
    required List<String> preferredWords,
  }) => _source.open(engine: engine, sampleRate: sampleRate, preferredWords: preferredWords);
}
