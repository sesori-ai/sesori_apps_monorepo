/// Hides values in a command's output as it streams, before anything
/// writes or keeps it.
abstract interface class OutputRedactor() {
  /// [text], the output not yet redacted, split into its [masked] start,
  /// safe to write, and the [rest], to redact with the next output: a value
  /// the next output completes may start in it.
  ({String masked, String rest}) redactChunk({required String text});

  /// [text], the output's last part, redacted whole; when [cut], as the
  /// command was killed or its stream left open, without the end a value
  /// could start in.
  String redactEnd({required String text, required bool cut});
}
