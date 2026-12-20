import '../api/system_settings_api.dart';

class SystemSettingsRepository({required final SystemSettingsApi _api}) {
  Future<void> open({required SystemSettingsPane pane}) => _api.open(pane: pane);
}
