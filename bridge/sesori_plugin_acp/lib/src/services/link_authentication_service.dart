import "dart:async";
import "dart:convert";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show stripAnsi;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

/// Signs in by running the harness's own login command. It prints a link, waits
/// until the user approved on that page, keeps the login itself and exits 0.
///
/// The link must be HTTPS on one of [_hosts]. Neither it nor anything else the
/// command prints is ever logged.
final class LinkAuthenticationService({
  required final HostProcessService _processes,
  required final String _logTag,
  required final String _executable,
  required final List<String> _arguments,
  required final Map<String, String> _environment,
  required final bool _runInShell,
  required final Set<String> _hosts,
  required final StartAbortSignal _aborted,
  final Duration _linkBudget = const Duration(seconds: 60),
  final Duration _overallBudget = const Duration(minutes: 10),
  final Duration _settle = const Duration(seconds: 1),
  final Duration _killGrace = const Duration(seconds: 3),
}) {
  static const int _maxOutput = 64 * 1024;
  static final RegExp _link = RegExp(r"https?://[^\s<>]+");
  static final RegExp _code = RegExp(r"\b[A-Z0-9]{4}-[A-Z0-9]{4}\b");

  final StringBuffer _output = StringBuffer();
  final Completer<void> _linkPrinted = Completer<void>();

  Stream<PluginAuthenticationLinkEvent> authenticate() async* {
    final elapsed = Stopwatch()..start();
    final abort = _aborted.whenAborted.then<Never>((_) => throw const PluginStartAbortedException());
    // Only raced below.
    abort.ignore();
    SpawnedProcess? running;
    final pipes = <StreamSubscription<String>>[];
    try {
      if (_aborted.isAborted) throw const PluginStartAbortedException();
      final process = await _processes.spawn(
        executable: _executable,
        arguments: _arguments,
        environment: _environment,
        workingDirectory: null,
        runInShell: _runInShell,
        includeParentEnvironment: true,
        lifetime: const ProcessLifetime.endsWithBridge(sharedHelperArguments: {}),
      );
      running = process;
      final exited = process.exitCode.then((exitCode) {
        running = null;
        return exitCode;
      });
      pipes.addAll([_read(bytes: process.stdout), _read(bytes: process.stderr)]);

      await _within(
        work: Future.any([
          _linkPrinted.future,
          exited.then((exitCode) => throw _LoginFailure("exited with code $exitCode before it printed a link")),
          abort,
        ]),
        budget: _linkBudget,
        stage: "print a link",
      );
      // The rest of the link and a code come right after its first part.
      await Future.any([Future<void>.delayed(_settle), abort]);
      yield _challenge();

      final exitCode = await _within(
        work: Future.any([exited, abort]),
        budget: _overallBudget - elapsed.elapsed,
        stage: "finish",
      );
      if (exitCode != 0) throw _LoginFailure("exited with code $exitCode");
      yield const PluginAuthenticationCompleted(suggestedLabel: null);
    } on PluginStartAbortedException {
      rethrow;
    } on Object catch (error, stackTrace) {
      Log.w("[$_logTag] login failed", error, stackTrace);
      yield PluginAuthenticationFailed(message: "The $_logTag login could not be completed.");
    } finally {
      if (running case final process?) await _stop(process: process);
      for (final pipe in pipes) {
        await pipe.cancel();
      }
    }
  }

  PluginAuthenticationLinkChallenge _challenge() {
    final output = stripAnsi(value: _output.toString());
    final link = Uri.tryParse(_link.firstMatch(output)?.group(0) ?? "");
    if (link == null ||
        link.scheme != "https" ||
        link.port != 443 ||
        link.userInfo.isNotEmpty ||
        !_hosts.contains(link.host)) {
      throw const _LoginFailure("printed a link that isn't on the maker's pages");
    }
    return PluginAuthenticationLinkChallenge(
      authorizationUri: link,
      // The link may hold the code too.
      matchingCode: _code.firstMatch(output.replaceAll(_link, " "))?.group(0),
    );
  }

  /// Reads to the end, so the command never blocks on a full pipe.
  StreamSubscription<String> _read({required Stream<List<int>> bytes}) =>
      bytes.transform(const Utf8Decoder(allowMalformed: true)).listen(
        (text) {
          if (_output.length > _maxOutput) return;
          _output.write(text);
          if (!_linkPrinted.isCompleted && _link.hasMatch(_output.toString())) _linkPrinted.complete();
        },
        onError: (Object error) => Log.w("[$_logTag] login output could not be read (${error.runtimeType})"),
      );

  Future<void> _stop({required SpawnedProcess process}) async {
    await _processes.signalGraceful(pid: process.pid);
    try {
      await process.exitCode.timeout(_killGrace);
    } on TimeoutException {
      await _processes.signalForce(pid: process.pid);
      await process.exitCode;
    }
  }

  Future<T> _within<T>({required Future<T> work, required Duration budget, required String stage}) =>
      work.timeout(budget, onTimeout: () => throw _LoginFailure("did not $stage in time"));
}

/// Its text is fixed, so it never holds anything the command printed.
class const _LoginFailure(final String _reason) implements Exception {
  @override
  String toString() => "Login command $_reason";
}
