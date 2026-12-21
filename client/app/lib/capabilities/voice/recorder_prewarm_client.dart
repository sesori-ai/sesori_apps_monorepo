import "package:flutter/foundation.dart";
import "package:flutter/services.dart";
import "package:injectable/injectable.dart";

@lazySingleton
class RecorderPrewarmClient() {
  static const _channel = MethodChannel("com.sesori.app/recorder-prewarm");

  Future<void> prewarm({
    required int sampleRate,
    required int bitRate,
    required int numChannels,
  }) async {
    await _channel.invokeMethod<void>("prewarm", {
      "sampleRate": sampleRate,
      "bitRate": bitRate,
      "numChannels": numChannels,
    });
  }

  /// Remembers the iOS audio session's category, mode and options, so a
  /// voice call can put them back with [restoreAudioSession]. Android has no
  /// such session.
  Future<void> saveAudioSession() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    await _channel.invokeMethod<void>("saveAudioSession");
  }

  /// Puts back what [saveAudioSession] remembered, once.
  Future<void> restoreAudioSession() async {
    if (defaultTargetPlatform != TargetPlatform.iOS) return;
    await _channel.invokeMethod<void>("restoreAudioSession");
  }
}
