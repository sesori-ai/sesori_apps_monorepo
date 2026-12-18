import "dart:async";
import "dart:collection";
import "dart:convert";
import "dart:io" show FileSystemException, ProcessException, RandomAccessFile;

import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show NetworkReachabilityApi;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../api/filesystem_api.dart";
import "../api/shell_command_api.dart";
import "models/output_redactor.dart";
import "models/scheduled_command_result.dart";

/// Runs the shell commands wake-ups and tasks carry, writing each run's
/// output as `stdout.txt` and `stderr.txt`, which only the user can open, in
/// the folder it is given. A run that fails while the computer is offline
/// reads as [ScheduledCommandOffline].
class ScheduledCommandRepository({
  required final ShellCommandApi _shell,
  required final FilesystemApi _files,
  required final NetworkReachabilityApi _network,
}) {
  /// How long the streams may stay open after the shell ended or was killed:
  /// a process it started in the background can hold them.
  static const Duration _drainGrace = Duration(seconds: 5);

  /// Runs [command] in [workingDirectory] with its output in [folder], which
  /// only the user can open, with [environment] added to the bridge's own.
  /// Kills it after [timeout], or once [stop] completes. With [redactor],
  /// the output is redacted as it streams, before it is written or kept.
  Future<ScheduledCommandResult> run({
    required String folder,
    required String command,
    required String workingDirectory,
    required Map<String, String>? environment,
    required Duration timeout,
    required Future<void> stop,
    required OutputRedactor? redactor,
  }) async {
    final ({ShellCommandEnding ending, ({_StreamCapture stdout, _StreamCapture stderr}) output}) run;
    try {
      run = await _shell.run(
        command: command,
        workingDirectory: workingDirectory,
        environment: environment,
        timeout: timeout,
        stop: stop,
        capture: ({required stdout, required stderr}) => (
          stdout: _StreamCapture(
            stream: stdout,
            files: _files,
            path: p.join(folder, "stdout.txt"),
            redactor: redactor,
          ),
          stderr: _StreamCapture(
            stream: stderr,
            files: _files,
            path: p.join(folder, "stderr.txt"),
            redactor: redactor,
          ),
        ),
      );
    } on ProcessException catch (error) {
      return ScheduledCommandCouldNotStart(error: error.message);
    }
    final killed = switch (run.ending) {
      ShellCommandExited() => false,
      ShellCommandTimedOut() || ShellCommandStopped() || ShellCommandInterruptedBySleep() => true,
    };
    final (stdout, stderr) = await (
      run.output.stdout.finish(grace: _drainGrace, killed: killed),
      run.output.stderr.finish(grace: _drainGrace, killed: killed),
    ).wait;
    final failed = switch (run.ending) {
      ShellCommandExited(exitCode: 0) || ShellCommandStopped() || ShellCommandInterruptedBySleep() => false,
      ShellCommandExited() || ShellCommandTimedOut() => true,
    };
    // Asked only after a failure, so a command that works costs no lookup.
    if (failed && !await _network.isOnline()) return ScheduledCommandOffline(stdout: stdout, stderr: stderr);
    return switch (run.ending) {
      ShellCommandExited(:final exitCode) => ScheduledCommandExited(exitCode: exitCode, stdout: stdout, stderr: stderr),
      ShellCommandTimedOut() => ScheduledCommandTimedOut(timeout: timeout, stdout: stdout, stderr: stderr),
      ShellCommandStopped() => ScheduledCommandStopped(stdout: stdout, stderr: stderr),
      ShellCommandInterruptedBySleep() => ScheduledCommandInterruptedBySleep(stdout: stdout, stderr: stderr),
    };
  }
}

