import "dart:async";
import "dart:io";
import "dart:isolate";

import "ansi_color.dart";
import "console.dart";

/// Log levels ordered from most to least verbose.
///
/// The [index] of each value determines filtering: messages with a level
/// below [Log.level] are silently discarded.
enum LogLevel() {
  verbose,
  debug,
  info,
  warning,
  error,
}

/// Lightweight global diagnostic logger for the bridge and its plugins.
///
/// Set [Log.level] once at startup (defaults to [LogLevel.info]); messages
/// below that level are silently discarded. All levels write to stderr, so the
/// log stream can be redirected or silenced (`--log-level error`, `2>/dev/null`)
/// without affecting user-facing output. For messages the user must see to
/// operate the bridge — prompts, requests, essential status — use [Console]
/// instead; it always writes to stdout regardless of [Log.level].
class Log._() {
  /// Current minimum log level. Defaults to [LogLevel.info].
  static LogLevel level = LogLevel.info;

  /// Receives every log line instead of stderr. Set once at startup when a
  /// person reads the terminal; null writes to stderr.
  static void Function(String text)? sink;

  /// Runs [body] in a new isolate that logs like this one: [level] and [sink]
  /// are not shared between isolates.
  static Future<T> runInIsolate<T>(FutureOr<T> Function() body) {
    final callerLevel = level;
    final callerSink = sink;
    return Isolate.run(() {
      Console.keepRunningWhenOutputCloses();
      level = callerLevel;
      sink = callerSink;
      return body();
    });
  }

  /// Log a verbose-level message (most detailed tracing).
  static void v(String message) => _write(LogLevel.verbose, message, null, null);

  /// Log a debug-level message.
  static void d(String message) => _write(LogLevel.debug, message, null, null);

  /// Log an info-level message.
  static void i(String message) => _write(LogLevel.info, message, null, null);

  /// Log a warning-level message.
  // ignore: no_slop_linter/prefer_required_named_parameters, logging APIs keep the primary message positional
  static void w(String message, [Object? error, StackTrace? st]) => _write(LogLevel.warning, message, error, st);

  /// Log an error-level message.
  // ignore: no_slop_linter/prefer_required_named_parameters, logging APIs keep the primary message positional
  static void e(String message, [Object? error, StackTrace? st]) => _write(LogLevel.error, message, error, st);

  // ignore: no_slop_linter/prefer_required_named_parameters, private logging sink mirrors the public logging APIs
  static void _write(
    LogLevel msgLevel,
    String rawMessage,
    Object? error,
    StackTrace? st,
  ) {
    if (msgLevel.index < level.index) return;

    final buffer = StringBuffer();
    // The [CallerClass] tag is debugging noise at normal verbosity. Only show it
    // when the configured level is debug/verbose, where the extra context helps.
    if (level.index <= LogLevel.debug.index) {
      final callerClass = _getCallerClassName();
      buffer.write("[$callerClass]");
      if (!rawMessage.startsWith("[")) {
        buffer.write(" ");
      }
    }
    buffer.write(rawMessage);
    if (error != null) {
      buffer.write("\n -- Error on next line(s)\n");
      buffer.write(error.toString());
    }
    if (st != null) {
      buffer.write("\n");
      buffer.write(st.toString());
    }

    if (sink case final sink?) {
      sink(buffer.toString());
      return;
    }

    // All other diagnostic logs go to stderr so the log stream stays separate from
    // user-facing output (which [Console] writes to stdout) and can be
    // silenced without making the bridge unoperable.
    stderr.writeln(_colorizeForLevel(msgLevel: msgLevel, text: buffer.toString()));
  }

  /// Colorizes log lines by severity when stderr is an interactive terminal:
  /// verbose is gray, debug is light blue, warning is yellow, and error is red.
  /// Info lines are written without color.
  static String _colorizeForLevel({required LogLevel msgLevel, required String text}) {
    switch (msgLevel) {
      case LogLevel.verbose:
        return AnsiColorFormatter.colorize(text: text, color: AnsiColor.gray, out: stderr);
      case LogLevel.debug:
        return AnsiColorFormatter.colorize(text: text, color: AnsiColor.blue, out: stderr);
      case LogLevel.warning:
        return AnsiColorFormatter.colorize(text: text, color: AnsiColor.yellow, out: stderr);
      case LogLevel.error:
        return AnsiColorFormatter.colorize(text: text, color: AnsiColor.red, out: stderr);
      case LogLevel.info:
        return text;
    }
  }

  static String _getCallerClassName() {
    // Stack frames from this method up to the original caller:
    //   #0 Log._getCallerClassName
    //   #1 Log._write
    //   #2 Log.<v|d|i|w|e>      (the public entry point)
    //   #3 <caller>             (the class we want to name)
    const callerLineIndex = 3;
    final trace = StackTrace.current.toString().split('\n');

    if (trace.length < callerLineIndex + 1) {
      return "Unknown0";
    }

    // Example frame:
    // #3      OrchestratorSession.run (package:sesori_bridge/src/bridge/orchestrator.dart:369:13)
    final line = trace[callerLineIndex];

    final match = RegExp(r'#\d+\s+(.+?)\.').firstMatch(line);

    if (match != null) {
      return match.group(1) ?? "Unknown1";
    }

    return 'Unknown';
  }
}
