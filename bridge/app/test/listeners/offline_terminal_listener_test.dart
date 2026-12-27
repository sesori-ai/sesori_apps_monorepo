import "dart:async";
import "dart:io";

import "package:clock/clock.dart";
import "package:fake_async/fake_async.dart";
import "package:sesori_bridge/src/foundation/relay_client.dart";
import "package:sesori_bridge/src/listeners/offline_terminal_listener.dart";
import "package:sesori_bridge/src/persistence/bridge_log_file.dart";
import "package:sesori_bridge/src/runtime/terminal_failure_reporter.dart";
import "package:sesori_shared/sesori_shared.dart" show RelayCloseCodes;
import "package:test/test.dart";

void main() {
  test("a short break prints nothing", () {
    final harness = _Harness();
    harness.run((async) {
      harness.states.add(const RelayDisconnected(closeCode: null));
      async.elapse(const Duration(minutes: 4));
      harness.states.add(const RelayConnected());
      async.elapse(const Duration(hours: 1));
    });
    expect(harness.reporter.reports, isEmpty);
  });

  test("a long break prints one line, and one when the bridge is back", () {
    final harness = _Harness();
    harness.run((async) {
      harness.states.add(const RelayDisconnected(closeCode: null));
      // Every failed attempt reports connecting and disconnected again.
      for (var minute = 0; minute < 30; minute++) {
        async.elapse(const Duration(minutes: 1));
        harness.states.add(const RelayConnecting());
        harness.states.add(const RelayDisconnected(closeCode: null));
        async.flushMicrotasks();
        expect(harness.reporter.reports, minute < 4 ? isEmpty : ["offline"]);
      }
      harness.states.add(const RelayConnected());
      async.elapse(const Duration(hours: 1));
    });
    expect(harness.reporter.reports, ["offline", "back"]);
  });

  test("time asleep doesn't count", () {
    final harness = _Harness();
    harness.run((async) {
      harness.states.add(const RelayDisconnected(closeCode: null));
      async.elapse(const Duration(minutes: 4));
      harness.asleep = const Duration(hours: 8);
      async.elapse(const Duration(minutes: 4));
      expect(harness.reporter.reports, isEmpty);
      harness.states.add(const RelayConnected());
      async.flushMicrotasks();
    });
    expect(harness.reporter.reports, isEmpty);
  });

  test("a bridge that never connected counts as offline", () {
    final harness = _Harness();
    harness.run((async) => async.elapse(const Duration(minutes: 5)), connected: false);
    expect(harness.reporter.reports, ["offline"]);
  });

  test("a takeover by another bridge isn't reported as offline", () {
    final harness = _Harness();
    harness.run((async) {
      harness.states.add(const RelayDisconnected(closeCode: RelayCloseCodes.bridgeReplaced));
      async.elapse(const Duration(hours: 1));
    });
    expect(harness.reporter.reports, isEmpty);
  });

  test("the lines name the log file", () async {
    final directory = Directory.systemTemp.createTempSync("offline-terminal");
    addTearDown(() => directory.deleteSync(recursive: true));
    final logFile = BridgeLogFile(dataDirectory: directory.path)..write("x");
    final out = _RecordingStdout();
    IOOverrides.runZoned(
      () => TerminalFailureReporter(logFile: logFile)
        ..reportOffline()
        ..reportBackOnline(),
      stdout: () => out,
      stderr: () => out,
    );
    expect(out.lines, [
      "\nCan't reach Sesori. Still trying. ${logFile.detailsHint}",
      "\nConnected to Sesori again.",
    ]);
    expect(logFile.detailsHint, startsWith("Details: "));
  });
}

class _Harness() {
  final StreamController<RelayConnectionState> states = StreamController.broadcast();
  final _RecordingReporter reporter = _RecordingReporter();

  /// How far the wall clock is ahead of the timers.
  Duration asleep = Duration.zero;

  void run(void Function(FakeAsync async) body, {bool connected = true}) => fakeAsync((async) {
    final awake = async.getClock(DateTime.utc(2026));
    final listener = OfflineTerminalListener(
      connectionState: states.stream,
      reporter: reporter,
      clock: Clock(() => awake.now().add(asleep)),
    )..start();
    if (connected) states.add(const RelayConnected());
    async.flushMicrotasks();
    body(async);
    listener.dispose().ignore();
    async.flushMicrotasks();
    expect(async.pendingTimers, isEmpty);
  });
}

class _RecordingReporter() implements TerminalFailureReporter {
  final List<String> reports = [];

  @override
  void reportOffline() => reports.add("offline");

  @override
  void reportBackOnline() => reports.add("back");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _RecordingStdout() implements Stdout {
  final List<String> lines = [];

  @override
  bool get hasTerminal => false;

  @override
  bool get supportsAnsiEscapes => false;

  @override
  void writeln([Object? object = ""]) => lines.add("$object");

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
