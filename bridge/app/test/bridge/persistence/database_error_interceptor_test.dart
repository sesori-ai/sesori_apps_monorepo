import "dart:io";

import "package:drift/drift.dart" hide isNull;
import "package:drift/native.dart" show SqliteException;
import "package:sesori_bridge/src/api/database/database.dart";
import "package:sesori_bridge/src/api/database/history/chat_history_database.dart";
import "package:test/test.dart";

const _userText = "what the user wrote";

void main() {
  late Directory directory;

  setUp(() => directory = Directory.systemTemp.createTempSync("database_errors"));
  tearDown(() => directory.deleteSync(recursive: true));

  final databases = <String, GeneratedDatabase Function()>{
    "the bridge database": () => AppDatabase.openFile(file: File("${directory.path}/sesori.db")),
    "the chat history": () => ChatHistoryDatabase.create(dataDirectory: directory.path),
  };
  final statements = <String, Future<void> Function(GeneratedDatabase)>{
    "insert": (db) => db.customInsert("INSERT INTO notes VALUES (?)", variables: [const Variable(_userText)]),
    "update": (db) => db.customUpdate("UPDATE notes SET body = ?", variables: [const Variable(_userText)]),
    "statement": (db) => db.customStatement("INSERT INTO notes VALUES (?)", [_userText]),
    "batch": (db) => db.batch((batch) => batch.customStatement("INSERT INTO notes VALUES (?)", [_userText])),
    "transaction": (db) => db.transaction(() => db.customStatement("INSERT INTO notes VALUES (?)", [_userText])),
    "select": (db) => db.customSelect("SELECT json(?)", variables: [const Variable(_userText)]).get(),
  };

  for (final MapEntry(key: databaseName, value: open) in databases.entries) {
    for (final MapEntry(key: name, value: run) in statements.entries) {
      test("a failed $name in $databaseName does not quote its values", () async {
        final db = open();
        addTearDown(db.close);
        await db.customStatement("CREATE TABLE notes (body TEXT CHECK (length(body) < 5))");
        await db.customStatement("INSERT INTO notes VALUES ('a')");
        await expectLater(
          run(db),
          throwsA(
            isA<SqliteException>()
                .having((error) => "$error", "text", isNot(contains(_userText)))
                .having((error) => error.parametersToStatement, "parameters", isNull)
                .having((error) => error.extendedResultCode, "code", isNot(0)),
          ),
        );
      });
    }
  }
}
