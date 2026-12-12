/// How a scheduled command's run ended.
sealed class const ScheduledCommandResult();

final class const ScheduledCommandExited({
  required final int exitCode,
  required final CommandStreamOutput stdout,
  required final CommandStreamOutput stderr,
}) extends ScheduledCommandResult;

/// Killed at its timeout; the streams hold what it wrote until then.
final class const ScheduledCommandTimedOut({
  required final Duration timeout,
  required final CommandStreamOutput stdout,
  required final CommandStreamOutput stderr,
}) extends ScheduledCommandResult;

/// Killed by a bridge shutdown.
final class const ScheduledCommandStopped({
  required final CommandStreamOutput stdout,
  required final CommandStreamOutput stderr,
}) extends ScheduledCommandResult;

/// Killed because the computer slept during the run; it says nothing about
/// the command, so it is no failure.
final class const ScheduledCommandInterruptedBySleep({
  required final CommandStreamOutput stdout,
  required final CommandStreamOutput stderr,
}) extends ScheduledCommandResult;

/// Exited with an error or timed out while the computer was offline; it says
/// nothing sure about the command, so it is no failure.
final class const ScheduledCommandOffline({
  required final CommandStreamOutput stdout,
  required final CommandStreamOutput stderr,
}) extends ScheduledCommandResult;

/// The command did not start, for example because its folder is gone.
final class const ScheduledCommandCouldNotStart({required final String error}) extends ScheduledCommandResult;

/// One output stream of a run, written whole to [path].
final class const CommandStreamOutput({
  /// The file holding the whole stream; null when it could not be written.
  required final String? path,
  required final int wordCount,

  /// Its last lines, each cut to a few hundred characters.
  required final List<String> lastLines,

  /// The whole stream, or null when it grew too large to keep in memory.
  required final String? text,
});
