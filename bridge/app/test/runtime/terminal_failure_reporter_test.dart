import "dart:io";

import "package:http/http.dart" as http;
import "package:path/path.dart" as p;
import "package:sesori_bridge/src/auth/login_email_api.dart";
import "package:sesori_bridge/src/auth/login_oauth_service.dart";
import "package:sesori_bridge/src/persistence/bridge_log_file.dart";
import "package:sesori_bridge/src/runtime/terminal_failure_reporter.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Console, Log;
import "package:test/test.dart";

import "../helpers/captured_output.dart";

void main() {
  late Directory dataDirectory;

  setUp(() => dataDirectory = Directory.systemTemp.createTempSync("bridge-log-file-test"));
  tearDown(() {
    Log.sink = null;
    dataDirectory.deleteSync(recursive: true);
  });

  String logPath() => p.join(dataDirectory.path, "logs", "bridge.log");

  test("a failed start shows one sentence and keeps the cause and stack trace in the log file", () async {
    final logFile = BridgeLogFile(dataDirectory: dataDirectory.path);
    Log.sink = logFile.write;

    final output = await captureOutput(
      () async => TerminalFailureReporter(logFile: logFile).reportFailure(
        error: StateError("typed cause"),
        stackTrace: StackTrace.fromString("#0 startOfTheTrace"),
      ),
    );

    expect(output.trim().split("\n"), [
      "Sesori stopped because of an unexpected problem. Run `sesori-bridge` again.",
      "Details: ${logPath()}",
    ]);
    expect(File(logPath()).readAsStringSync(), allOf(contains("typed cause"), contains("#0 startOfTheTrace")));
  });

  test("a log file that can't be written is told once and never stops the bridge", () async {
    File(p.join(dataDirectory.path, "logs")).writeAsStringSync("in the way");
    final logFile = BridgeLogFile(dataDirectory: dataDirectory.path);
    Log.sink = logFile.write;

    final output = await captureOutput(() async {
      Log.i("starting");
      Console.message("Your Sesori bridge is running");
      final error = StateError("typed cause");
      TerminalFailureReporter(logFile: logFile).reportFailure(
        error: error,
        stackTrace: StackTrace.empty,
      );
    });

    final lines = output.split("\n");
    expect(lines.first, matches(r"^Sesori can't write its log file \(.+\)\. The bridge keeps running\.$"));
    expect(lines[1], "Your Sesori bridge is running");
    expect("can't write its log file".allMatches(output), hasLength(1));
    expect(output, isNot(contains("typed cause")));
    expect(output, endsWith("run `sesori-bridge --log-level debug`.\n"));
  });

  test("the log file is private, holds no secrets and keeps one older file", () {
    final logFile = BridgeLogFile(dataDirectory: dataDirectory.path, maxBytes: 100);
    logFile.write("Bearer made-up-secret");
    logFile.write("second ${"x" * 60}");

    final older = File("${logPath()}.1");
    expect(older.readAsStringSync(), isNot(contains("made-up-secret")));
    expect(File(logPath()).readAsStringSync(), contains("second"));
    for (final path in [logPath(), older.path]) {
      expect(FileStat.statSync(path).mode & 0x3f, 0, reason: "only the user can read $path");
    }
  }, testOn: "!windows");

  test("a scan in another isolate logs to the file too", () async {
    Log.sink = BridgeLogFile(dataDirectory: dataDirectory.path).write;

    await Log.runInIsolate(() => Log.w("unreadable transcript"));

    expect(File(logPath()).readAsStringSync(), contains("unreadable transcript"));
  });

  test("only a known failure names its cause", () {
    final reporter = TerminalFailureReporter(logFile: BridgeLogFile(dataDirectory: dataDirectory.path));
    final offline = http.ClientException("Connection refused");
    for (final error in [offline, EmailLoginExceptionImpl(message: "network", cause: offline)]) {
      expect(reporter.messageFor(error: error), startsWith("Couldn't reach Sesori."));
    }
    expect(
      reporter.messageFor(error: EmailLoginExceptionImpl(message: "status 500", cause: null)),
      startsWith("The sign-in didn't work."),
    );
    expect(
      reporter.messageFor(
        error: const OAuthLoginException(failure: OAuthLoginFailure.denied, message: "authorization denied"),
      ),
      startsWith("The sign-in was cancelled."),
    );
    expect(reporter.messageFor(error: const SocketException("Address in use")), contains("unexpected problem"));
  });
}
