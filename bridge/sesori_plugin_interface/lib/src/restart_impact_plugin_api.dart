import "plugin_operation_exception.dart";

/// Optional support for a plugin that knows which of its shell commands a
/// restart of the bridge ends. For any other plugin the bridge can't tell.
abstract interface class RestartImpactPluginApi() {
  /// Throws a [PluginOperationException] that [PluginOperationException.isUnsupported]
  /// when the harness can't tell, such as a version that has no list. Any other
  /// failure means the answer is missing, so the user is asked before a restart.
  Future<PluginRestartImpact> restartImpact();
}

/// What a restart of the bridge does to a plugin's running work.
sealed class const PluginRestartImpact();

/// The harness runs on without the bridge, so nothing stops.
final class const PluginRestartGoesOn() extends PluginRestartImpact;

/// The harness ends with the bridge.
final class const PluginRestartStops({
  /// Each shell command running in the background. A command a turn waits for is left out: its agent
  /// hears that it was cut off.
  required final List<PluginRunningCommand> backgroundCommands,
}) extends PluginRestartImpact;

/// A shell command left running in the background. [sessionId] is the backend
/// session it belongs to; [command] is its text, or null where the harness
/// gives none.
typedef PluginRunningCommand = ({String sessionId, String? command});
