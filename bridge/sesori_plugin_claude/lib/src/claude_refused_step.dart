import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginPermissionEnd;

/// The message the bridge sends Claude Code when the user refuses a step
/// (`{"behavior": "deny", "message": …}`). Claude returns it as the refused
/// tool's error, so it is the one string that certainly means "the user
/// refused this exact step" — the bridge sent it itself. The model still reads
/// this wording; only the card's display is changed (see [claudeToolErrorText]).
const String claudeUserDeniedToolMessage = "User denied permission.";

/// The error a finished Claude tool shows. A successful tool has none. A failed
/// one shows its [output], except when that output is exactly the bridge's own
/// deny message: then the user refused this step, and the card says so plainly
/// with [PluginPermissionEnd.refusedInSesori] instead of repeating the wording the
/// model was given.
String? claudeToolErrorText({required bool isError, required String? output}) {
  if (!isError) return null;
  return output == claudeUserDeniedToolMessage ? PluginPermissionEnd.refusedInSesori.notRunText : output;
}
