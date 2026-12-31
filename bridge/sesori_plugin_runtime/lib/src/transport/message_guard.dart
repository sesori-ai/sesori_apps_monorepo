import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

/// Runs [handle] for one message a harness sent and drops the message if that
/// fails: an error escaping a stream listener would end the whole bridge.
///
/// The log names the [operation] that failed, never what the harness sent.
/// [answerDropped] answers a request, which the harness would otherwise wait
/// on forever.
void dropOnError({
  required String operation,
  required void Function() handle,
  required void Function()? answerDropped,
}) {
  try {
    handle();
  } on Object catch (error, stack) {
    // Never the error itself: its text can quote the message.
    Log.e("dropped a message while $operation: ${error.runtimeType}", null, stack);
    answerDropped?.call();
  }
}
