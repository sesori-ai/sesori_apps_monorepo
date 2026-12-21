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

  static const String targetVersion = "1.5.1";

  /// Meta's full build id for [targetVersion]; release downloads are keyed by it.
  static const String targetBuild = "1.5.1-R11278.1";

  static final SemanticRuntimeVersion _bundledVersion = SemanticRuntimeVersion.parse(value: targetVersion);

  static const Map<PlatformOs, Map<PlatformArch, DirectBinaryRuntimeAsset>> _assets = {
    PlatformOs.macos: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-macos",
        sha256: "b412695ab374939b701bec2811f934e14effdcc2a784968e45aa044fcdd159f1",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-macos",
        sha256: "e3445c328061aa7630991f522defea91f7e05f0c88f5e923e44fff4d64c0179f",
      ),
    },
    PlatformOs.linux: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-linux",
        sha256: "132420aa4fc4fc53adfea24443274bc62fe5648a44987854096803fc47e9f0de",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-linux",
        sha256: "2b1058e2aff3ed9e5d80c07a9e293ba90f27409efae0b1d9dff728c32197fbec",
      ),
    },
    PlatformOs.windows: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-windows.exe",
        sha256: "91c2b48aa8031c1b0b839bb3f2b6ae875460a5d7f1ca6b9985eb68b28613ab90",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-windows.exe",
        sha256: "0d247ef99e26098b7a03a020bb304558792ffbee7856e461598903513a335fd3",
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

  /// `muse --version` prints `Muse Code 1.5.1 (1.5.1-R11278.1)`; the bare
  /// semver token is the version.
  @override
  RuntimeVersion? parseVersion({required String value}) => SemanticRuntimeVersion.tryParse(value: value);

  @override
  RuntimeAsset? assetFor({required PlatformTarget target}) => _assets[target.os]?[target.arch];

  @override
  String downloadUrlFor({required RuntimeAsset asset}) =>
      "https://lookaside.facebook.com/lookaside/muse/download/?channel=muse&version=$targetBuild&file=${asset.assetName}";
}
