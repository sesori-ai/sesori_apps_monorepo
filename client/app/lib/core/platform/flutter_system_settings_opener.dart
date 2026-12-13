import "package:app_settings/app_settings.dart";
import "package:injectable/injectable.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";

@LazySingleton(as: SystemSettingsOpener)
class FlutterSystemSettingsOpener() implements SystemSettingsOpener {
  @override
  Future<void> openNotificationSettings() => AppSettings.openAppSettings(type: AppSettingsType.notification);
}
