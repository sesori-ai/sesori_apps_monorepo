import "package:sesori_shared/sesori_shared.dart" show FullDiskAccessSteps;

/// The result of a local protected-file readability check, not a remote bridge check.
enum FileAccessStatus() {
  unknown,
  granted,
  denied,
  unsupported,
}

abstract interface class FileAccessPermission() {
  /// How the user turns access on in this computer's System Settings.
  FullDiskAccessSteps get steps;

  Future<FileAccessStatus> check();

  Future<void> openSystemSettings();
}
