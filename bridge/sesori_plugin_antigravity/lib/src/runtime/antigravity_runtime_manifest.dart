import "dart:io" show Platform;

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_runtime/sesori_plugin_runtime.dart";

import "../foundation/antigravity_identity.dart";
import "../foundation/antigravity_release.dart";

/// Pinned managed-install facts for Google's official Antigravity CLI.
///
/// Managed version directories use the registry package version, while
/// [AntigravityRuntimeVersionValidator] validates the exact server identity
/// and release through ACP initialize before placement.
class const AntigravityRuntimeManifest() extends RuntimeManifest {
  static final SemanticRuntimeVersion _version = SemanticRuntimeVersion.parse(
    value: AntigravityRelease.registryPackageVersion,
  );

  /// A conservative per-command bound for listing and extracting the official
  /// archives. It matches the established managed-runtime archive policy and is
  /// deliberately not derived from host-specific measurements.
  static const Duration archiveCommandTimeout = Duration(minutes: 2);

  @override
  String get runtimeId => AntigravityIdentity.pluginId;

  @override
  String get displayName => AntigravityIdentity.displayName;

  @override
  String get installDocsUrl => "https://antigravity.google/docs/";

  /// Sesori never selects an `antigravity` from PATH (that name is usually the
  /// Antigravity IDE launcher); this name only places the managed binary.
  @override
  String get pathExecutableName =>
      Platform.isWindows ? AntigravityRelease.windowsBinaryFileName : AntigravityRelease.posixBinaryFileName;

  @override
  String get binaryFileName => pathExecutableName;

  @override
  RuntimeVersion get minPathVersion => _version;

  @override
  RuntimeVersion get bundledVersion => _version;

  @override
  RuntimeVersion? parseVersion({required String value}) => SemanticRuntimeVersion.tryParse(value: value);

  @override
  RuntimeAsset assetFor({required PlatformTarget target}) {
    final artifact = AntigravityRelease.artifactFor(target: target);
    final assetName = Uri.parse(artifact.url).pathSegments.last;
    if (target.os == PlatformOs.windows) return DirectBinaryRuntimeAsset(assetName: assetName, sha256: artifact.sha256);
    return ArchiveRuntimeAsset(
      assetName: assetName,
      format: ArchiveFormat.tarGz,
      archiveCommandTimeout: archiveCommandTimeout,
      sha256: artifact.sha256,
      archiveBinaryName: AntigravityRelease.posixBinaryFileName,
      layout: RuntimeArchiveLayout.singleBinary,
    );
  }

  @override
  String downloadUrlFor({required RuntimeAsset asset}) {
    for (final byArchitecture in AntigravityRelease.artifacts.values) {
      for (final artifact in byArchitecture.values) {
        if (Uri.parse(artifact.url).pathSegments.last == asset.assetName) return artifact.url;
      }
    }
    throw ArgumentError.value(asset.assetName, "asset", "not an official Antigravity release asset");
  }

  /// Exact managed binary path for [target], including cross-target tests where
  /// the process platform differs from the selected target.
  String managedBinaryPathFor({required String stateDirectory, required PlatformTarget target}) {
    return p.join(
      stateDirectory,
      runtimeId,
      bundledVersion.raw,
      AntigravityRelease.binaryFileName(target: target),
    );
  }
}
