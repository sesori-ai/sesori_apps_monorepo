import "dart:io";

import "package:sesori_bridge/src/persistence/bridge_crash_record_storage.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show sesoriDataDirectory;
import "package:sesori_shared/sesori_shared.dart";
import "package:test/test.dart";

void main() {
  late Directory dataDirectory;

  setUp(() {
    dataDirectory = Directory.systemTemp.createTempSync("bridge_crash_record_storage_test");
  });

  tearDown(() {
    dataDirectory.deleteSync(recursive: true);
  });

  test("writes the record to the data directory, replacing an earlier one", () {
    final BridgeCrashRecordStorage storage = BridgeCrashRecordStorage()
      ..useDataDirectory(directory: dataDirectory.path);
    final BridgeCrashRecord record = BridgeCrashRecord(
      type: "StateError",
      frames: const <String>["#0      main (package:sesori_bridge/main.dart:1:1)"],
      bridgeVersion: "2.0.0",
      at: DateTime.utc(2026, 12, 18, 10),
    );

    storage
      ..write(record: record.copyWith(type: "FormatException"))
      ..write(record: record);

    final File file = File(BridgeCrashRecord.pathIn(dataDirectory: dataDirectory.path));
    expect(BridgeCrashRecord.fromJson(jsonDecodeMap(file.readAsStringSync())), record);
  });

  test("the desktop resolves the same default data directory as the bridge", () {
    expect(
      defaultBridgeDataDirectory(environment: Platform.environment, isWindows: Platform.isWindows),
      sesoriDataDirectory(),
    );
  });
}
