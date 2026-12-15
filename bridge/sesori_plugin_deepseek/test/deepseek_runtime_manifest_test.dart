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
    expect(manifest.bundledVersion.raw, "0.3.1");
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
        "sesori-deepseek-acp-v0.3.1-darwin-arm64.tar.gz":
            "8346036828654c4870a62a1bc14b59e9e76dafee7433357ead82b50909373b5f",
        "sesori-deepseek-acp-v0.3.1-darwin-x64.tar.gz":
            "d4d7e0d03006d298188b1c266a44bacfaad18c864b7b3751b582e306d6f81830",
        "sesori-deepseek-acp-v0.3.1-linux-arm64.tar.gz":
            "cf79ff8b3efdbd2c4ab23f175b82a2b0af530d23910ed08b55fab4f90c15b587",
        "sesori-deepseek-acp-v0.3.1-linux-x64.tar.gz":
            "28f3e2ad7211aeb8a57ce76166f89c83d6aa27de22f932ad3dcf5d3bc77cc885",
        "sesori-deepseek-acp-v0.3.1-windows-arm64.zip":
            "24c0d798661cef7f6d9b130ad4680d2e38dd98d4c7273dde3cd754356890cc33",
        "sesori-deepseek-acp-v0.3.1-windows-x64.zip":
            "73edcce8673bb0bcce1b043790a878cfb263c773a828a4b873f7c51b18c397bf",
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
      "https://github.com/sesori-ai/sesori-deepseek-acp/releases/download/v0.3.1/sesori-deepseek-acp-v0.3.1-darwin-arm64.tar.gz",
    );
  });
}
