import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/antigravity_acp_api.dart";
import "../api/antigravity_login_process.dart";
import "../builders/antigravity_launch_spec_builder.dart";
import "../models/antigravity_authentication.dart";
import "../models/antigravity_runtime_binary.dart";

/// Owns the `antigravity acp --login` child of one login attempt.
///
/// The CLI prints a Google sign-in URL on its own line, then reads one line
/// from stdin: the code shown after approval, or the full URL of that page.
/// It exits 0 once the token is stored in the isolated profile.
final class AntigravityAuthenticationRepository({
  required final AntigravityAcpApi _api,
  required final AntigravityLaunchSpecBuilder _launchSpecBuilder,
}) {
  static const int _outputTailLines = 20;
  static final RegExp _url = RegExp(r"https?://\S+");

  final Completer<Uri> _authorizationUri = Completer<Uri>();
  final Completer<int> _exitCode = Completer<int>();
  final List<StreamSubscription<String>> _pipes = [];
  final List<Future<void>> _pipesClosed = [];
  final List<String> _outputTail = [];
  Future<AntigravityLoginProcess>? _spawn;
  Future<void>? _disposal;

  String? _submittedCode;

  /// The last output lines with URLs and the submitted code removed, for local failure logs.
  String get outputTail => _outputTail.join("\n");

  /// Spawns the login and completes with the sign-in URL it prints. Fails
  /// when the CLI exits first; the caller bounds the wait.
  Future<Uri> start({
    required AntigravityRuntimeBinary binary,
    required String geminiHome,
    required Map<String, String> environment,
  }) async {
    final spawn = _api.startLogin(
      binaryPath: binary.path,
      arguments: _launchSpecBuilder.loginArguments(geminiHome: geminiHome),
      // The user signs in on whichever device they tap "Open Browser" on, so
      // the CLI must not open a browser on the bridge host. Over SSH it skips
      // that and only prints the URL; `login --no-browser` can't target the
      // isolated profile, so the login reports a remote session instead.
      environment: {...environment, "SSH_CONNECTION": "sesori"},
    );
    _spawn = spawn;
    final process = await spawn;
    unawaited(process.exitCode.then(_exitCode.complete));
    // Both pipes are drained until they close so the CLI never blocks on a full pipe.
    _drain(lines: process.stdoutLines, onLine: _onStdout);
    _drain(lines: process.stderrLines, onLine: _keepTail);
    unawaited(
      waitForExit().then((exitCode) {
        if (_authorizationUri.isCompleted) return;
        _authorizationUri.completeError(
          AntigravityAuthenticationException(
            message: "Antigravity exited with code $exitCode before printing a sign-in URL",
            cause: null,
          ),
        );
      }),
    );
    return await _authorizationUri.future;
  }

  /// Writes [code] to the CLI as one line. The bridge runtime allows one
  /// submission per operation and has already normalized the code.
  Future<void> submitCode({required String code}) async {
    final process = await _started();
    _submittedCode = code;
    await process.writeLine(line: code);
  }

  /// Completes with the exit code once the CLI has exited and closed both pipes.
  Future<int> waitForExit() async {
    final exitCode = await _exitCode.future;
    await Future.wait(_pipesClosed);
    return exitCode;
  }

  /// Stops a running CLI, forcing it after a grace period, waits for it to
  /// exit, and stops reading its pipes.
  Future<void> dispose() => _disposal ??= _stop();

  void _onStdout(String line) {
    final trimmed = line.trim();
    if (!_authorizationUri.isCompleted && trimmed.startsWith("https://")) {
      final uri = Uri.tryParse(trimmed);
      if (uri != null && uri.host.isNotEmpty) {
        _authorizationUri.complete(uri);
        return;
      }
    }
    _keepTail(line);
  }

  void _keepTail(String line) {
    final code = _submittedCode;
    final withoutUrl = line.replaceAll(_url, "<url>");
    _outputTail.add(code == null ? withoutUrl : withoutUrl.replaceAll(code, "<code>"));
    if (_outputTail.length > _outputTailLines) _outputTail.removeAt(0);
  }

  void _drain({required Stream<String> lines, required void Function(String line) onLine}) {
    final closed = Completer<void>();
    _pipesClosed.add(closed.future);
    _pipes.add(
      lines.listen(
        onLine,
        onError: (Object error, StackTrace stackTrace) => Log.w("[antigravity] login pipe failed", error, stackTrace),
        onDone: closed.complete,
      ),
    );
  }

  Future<void> _stop() async {
    final AntigravityLoginProcess process;
    try {
      // An in-flight spawn is awaited so a cancelled login leaves no CLI behind.
      process = await _started();
    } on Object catch (error) {
      // Nothing is running; start already reported the failed spawn.
      Log.d("[antigravity] no login process to stop: ${error.runtimeType}");
      return;
    }
    if (!_exitCode.isCompleted) await process.stop();
    // A descendant can keep a pipe open after the CLI exits.
    await Future.wait(_pipes.map((pipe) => pipe.cancel()));
  }

  Future<AntigravityLoginProcess> _started() => _spawn ?? Future.error(StateError("Antigravity login has not started"));
}
