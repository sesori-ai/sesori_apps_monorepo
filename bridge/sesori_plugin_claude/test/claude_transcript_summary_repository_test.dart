import "dart:async";
import "dart:convert";
import "dart:io";

import "package:claude_plugin/claude_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:test/test.dart";

void main() {
  late _SummaryProcess process;
  late List<ClaudeProcessLaunch> launches;
  late List<String?> environmentAccounts;

  ClaudeTranscriptSummaryRepository repository() => ClaudeTranscriptSummaryRepository(
    spawn: ({required launch}) async {
      launches.add(launch);
      return process;
    },
    launchEnvironment: ({required accountId}) async {
      environmentAccounts.add(accountId);
      return accountId == null ? const {} : {"CLAUDE_CODE_OAUTH_TOKEN": "token-$accountId"};
    },
    binaryPath: "/bin/claude",
  );

  setUp(() {
    process = _SummaryProcess();
    launches = [];
    environmentAccounts = [];
  });

  String result({required bool isError, required String? text, String subtype = "success"}) => jsonEncode({
    "type": "result",
    "subtype": subtype,
    "is_error": isError,
    "result": text,
    "session_id": "130528b1-3545-4d4c-b4ba-c205c4c53bc3",
  });

  test("runs a tool-less, unsaved claude -p in a temporary folder and returns the trimmed reply", () async {
    process.onPrompt = (prompt) => process.finish(code: 0, stdout: result(isError: false, text: "  Summary.\n"));

    final reply = await repository().summarize(
      prompt: "Summarise this\nline two",
      accountId: null,
      timeout: const Duration(seconds: 5),
    );

    expect(reply, "Summary.");
    expect(process.prompt, "Summarise this\nline two");
    final launch = launches.single;
    expect(launch.binaryPath, "/bin/claude");
    expect(launch.arguments, [
      "-p",
      "--output-format",
      "json",
      "--no-session-persistence",
      "--tools",
      "",
      "--strict-mcp-config",
      "--disable-slash-commands",
      "--settings",
      '{"disableAllHooks":true}',
    ]);
    expect(launch.arguments, isNot(contains("Summarise this\nline two")));
    expect(launch.environment, isEmpty);
    expect(environmentAccounts, [null]);
    expect(launch.workingDirectory, startsWith(Directory.systemTemp.path));
    expect(Directory(launch.workingDirectory).existsSync(), isFalse);
  });

  test("runs on the account's environment", () async {
    process.onPrompt = (_) => process.finish(code: 0, stdout: result(isError: false, text: "ok"));

    await repository().summarize(prompt: "p", accountId: "acc-1", timeout: const Duration(seconds: 5));

    expect(environmentAccounts, ["acc-1"]);
    expect(launches.single.environment, {"CLAUDE_CODE_OAUTH_TOKEN": "token-acc-1"});
  });

  test("a non-zero exit throws even when a successful reply was printed first", () async {
    process.onPrompt = (_) => process.finish(code: 1, stdout: result(isError: false, text: "Partial summary"));

    await expectLater(
      repository().summarize(prompt: "p", accountId: null, timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
  });

  test("an error result throws even with exit code 0", () async {
    process.onPrompt = (_) => process.finish(code: 0, stdout: result(isError: true, text: "API Error"));

    await expectLater(
      repository().summarize(prompt: "p", accountId: null, timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
  });

  test("an empty reply throws", () async {
    process.onPrompt = (_) => process.finish(code: 0, stdout: result(isError: false, text: "  \n"));

    await expectLater(
      repository().summarize(prompt: "p", accountId: null, timeout: const Duration(seconds: 5)),
      throwsA(isA<PluginOperationException>()),
    );
  });

  test("the timeout stops the process and throws", () async {
    await expectLater(
      repository().summarize(prompt: "p", accountId: null, timeout: const Duration(milliseconds: 50)),
      throwsA(isA<TimeoutException>()),
    );
    expect(process.signals, [ProcessSignal.sigterm]);
    expect(Directory(launches.single.workingDirectory).existsSync(), isFalse);
  });
}

class _SummaryProcess() implements ClaudeProcessHandle {
  final StreamController<List<int>> _stdout = StreamController();
  final StreamController<List<int>> _stderr = StreamController();
  final Completer<int> _exit = Completer();
  final List<ProcessSignal> signals = [];
  late final _PromptSink _stdin = _PromptSink(onClose: (prompt) => onPrompt?.call(prompt));
  void Function(String prompt)? onPrompt;

  String get prompt => utf8.decode(_stdin.bytes);

  void finish({required int code, required String stdout}) {
    _stdout.add(utf8.encode(stdout));
    unawaited(_stdout.close());
    unawaited(_stderr.close());
    _exit.complete(code);
  }

  @override
  Stream<List<int>> get stdout => _stdout.stream;

  @override
  Stream<List<int>> get stderr => _stderr.stream;

  @override
  IOSink get stdin => _stdin;

  @override
  Future<int> get exitCode => _exit.future;

  @override
  bool kill([ProcessSignal signal = ProcessSignal.sigterm]) {
    signals.add(signal);
    if (!_exit.isCompleted) _exit.complete(-15);
    return true;
  }
}

class _PromptSink({required final void Function(String prompt) _onClose}) implements IOSink {
  final List<int> bytes = [];

  @override
  void add(List<int> data) => bytes.addAll(data);

  @override
  Future<void> close() async => _onClose(utf8.decode(bytes));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
