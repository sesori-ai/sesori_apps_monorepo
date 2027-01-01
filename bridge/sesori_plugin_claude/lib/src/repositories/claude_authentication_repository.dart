import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/claude_process_factory.dart";
import "../api/claude_process_launch.dart";
import "../models/claude_authentication_exception.dart";
import "../models/claude_login_command.dart";
import "../models/claude_pasted_code.dart";
import "parsers/claude_login_output_parser.dart";

/// Owns the Claude Code login child of one login attempt: `claude auth login
/// --claudeai` for the computer, or `claude setup-token` in a terminal for an
/// added account.
final class ClaudeAuthenticationRepository({
  required final ClaudeLoginCommand _command,
  required final HostClaudeProcessFactory _processFactory,
  required final String _binaryPath,
  required final String _workingDirectory,
  required final Map<String, String> _environment,
  final Duration _killGrace = const Duration(seconds: 5),
}) {
  static const int _stderrTailLines = 20;
  static const Duration _enterDelay = Duration(milliseconds: 200);

  final ClaudeLoginOutputParser _parser = const ClaudeLoginOutputParser();
  final Completer<Uri> _authorizationUri = Completer<Uri>();
  final Completer<int> _exitCode = Completer<int>();
  final Completer<void> _pipesClosed = Completer<void>();
  final CompositeSubscription _pipes = CompositeSubscription();
  final List<String> _stderrTail = [];
  Future<ClaudeProcessHandle>? _spawn;
  Future<void>? _disposal;
  final Completer<String> _oauthToken = Completer<String>();

  /// The token read so far: a narrow terminal wraps it over several lines.
  String? _partialToken;

  /// Completes with the token `claude setup-token` prints after the code is
  /// accepted. Never completes for `auth login`.
  Future<String> get oauthToken => _oauthToken.future;

  ClaudePastedCode? _submittedCode;

  /// The last stderr lines with URLs and the submitted code removed, for local failure logs.
  String get stderrTail => _stderrTail.join("\n");

  /// Spawns the CLI and completes with the sign-in URL it prints. Fails when
  /// the CLI prints an unusable URL or exits first; the caller bounds the wait.
  Future<Uri> start() async {
    final launch = ClaudeProcessLaunch(
      binaryPath: _binaryPath,
      arguments: switch (_command) {
        ClaudeLoginCommand.authLogin => const ["auth", "login", "--claudeai"],
        ClaudeLoginCommand.setupToken => const ["setup-token"],
      },
      workingDirectory: _workingDirectory,
      environment: _environment,
    );
    final spawn = switch (_command) {
      ClaudeLoginCommand.authLogin => _processFactory.spawn(launch),
      // With plain pipes `setup-token` prints nothing.
      ClaudeLoginCommand.setupToken => _processFactory.spawnTerminal(launch: launch),
    };
    _spawn = spawn;
    final process = await spawn;
    // Broken pipes surface on `stdin.done`; the exit code reports the failure.
    unawaited(process.stdin.done.catchError((Object _) {}));
    unawaited(process.exitCode.then(_exitCode.complete));
    // Both pipes are drained until they close so the CLI never blocks on a full pipe.
    final stdoutClosed = Completer<void>();
    final stderrClosed = Completer<void>();
    _pipes.add(
      _decodeLines(bytes: process.stdout).listen(
        (line) {
          if (_authorizationUri.isCompleted) {
            if (_oauthToken.isCompleted) return;
            if (_partialToken case final partial?) {
              // The blank line between two terminal rows does not end a wrapped token.
              if (_parser.isBlank(line: line)) return;
              if (_parser.parseTokenContinuation(line: line) case final more?) {
                _partialToken = partial + more;
              } else {
                _oauthToken.complete(partial);
              }
              return;
            }
            try {
              _partialToken = _parser.parseOAuthToken(line: line);
            } on ClaudeAuthenticationException catch (error, stackTrace) {
              // `auth login` never waits for a token.
              _oauthToken.future.ignore();
              _oauthToken.completeError(error, stackTrace);
            }
            return;
          }
          switch (_parser.parseLine(line: line)) {
            case ClaudeLoginOutputNone():
              break;
            case ClaudeLoginOutputUrl(:final authorizationUri):
              _authorizationUri.complete(authorizationUri);
            case ClaudeLoginOutputInvalidUrl(:final length):
              _authorizationUri.completeError(
                ClaudeAuthenticationException(
                  message: "Claude Code printed an unusable sign-in URL ($length characters)",
                ),
              );
          }
        },
        onError: (Object error, StackTrace stackTrace) => Log.w("[claude] login stdout failed", error, stackTrace),
        onDone: () {
          if (_partialToken case final partial? when !_oauthToken.isCompleted) _oauthToken.complete(partial);
          stdoutClosed.complete();
        },
      ),
    );
    _pipes.add(
      _decodeLines(bytes: process.stderr).listen(
        (line) {
          _stderrTail.add(_withoutCode(line: _parser.redactLine(line: line)));
          if (_stderrTail.length > _stderrTailLines) _stderrTail.removeAt(0);
        },
        onError: (Object error, StackTrace stackTrace) => Log.w("[claude] login stderr failed", error, stackTrace),
        onDone: stderrClosed.complete,
      ),
    );
    unawaited(Future.wait([stdoutClosed.future, stderrClosed.future]).then((_) => _pipesClosed.complete()));
    unawaited(
      waitForExit().then((exitCode) {
        if (_authorizationUri.isCompleted) return;
        _authorizationUri.completeError(
          ClaudeAuthenticationException(
            message: "Claude Code exited with code $exitCode before printing a sign-in URL",
          ),
        );
      }),
    );
    return await _authorizationUri.future;
  }

  String _withoutCode({required String line}) =>
      _submittedCode?.value.split("#").fold<String>(line, (rest, part) => rest.replaceAll(part, "<code>")) ?? line;

  /// Writes [code] to the CLI as one line. The bridge runtime allows one
  /// submission per operation.
  Future<void> submitCode({required ClaudePastedCode code}) async {
    final process = await _started();
    _submittedCode = code;
    switch (_command) {
      case ClaudeLoginCommand.authLogin:
        process.stdin.add(utf8.encode("${code.value}\n"));
      case ClaudeLoginCommand.setupToken:
        // A terminal app reads Enter as a carriage return, and one sent in the
        // same chunk as the code would be read as part of a paste.
        process.stdin.add(utf8.encode(code.value));
        await process.stdin.flush();
        await Future<void>.delayed(_enterDelay);
        process.stdin.add(const [0x0d]);
    }
    await process.stdin.flush();
  }

  /// Completes with the exit code once the CLI has exited and closed both
  /// pipes. The exit can be reported before the last output arrives, so this
  /// waits for the stderr tail to be complete.
  Future<int> waitForExit() async {
    final exitCode = await _exitCode.future;
    await _pipesClosed.future;
    return exitCode;
  }

  /// Stops a running CLI, forcing it after a grace period, waits for it to
  /// exit, and stops reading its pipes.
  Future<void> dispose() => _disposal ??= _stop();

  Future<void> _stop() async {
    final ClaudeProcessHandle process;
    try {
      // An in-flight spawn is awaited so a cancelled login leaves no CLI behind.
      process = await _started();
    } on Object {
      // Nothing is running; start reports a failed spawn.
      return;
    }
    // Signals go by PID, so a CLI whose exit was already read is not signalled.
    if (!_exitCode.isCompleted) {
      process.kill();
      try {
        await process.exitCode.timeout(_killGrace);
      } on TimeoutException {
        process.kill(io.ProcessSignal.sigkill);
        await process.exitCode;
      }
    }
    // A descendant can keep a pipe open after the CLI exits.
    await _pipes.cancel();
  }

  Future<ClaudeProcessHandle> _started() => _spawn ?? Future.error(StateError("Claude Code login has not started"));

  static Stream<String> _decodeLines({required Stream<List<int>> bytes}) =>
      bytes.transform(const Utf8Decoder(allowMalformed: true)).transform(const LineSplitter());
}
