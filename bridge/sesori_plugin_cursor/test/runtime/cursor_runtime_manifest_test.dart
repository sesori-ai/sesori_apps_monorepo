import "package:cursor_plugin/cursor_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:test/test.dart";

void main() {
  const manifest = CursorRuntimeManifest();

  test("pins the published build and its compatibility floor", () {
    expect(manifest.runtimeId, "cursor");
    expect(manifest.pathExecutableName, "cursor-agent");
    expect(manifest.binaryFileName, "cursor-agent");
    // The publisher's exact strings survive: a normalized 2026.8.4 would 404
    // the download and mis-name the on-disk version directory.
    expect(CursorRuntimeManifest.targetVersion, "2026.12.29-c9d2c23");
    expect(manifest.bundledVersion.raw, CursorRuntimeManifest.targetVersion);
    expect(manifest.minPathVersion.raw, "2026.09.23");
  });

  test("publishes darwin and linux packages but not windows", () {
    for (final os in [PlatformOs.macos, PlatformOs.linux]) {
      for (final arch in [PlatformArch.arm64, PlatformArch.x64]) {
        final asset = manifest.assetFor(
          target: PlatformTarget(os: os, arch: arch),
        );
        expect(asset, isNotNull, reason: "$os/$arch must be published");
        expect(asset, isA<ArchiveRuntimeAsset>());
        if (asset is! ArchiveRuntimeAsset) fail("$os/$arch must publish an archive asset");
        expect(asset.layout, RuntimeArchiveLayout.packageDirectory);
        expect(asset.format, ArchiveFormat.tarGz);
        expect(asset.archiveBinaryName, "cursor-agent");
        expect(asset.sha256, matches(RegExp(r"^[0-9a-f]{64}$")));
      }
    }
    for (final arch in [PlatformArch.arm64, PlatformArch.x64]) {
      expect(
        manifest.assetFor(
          target: PlatformTarget(os: PlatformOs.windows, arch: arch),
        ),
        isNull,
        reason: "Windows packages exist but stay unmanaged until their layout is verified",
      );
    }
  });

  test("every published platform has a distinct checksum", () {
    final digests = {
      for (final os in [PlatformOs.macos, PlatformOs.linux])
        for (final arch in [PlatformArch.arm64, PlatformArch.x64])
          (manifest.assetFor(
                    target: PlatformTarget(os: os, arch: arch),
                  ) ??
                  fail("missing asset for ${os.name}/${arch.name}"))
              .sha256,
    };

    expect(digests, hasLength(4));
  });

  test("download URLs use the raw published build, not the normalized version", () {
    final asset =
        manifest.assetFor(
          target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64),
        ) ??
        fail("missing macOS arm64 asset");

    expect(
      manifest.downloadUrlFor(asset: asset),
      "https://downloads.cursor.com/lab/2026.12.29-c9d2c23/darwin/arm64/agent-cli-package.tar.gz",
    );
    expect(manifest.downloadUrlFor(asset: asset), isNot(contains("2026.8.4")));
  });

  test("managed binaries live under a version-scoped directory", () {
    expect(
      manifest.managedBinaryPath(stateDirectory: "/state", version: manifest.bundledVersion),
      "/state/cursor/2026.12.29-c9d2c23/cursor-agent",
    );
  });

  test("names the target only to a copy behind it", () {
    RuntimeVersion? newerThan(String installed) =>
        manifest.newerVersionThan(installed: CalendarRuntimeVersion.parse(value: installed));

    expect(newerThan("2026.09.23-86fc751")?.raw, CursorRuntimeManifest.targetVersion);
    expect(newerThan(CursorRuntimeManifest.targetVersion), isNull);
    expect(newerThan("2099.01.01-abc1234"), isNull);
    // Builds are compared by date only, so another build of the same day is equal.
    final targetDay = CursorRuntimeManifest.targetVersion.split("-").first;
    expect(newerThan("$targetDay-0000000"), isNull);
  });
}
