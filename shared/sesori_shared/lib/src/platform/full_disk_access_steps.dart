/// How a Mac user gives an app Full Disk Access in System Settings, which
/// depends on the macOS version.
enum FullDiskAccessSteps() {
  /// Before macOS 27.3, or a version that can't be read: turn the app on in the
  /// list, or add it with + when it isn't there.
  turnOnInList,

  /// macOS 27.3 and later: the app is never in the list by itself. Adding it
  /// with + leads through "Bypass System Protections" and a red warning.
  addByHand;

  /// Reads `Platform.operatingSystemVersion`, such as
  /// "Version 27.3.1 (Build 26C91)".
  static FullDiskAccessSteps forMacOSVersion({required String operatingSystemVersion}) {
    final match = RegExp(r"(\d+)\.(\d+)").firstMatch(operatingSystemVersion);
    final major = int.tryParse(match?.group(1) ?? "");
    final minor = int.tryParse(match?.group(2) ?? "");
    if (major == null || minor == null) return FullDiskAccessSteps.turnOnInList;
    return major > 27 || (major == 27 && minor >= 3) ? FullDiskAccessSteps.addByHand : FullDiskAccessSteps.turnOnInList;
  }
}
