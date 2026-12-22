import "package:drift/drift.dart";

import "../converters/send_prompt_request_converter.dart";
import "session_table.dart";

enum WaitingPromptState() {
  /// The harness may have it. Found at a bridge start, it is never sent by itself.
  handedOver,

  /// The harness reported as the bridge stopped that it never took it.
  unsent,

  /// It could not be sent. Only the user sends it again.
  notSent,
}

/// See `WaitingPromptService`. Rows are read in insert order.
///
/// Holds what the user wrote and attached: never log a row's request.
@DataClassName("WaitingPromptDto")
class WaitingPromptsTable() extends Table {
  @override
  String get tableName => "waiting_prompts";

  TextColumn get sessionId => text().references(SessionTable, #sessionId, onDelete: KeyAction.cascade)();
  TextColumn get promptId => text()();
  IntColumn get createdAt => integer()();
  TextColumn get state => textEnum<WaitingPromptState>()();
  TextColumn get requestJson => text().map(const SendPromptRequestConverter())();

  @override
  Set<Column> get primaryKey => {sessionId, promptId};
}
