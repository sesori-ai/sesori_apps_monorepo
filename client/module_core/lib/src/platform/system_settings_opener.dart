/// Opens this app's page in the OS settings.
abstract interface class SystemSettingsOpener() {
  /// Opens the OS notification settings for Sesori.
  Future<void> openNotificationSettings();
}
