import "package:app_settings/app_settings.dart";
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

import "app_settings_client.dart";

@LazySingleton(as: SystemSettingsOpener)
class FlutterSystemSettingsOpener({required final AppSettingsClient _client}) implements SystemSettingsOpener {
  @override
  Future<void> openNotificationSettings() => _client.openAppSettings(type: AppSettingsType.notification);
}
