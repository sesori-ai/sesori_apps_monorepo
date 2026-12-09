import "package:sesori_plugin_interface/sesori_plugin_interface.dart"
    show PluginRefusalException, PluginSessionOpenElsewhereException;
import "package:sesori_shared/sesori_shared.dart" show SendPromptRefusalReason;

/// Bridge-owned prompt rejection after a plugin refused the prompt with a
/// reason written for the user.
class const SessionPromptRefusedException({
  required final PluginRefusalException cause,
  required final StackTrace causeStackTrace,
}) implements Exception {
  String get userFacingReason => cause.userFacingReason;

  /// The kind of refusal, when clients explain it in their own words.
  SendPromptRefusalReason? get refusalReason => switch (cause) {
    PluginSessionOpenElsewhereException() => SendPromptRefusalReason.sessionOpenElsewhere,
    _ => null,
  };
}
