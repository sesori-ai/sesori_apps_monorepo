import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show bridgeVersion;

/// Stable Sesori and upstream identities for Google Antigravity.
abstract final class AntigravityIdentity() {
  static const String pluginId = "antigravity";
  static const String displayName = "Antigravity";
  static const String upstreamAgentName = "Antigravity ACP Server";

  /// Google 1.3.0 through 1.5.2 offered third-party account models only to recognized clients.
  /// Keep the Zed-compatible identity, which 1.5.29 still accepts, while retaining Sesori in the title.
  static const acpClientIdentity = AcpClientIdentity(
    name: "zed",
    title: "Sesori Bridge (Zed compatibility)",
    version: bridgeVersion,
  );
}