/// Copies one output stream to [_path] while tallying it. The stream pauses
/// while a write is pending, so a command that outruns the disk waits for it
/// instead of piling chunks up in memory.
///
/// A file that cannot be opened or written, as on a full disk, fails only the
/// copy: the tally goes on, and the output no longer names the file.
///
/// With [_redactor], the decoded output is redacted first, and only the
/// redacted text reaches the file and the tally.
final class _StreamCapture({
  required Stream<List<int>> stream,
  required final FilesystemApi _files,
  required final String _path,
  required final OutputRedactor? _redactor,
}) {
  final _OutputTally _tally = _OutputTally();
  late final _RedactingSink? _redacting = switch (_redactor) {
    null => null,
    final redactor => _RedactingSink(
      redactor: redactor,
      tally: _tally,
      onText: (text) {
        final previous = _lastWrite;
        _lastWrite = previous.then((_) => _write(chunk: utf8.encode(text)));
      },
    ),
  };
  late final Sink<List<int>> _text = const Utf8Decoder(
    allowMalformed: true,
  ).startChunkedConversion(_redacting ?? _tally);
  final Completer<void> _ended = Completer<void>();
  late final Future<RandomAccessFile?> _file;
  late final StreamSubscription<List<int>> _subscription;
  Future<void> _lastWrite = Future<void>.value();
  bool _saved = true;

  this {
    _file = _open();
    _subscription = stream.listen(
      (chunk) {
        _text.add(chunk);
        // Redacted text is written as it comes out of the redactor.
        if (_redactor == null) _lastWrite = _write(chunk: chunk);
        _subscription.pause(_lastWrite);
      },
      onError: (Object error, StackTrace stackTrace) => Log.w("Could not read a command's output", error, stackTrace),
      onDone: _ended.complete,
    );
  }

  /// Waits up to [grace] for the stream to end, then closes the file. The
  /// output of a [killed] command, or a stream still open, may end partway
  /// through a value the redactor hides, so its end is redacted as cut.
  Future<CommandStreamOutput> finish({required Duration grace, required bool killed}) async {
    var open = false;
    await _ended.future.timeout(
      grace,
      onTimeout: () {
        open = true;
        return _subscription.cancel();
      },
    );
    _redacting?.cut = killed || open;
    _text.close();
    await _lastWrite;
    if (await _file case final file?) {
      try {
        await file.close();
      } on FileSystemException catch (error, stackTrace) {
        _failed(error: error, stackTrace: stackTrace);
      }
    }
    return CommandStreamOutput(
      path: _saved ? _path : null,
      wordCount: _tally.words,
      lastLines: _tally.lastLines,
      text: _tally.keptText,
    );
  }

  Future<RandomAccessFile?> _open() async {
    try {
      return await _files.openOwnerOnlyFileForWriting(path: _path);
    } on FileSystemException catch (error, stackTrace) {
      _failed(error: error, stackTrace: stackTrace);
      return null;
    }
  }

  Future<void> _write({required List<int> chunk}) async {
    final file = await _file;
    if (file == null || !_saved) return;
    try {
      await file.writeFrom(chunk);
    } on FileSystemException catch (error, stackTrace) {
      _failed(error: error, stackTrace: stackTrace);
    }
  }

  void _failed({required FileSystemException error, required StackTrace stackTrace}) {
    _saved = false;
    Log.w("Could not save a command's output to $_path", error, stackTrace);
  }
}

/// Hands decoded output redacted by [_redactor] to [_tally] and [_onText],
/// holding back the end a value the next output completes may start in
/// until the stream closes.
final class _RedactingSink({
  required final OutputRedactor _redactor,
  required final Sink<String> _tally,
  required final void Function(String text) _onText,
}) implements Sink<String> {
  String _rest = "";

  /// Set before [close] when the output may end partway through a value.
  bool cut = false;

  @override
  void add(String data) {
    final (:masked, :rest) = _redactor.redactChunk(text: "$_rest$data");
    _rest = rest;
    _emit(text: masked);
  }

  @override
  void close() {
    _emit(
      text: _redactor.redactEnd(text: _rest, cut: cut),
    );
    _rest = "";
    _tally.close();
  }

  void _emit({required String text}) {
    if (text.isEmpty) return;
    _tally.add(text);
    _onText(text);
  }
}

/// Counts the words of decoded output and keeps its last lines, and all of it
/// while it stays small.
final class _OutputTally() implements Sink<String> {
  static const int _keptLimit = 16 * 1024;
  static const int _tailLines = 20;
  static const int _maxLineLength = 400;

  final StringBuffer _kept = StringBuffer();
  bool _overflowed = false;
  final ListQueue<String> _tail = ListQueue();
  final StringBuffer _line = StringBuffer();
  bool _lineCut = false;
  bool _inWord = false;
  int words = 0;

  String? get keptText => _overflowed ? null : _kept.toString();

  List<String> get lastLines => List.unmodifiable(_tail);

  @override
  void add(String data) {
    if (!_overflowed) {
      if (_kept.length + data.length > _keptLimit) {
        _overflowed = true;
        _kept.clear();
      } else {
        _kept.write(data);
      }
    }
    for (final unit in data.codeUnits) {
      // Space, tab, line feed, vertical tab, form feed and carriage return.
      final isSpace = unit == 0x20 || (unit >= 0x09 && unit <= 0x0D);
      if (!isSpace && !_inWord) words++;
      _inWord = !isSpace;
      if (unit == 0x0A) {
        _endLine();
      } else if (_line.length < _maxLineLength) {
        _line.writeCharCode(unit);
      } else {
        _lineCut = true;
      }
    }
  }

  @override
  void close() {
    if (_line.isNotEmpty || _lineCut) _endLine();
  }

  void _endLine() {
    var line = _line.toString();
    if (line.endsWith("\r")) line = line.substring(0, line.length - 1);
    _tail.addLast(_lineCut ? "$line…" : line);
    if (_tail.length > _tailLines) _tail.removeFirst();
    _line.clear();
    _lineCut = false;
  }
}
