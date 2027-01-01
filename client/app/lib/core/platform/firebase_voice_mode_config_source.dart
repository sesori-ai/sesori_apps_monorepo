import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "../di/firebase_register_module.dart";
import "firebase_remote_config_client.dart";
import "remote_config_flags.dart";

@firebaseEnabledEnvironment
@LazySingleton(as: VoiceModeConfigSource)
class FirebaseVoiceModeConfigSource({
  required final FirebaseRemoteConfigClient _remoteConfigClient,
}) implements VoiceModeConfigSource {
  @override
  Future<bool> fetchLiveEnabled() => _remoteConfigClient.getBool(config: BoolRemoteConfig.voiceLiveEnabled);

  @override
  Future<bool> fetchOnDeviceEnabled() => _remoteConfigClient.getBool(config: BoolRemoteConfig.voiceOnDeviceEnabled);

  @override
  Future<AdvancedModelSwitch> fetchAdvancedModelSwitch() async {
    final value = await _remoteConfigClient.getConfirmedString(config: StringRemoteConfig.voiceAdvancedModel);
    switch (value) {
      case null || "off":
        return AdvancedModelSwitch.off;
      case "on":
        return AdvancedModelSwitch.on;
      case "on_show_use":
        return AdvancedModelSwitch.onShowingUse;
      default:
        logw("Unknown Remote Config value for ${StringRemoteConfig.voiceAdvancedModel.key}; leaving it off");
        return AdvancedModelSwitch.off;
    }
  }
}
