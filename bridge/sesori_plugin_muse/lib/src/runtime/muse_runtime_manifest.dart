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

  static const String targetVersion = "1.5.5";

  /// Meta's full build id for [targetVersion]; release downloads are keyed by it.
  static const String targetBuild = "1.5.5-R11585.1";

  static final SemanticRuntimeVersion _bundledVersion = SemanticRuntimeVersion.parse(value: targetVersion);

  static const Map<PlatformOs, Map<PlatformArch, DirectBinaryRuntimeAsset>> _assets = {
    PlatformOs.macos: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-macos",
        sha256: "5912277c370f588216b182d2df9b747cf0cfe019cb68d4b3ea5b4a4642bde272",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-macos",
        sha256: "090887eea7ddd74cad650fb4974d35492e21fcb2daabfda57f93570dcdfec41e",
      ),
    },
    PlatformOs.linux: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-linux",
        sha256: "ca1f71034563d1542d8a0d3a78cf1f2ecc1aa9342fa2976de66de3f04e102a13",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-linux",
        sha256: "cd34211ca3e22a1847108c0ea2631a54f5e682b5c4ccda2312443685cde409af",
      ),
    },
    PlatformOs.windows: {
      PlatformArch.arm64: DirectBinaryRuntimeAsset(
        assetName: "muse-aarch64-windows.exe",
        sha256: "6bb607ab39453283252582034f504776dbd9116da3563954b7ce68f1aedf8019",
      ),
      PlatformArch.x64: DirectBinaryRuntimeAsset(
        assetName: "muse-x86-windows.exe",
        sha256: "99312f8592c9cc94ff487e289b81b4828487a3832cbc926ccb214e3dec9445a4",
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

  /// `muse --version` prints `Muse Code 1.5.5 (1.5.5-R11585.1)`; the bare
  /// semver token is the version.
  @override
  RuntimeVersion? parseVersion({required String value}) => SemanticRuntimeVersion.tryParse(value: value);

  @override
  RuntimeAsset? assetFor({required PlatformTarget target}) => _assets[target.os]?[target.arch];

  @override
  String downloadUrlFor({required RuntimeAsset asset}) =>
      "https://lookaside.facebook.com/lookaside/muse/download/?channel=muse&version=$targetBuild&file=${asset.assetName}";
}
