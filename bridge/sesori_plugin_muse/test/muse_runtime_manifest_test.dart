import "dart:io" show Platform;

import "package:muse_plugin/muse_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:test/test.dart";

void main() {
  const manifest = MuseRuntimeManifest();

  test("keeps the PATH floor and targets 1.5.5", () {
    expect(manifest.runtimeId, "muse");
    expect(manifest.pathExecutableName, "muse");
    expect(manifest.binaryFileName, Platform.isWindows ? "muse.exe" : "muse");
    expect(manifest.minPathVersion.raw, "1.4.28");
    expect(manifest.bundledVersion.raw, MuseRuntimeManifest.targetVersion);
    expect(MuseRuntimeManifest.targetVersion, "1.5.5");
  });

  test("reads the version from `muse --version` output", () {
    final validator = RuntimeVersionValidator(
      commandExecutor: const _UnusedExecutor(),
      manifest: manifest,
      probeTimeout: Duration.zero,
      executableLocator: const IoHostExecutableLocator(platformIsWindows: null),
    );

    expect(validator.parseVersionOutput(output: "Muse Code 1.4.28 (1.4.28-R10562.1)\n")?.raw, "1.4.28");
    expect(validator.parseVersionOutput(output: "Muse Code 1.5.5 (1.5.5-R11585.1)\n")?.raw, "1.5.5");
  });

  test("maps all six official direct binary assets", () {
    final assets = [
      for (final os in [PlatformOs.macos, PlatformOs.linux, PlatformOs.windows])
        for (final arch in [PlatformArch.arm64, PlatformArch.x64])
          manifest.assetFor(
                target: PlatformTarget(os: os, arch: arch),
              ) ??
              fail("missing $os $arch"),
    ];

    expect(assets, everyElement(isA<DirectBinaryRuntimeAsset>()));
    expect(assets.map((asset) => asset.assetName), [
      "muse-aarch64-macos",
      "muse-x86-macos",
      "muse-aarch64-linux",
      "muse-x86-linux",
      "muse-aarch64-windows.exe",
      "muse-x86-windows.exe",
    ]);
    expect(assets.map((asset) => asset.sha256).toSet(), hasLength(6));
    expect(assets, everyElement(predicate<RuntimeAsset>((asset) => RegExp(r"^[0-9a-f]{64}$").hasMatch(asset.sha256))));
  });

  test("builds the pinned lookaside download URL", () {
    final asset =
        manifest.assetFor(
          target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64),
        ) ??
        fail("missing macOS arm64 asset");

    expect(asset.sha256, "5912277c370f588216b182d2df9b747cf0cfe019cb68d4b3ea5b4a4642bde272");
    expect(
      manifest.downloadUrlFor(asset: asset),
      "https://lookaside.facebook.com/lookaside/muse/download/?channel=muse&version=1.5.5-R11585.1&file=muse-aarch64-macos",
    );
  });

  test("names the target only to a copy behind it", () {
    RuntimeVersion? newerThan(String installed) =>
        manifest.newerVersionThan(installed: SemanticRuntimeVersion.parse(value: installed));

    expect(newerThan("1.4.28")?.raw, MuseRuntimeManifest.targetVersion);
    expect(newerThan(MuseRuntimeManifest.targetVersion), isNull);
    expect(newerThan("99.0.0"), isNull);
  });
}

class const _UnusedExecutor() implements CommandExecutor {
  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}
