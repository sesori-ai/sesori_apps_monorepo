import "dart:io";

import "package:sesori_bridge/src/foundation/bridge_crash_recorder.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show bridgeVersion, sesoriDataDirectory;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late Directory dataDirectory;

  setUp(() {
    dataDirectory = Directory.systemTemp.createTempSync("bridge_crash_recorder_test");
  });

  tearDown(() {
    dataDirectory.deleteSync(recursive: true);
  });

  test("writes the type and frames only, even when the message looks like a type and frames", () {
    final DateTime at = DateTime.utc(2026, 12, 18, 10);
    final BridgeCrashRecorder recorder = BridgeCrashRecorder(now: () => at)..dataDirectory = dataDirectory.path;
    final StackTrace stackTrace = StackTrace.fromString(
      "#0      _parseEnvelope (package:sesori_bridge/src/secrets/envelope.dart:41:7)\n"
      "#1      SecretStore.read (package:sesori_bridge/src/secrets/secret_store.dart:88:12)\n",
    );

    recorder.record(
      error: const FormatException("SecretType: sk-live-SECRETPART\n#0 fake (package:leak/leak.dart:1:1)"),
      stackTrace: stackTrace,
    );

    final String contents = File(BridgeCrashRecord.pathIn(dataDirectory: dataDirectory.path)).readAsStringSync();
    expect(contents, isNot(contains("SECRET")));
    expect(contents, isNot(contains("leak")));
    final BridgeCrashRecord record = BridgeCrashRecord.fromJson(jsonDecodeMap(contents));
    expect(
      record,
      BridgeCrashRecord(
        type: "FormatException",
        frames: const <String>[
          "#0      _parseEnvelope (package:sesori_bridge/src/secrets/envelope.dart:41:7)",
          "#1      SecretStore.read (package:sesori_bridge/src/secrets/secret_store.dart:88:12)",
        ],
        bridgeVersion: bridgeVersion,
        at: at,
      ),
    );
  });

  test("caps the frames", () {
    final StackTrace stackTrace = StackTrace.fromString(
      List<String>.generate(BridgeCrashRecord.maxFrames + 10, (index) => "#$index frame").join("\n"),
    );

    final BridgeCrashRecord record = BridgeCrashRecorder.recordFor(
      error: StateError("boom"),
      stackTrace: stackTrace,
      at: DateTime.utc(2026),
    );

    expect(record.type, "StateError");
    expect(record.frames, hasLength(BridgeCrashRecord.maxFrames));
  });

  test("the desktop resolves the same default data directory as the bridge", () {
    expect(
      defaultBridgeDataDirectory(environment: Platform.environment, isWindows: Platform.isWindows),
      sesoriDataDirectory(),
    );
  });
}
