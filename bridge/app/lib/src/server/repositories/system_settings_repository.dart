import '../api/system_settings_api.dart';

class SystemSettingsRepository({required final SystemSettingsApi _api}) {
  Future<void> openFullDiskAccess() => _api.openFullDiskAccess();
}
