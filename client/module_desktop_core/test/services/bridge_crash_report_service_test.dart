import "dart:convert";
import "dart:io";

import "package:path/path.dart" as path;
import "package:sesori_desktop_core/sesori_desktop_core.dart";
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late Directory dataDirectory;
  late File recordFile;
  late _RecordingFailureReporter failureReporter;
  late BridgeCrashReportService service;

  setUp(() {
    dataDirectory = Directory.systemTemp.createTempSync("bridge_crash_report_service_test");
    recordFile = File(path.join(dataDirectory.path, BridgeCrashRecord.fileName));
    failureReporter = _RecordingFailureReporter();
    service = BridgeCrashReportService(
      repository: BridgeCrashRecordRepository(
        api: BridgeCrashRecordApi.forTesting(recordPath: recordFile.path),
      ),
      failureReporter: failureReporter,
    );
  });

  tearDown(() {
    dataDirectory.deleteSync(recursive: true);
  });

  test("a pending record is reported once as a non-fatal BridgeCrash and deleted", () async {
    final BridgeCrashRecord record = BridgeCrashRecord(
      type: "FormatException",
      frames: const <String>[
        "#0      main (package:sesori_bridge/main.dart:1:1)",
        "#1      run (package:sesori_bridge/run.dart:2:2)",
      ],
      bridgeVersion: "2.0.0",
      at: DateTime.utc(2026, 12, 18, 10),
    );
    recordFile.writeAsStringSync(jsonEncode(record.toJson()));

    await service.reportPendingCrash();
    await service.reportPendingCrash();

    expect(recordFile.existsSync(), isFalse);
    expect(failureReporter.calls, hasLength(1));
    final _RecordedFailure failure = failureReporter.calls.single;
    expect(failure.error, isA<BridgeCrash>().having((crash) => crash.type, "type", "FormatException"));
    expect(failure.fatal, isFalse);
    expect(failure.stackTrace.toString(), record.frames.join("\n"));
    expect(failure.reason, contains("2.0.0"));
  });

  test("an unreadable record is deleted at the first check and never reported", () async {
    for (final List<int> contents in <List<int>>[
      // A UTF-8 sequence cut off halfway through a character.
      <int>[0x7B, 0x22, 0xE2, 0x82],
      utf8.encode("{not json"),
      utf8.encode(jsonEncode(<String, Object>{"type": 7})),
    ]) {
      recordFile.writeAsBytesSync(contents);

      await service.reportPendingCrash();
      expect(recordFile.existsSync(), isFalse);

      await service.reportPendingCrash();
      expect(failureReporter.calls, isEmpty);
    }
  });

  test("a record that cannot be deleted is never reported, across launches", () async {
    final BridgeCrashRecord record = BridgeCrashRecord(
      type: "FormatException",
      frames: const <String>["#0      main (package:sesori_bridge/main.dart:1:1)"],
      bridgeVersion: "2.0.0",
      at: DateTime.utc(2026, 12, 18, 10),
    );
    recordFile.writeAsStringSync(jsonEncode(record.toJson()));
    // A read-only directory lets the record be read but not deleted.
    Process.runSync("chmod", <String>["500", dataDirectory.path]);
    addTearDown(() => Process.runSync("chmod", <String>["700", dataDirectory.path]));

    // Each launch has a fresh reporter, so its duplicate suppression can't hide a repeat.
    for (var launch = 0; launch < 2; launch++) {
      final _RecordingFailureReporter launchReporter = _RecordingFailureReporter();
      await BridgeCrashReportService(
        repository: BridgeCrashRecordRepository(
          api: BridgeCrashRecordApi.forTesting(recordPath: recordFile.path),
        ),
        failureReporter: launchReporter,
      ).reportPendingCrash();
      expect(launchReporter.calls, isEmpty);
    }
    expect(recordFile.existsSync(), isTrue);
  }, testOn: "!windows");

  test("no record means no report", () async {
    await service.reportPendingCrash();

    expect(failureReporter.calls, isEmpty);
  });
}

class _RecordedFailure({
  required final Object error,
  required final StackTrace stackTrace,
  required final bool fatal,
  required final String? reason,
});

class _RecordingFailureReporter() implements FailureReporter {
  final List<_RecordedFailure> calls = <_RecordedFailure>[];

  @override
  Future<void> recordFailure({
    required Object error,
    required StackTrace stackTrace,
    required String uniqueIdentifier,
    required bool fatal,
    required String? reason,
    required Iterable<Object> information,
  }) async {
    calls.add(_RecordedFailure(error: error, stackTrace: stackTrace, fatal: fatal, reason: reason));
  }

  @override
  void log({required String message}) {}

  @override
  void setGlobalKey({required String key, required Object value}) {}
}
