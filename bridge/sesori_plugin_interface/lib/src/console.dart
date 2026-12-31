import "dart:io";

import "ansi_color.dart";
import "log.dart";

/// User-facing console output for the bridge and its plugins.
///
/// Distinct from [Log]: [Console] messages are shown to the user regardless of
/// the configured log level, because the bridge must remain operable even when
/// logging is silenced (e.g. `--log-level error`, or redirecting stderr with
/// `2>/dev/null`). Use it for prompts, requests, and status the user must see
/// to operate the bridge — never for diagnostics, which belong in [Log].
///
/// Routine output goes to stdout; [Console.warning] and [Console.error] go to
/// stderr and are colorized (yellow and red respectively) when writing to an
/// interactive terminal.
class Console._() {
  /// Lets this isolate go on when nobody reads its output any more, because the
  /// program that started the bridge died. Without it the first failed write is
  /// an uncaught error, which ends the bridge before it cleans up. With it that
  /// error only ends the printing. Each isolate has its own stdout and stderr.
  static void keepRunningWhenOutputCloses() {
    stdout.done.ignore();
    stderr.done.ignore();
  }

  /// Writes a user-facing message to stdout, followed by a newline.
  static void message(String text) => stdout.writeln(text);

  /// Writes a progress line that programs read but a person doesn't need: to
  /// the log when [Log.sink] is set, otherwise to stdout like [message].
  static void status(String text) => Log.sink == null ? message(text) : Log.i(text);

  /// Writes a user-facing warning to stderr in yellow, followed by a newline.
  static void warning(String text) => stderr.writeln(
    AnsiColorFormatter.colorize(text: text, color: AnsiColor.yellow, out: stderr),
  );

  /// Writes a user-facing error to stderr in red, followed by a newline.
  static void error(String text) => stderr.writeln(
    AnsiColorFormatter.colorize(text: text, color: AnsiColor.red, out: stderr),
  );
}
