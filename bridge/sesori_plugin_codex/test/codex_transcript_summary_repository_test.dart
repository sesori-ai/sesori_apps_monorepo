import "dart:async";
import "dart:convert";
import "dart:io";

import "package:codex_plugin/src/repositories/codex_transcript_summary_repository.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late _Processes processes;
  late List<String?> environmentAccounts;

  CodexTranscriptSummaryRepository repository() => CodexTranscriptSummaryRepository(
    processes: processes,
    executable: "/bin/codex",
    launchEnvironment: ({required accountId}) async {
      environmentAccounts.add(accountId);
      return accountId == null ? const {} : {"CODEX_HOME": "/state/accounts/$accountId/home"};
    },
  );

  setUp(() {
    processes = _Processes();
    environmentAccounts = [];
  });

  /// Answers `mcp list` with [servers] and `exec` by writing [reply] to its
  /// reply file, then exiting with [code].
  void script({List<String> servers = const ["github", "notes"], String? reply, required int code}) {
    processes.onSpawn = (call, process) {
      if (call.arguments.first == "mcp") {
        process.finish(
          code: 0,
          stdout: jsonEncode([
            for (final name in servers) {"name": name, "enabled": true},
          ]),
        );
        return;
      }
      process.onStdinClosed = () {
        if (reply != null) {
          final path = call.arguments[call.arguments.indexOf("--output-last-message") + 1];
          File(path).writeAsStringSync(reply);
        }
        process.finish(code: code, stdout: reply ?? "");
      };
    };
  }

  test("lists MCP servers, then runs an ephemeral tool-less codex exec and returns the trimmed reply", () async {
    script(reply: "  Summary.\n", code: 0);

    final reply = await repository().summarize(
      prompt: "Summarise this\nline two",
      accountId: null,
      timeout: const Duration(seconds: 5),
    );

    expect(reply, "Summary.");
    final [list, exec] = processes.calls;
    expect(list.executable, "/bin/codex");
    expect(list.arguments, ["mcp", "list", "--json"]);
    expect(exec.executable, "/bin/codex");
    expect(exec.stdin, "Summarise this\nline two");
    expect(exec.arguments, isNot(contains("Summarise this\nline two")));
    final replyPath = exec.arguments[exec.arguments.indexOf("--output-last-message") + 1];
    expect(exec.arguments, [
      "exec",
      "--ephemeral",
      "--skip-git-repo-check",
      "--sandbox",
      "read-only",
      "--color",
      "never",
      "-c",
      "approval_policy=never",
      "-c",
      "web_search=disabled",
      for (final feature in CodexTranscriptSummaryRepository.disabledFeatures) ...["--disable", feature],
      "-c",
      "mcp_servers.github.enabled=false",
      "-c",
      "mcp_servers.notes.enabled=false",
      "--output-last-message",
      replyPath,
      "-",
    ]);
    expect(CodexTranscriptSummaryRepository.disabledFeatures, contains("shell_tool"));
    for (final call in processes.calls) {
      expect(call.environment, isEmpty);
      expect(call.includeParentEnvironment, isTrue);
      expect(call.directory, startsWith(Directory.systemTemp.path));
      expect(replyPath, startsWith(call.directory));
    }
    expect(Directory(exec.directory).existsSync(), isFalse);
    expect(environmentAccounts, [null]);
  });

  test("runs both commands on the account's environment", () async {
    script(reply: "ok", code: 0);

    await repository().summarize(prompt: "p", accountId: "acc-1", timeout: const Duration(seconds: 5));

    expect(environmentAccounts, ["acc-1"]);
    for (final call in processes.calls) {
      expect(call.environment, {"CODEX_HOME": "/state/accounts/acc-1/home"});
    }
  });

  test("a non-zero exit throws even when a reply was written first", () async {
    script(reply: "Partial summary", code: 1);

    await expectLater(
      repository().summarize(prompt: "p", accountId: null, timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
  });

  test("an empty reply throws", () async {
    script(reply: " \n", code: 0);

    await expectLater(
      repository().summarize(prompt: "p", accountId: null, timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
  });

  test("no reply file throws", () async {
    script(code: 0);

    await expectLater(
      repository().summarize(prompt: "p", accountId: null, timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
  });

  test("the timeout stops the process and throws", () async {
    processes.onSpawn = (call, process) {
      if (call.arguments.first == "mcp") process.finish(code: 0, stdout: "[]");
    };

    await expectLater(
      repository().summarize(prompt: "p", accountId: null, timeout: const Duration(milliseconds: 100)),
      throwsA(isA<TimeoutException>()),
    );
    expect(processes.signals, [ShutdownSignal.graceful]);
    expect(Directory(processes.calls.last.directory).existsSync(), isFalse);
  });
}

class _Call({
  required final String executable,
  required final List<String> arguments,
  required final Map<String, String>? environment,
  required final String directory,
  required final bool includeParentEnvironment,
  required final _Process process,
}) {
  String get stdin => utf8.decode(process.input.bytes);
}

class _Processes() implements HostProcessService {
  final List<_Call> calls = [];
  final List<ShutdownSignal> signals = [];
  void Function(_Call call, _Process process)? onSpawn;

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
    final process = _Process(pid: 100 + calls.length);
    final call = _Call(
      executable: executable,
      arguments: arguments,
      environment: environment,
      directory: workingDirectory ?? "",
      includeParentEnvironment: includeParentEnvironment,
      process: process,
    );
    calls.add(call);
    onSpawn?.call(call, process);
    return process;
  }

  @override
  Future<SignalResult> signalGraceful({required int pid}) async {
    signals.add(ShutdownSignal.graceful);
    calls.last.process.finish(code: -15, stdout: "");
    return _result(pid: pid);
  }

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    signals.add(ShutdownSignal.force);
    calls.last.process.finish(code: -9, stdout: "");
    return _result(pid: pid);
  }

  SignalResult _result({required int pid}) => SignalResult(
    pid: pid,
    requestedSignal: ShutdownSignal.graceful,
    deliveredSignal: ProcessSignal.sigterm,
    wasRequested: true,
    attemptedAt: DateTime.utc(2026, 12, 18),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Process({@override required final int pid}) implements SpawnedProcess {
  final StreamController<List<int>> _stdout = StreamController();
  final StreamController<List<int>> _stderr = StreamController();
  final Completer<int> _exit = Completer();
  late final _Input input = _Input(onClose: () => onStdinClosed?.call());
  void Function()? onStdinClosed;

  void finish({required int code, required String stdout}) {
    if (_exit.isCompleted) return;
    _stdout.add(utf8.encode(stdout));
    unawaited(_stdout.close());
    unawaited(_stderr.close());
    _exit.complete(code);
  }

  @override
  IOSink get stdin => input;

  @override
  Stream<List<int>> get stdout => _stdout.stream;

  @override
  Stream<List<int>> get stderr => _stderr.stream;

  @override
  Future<int> get exitCode => _exit.future;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Input({required final void Function() _onClose}) implements IOSink {
  final List<int> bytes = [];

  @override
  void add(List<int> data) => bytes.addAll(data);

  @override
  Future<void> close() async => _onClose();

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
