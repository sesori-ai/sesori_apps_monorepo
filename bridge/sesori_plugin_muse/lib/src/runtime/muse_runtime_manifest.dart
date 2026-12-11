import "dart:io" show Platform;

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";

import "../muse_binary.dart";
import "../muse_identity.dart";

/// Version, path, and pinned managed-release policy for Muse Code.
///
/// The assets are Meta's raw executables from the `muse-stable` channel
/// release manifest, the same files and digests the ACP registry lists.
class const MuseRuntimeManifest() extends RuntimeManifest {
  static final SemanticRuntimeVersion _minPathVersion = SemanticRuntimeVersion.parse(value: "1.4.28");

  static const String targetVersion = "1.4.28";

  /// Meta's full build id for [targetVersion]; release downloads are keyed by it.
  static const String targetBuild = "1.4.28-R10562.1";

  static final SemanticRuntimeVersion _bundledVersion = SemanticRuntimeVersion.parse(value: targetVersion);

  static const Map<PlatformOs, Map<PlatformArch, DirectBinaryRuntimeAsset>> _assets = {
    PlatformOs.macos: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-macos",
        sha256: "b1d3a4032de4adceb19e247e1a423d1c4b0edaf425b1627333413382411a956e",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-macos",
        sha256: "1325a2dc30e34766dd0306e3fa90a4b3155af677861cbaa59e021289c4ad4497",
      ),
    },
    PlatformOs.linux: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-linux",
        sha256: "393b3b966506ea0d6576ac3e7dc0327873d1c1fb2845561033061a631b708246",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-linux",
        sha256: "987080744b3928c3dd9b6ad1165632991b089c044609af7daec1efcd303d4202",
      ),
    },
    PlatformOs.windows: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-windows.exe",
        sha256: "ef2fce93ab754ef2b041cefbc12aeb1c167cefccc52876e61c8b3ae2a6aacc0e",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-windows.exe",
        sha256: "9f136c24a4613b672e414282f0414cdd9ac373f13fb4cf66f020370fb3611330",
      ),
    },
  };

  @override
  String get runtimeId => MusePluginIdentity.id;

  @override
  String get displayName => MusePluginIdentity.displayName;

  @override
  String get installDocsUrl => "https://dev.meta.ai/docs/muse-code";

  @override
  String get pathExecutableName => MuseBinary.defaultBinary;

  @override
  String get binaryFileName => Platform.isWindows ? "muse.exe" : "muse";

  @override
  RuntimeVersion get minPathVersion => _minPathVersion;

  @override
  RuntimeVersion get bundledVersion => _bundledVersion;

  /// `muse --version` prints `Muse Code 1.4.28 (1.4.28-R10562.1)`; the bare
  /// semver token is the version.
  @override
  RuntimeVersion? parseVersion({required String value}) => SemanticRuntimeVersion.tryParse(value: value);

  @override
  RuntimeAsset? assetFor({required PlatformTarget target}) => _assets[target.os]?[target.arch];

  @override
  String downloadUrlFor({required RuntimeAsset asset}) =>
      "https://lookaside.facebook.com/lookaside/muse/download/?channel=muse&version=$targetBuild&file=${asset.assetName}";
}
