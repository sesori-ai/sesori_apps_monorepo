import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";

/// One immutable artifact from Google's official ACP registry release.
final class const AntigravityReleaseArtifact({
  required final String url,
  required final String sha256,
  required final int bytes,
});

/// Public facts pinned from Google's official ACP registry release.
abstract final class AntigravityRelease() {
  static const String registryCommit = "3947e4d039bd5bcd1f250516161bdf7d98dff1a2";
  static const String registryPackageVersion = "1.5.29";
  static const int protocolVersion = 1;
  static const String agentVersion = "1.5.29";
  static final SemanticVersion pinnedAgentVersion = SemanticVersion.parse(value: agentVersion);

  /// Only the official pinned build qualifies, so build metadata must match too.
  static bool isPinnedAgentVersion({required SemanticVersion version}) =>
      version.compareTo(pinnedAgentVersion) == 0 && version.buildMetadataIdentifiers.isEmpty;

  static const String personalOauthMethodId = "oauth-personal";

  /// The release is one self-contained CLI; macOS and Linux ship it as the
  /// only entry of a `.tar.gz`, Windows as a bare `.exe`.
  static const String posixBinaryFileName = "antigravity";
  static const String windowsBinaryFileName = "antigravity.exe";

  static const String _base =
      "https://storage.googleapis.com/antigravity-public/antigravity-cli/1.5.29-4984632496750592";

  /// Immutable facts taken from the registry and checked against all six downloads.
  static const Map<PlatformOs, Map<PlatformArch, AntigravityReleaseArtifact>> artifacts = {
    PlatformOs.macos: {
      PlatformArch.x64: AntigravityReleaseArtifact(
        url: "$_base/darwin-x64/cli_mac_x64.tar.gz",
        sha256: "3a7daf4897fca675e52cba96a81a94feb8f62d78812b22c27d80621f3acecf5d",
        bytes: 103991761,
      ),
      PlatformArch.arm64: AntigravityReleaseArtifact(
        url: "$_base/darwin-arm/cli_mac_arm64.tar.gz",
        sha256: "66fd36a9d337ab7328d1c5fc617724c2bc1e4cd42918c4cb59dcaa8e4c26e664",
        bytes: 97139070,
      ),
    },
    PlatformOs.linux: {
      PlatformArch.x64: AntigravityReleaseArtifact(
        url: "$_base/linux-x64/cli_linux_x64.tar.gz",
        sha256: "617ab53be8c77ad6c496ca9d3d108f569612b82785d639c69c45b0075b263555",
        bytes: 117410993,
      ),
      PlatformArch.arm64: AntigravityReleaseArtifact(
        url: "$_base/linux-arm/cli_linux_arm64.tar.gz",
        sha256: "b9669b72775e0fe604ae71389b2b4fd34bf4a0dc8ed4edae7806349a677a6a20",
        bytes: 107400959,
      ),
    },
    PlatformOs.windows: {
      PlatformArch.x64: AntigravityReleaseArtifact(
        url: "$_base/windows-x64/cli_windows_x64.exe",
        sha256: "1e6bc614f11310a6c6e9c6d643d3309f071d7d9f099e7e24c9007f0fea59e88c",
        bytes: 297797400,
      ),
      PlatformArch.arm64: AntigravityReleaseArtifact(
        url: "$_base/windows-arm/cli_windows_arm64.exe",
        sha256: "be5ea15ffb58c82f7f59ee028b0d59bde28e9ef18287671c6325810d4573fb59",
        bytes: 279774016,
      ),
    },
  };

  static AntigravityReleaseArtifact artifactFor({required PlatformTarget target}) =>
      artifacts[target.os]?[target.arch] ??
      (throw StateError("Missing Antigravity release artifact for ${target.key}"));

  static String binaryFileName({required PlatformTarget target}) =>
      target.os == PlatformOs.windows ? windowsBinaryFileName : posixBinaryFileName;
}
