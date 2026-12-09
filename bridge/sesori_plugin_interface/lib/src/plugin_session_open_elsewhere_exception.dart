import "plugin_refusal_exception.dart";

/// Another app on the computer holds the session open for writing (for
/// example Codex Desktop holding a Codex thread), so the harness refuses to
/// let Sesori write to it until that app lets go.
///
/// A refusal like any other, so every path that shows [userFacingReason]
/// explains it; the bridge also tells clients the kind, so they can show their
/// own localized text.
class const PluginSessionOpenElsewhereException({
  required super.operation,
  required super.userFacingReason,
  required super.cause,
}) extends PluginRefusalException;
