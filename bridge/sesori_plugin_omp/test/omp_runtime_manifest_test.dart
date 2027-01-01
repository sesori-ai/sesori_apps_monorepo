import "dart:io" show Platform;

import "package:omp_plugin/omp_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";
import "package:test/test.dart";

void main() {
  const manifest = OmpRuntimeManifest();

  test("keeps the PATH floor and targets v19.9.1", () {
    expect(manifest.runtimeId, "omp");
    expect(manifest.pathExecutableName, "omp");
    expect(manifest.binaryFileName, Platform.isWindows ? "omp.exe" : "omp");
    expect(manifest.minPathVersion.raw, "17.2.13");
    expect(OmpRuntimeManifest.targetVersion, "19.9.1");
    expect(manifest.bundledVersion.raw, OmpRuntimeManifest.targetVersion);
    expect(manifest.parseVersion(value: "omp/17.3.8")?.raw, "17.3.8");
    expect(manifest.parseVersion(value: "17.3.8"), isNull);
    expect(manifest.parseVersion(value: "omp/not-a-version"), isNull);
  });

  test("parses bare version directory names the installer writes", () {
    // `omp --version` prints `omp/<semver>`, but version directories carry the
    // bare version, so the two parsers are deliberately different.
    expect(manifest.parseInstalledVersion(value: "17.3.8")?.raw, "17.3.8");
    expect(manifest.parseInstalledVersion(value: ".sesori-runtime-staging"), isNull);
  });

  test("maps all eight official direct binary assets", () {
    final assets = [
      for (final asset in <RuntimeAsset?>[
        manifest.assetFor(
          target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64),
        ),
        manifest.assetFor(
          target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.x64),
        ),
        manifest.assetForLinux(arch: PlatformArch.arm64, libc: OmpLinuxLibc.glibc),
        manifest.assetForLinux(arch: PlatformArch.x64, libc: OmpLinuxLibc.glibc),
        manifest.assetForLinux(arch: PlatformArch.arm64, libc: OmpLinuxLibc.musl),
        manifest.assetForLinux(arch: PlatformArch.x64, libc: OmpLinuxLibc.musl),
        manifest.assetFor(
          target: const PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.arm64),
        ),
        manifest.assetFor(
          target: const PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.x64),
        ),
      ])
        asset ?? fail("missing an official direct binary asset"),
    ];

    expect(assets, everyElement(isA<DirectBinaryRuntimeAsset>()));
    expect(assets.map((asset) => asset.assetName), {
      "omp-darwin-arm64",
      "omp-darwin-x64",
      "omp-linux-arm64",
      "omp-linux-x64",
      "omp-linux-musl-arm64",
      "omp-linux-musl-x64",
      "omp-windows-arm64.exe",
      "omp-windows-x64.exe",
    });
    expect(assets.map((asset) => asset.sha256).toSet(), hasLength(8));
    expect(assets, everyElement(predicate<RuntimeAsset>((asset) => RegExp(r"^[0-9a-f]{64}$").hasMatch(asset.sha256))));
  });

  test("advertises the official Windows arm64 direct binary", () {
    const target = PlatformTarget(os: PlatformOs.windows, arch: PlatformArch.arm64);
    final asset = manifest.assetFor(target: target) ?? fail("missing Windows arm64 asset");

    expect(manifest.supportsManagedInstallOn(target: target), isTrue);
    expect(asset, isA<DirectBinaryRuntimeAsset>());
    expect(asset.assetName, "omp-windows-arm64.exe");
    expect(asset.sha256, "8cb44213a74cafd9012ed82dcc9835709d1cf79b02d6d9ac64255f9b2d549b62");
    expect(
      manifest.downloadUrlFor(asset: asset),
      "https://github.com/can1357/oh-my-pi/releases/download/v19.9.1/omp-windows-arm64.exe",
    );
  });

  test("builds the official release URL with the v tag", () {
    final asset =
        manifest.assetFor(
          target: const PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64),
        ) ??
        fail("missing macOS arm64 asset");
    expect(
      manifest.downloadUrlFor(asset: asset),
      "https://github.com/can1357/oh-my-pi/releases/download/v19.9.1/omp-darwin-arm64",
    );
  });

  test("names the target only to a copy behind it", () {
    RuntimeVersion? newerThan(String installed) =>
        manifest.newerVersionThan(installed: SemanticRuntimeVersion.parse(value: installed));

    expect(newerThan("17.3.8")?.raw, OmpRuntimeManifest.targetVersion);
    expect(newerThan(OmpRuntimeManifest.targetVersion), isNull);
    expect(newerThan("99.0.0"), isNull);
  });
}
