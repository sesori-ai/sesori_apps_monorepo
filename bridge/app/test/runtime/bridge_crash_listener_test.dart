import "dart:convert";

import "package:sesori_bridge/src/runtime/bridge_crash_listener.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show bridgeVersion;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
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
