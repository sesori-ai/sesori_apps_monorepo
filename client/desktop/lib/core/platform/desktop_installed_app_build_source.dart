import "package:flutter/foundation.dart";
import "package:injectable/injectable.dart";
import "package:package_info_plus/package_info_plus.dart";
import "package:sesori_dart_core/sesori_dart_core.dart";
import "package:sesori_shared/sesori_shared.dart";

@LazySingleton(as: InstalledAppBuildSource)
class DesktopInstalledAppBuildSource() implements InstalledAppBuildSource {
  @override
  Future<String?> readBuildNumber() async {
    try {
      return (await PackageInfo.fromPlatform()).buildNumber;
    } on Object catch (error, stackTrace) {
      logw("Failed to read the installed app build number", error, stackTrace);
      return null;
    }
  }

  @override
  Future<String> readVersion() async => (await PackageInfo.fromPlatform()).version;

  @override
  DevicePlatform get devicePlatform => switch (defaultTargetPlatform) {
    TargetPlatform.macOS => DevicePlatform.macos,
    TargetPlatform.windows => DevicePlatform.windows,
    TargetPlatform.linux => DevicePlatform.linux,
    TargetPlatform.iOS || TargetPlatform.android || TargetPlatform.fuchsia => throw UnsupportedError(
      "The desktop shell does not run on ${defaultTargetPlatform.name}",
    ),
  };
}
