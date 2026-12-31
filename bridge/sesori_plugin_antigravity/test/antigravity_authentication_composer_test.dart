import "dart:async";
import "dart:convert";
import "dart:io";

import "package:acp_plugin/acp_testing.dart";
import "package:antigravity_plugin/antigravity_plugin.dart";
import "package:path/path.dart" as p;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/plugin_interface_testing.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

const _url = "https://accounts.google.com/o/oauth2/auth?client_id=synthetic&state=synthetic-state";

const _initialize = <String, dynamic>{
  "protocolVersion": 1,
  "agentInfo": {"name": "Antigravity ACP Server", "version": "1.5.29"},
  "agentCapabilities": {
    "loadSession": true,
    "sessionCapabilities": {"list": <String, dynamic>{}, "resume": <String, dynamic>{}, "close": <String, dynamic>{}},
    "auth": {"logout": <String, dynamic>{}},
  },
  "authMethods": [
    {"id": "oauth-personal", "name": "Log in with Google"},
  ],
};

class _AcpInput({required final FakeAcpProcess process}) extends CapturingIOSink {
  @override
  void add(List<int> data) {
    super.add(data);
    final request = frames.last;
    if (request["method"] != "initialize") fail("Sign-in must only probe initialize, got ${request["method"]}");
    process.emit({"id": request["id"], "result": _initialize});
  }
}

