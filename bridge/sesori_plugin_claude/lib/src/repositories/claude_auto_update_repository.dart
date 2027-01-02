import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show shellEnvironmentIncompleteVariable;

import "../api/claude_settings_api.dart";
import "../api/claude_windows_policy_api.dart";

/// Whether Claude Code's automatic updates are on, by the variables its docs
/// name. `claude update` itself ignores `DISABLE_AUTOUPDATER`, and `claude
/// doctor`, which reports the result, writes to the user's login keychain.
/// Where an organization manages Claude Code in a place Sesori doesn't read,
/// updates count as off.
class ClaudeAutoUpdateRepository({
  required final ClaudeSettingsApi _settings,
  required final Map<String, String> _environment,

  /// Null on other systems than Windows.
  required final ClaudeWindowsPolicyApi? _windowsPolicy,
}) {
  /// Settings that cannot be read count as off: they may hold that choice.
  Future<bool> isOn() async {
    if (_environment.containsKey(shellEnvironmentIncompleteVariable)) {
      Log.i("[claude] not updated: Sesori Desktop could not read the shell profile, which may turn updates off");
      return false;
    }
    if (await _windowsPolicy?.mayHavePolicy() ?? false) return false;
    try {
      return !_settings.hasOtherManagedSettings() &&
          !["DISABLE_AUTOUPDATER", "DISABLE_UPDATES"].any((name) => _values(name: name).any(_isTrue)) &&
          // Any value sets this one, `0` included.
          _values(name: "CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC").every((value) => value.isEmpty);
    } on Object catch (error, stackTrace) {
      Log.w("[claude] not updated: Claude Code's settings could not be checked", error, stackTrace);
      return false;
    }
  }

  List<String> _values({required String name}) => [?_environment[name], ..._settings.readVariable(name: name)];

  bool _isTrue(String value) => !const {"", "0", "false", "no", "off"}.contains(value.trim().toLowerCase());
}
