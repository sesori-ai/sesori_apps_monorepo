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
    expect(manifest.bundledVersion.raw, "0.3.2");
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
        "sesori-deepseek-acp-v0.3.2-darwin-arm64.tar.gz":
            "231e2089024462342defce5a7489fcf2cb24fb4273d415983c1c7a218d0ddff6",
        "sesori-deepseek-acp-v0.3.2-darwin-x64.tar.gz":
            "895ff0cf92a7fd368aee08deb8bd024616dfcdef09dad5786ac87d2b24dac911",
        "sesori-deepseek-acp-v0.3.2-linux-arm64.tar.gz":
            "35b41b28525371ababfd278189d76632e0145ca5b3017ac03e4e250dbbf4235d",
        "sesori-deepseek-acp-v0.3.2-linux-x64.tar.gz":
            "ed5a59b20dd5760e0d883232ca0e22cc78fda329a444ec9afd732e4c25b29fd1",
        "sesori-deepseek-acp-v0.3.2-windows-arm64.zip":
            "7b8a5a0d94bc2dd6ab01b39369d097c8a7cd41c87d39ac9d41a36f05de0ada10",
        "sesori-deepseek-acp-v0.3.2-windows-x64.zip":
            "7053cf0d409ea096c3488acab4b634825a728cd0cccc9b930e34ccaafe266617",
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
      "https://github.com/sesori-ai/sesori-deepseek-acp/releases/download/v0.3.2/sesori-deepseek-acp-v0.3.2-darwin-arm64.tar.gz",
    );
  });

  test("names the target only to a copy behind it", () {
    RuntimeVersion? newerThan(String installed) =>
        manifest.newerVersionThan(installed: SemanticRuntimeVersion.parse(value: installed));

    expect(newerThan("0.1.5")?.raw, DeepSeekPluginDescriptor.targetVersion);
    expect(newerThan(DeepSeekPluginDescriptor.targetVersion), isNull);
    expect(newerThan("99.0.0"), isNull);
  });
}
