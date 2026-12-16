import "dart:io" show Platform;

import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:test/test.dart";

void main() {
  const manifest = AntigravityRuntimeManifest();
  const macArm = PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64);
  const windowsX64 = PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.x64);
  const posixTargets = [
    macArm,
    PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.x64),
    PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.x64),
    PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.arm64),
  ];
  const windowsTargets = [windowsX64, PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.arm64)];

  test("uses the official registry package version and managed directory layout", () {
    expect(manifest.runtimeId, AntigravityIdentity.pluginId);
    expect(manifest.displayName, AntigravityIdentity.displayName);
    expect(manifest.bundledVersion.raw, AntigravityRelease.registryPackageVersion);
    expect(manifest.minPathVersion, manifest.bundledVersion);
    expect(manifest.parseInstalledVersion(value: "1.5.29")?.raw, "1.5.29");
    expect(manifest.parseInstalledVersion(value: "agy_acp_server_1.1.1"), isNull);
    expect(
      manifest.managedBinaryPathFor(stateDirectory: "/state", target: macArm),
      p.join("/state", AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion, "antigravity"),
    );
    expect(
      manifest.managedBinaryPathFor(stateDirectory: "/state", target: windowsX64),
      p.join("/state", AntigravityIdentity.pluginId, AntigravityRelease.registryPackageVersion, "antigravity.exe"),
    );
    expect(manifest.binaryFileName, Platform.isWindows ? "antigravity.exe" : "antigravity");
  });

  test("maps macOS and Linux to single-binary tar.gz archives", () {
    for (final target in posixTargets) {
      final release = AntigravityRelease.artifactFor(target: target);
      final asset = switch (manifest.assetFor(target: target)) {
        final ArchiveRuntimeAsset archive => archive,
        final other => throw TestFailure("Expected an archive asset, got $other"),
      };
      expect(asset.assetName, Uri.parse(release.url).pathSegments.last);
      expect(asset.sha256, release.sha256);
      expect(asset.format, ArchiveFormat.tarGz);
      expect(asset.archiveCommandTimeout, const Duration(minutes: 2));
      expect(asset.archiveBinaryName, "antigravity");
      expect(asset.layout, RuntimeArchiveLayout.singleBinary);
      expect(manifest.downloadUrlFor(asset: asset), release.url);
      expect(manifest.supportsManagedInstallOn(target: target), isTrue);
    }
  });

  test("maps Windows to the bare executable", () {
    for (final target in windowsTargets) {
      final release = AntigravityRelease.artifactFor(target: target);
      final asset = manifest.assetFor(target: target);
      expect(asset, isA<DirectBinaryRuntimeAsset>());
      expect(asset.assetName, Uri.parse(release.url).pathSegments.last);
      expect(asset.sha256, release.sha256);
      expect(manifest.downloadUrlFor(asset: asset), release.url);
    }
  });

  test("does not accept an unknown asset", () {
    expect(
      () => manifest.downloadUrlFor(
        asset: const DirectBinaryRuntimeAsset(assetName: "not-official.exe", sha256: "unused"),
      ),
      throwsArgumentError,
    );
  });
}
