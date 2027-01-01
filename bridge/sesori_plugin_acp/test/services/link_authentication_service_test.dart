@TestOn("!windows")
library;

import "dart:async";
import "dart:io";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

/// The output forms printed by the real tools, with made-up values.
const _cursorForm =
    "Starting login process...\nWaiting for browser authentication...\n"
    "Open a browser and navigate to this link: https://cursor.com/loginDeepControl?challenge=made-up&uuid=made-up&mode=login";
const _grokForm =
    "Open this URL in a browser to sign in:\n\n  https://cursor.com/api/auth/login?redirect_uri=made-up\n\n"
    "Waiting for the sign-in to finish...\n";
const _codeForm =
    "To sign in, open this URL in your browser:\n\n  https://accounts.x.ai/oauth2/device?user_code=WXYZ-AB2C\n\n"
    "Confirm this code in your browser:\n\n  \x1b[1mWXYZ-AB2C\x1b[0m\n\nWaiting for authorization...\n";

void main() {
  late Directory folder;
  late _RealProcesses processes;

  setUp(() {
    folder = Directory.systemTemp.createTempSync("link-login");
    processes = _RealProcesses();
  });
  tearDown(() => folder.deleteSync(recursive: true));

  /// A made-up login command: prints [prints], then runs [then].
  LinkAuthenticationService login({
    required String prints,
    required String then,
    StartAbortSignal? aborted,
    Duration linkBudget = const Duration(seconds: 10),
    Duration overallBudget = const Duration(seconds: 10),
  }) {
    final text = File("${folder.path}/output")..writeAsStringSync(prints);
    final script = File("${folder.path}/login.sh")..writeAsStringSync('cat "${text.path}"\n$then\n');
    return LinkAuthenticationService(
      processes: processes,
      logTag: "made-up",
      executable: "/bin/sh",
      arguments: [script.path],
      environment: const {},
      runInShell: false,
      hosts: const {"cursor.com", "accounts.x.ai"},
      showsHost: true,
      aborted: aborted ?? StartAbortSignal.never,
      linkBudget: linkBudget,
      overallBudget: overallBudget,
      settle: const Duration(milliseconds: 200),
      killGrace: const Duration(milliseconds: 300),
    );
  }

  for (final (name, output, host, code) in [
    ("a link without a line end", _cursorForm, "cursor.com", null),
    ("a link without a code", _grokForm, "cursor.com", null),
    ("a link with a code to compare", _codeForm, "accounts.x.ai", "WXYZ-AB2C"),
  ]) {
    test("$name becomes a challenge, and exit 0 completes", () async {
      final events = await login(prints: output, then: "sleep 0.5").authenticate().toList();
      expect(events, [
        isA<PluginAuthenticationLinkChallenge>()
            .having((event) => event.authorizationUri.host, "host", host)
            .having((event) => event.authorizationUri.hasQuery, "query", isTrue)
            .having((event) => event.matchingCode, "code", code)
            .having((event) => event.showsHost, "showsHost", isTrue),
        isA<PluginAuthenticationCompleted>(),
      ]);
      expect(processes.signals, isEmpty);
    });
  }

  for (final link in [
    "http://cursor.com/login",
    "https://cursor.com.example.org/login",
    "https://cursor.com@example.org/login",
    "https://user@cursor.com/login",
    "https://cursor.com:8443/login",
  ]) {
    test("$link is refused and ends the command", () async {
      final events = await login(prints: "Open $link\n", then: "exec sleep 30").authenticate().toList();
      expect(events, [isA<PluginAuthenticationFailed>()]);
      expect(await processes.last.exitCode, isNot(0));
    });
  }

  test("an exit with an error fails, before and after the link", () async {
    expect(await login(prints: "no network\n", then: "exit 1").authenticate().toList(), [
      isA<PluginAuthenticationFailed>(),
    ]);
    expect(await login(prints: _grokForm, then: "sleep 0.5; exit 1").authenticate().toList(), [
      isA<PluginAuthenticationLinkChallenge>(),
      isA<PluginAuthenticationFailed>(),
    ]);
  });

  test("both time limits end the command", () async {
    const limit = Duration(milliseconds: 600);
    expect(
      await login(prints: "thinking\n", then: "exec sleep 30", linkBudget: limit).authenticate().toList(),
      [isA<PluginAuthenticationFailed>()],
    );
    await processes.last.exitCode;
    expect(
      await login(prints: _grokForm, then: "exec sleep 30", overallBudget: limit).authenticate().toList(),
      [isA<PluginAuthenticationLinkChallenge>(), isA<PluginAuthenticationFailed>()],
    );
    await processes.last.exitCode;
  });

  test("cancelling ends the command, also one that ignores the first signal", () async {
    final abort = StartAbortController();
    final service = login(prints: _grokForm, then: "trap '' TERM; while :; do sleep 0.1; done", aborted: abort.signal);
    final done = expectLater(
      service.authenticate(),
      emitsInOrder([isA<PluginAuthenticationLinkChallenge>(), emitsError(isA<PluginStartAbortedException>())]),
    );
    await Future<void>.delayed(const Duration(milliseconds: 600));
    abort.abort();
    await done;
    await processes.last.exitCode;
    expect(processes.signals, [ProcessSignal.sigterm, ProcessSignal.sigkill]);
  });

  test("neither the link nor the code reaches an event's text", () async {
    final events = await login(prints: _codeForm, then: "sleep 0.5; exit 1").authenticate().toList();
    final failed = events.whereType<PluginAuthenticationFailed>().single;
    expect(failed.message, allOf(isNot(contains("http")), isNot(contains("WXYZ"))));
  });

  test("a failed command's log keeps nothing secret: no link, no code, no opaque value", () async {
    final logged = <String>[];
    final sink = Log.sink;
    Log.sink = logged.add;
    addTearDown(() => Log.sink = sink);
    // A full sign-in URL (with its own code and token), a standalone code, and a
    // long base64 token with `+` and `/`. None of the three may survive.
    const url = "https://accounts.x.ai/oauth2/device?user_code=WXYZ-AB2C&access_token=ab3Xy9KpQ1ab3Xy9KpQ1ab3Xy9KpQ1ab";
    const code = "MNOP-QR5S";
    const opaque = "kJ8d+fG2/hL4mN6pQ8rS0tU2vW4xY6zA+bC8";
    await login(
      prints:
          "To sign in, open:\n\n  $url\n\n"
          "Confirm this code: \x1b[1m$code\x1b[0m\n"
          "session: $opaque\n"
          "could not write /made-up/auth.json\n",
      then: "sleep 0.5; exit 7",
    ).authenticate().toList();
    final text = logged.join("\n");
    // The useful parts are kept.
    expect(text, allOf(contains("exited with code 7"), contains("could not write /made-up/auth.json")));
    // None of the planted secrets, nor a distinctive fragment of each, survive.
    // (A `file://` path in the stack trace is not a command secret, so `://`
    // itself is not checked.)
    for (final secret in [
      url,
      code,
      opaque,
      "accounts.x.ai",
      "oauth2",
      "access_token",
      "WXYZ-AB2C",
      "ab3Xy9KpQ1",
      "kJ8d",
      "+fG2",
      "hL4mN6",
    ]) {
      expect(text, isNot(contains(secret)), reason: "leaked: $secret");
    }
  });

  test("an exit after the sign-in was cancelled counts as cancelled", () async {
    final service = login(
      prints: "stopping\n",
      then: "exit 1",
      aborted: _LateAbortSignal(processes: processes),
    );
    await expectLater(service.authenticate(), emitsError(isA<PluginStartAbortedException>()));
  });
}

