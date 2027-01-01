import "package:injectable/injectable.dart";

import "../foundation/models/voice/advanced_model.dart";
import "../foundation/platform/voice_mode_config_source.dart";

@lazySingleton
class VoiceModeConfigApi({required final VoiceModeConfigSource _source}) {
  Future<bool> fetchLiveEnabled() => _source.fetchLiveEnabled();

  Future<bool> fetchOnDeviceEnabled() => _source.fetchOnDeviceEnabled();

  Future<AdvancedModelSwitch> fetchAdvancedModelSwitch() => _source.fetchAdvancedModelSwitch();
}
