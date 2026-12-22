import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show PluginRefusalException;

/// A harness process an earlier bridge left in the session's folder could not
/// be ended, so nothing may start another one there yet.
///
/// Clients see a refusal like any other. Sesori's own notices recognize it by
/// this type and try again, as it passes once the process is gone.
class const LeftBehindHarnessException({
  required super.userFacingReason,

  /// Completes when the attempt to end the process does, with whether the
  /// process is gone. The attempt can outlast the refused request.
  required final Future<bool> ended,
}) extends PluginRefusalException {
  this : super(operation: "endLeftBehindProcess", cause: null);
}
