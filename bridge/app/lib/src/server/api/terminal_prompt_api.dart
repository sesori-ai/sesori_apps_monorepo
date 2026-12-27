import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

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

  /// Writes [message] and reads one line. The read blocks this isolate, so
  /// Ctrl+C is handled by a helper isolate, which ends the program.
  Future<String?> readLine({
    required String message,
    bool disableEcho = false, // disable it for passwords
  }) async {
    final hiddenEchoMode = disableEcho ? _stdin.echoMode : null;
    final ready = ReceivePort();
    final done = ReceivePort();
    await Isolate.spawn(
      _exitOnInterrupt,
      (ready: ready.sendPort, echoMode: hiddenEchoMode),
      onExit: done.sendPort,
    );
    final Object? stop = await ready.first;
    if (stop is! SendPort) throw StateError('The Ctrl+C helper sent no stop port');

    _stdout.write(message);
    try {
      if (hiddenEchoMode != null) _stdin.echoMode = false;
      return _stdin.readLineSync();
    } finally {
      if (hiddenEchoMode != null) {
        _stdin.echoMode = hiddenEchoMode;
        // The Enter key wasn't echoed either.
        _stdout.writeln();
      }
      stop.send(null);
      await done.first;
    }
  }

  static Future<void> _exitOnInterrupt(({SendPort ready, bool? echoMode}) args) async {
    final stop = ReceivePort();
    final subscription = ProcessSignal.sigint.watch().listen((_) async {
      if (args.echoMode case final echoMode?) stdin.echoMode = echoMode;
      stdout.writeln();
      await stdout.flush();
      exit(130);
    });
    args.ready.send(stop.sendPort);
    await stop.first;
    // Killing the isolate instead would leave Ctrl+C without any handler.
    await subscription.cancel();
  }
}
