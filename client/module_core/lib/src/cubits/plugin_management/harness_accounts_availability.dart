import "package:sesori_shared/sesori_shared.dart";

/// What a harness' settings show about accounts beside the computer's login.
enum HarnessAccountsAvailability() {
  /// The bridge manages accounts for the harness.
  available,

  /// Claude Code or Codex on a Windows bridge, which offers no accounts yet.
  notOnWindows,

  /// The harness has no accounts here.
  none;

  /// The availability for [plugin] on a bridge running on [platform], or an
  /// unknown platform when null.
  static HarnessAccountsAvailability of({
    required PluginManagementMetadata plugin,
    required BridgePlatform? platform,
  }) {
    if (plugin.managementCapabilities.contains(PluginManagementCapability.accounts)) return available;
    final offersAccountsElsewhere = plugin.setup.id == Harness.claude.name || plugin.setup.id == Harness.codex.name;
    return offersAccountsElsewhere && platform == BridgePlatform.windows ? notOnWindows : none;
  }
}
