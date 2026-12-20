import 'dart:async';
import 'dart:convert';
import 'dart:io';

class TerminalPromptApi({
  required final Stdin _stdin,
  required final Stdout _stdout,
}) {
  bool get isInteractive => _stdin.hasTerminal && _stdout.hasTerminal;

  void writeLine({required String message}) => _stdout.writeln(message);

  /// Writes [message] and reads one line without blocking the isolate, unlike
  /// [readLine], so SIGINT and SIGTERM handlers still run while it waits.
  /// Returns null at EOF, or once [cancel] completes before a line arrives.
  Future<String?> readLineUnlessCancelled({required String message, required Future<void> cancel}) async {
    _stdout.write(message);
    final line = Completer<String?>();
    final subscription = _stdin
        .transform(const SystemEncoding().decoder)
        .transform(const LineSplitter())
        .listen(
          (value) {
            if (!line.isCompleted) line.complete(value);
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!line.isCompleted) line.completeError(error, stackTrace);
          },
          onDone: () {
            if (!line.isCompleted) line.complete(null);
          },
        );
    unawaited(
      cancel.then((_) {
        if (line.isCompleted) return;
        // End the prompt's line, so later output starts on its own line.
        _stdout.writeln();
        line.complete(null);
      }),
    );
    try {
      return await line.future;
    } finally {
      unawaited(subscription.cancel());
    }
  }

  String? readLine({
    required String message,
    bool disableEcho = false, // disable it for passwords
  }) {
    _stdout.write(message);

    if (disableEcho) {
      final previousEchoMode = _stdin.echoMode;
      try {
        _stdin.echoMode = false;
        return _stdin.readLineSync();
      } finally {
        _stdin.echoMode = previousEchoMode;
      }
    } else {
      return _stdin.readLineSync();
    }
  }
}
