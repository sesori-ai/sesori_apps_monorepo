import "package:app_settings/app_settings.dart";
import "package:injectable/injectable.dart";

/// Injectable seam around app_settings' static plugin API.
@lazySingleton
class AppSettingsClient() {
  Future<void> openAppSettings({required AppSettingsType type}) => AppSettings.openAppSettings(type: type);
}
