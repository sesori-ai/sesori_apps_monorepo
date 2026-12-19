import "plugin_operation_exception.dart";

/// A prompt Sesori wrote ([PluginPromptOrigin.sesori]) could not go out now:
/// the session's turn runs and the harness cannot take it into that turn. The
/// plugin kept nothing and cancelled nothing; the caller sends it again once
/// the session is idle. Only a plugin that would otherwise have to queue the
/// prompt or stop the turn throws it.
class const PluginPromptDeferredException({required super.operation}) extends PluginOperationException {
  this : super(statusCode: 409, message: "the session's turn is running; send it once the turn ends");
}
