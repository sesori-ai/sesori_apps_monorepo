import "dart:convert";
import "dart:io";
import "dart:isolate";

import "package:sesori_bridge/src/runtime/bridge_crash_listener.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show bridgeVersion;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  test("closed output only ends the printing", () async {
    final Directory directory = await Directory.systemTemp.createTemp("closed-output-");
    addTearDown(() => directory.delete(recursive: true));
    final Process process = await Process.start(Platform.resolvedExecutable, [
      "--packages=${(await Isolate.packageConfig)?.toFilePath()}",
      "test/runtime/closed_output_program.dart",
      directory.path,
    ]);
    addTearDown(process.kill);
    await process.stdout.listen((_) {}).cancel();
    await process.stderr.listen((_) {}).cancel();
    process.stdin.writeln("closed");

    expect(await process.exitCode, 0);
    expect(File("${directory.path}/cleaned-up").readAsStringSync(), "worker done");
    expect(directory.listSync(), hasLength(1), reason: "no crash record");
  });

  test("the record holds the type and frames only, even when the message looks like a type and frames", () {
    final DateTime at = DateTime.utc(2026, 12, 18, 10);
    final StackTrace stackTrace = StackTrace.fromString(
      "#0      _parseEnvelope (package:sesori_bridge/src/secrets/envelope.dart:41:7)\n"
      "#1      SecretStore.read (package:sesori_bridge/src/secrets/secret_store.dart:88:12)\n",
    );

    final BridgeCrashRecord record = BridgeCrashListener.recordFor(
      error: const FormatException("SecretType: sk-live-SECRETPART\n#0 fake (package:leak/leak.dart:1:1)"),
      stackTrace: stackTrace,
      at: at,
    );

    final String json = jsonEncode(record.toJson());
    expect(json, isNot(contains("SECRET")));
    expect(json, isNot(contains("leak")));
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

    final BridgeCrashRecord record = BridgeCrashListener.recordFor(
      error: StateError("boom"),
      stackTrace: stackTrace,
      at: DateTime.utc(2026),
    );

    expect(record.type, "StateError");
    expect(record.frames, hasLength(BridgeCrashRecord.maxFrames));
  });
}
