import "dart:io";

import "package:path/path.dart" as path;
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/history/chat_history_database.dart";
import "package:sesori_bridge/src/api/database/newer_version_data.dart";
import "package:sqlite3/sqlite3.dart";
import "package:test/test.dart";

void main() {
  late Directory directory;

  setUp(() async => directory = await Directory.systemTemp.createTemp("sesori-newer-data-test-"));
  tearDown(() async => await directory.delete(recursive: true));

  /// Left open, so the version is still only in the write-ahead log.
  void writeVersion({required String fileName, required int version}) {
    final database = sqlite3.open(path.join(directory.path, fileName));
    addTearDown(database.close);
    database.execute("PRAGMA journal_mode = WAL");
    database.userVersion = version;
  }

  bool isNewer() => isDataFromNewerVersion(dataDirectory: directory.path);

  test("a first start has no newer data", () {
    expect(isNewer(), isFalse);
    expect(directory.listSync(), isEmpty);
  });

  test("data of this version or an older one is not newer", () {
    writeVersion(fileName: AppDatabase.fileName, version: AppDatabase.currentSchemaVersion);
    writeVersion(fileName: ChatHistoryDatabase.fileName, version: ChatHistoryDatabase.currentSchemaVersion);
    expect(isNewer(), isFalse);
  });

  for (final (:fileName, :version) in [
    (fileName: AppDatabase.fileName, version: AppDatabase.currentSchemaVersion),
    (fileName: ChatHistoryDatabase.fileName, version: ChatHistoryDatabase.currentSchemaVersion),
  ]) {
    test("a newer $fileName is newer data", () {
      writeVersion(fileName: fileName, version: version + 1);
      expect(isNewer(), isTrue);
    });
  }
}
