import "package:injectable/injectable.dart";

import "../foundation/platform/voice_mode_config_source.dart";

@lazySingleton
class VoiceModeConfigApi({required final VoiceModeConfigSource _source}) {
  Future<bool> fetchLiveEnabled() => _source.fetchLiveEnabled();

  Future<bool> fetchOnDeviceEnabled() => _source.fetchOnDeviceEnabled();

  Future<bool> fetchAdvancedModelEnabled() => _source.fetchAdvancedModelEnabled();
}
