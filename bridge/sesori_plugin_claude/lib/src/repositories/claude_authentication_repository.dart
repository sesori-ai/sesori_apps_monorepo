import "dart:async";
import "dart:convert";
import "dart:io" as io;

import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/claude_process_factory.dart";
import "../api/claude_process_launch.dart";
import "../api/claude_sign_in_browser_api.dart";
import "../api/claude_sign_in_return_api.dart";
import "../models/claude_authentication_exception.dart";
import "../models/claude_browser_challenge.dart";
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

  /// Null when the sign-in goes with a pasted code from the start.
  required final ClaudeSignInBrowserApi? _browserApi,
  required final ClaudeSignInReturnApi _returnApi,
  final Duration _killGrace = const Duration(seconds: 5),
  final Duration _browserBudget = const Duration(seconds: 5),
  final Duration _tokenBudget = const Duration(seconds: 15),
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
  ClaudeSignInBrowser? _browser;
  ClaudeBrowserChallenge? _browserChallenge;
  Future<void>? _disposal;
  final Completer<String> _oauthToken = Completer<String>();

  /// The token read so far: a narrow terminal wraps it over several lines.
  String? _partialToken;

  /// Completes with the token `claude setup-token` prints after the code is
  /// accepted. Never completes for `auth login`.
  Future<String> get oauthToken => _oauthToken.future;

  /// Parts of the submitted code or return, kept out of [stderrTail].
  List<String> _submittedSecrets = const [];

  /// The last stderr lines with URLs and the submitted code or return removed, for local failure logs.
  String get stderrTail => _stderrTail.join("\n");

  /// Spawns the CLI and completes with the sign-in URL it prints. Fails when
  /// the CLI prints an unusable URL or exits first; the caller bounds the wait.
  Future<Uri> start() async {
    final spawn = _launch();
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

  Future<ClaudeProcessHandle> _launch() async {
    final browser = await _openBrowser();
    _browser = browser;
    final launch = ClaudeProcessLaunch(
      binaryPath: _binaryPath,
      arguments: switch (_command) {
        ClaudeLoginCommand.authLogin => const ["auth", "login", "--claudeai"],
        ClaudeLoginCommand.setupToken => const ["setup-token"],
      },
      workingDirectory: _workingDirectory,
      environment: {..._environment, ...?browser?.environment},
    );
    return await switch (_command) {
      ClaudeLoginCommand.authLogin => _processFactory.spawn(launch),
      // With plain pipes `setup-token` prints nothing.
      ClaudeLoginCommand.setupToken => _processFactory.spawnTerminal(launch: launch),
    };
  }

  Future<ClaudeSignInBrowser?> _openBrowser() async {
    try {
      return await _browserApi?.open();
    } on Object catch (error, stackTrace) {
      Log.w("[claude] the sign-in goes on with a code", error, stackTrace);
      return null;
    }
  }

  /// The page to sign in on through the browser, or null when Claude Code
  /// handed over no usable address soon after it printed the one for a code.
  Future<ClaudeBrowserChallenge?> browserChallenge() async {
    final browser = _browser;
    if (browser == null) return null;
    try {
      final address = await browser.address.timeout(_browserBudget);
      final challenge = ClaudeBrowserChallenge.tryParse(value: address);
      if (challenge == null) Log.w("[claude] unusable browser sign-in address; the sign-in goes on with a code");
      return _browserChallenge = challenge;
    } on TimeoutException {
      Log.w("[claude] no browser sign-in address; the sign-in goes on with a code");
      return null;
    }
  }

  /// Hands the sign-in page's return to Claude Code, which reports the outcome
  /// itself. Its errors never hold the return.
  Future<void> submitRedirect({required Uri redirectUri}) async {
    final challenge = _browserChallenge;
    if (challenge == null) throw StateError("No Claude Code browser sign-in waits for a return");
    if (!challenge.accepts(uri: redirectUri)) {
      throw ClaudeAuthenticationException(message: "The return does not match this sign-in");
    }
    _submittedSecrets = [
      for (final name in const ["code", "state"]) ?redirectUri.queryParameters[name],
    ];
    try {
      final statusCode = await _returnApi.open(returnUri: redirectUri);
      if (statusCode >= 400) {
        throw ClaudeAuthenticationException(message: "Claude Code answered the return with HTTP $statusCode");
      }
      // `setup-token` keeps running after a refused return.
      if (_command == ClaudeLoginCommand.setupToken) {
        await Future.any<Object>([oauthToken, _exitCode.future]).timeout(_tokenBudget);
      }
    } on ClaudeAuthenticationException {
      rethrow;
    } on Object catch (error, stackTrace) {
      // Claude Code already reported the outcome, and with it the listener closed.
      if (_oauthToken.isCompleted || _exitCode.isCompleted) return;
      Error.throwWithStackTrace(
        ClaudeAuthenticationException(message: "Claude Code did not take the return (${error.runtimeType})"),
        stackTrace,
      );
    }
  }

  String _withoutCode({required String line}) =>
      _submittedSecrets.fold(line, (rest, part) => part.isEmpty ? rest : rest.replaceAll(part, "<code>"));

  /// Writes [code] to the CLI as one line. The bridge runtime allows one
  /// submission per operation.
  Future<void> submitCode({required ClaudePastedCode code}) async {
    final process = await _started();
    _submittedSecrets = code.value.split("#");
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
    try {
      await _stopProcess();
    } finally {
      await _browser?.close();
    }
  }

  Future<void> _stopProcess() async {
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
