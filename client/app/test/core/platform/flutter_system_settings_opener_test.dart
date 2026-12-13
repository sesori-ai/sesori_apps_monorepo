import "package:app_settings/app_settings.dart";
import "package:flutter_test/flutter_test.dart";
import "package:sesori_mobile/core/platform/app_settings_client.dart";
import "package:sesori_mobile/core/platform/flutter_system_settings_opener.dart";

class _RecordingAppSettingsClient() implements AppSettingsClient {
  final opened = <AppSettingsType>[];

  @override
  Future<void> openAppSettings({required AppSettingsType type}) async => opened.add(type);
}

void main() {
  test("openNotificationSettings opens the OS notification settings page", () async {
    final client = _RecordingAppSettingsClient();

    await FlutterSystemSettingsOpener(client: client).openNotificationSettings();

    expect(client.opened, [AppSettingsType.notification]);
  });
}
