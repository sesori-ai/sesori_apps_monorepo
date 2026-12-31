import "dart:io";

import "package:path/path.dart" as path;
import "package:sqlite3/sqlite3.dart";

import "database.dart";
import "history/chat_history_database.dart";

/// Whether a newer version of Sesori last used the databases in
/// [dataDirectory], so this version can't open them. Changes nothing in them.
bool isDataFromNewerVersion({required String dataDirectory}) =>
    _isNewer(
      file: File(path.join(dataDirectory, AppDatabase.fileName)),
      schemaVersion: AppDatabase.currentSchemaVersion,
    ) ||
    _isNewer(
      file: File(path.join(dataDirectory, ChatHistoryDatabase.fileName)),
      schemaVersion: ChatHistoryDatabase.currentSchemaVersion,
    );

bool _isNewer({required File file, required int schemaVersion}) {
  if (!file.existsSync()) return false;
  final database = sqlite3.open(file.path, mode: OpenMode.readOnly);
  try {
    return database.userVersion > schemaVersion;
  } finally {
    database.close();
  }
}