/// Aborted once the command started, but its future says so only later.
class _LateAbortSignal({required final _RealProcesses _processes}) implements StartAbortSignal {
  @override
  bool get isAborted => _processes._started.isNotEmpty;

  @override
  Future<void> get whenAborted => Completer<void>().future;
}

class _RealProcesses() implements HostProcessService {
  final List<ProcessSignal> signals = [];
  final List<_RealProcess> _started = [];

  _RealProcess get last => _started.last;

  @override
  Future<SpawnedProcess> spawn({
    required String executable,
    required List<String> arguments,
    required Map<String, String>? environment,
    required String? workingDirectory,
    required bool runInShell,
    required bool includeParentEnvironment,
    required ProcessLifetime lifetime,
  }) async {
    final process = _RealProcess(process: await Process.start(executable, arguments, environment: environment));
    _started.add(process);
    return process;
  }

  @override
  Future<SignalResult> signalGraceful({required int pid}) async =>
      _signal(pid: pid, signal: ProcessSignal.sigterm, requested: ShutdownSignal.graceful);

  @override
  Future<SignalResult> signalForce({required int pid}) async =>
      _signal(pid: pid, signal: ProcessSignal.sigkill, requested: ShutdownSignal.force);

  SignalResult _signal({required int pid, required ProcessSignal signal, required ShutdownSignal requested}) {
    signals.add(signal);
    last._process.kill(signal);
    return SignalResult(
      pid: pid,
      requestedSignal: requested,
      deliveredSignal: signal,
      wasRequested: true,
      attemptedAt: DateTime.now(),
    );
  }

  @override
  Future<ProcessIdentity?> inspect({required int pid}) async => null;
}

class _RealProcess({required final Process _process}) implements SpawnedProcess {
  @override
  int get pid => _process.pid;

  @override
  ProcessIdentity get identity => throw UnimplementedError();

  @override
  late final Future<int> exitCode = _process.exitCode;

  @override
  Stream<List<int>> get stdout => _process.stdout;

  @override
  Stream<List<int>> get stderr => _process.stderr;

  @override
  IOSink get stdin => _process.stdin;
}
