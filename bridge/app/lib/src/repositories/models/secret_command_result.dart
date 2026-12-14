import "../../api/shell_command_api.dart" show ShellCommandEnding;

/// How a command run with a secret ended. Its output is raw: it may still
/// hold the secret, so it is never logged or stored as it is.
sealed class const SecretCommandResult();

final class const SecretCommandEnded({
  required final ShellCommandEnding ending,
  required final CapturedOutput stdout,
  required final CapturedOutput stderr,
}) extends SecretCommandResult;

/// The shell could not start, for example because the folder is gone.
final class const SecretCommandCouldNotStart({required final String error}) extends SecretCommandResult;

/// The start of one output stream, kept in memory. [cut] when the stream
/// went on past what was kept.
final class const CapturedOutput({required final String text, required final bool cut});