class _Agent({@override required final int pid}) implements SpawnedProcess {
  final process = FakeAcpProcess();
  @override
  late final stdin = _AcpInput(process: process);
  @override
  Stream<List<int>> get stdout => process.stdout;
  @override
  Stream<List<int>> get stderr => process.stderr;
  @override
  Future<int> get exitCode => process.exitCode;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _LineInput() implements IOSink {
  final written = StringBuffer();
  @override
  void add(List<int> data) => written.write(utf8.decode(data));
  @override
  Future<void> flush() async {}
  @override
  Future<void> get done => Completer<void>().future;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// Stands in for `antigravity acp --login`.
class _Login({@override required final int pid}) implements SpawnedProcess {
  final out = StreamController<List<int>>();
  final err = StreamController<List<int>>();
  final exited = Completer<int>();
  @override
  final _LineInput stdin = _LineInput();
  @override
  Stream<List<int>> get stdout => out.stream;
  @override
  Stream<List<int>> get stderr => err.stream;
  @override
  Future<int> get exitCode => exited.future;

  void printLines(List<String> lines) => out.add(utf8.encode(lines.map((line) => "$line\n").join()));

  Future<void> exit(int code) async {
    await out.close();
    await err.close();
    if (!exited.isCompleted) exited.complete(code);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Helper() implements SpawnedProcess {
  @override
  int get pid => 1;
  @override
  Stream<List<int>> get stdout => const Stream.empty();
  @override
  Stream<List<int>> get stderr => const Stream.empty();
  @override
  Future<int> get exitCode async => 0;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Processes() implements HostProcessService {
  final agents = <_Agent>[];
  final logins = <_Login>[];
  final signalled = <int>[];
  final launches = <({String command, List<String> arguments, Map<String, String> environment})>[];
  final loginSpawned = Completer<_Login>();
  Object? agentSpawnError;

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
    expect(includeParentEnvironment, isFalse);
    launches.add((
      command: executable,
      arguments: arguments,
      environment: environment ?? fail("spawn received no environment"),
    ));
    if (executable == "chmod") return _Helper();
    if (arguments.contains("--login")) {
      final login = _Login(pid: 100 + logins.length);
      logins.add(login);
      loginSpawned.complete(login);
      return login;
    }
    if (agentSpawnError case final error?) throw error;
    final agent = _Agent(pid: 10 + agents.length);
    agents.add(agent);
    return agent;
  }

  @override
  Future<SignalResult> signalGraceful({required int pid}) async {
    signalled.add(pid);
    for (final agent in agents) {
      if (agent.pid == pid) agent.process.kill();
    }
    for (final login in logins) {
      if (login.pid == pid) await login.exit(-15);
    }
    return SignalResult(
      pid: pid,
      requestedSignal: ShutdownSignal.graceful,
      deliveredSignal: ProcessSignal.sigterm,
      wasRequested: true,
      attemptedAt: DateTime.now(),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  const target = PlatformTarget(os: PlatformOs.macos, arch: PlatformArch.arm64);
  late Directory directory;
  late String binaryPath;
  late _Processes processes;

  setUp(() {
    directory = Directory(Directory.systemTemp.createTempSync("antigravity-sign-in-").resolveSymbolicLinksSync());
    binaryPath = p.join(directory.path, "antigravity");
    File(binaryPath).writeAsStringSync("synthetic runtime identity only");
    processes = _Processes();
  });

  tearDown(() async {
    for (final agent in processes.agents) {
      await agent.process.close();
    }
    directory.deleteSync(recursive: true);
  });

  PluginAuthenticationPastedCodeOperation compose({StartAbortSignal? aborted}) =>
      const AntigravityAuthenticationComposer().compose(
        processes: processes,
        stateDirectory: directory.path,
        environment: {"GOOGLE_API_KEY": "synthetic-ambient-secret", "PATH": "/usr/bin:/bin"},
        target: target,
        explicitBinaryPath: binaryPath,
        managedBinaryPath: p.join(directory.path, "unused"),
        aborted: aborted ?? StartAbortSignal.never,
        timeout: const Duration(seconds: 5),
      ) as PluginAuthenticationPastedCodeOperation;

  Future<_Login> printUrl() async {
    final login = await processes.loginSpawned.future;
    login.printLines(["Open this link in a browser to log in with Google:", "", "  $_url", ""]);
    return login;
  }

  test("shows the sign-in URL, passes the pasted code to the CLI and completes on exit 0", () async {
    final operation = compose();
    expect(processes.launches, isEmpty);
    final events = StreamIterator(operation.events);
    final login = printUrl();

    expect(await events.moveNext(), isTrue);
    expect(
      events.current,
      isA<PluginAuthenticationPastedCodeChallenge>().having(
        (challenge) => challenge.authorizationUri,
        "authorizationUri",
        Uri.parse(_url),
      ),
    );
    await operation.submitCode(code: "4/0Asynthetic-code");
    expect((await login).stdin.written.toString(), "4/0Asynthetic-code\n");
    await (await login).exit(0);
    expect(await events.moveNext(), isTrue);
    expect(events.current, isA<PluginAuthenticationCompleted>());
    expect(await events.moveNext(), isFalse);

    final profile = p.join(directory.path, "profile");
    expect(processes.launches.map((launch) => launch.command), ["chmod", binaryPath, binaryPath]);
    expect(processes.launches.map((launch) => launch.arguments), [
      ["700", profile],
      ["acp", "--process-per-session", "--gemini-dir", profile],
      ["acp", "--login", "--gemini-dir", profile],
    ]);
    for (final launch in processes.launches) {
      expect(launch.environment, isNot(contains("GOOGLE_API_KEY")));
      expect(launch.environment["AGY_CLI_FORCE_FILE_TOKEN_STORAGE"], "1");
      expect(launch.environment["AGY_CLI_DISABLE_AUTO_UPDATE"], "1");
    }
    // Only the login reports a remote session, so the CLI doesn't open a browser on the bridge host.
    expect(processes.launches.map((launch) => launch.environment["SSH_CONNECTION"]), [null, null, "sesori"]);
    expect(processes.signalled, isNot(contains(100)));
  });

  test("fails when the CLI rejects the code", () async {
    final log = StringBuffer();
    Log.sink = log.writeln;
    addTearDown(() => Log.sink = null);
    final operation = compose();
    final events = StreamIterator(operation.events);
    final login = printUrl();
    expect(await events.moveNext(), isTrue);
    await operation.submitCode(code: "made-up-code");
    (await login).printLines(['couldn\'t log in: token exchange failed: oauth2: "invalid_grant"', "read made-up-code"]);
    await (await login).exit(1);

    expect(await events.moveNext(), isTrue);
    expect(events.current, isA<PluginAuthenticationFailed>());
    expect(await events.moveNext(), isFalse);
    expect("$log", allOf(contains("invalid_grant"), contains("read <code>"), isNot(contains("made-up-code"))));
  });

  test("fails when the CLI exits before printing a URL", () async {
    final operation = compose();
    unawaited(processes.loginSpawned.future.then((login) => login.exit(1)));

    expect(await operation.events.toList(), [isA<PluginAuthenticationFailed>()]);
  });

  test("refuses a sign-in URL outside Google accounts and stops the CLI", () async {
    final operation = compose();
    unawaited(
      processes.loginSpawned.future.then((login) => login.printLines(["  https://example.com/o/oauth2/auth?state=x"])),
    );

    expect(await operation.events.toList(), [isA<PluginAuthenticationFailed>()]);
    expect(processes.signalled, contains(100));
  });

  test("cancelling after the challenge stops the CLI", () async {
    final operation = compose();
    final events = StreamIterator(operation.events);
    unawaited(printUrl());
    expect(await events.moveNext(), isTrue);

    await events.cancel();

    expect(processes.signalled, contains(100));
  });

  test("reads a CRLF sign-in URL split across output chunks", () async {
    final operation = compose();
    final events = StreamIterator(operation.events);
    final challenge = events.moveNext();
    final login = await processes.loginSpawned.future;
    const split = _url.length ~/ 2;
    login.out.add(utf8.encode("Open this link in a browser to log in with Google:\r\n  ${_url.substring(0, split)}"));
    await pumpEventQueue();
    login.out.add(utf8.encode("${_url.substring(split)}\r\n"));

    expect(await challenge, isTrue);
    expect(
      events.current,
      isA<PluginAuthenticationPastedCodeChallenge>().having(
        (challenge) => challenge.authorizationUri,
        "authorizationUri",
        Uri.parse(_url),
      ),
    );
    await events.cancel();
  });

  test("cancelling before the sign-in URL arrives stops the CLI", () async {
    final abort = StartAbortController();
    final events = compose(aborted: abort.signal).events.toList();
    await processes.loginSpawned.future;

    abort.abort();

    await expectLater(events, throwsA(isA<PluginStartAbortedException>()));
    expect(processes.signalled, contains(100));
  });

  test("logs why the runtime probe failed before reporting a generic failure", () async {
    processes.agentSpawnError = const FileSystemException("synthetic spawn failure");
    final logs = BufferingStdout();
    late List<PluginAuthenticationPastedCodeEvent> events;
    await IOOverrides.runZoned(() async => events = await compose().events.toList(), stderr: () => logs);

    expect(events, [isA<PluginAuthenticationFailed>()]);
    expect(logs.text, contains('login runtime probe failed for "$binaryPath"'));
    expect(logs.text, contains("synthetic spawn failure"));
  });
}
