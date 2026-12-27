import "package:sesori_shared/sesori_shared.dart" show FullDiskAccessSteps;

/// The result of a local protected-file readability check, not a remote bridge check.
enum FileAccessStatus() {
  unknown,
  granted,
  denied,
  unsupported,
}

/// The texts of the panel beside System Settings. The row that offers Sesori to
/// drag sits under the step at index [dragAfter].
typedef FullDiskAccessGuide = ({String title, List<String> steps, int dragAfter});

abstract interface class FileAccessPermission() {
  /// How the user turns access on in this computer's System Settings.
  FullDiskAccessSteps get steps;

  Future<FileAccessStatus> check();

  Future<void> openSystemSettings();

  /// Shows [guide] beside System Settings; it goes away with that window.
  Future<void> showGuide({required FullDiskAccessGuide guide});

  Future<void> hideGuide();
}
