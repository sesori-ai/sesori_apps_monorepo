import "dart:async";
import "dart:convert";
import "dart:io";

import "package:opencode_plugin/src/repositories/open_code_transcript_summary_repository.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late _Processes processes;

  OpenCodeTranscriptSummaryRepository repository({String? executable = "/bin/opencode"}) =>
      OpenCodeTranscriptSummaryRepository(
        processes: processes,
        executable: executable,
        environment: const {"PATH": "/bin", "OPENCODE_SERVER_PASSWORD": "secret", "OPENCODE_PASSWORD": "secret"},
      );

  setUp(() => processes = _Processes());

  String event(Map<String, Object?> json) => "${jsonEncode(json)}\n";
  final stepStart = event({
    "type": "step_start",
    "part": {"type": "step-start"},
  });
  String text(String value) => event({
    "type": "text",
    "part": {"type": "text", "text": value},
  });
  final error = event({
    "type": "error",
    "error": {"type": "provider.transport", "message": "ECONNREFUSED"},
  });

  /// Answers `run` with [stdout] and [code] once its prompt is in, and
  /// `session delete` with code 0.
  void script({required String stdout, required int code}) {
    processes.onSpawn = (call, process) {
      if (call.arguments.first == "session") {
        process.finish(code: 0, stdout: "");
        return;
      }
      process.onStdinClosed = () => process.finish(code: code, stdout: stdout);
    };
  }

  test("runs a tool-less standalone opencode run, returns the trimmed reply and deletes its session", () async {
    script(stdout: "$stepStart${text("  Summary")}${text(" text.\n")}", code: 0);

    final reply = await repository().summarize(prompt: "Summarise this\nline two", timeout: const Duration(seconds: 5));

    expect(reply, "Summary text.");
    final [run, delete] = processes.calls;
    expect(run.executable, "/bin/opencode");
    final sessionId = run.arguments.last;
    expect(sessionId, matches(RegExp(r"^ses_sesori[0-9a-f]{20}$")));
    expect(run.arguments, [
      "run",
      "--standalone",
      "--format",
      "json",
      "--archived",
      "--title",
      "sesori-summary",
      "--session",
      sessionId,
    ]);
    expect(run.stdin, "Summarise this\nline two");
    expect(run.environment, {
      "PATH": "/bin",
      "OPENCODE_CONFIG_CONTENT": '{"tools":{"*":false},"permission":{"*":"deny"}}',
    });
    expect(run.includeParentEnvironment, isFalse);
    expect(run.directory, startsWith(Directory.systemTemp.path));
    expect(delete.arguments, ["session", "delete", sessionId, "--standalone"]);
    expect(delete.environment, run.environment);
    expect(run.directory, endsWith("sesori-summary"));
  });

  test("returns only the last step's text", () async {
    script(stdout: "$stepStart${text("Thinking aloud")}$stepStart${text("Final.")}", code: 0);

    expect(await repository().summarize(prompt: "p", timeout: const Duration(seconds: 5)), "Final.");
  });

  test("a non-zero exit throws even when text came out first, and still deletes the session", () async {
    script(stdout: "$stepStart${text("Partial summary")}", code: 1);

    await expectLater(
      repository().summarize(prompt: "p", timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
    expect(processes.calls.last.arguments, ["session", "delete", processes.calls.first.arguments.last, "--standalone"]);
  });

  test("an error line throws even with exit code 0", () async {
    script(stdout: "$stepStart${text("Partial")}$error", code: 0);

    await expectLater(
      repository().summarize(prompt: "p", timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
  });

  test("an empty reply throws", () async {
    script(stdout: "$stepStart${text("  \n")}", code: 0);

    await expectLater(
      repository().summarize(prompt: "p", timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
  });

  test("the timeout stops the process, throws and deletes the session it named", () async {
    processes.onSpawn = (call, process) {
      if (call.arguments.first == "session") process.finish(code: 0, stdout: "");
    };

    await expectLater(
      repository().summarize(prompt: "p", timeout: const Duration(milliseconds: 100)),
      throwsA(isA<TimeoutException>()),
    );
    expect(processes.signals, [ShutdownSignal.graceful]);
    expect(processes.calls.last.arguments, ["session", "delete", processes.calls.first.arguments.last, "--standalone"]);
  });

  test("each run names a new session", () async {
    script(stdout: "$stepStart${text("ok")}", code: 0);
    final summaries = repository();

    await summaries.summarize(prompt: "p", timeout: const Duration(seconds: 5));
    await summaries.summarize(prompt: "p", timeout: const Duration(seconds: 5));

    expect(processes.calls[0].arguments.last, isNot(processes.calls[2].arguments.last));
  });

  test("no runtime throws without starting anything", () async {
    await expectLater(
      repository(executable: null).summarize(prompt: "p", timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
    expect(processes.calls, isEmpty);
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
    calls.firstWhere((call) => call.process.pid == pid).process.finish(code: -15, stdout: "");
    return _result(pid: pid);
  }

  @override
  Future<SignalResult> signalForce({required int pid}) async {
    signals.add(ShutdownSignal.force);
    calls.firstWhere((call) => call.process.pid == pid).process.finish(code: -9, stdout: "");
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

  void emit(String stdout) => _stdout.add(utf8.encode(stdout));

  void finish({required int code, required String stdout}) {
    if (_exit.isCompleted) return;
    emit(stdout);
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
