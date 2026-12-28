import "package:flutter/foundation.dart";
import "package:flutter_test/flutter_test.dart";
import "package:package_info_plus/package_info_plus.dart";
import "package:sesori_desktop/core/platform/desktop_installed_app_build_source.dart";
import "package:sesori_shared/sesori_shared.dart";

void main() {
  test("reads the installed version and build number", () async {
    PackageInfo.setMockInitialValues(
      appName: "Sesori",
      packageName: "com.sesori.desktop",
      version: "2.0.1",
      buildNumber: "1522",
      buildSignature: "",
    );
    final source = DesktopInstalledAppBuildSource();

    expect(await source.readVersion(), "2.0.1");
    expect(await source.readBuildNumber(), "1522");
  });

  for (final (target, expected) in [
    (TargetPlatform.macOS, DevicePlatform.macos),
    (TargetPlatform.windows, DevicePlatform.windows),
    (TargetPlatform.linux, DevicePlatform.linux),
  ]) {
    test("reports ${expected.name} on ${target.name}", () {
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      debugDefaultTargetPlatformOverride = target;
      expect(DesktopInstalledAppBuildSource().devicePlatform, expected);
    });
  }
}
