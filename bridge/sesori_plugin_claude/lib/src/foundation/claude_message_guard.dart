import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

/// [handle] as a stream listener that drops a message it fails on: an error
/// escaping a listener would end the whole bridge.
///
/// For a message that ends a turn, [failedTurnEnd] gives the one to handle
/// instead, so that the turn still ends, as failed.
void Function(T message) dropOnError<T extends Object>({
  required void Function(T message) handle,
  required T? Function(T message)? failedTurnEnd,
}) => (message) {
  for (final attempt in [message, ?failedTurnEnd?.call(message)]) {
    try {
      return handle(attempt);
    } on Object catch (error, stack) {
      // Never the error itself: its text can quote the message.
      Log.e("[claude] dropped a message that failed with ${error.runtimeType}", null, stack);
    }
  }
};
