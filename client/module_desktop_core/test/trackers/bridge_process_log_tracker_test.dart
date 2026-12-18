import "dart:async";
import "dart:convert";

import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:test/test.dart";

void main() {
  group("BridgeProcessLogTracker", () {
    late _RecordingLogStorage storage;
    late DateTime now;
    late List<String> warnings;
    late BridgeProcessLogTracker tracker;
    late StreamController<List<int>> stdout;
    late StreamController<List<int>> stderr;

    setUp(() {
      storage = _RecordingLogStorage();
      now = DateTime.utc(2026, 8, 28, 12);
      warnings = <String>[];
      tracker = BridgeProcessLogTracker.forTesting(
        storage: storage,
        maxLineBytes: 8,
        maxPendingPersistenceEntries: 3,
        storageWarningInterval: const Duration(minutes: 1),
        now: () => now,
        reportWarning: ({required String message, required Object error, required StackTrace stackTrace}) {
          warnings.add(message);
        },
      );
      stdout = StreamController<List<int>>(sync: true);
      stderr = StreamController<List<int>>(sync: true);
    });

    tearDown(() async {
      if (!stdout.isClosed) {
        await stdout.close();
      }
      if (!stderr.isClosed) {
        await stderr.close();
      }
      await tracker.dispose();
    });

    test("drains fragmented stdout/stderr into rotating storage", () async {
      await tracker.attach(stdout: stdout.stream, stderr: stderr.stream);

      stdout.add(utf8.encode("hel"));
      stdout.add(utf8.encode("lo\none\n"));
      stderr.add(utf8.encode("error\n"));
      await stdout.close();
      await stderr.close();
      await pumpEventQueue();

      expect(storage.logicalLines, hasLength(3));
      expect(storage.logicalLines.first, contains("[stdout] hello"));
      expect(storage.logicalLines.last, contains("[stderr] error"));
    });

    test("takeCrashTrace waits for stderr to close and returns the redacted trace", () async {
      final BridgeProcessLogTracker wideTracker = BridgeProcessLogTracker.forTesting(
        storage: storage,
        maxLineBytes: BridgeProcessLogTracker.defaultMaxLineBytes,
        maxPendingPersistenceEntries: 10,
        storageWarningInterval: const Duration(minutes: 1),
        now: () => now,
        reportWarning: ({required String message, required Object error, required StackTrace stackTrace}) {},
      );
      addTearDown(wideTracker.dispose);
      await wideTracker.attach(stdout: stdout.stream, stderr: stderr.stream);

      stderr.add(utf8.encode("Unhandled exception:\nFormatException: secret-text\n"));
      final Future<BridgeCrashTrace?> pendingTrace = wideTracker.takeCrashTrace();
      stderr.add(utf8.encode("#0      main (package:bridge/main.dart:1:1)\n"));
      await stderr.close();
      final BridgeCrashTrace? trace = await pendingTrace;

      expect(trace?.type, "FormatException");
      expect(trace?.frames, <String>["#0      main (package:bridge/main.dart:1:1)"]);
    });

    test("malformed bytes cannot stop the pipe drain", () async {
      await tracker.attach(stdout: stdout.stream, stderr: stderr.stream);

      stdout
        ..add(const [0xFF, 0x0A])
        ..add(utf8.encode("after\n"));
      await stdout.close();
      await pumpEventQueue();

      expect(storage.logicalLines.first, endsWith("[stdout] �"));
      expect(storage.logicalLines.last, endsWith("[stdout] after"));
      expect(storage.logicalLines, hasLength(2));
    });

    test("bounds a newline-free line before decoding and continues draining", () async {
      await tracker.attach(stdout: stdout.stream, stderr: stderr.stream);

      stdout
        ..add(utf8.encode("12345678"))
        ..add(utf8.encode("90"));
      await pumpEventQueue();
      expect(storage.logicalLines, isEmpty);

      stdout.add(utf8.encode("\nafter\n"));
      await pumpEventQueue();

      expect(storage.logicalLines.first, endsWith("12345678 [truncated after 8 bytes]"));
      expect(storage.logicalLines.last, endsWith("after"));
      expect(storage.logicalLines, hasLength(2));
    });

    test("storage failures are rate-limited and never stop capture", () async {
      storage.error = StateError("disk full");
      await tracker.attach(stdout: stdout.stream, stderr: stderr.stream);

      stdout
        ..add(utf8.encode("one\n"))
        ..add(utf8.encode("two\n"));
      await pumpEventQueue();

      expect(storage.attempts, 2);
      expect(warnings, hasLength(1));

      now = now.add(const Duration(seconds: 30));
      stdout.add(utf8.encode("three\n"));
      await pumpEventQueue();
      expect(warnings, hasLength(1));

      now = now.add(const Duration(seconds: 31));
      stdout.add(utf8.encode("four\n"));
      await pumpEventQueue();
      expect(warnings, hasLength(2));
      storage.error = null;
      stdout.add(utf8.encode("restored\n"));
      await pumpEventQueue();
      expect(storage.logicalLines.single, endsWith("restored"));
    });

    test("bounds queued persistence and batches the newest pending lines", () async {
      final Completer<void> releaseWrite = Completer<void>();
      storage.writeGate = releaseWrite.future;
      await tracker.attach(stdout: stdout.stream, stderr: stderr.stream);

      for (int index = 0; index < 10; index++) {
        stdout.add(utf8.encode("line-$index\n"));
      }
      await pumpEventQueue();

      expect(storage.attempts, 1);
      expect(warnings, hasLength(1));

      releaseWrite.complete();
      await pumpEventQueue();

      expect(storage.attempts, 2);
      expect(storage.logicalLines, hasLength(4));
      expect(storage.logicalLines.first, endsWith("line-0"));
      expect(
        storage.logicalLines.skip(1),
        everyElement(anyOf(endsWith("line-7"), endsWith("line-8"), endsWith("line-9"))),
      );
    });

    test("attaching a new process cancels the old pipe subscriptions", () async {
      await tracker.attach(stdout: stdout.stream, stderr: stderr.stream);
      final StreamController<List<int>> replacementStdout = StreamController<List<int>>(sync: true);
      final StreamController<List<int>> replacementStderr = StreamController<List<int>>(sync: true);
      addTearDown(replacementStdout.close);
      addTearDown(replacementStderr.close);

      await tracker.attach(stdout: replacementStdout.stream, stderr: replacementStderr.stream);
      stdout.add(utf8.encode("stale\n"));
      replacementStdout.add(utf8.encode("current\n"));
      await pumpEventQueue();

      expect(storage.logicalLines.single, endsWith("current"));
    });
  });
}

class _RecordingLogStorage() implements BridgeProcessLogStorage {
  final List<String> lines = <String>[];
  int attempts = 0;
  Object? error;
  Future<void>? writeGate;

  List<String> get logicalLines => lines.expand((chunk) => chunk.split("\n")).toList(growable: false);

  @override
  Future<void> appendLine({required String line}) async {
    attempts++;
    final Future<void>? gate = writeGate;
    if (gate != null) {
      await gate;
    }
    final Object? failure = error;
    if (failure != null) {
      throw failure;
    }
    lines.add(line);
  }

  @override
  Future<String> get logFilePath async => "/tmp/bridge.log";

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
