import "dart:io";

import "package:drift/drift.dart";
import "package:drift/native.dart";
import "package:path/path.dart" as path;

import "../../../foundation/data_directory_hardening.dart";
import "../database_error_interceptor.dart";
import "chat_history_dao.dart";
import "chat_search_dao.dart";
import "tables/history_messages_table.dart";
import "tables/history_parts_table.dart";
import "tables/history_sync_state_table.dart";

part "chat_history_database.g.dart";

/// Live chat transcripts, deliberately kept out of `sesori.db`.
///
/// Transcript rows churn far more than catalog rows and are purged wholesale
/// when a session is archived or deleted, so they get their own file: the main
/// database stays small, its WAL stays quiet, and reclaiming space after a
/// purge is a cheap `incremental_vacuum` here instead of a full vacuum there.
/// `sessionId` references `sesori.db` only logically; there are no cross-file
/// foreign keys, and cross-store consistency is reconciled at startup.
///
/// What only speeds up reads of the stored rows is created beside the schema
/// when the file opens, without a schema version of its own: a bridge that
/// predates it refuses a file of a newer version, and with it every chat.
@DriftDatabase(
  tables: [HistoryMessagesTable, HistoryPartsTable, HistorySyncStateTable],
  daos: [ChatHistoryDao],
)
class ChatHistoryDatabase(super.e) extends _$ChatHistoryDatabase {
  static const fileName = "chat_history.db";
  static const currentSchemaVersion = 1;

  late final ChatSearchDao chatSearchDao = ChatSearchDao(this);

  @override
  int get schemaVersion => currentSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async => await m.createAll(),
    beforeOpen: (details) async {
      await customStatement("PRAGMA foreign_keys = ON");
      await chatHistoryDao.ensurePromptIndex();
      await chatSearchDao.ensureTables();
    },
  );

  static ChatHistoryDatabase create({required String dataDirectory}) {
    final directory = createHardenedDirectory(directoryPath: dataDirectory);
    return _openFile(
      file: createHardenedFile(filePath: path.join(directory.path, fileName)),
    );
  }

  static ChatHistoryDatabase _openFile({required File file}) {
    return ChatHistoryDatabase(
      NativeDatabase.createInBackground(
        file,
        setup: (database) {
          // Must precede table creation to take effect on a fresh file; a
          // no-op on an already-populated one. Purge-on-archive then returns
          // space through incremental_vacuum instead of a full VACUUM.
          database.execute("PRAGMA auto_vacuum = INCREMENTAL");
          database.execute("PRAGMA journal_mode = WAL");
        },
      ).interceptWith(DatabaseErrorInterceptor()),
    );
  }
}
