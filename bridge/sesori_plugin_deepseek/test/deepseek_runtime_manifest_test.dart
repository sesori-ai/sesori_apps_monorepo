import "dart:io" show Platform;

import "package:deepseek_plugin/deepseek_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:test/test.dart";

void main() {
  const manifest = DeepSeekRuntimeManifest();

  test("pins the compatible PATH floor and latest managed release", () {
    expect(manifest.runtimeId, "deepseek");
    expect(manifest.pathExecutableName, "sesori-deepseek-acp");
    expect(
      manifest.binaryFileName,
      Platform.isWindows ? "sesori-deepseek-acp.cmd" : "sesori-deepseek-acp",
    );
    expect(manifest.minPathVersion.raw, "0.1.5");
    expect(manifest.minPathVersion.raw, DeepSeekPluginDescriptor.minVersion);
    expect(manifest.bundledVersion.raw, "0.3.0");
    expect(manifest.parseVersion(value: "sesori-deepseek-acp/0.1.0")?.raw, "0.1.0");
  });

  test("maps all six immutable package-directory archives", () {
    final assets = <ArchiveRuntimeAsset>[
      for (final target in const [
        PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64),
        PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.x64),
        PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.arm64),
        PlatformTarget(os: PlatformOs.linux, arch: PlatformArch.x64),
        PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.arm64),
        PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.x64),
      ])
        (manifest.assetFor(target: target) ?? fail("no asset for $target")) as ArchiveRuntimeAsset,
    ];

    expect(
      {for (final asset in assets) asset.assetName: asset.sha256},
      {
        "sesori-deepseek-acp-v0.3.0-darwin-arm64.tar.gz":
            "68bf2d5ead548f77c9d90099b7ae1e041b15bb49e9cfaf3aa9fd2d71752d2592",
        "sesori-deepseek-acp-v0.3.0-darwin-x64.tar.gz":
            "6140681f20c1fa66ec5cb5ed23368ec6f269b017f3645ec0138c5af9c7043d48",
        "sesori-deepseek-acp-v0.3.0-linux-arm64.tar.gz":
            "cc47a11c414911de6a7a0581dd16b82d710432205762d6619990922b75e00487",
        "sesori-deepseek-acp-v0.3.0-linux-x64.tar.gz":
            "8ddeae956b7557c0af40af73f5731fc0a04a076c83efb4ce0e2a2a157a9dd09e",
        "sesori-deepseek-acp-v0.3.0-windows-arm64.zip":
            "7d9dd1d4dffe25e3ed87bee28440bf82c1f231e8a9d9c8476b4e932aab4f4959",
        "sesori-deepseek-acp-v0.3.0-windows-x64.zip":
            "5914c7bdd94e5ca9ef7f1b110734d5663e959b849596e28282f358fa76db001b",
      },
    );
    expect(
      assets,
      everyElement(
        predicate<ArchiveRuntimeAsset>(
          (asset) =>
              asset.layout == RuntimeArchiveLayout.packageDirectory && RegExp(r"^[0-9a-f]{64}$").hasMatch(asset.sha256),
        ),
      ),
    );
  });

  test("builds the immutable GitHub release URL", () {
    final asset =
        manifest.assetFor(
          target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64),
        ) ??
        fail("no macOS arm64 asset");
    expect(
      manifest.downloadUrlFor(asset: asset),
      "https://github.com/sesori-ai/sesori-deepseek-acp/releases/download/v0.3.0/sesori-deepseek-acp-v0.3.0-darwin-arm64.tar.gz",
    );
  });
}
