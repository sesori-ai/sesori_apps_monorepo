/// How a command run with a secret ended. Its output is raw: it may still
/// hold the secret, so it is never logged or stored as it is.
sealed class const SecretCommandResult();

/// A run that started, with the start of each output stream.
sealed class const SecretCommandRan({required final CapturedOutput stdout, required final CapturedOutput stderr})
    extends SecretCommandResult;

final class const SecretCommandExited({
  required final int exitCode,
  required super.stdout,
  required super.stderr,
}) extends SecretCommandRan;

/// Killed at its timeout.
final class const SecretCommandTimedOut({required super.stdout, required super.stderr}) extends SecretCommandRan;

/// Killed because the bridge shut down.
final class const SecretCommandStopped({required super.stdout, required super.stderr}) extends SecretCommandRan;

/// Killed because the computer slept while it ran.
final class const SecretCommandInterruptedBySleep({required super.stdout, required super.stderr})
    extends SecretCommandRan;

/// The shell could not start, for example because the folder is gone.
final class const SecretCommandCouldNotStart({required final String error}) extends SecretCommandResult;

/// The start of one output stream, kept in memory. [cut] when the stream
/// went on past what was kept. [malformed] when what was kept is not valid
/// UTF-8: [text] then holds replacement characters where it was not.
final class const CapturedOutput({required final String text, required final bool cut, required final bool malformed});
