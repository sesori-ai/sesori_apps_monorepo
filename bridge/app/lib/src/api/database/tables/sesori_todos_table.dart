import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../converters/issue_report_converter.dart";
import "../converters/todo_approval_converter.dart";
import "../converters/todo_notification_converter.dart";
import "sesori_agents_table.dart";
import "sesori_profiles_table.dart";

enum SesoriTodoStatus() {
  open,
  done,
  cantDo,

  /// Sesori took the To-do back before the user settled it.
  withdrawn,
}

/// The To-dos Sesori filed for the user, per profile: things only the user
/// can do, which they mark done or can't do, or Sesori withdraws.
@DataClassName("SesoriTodoDto")
@TableIndex(name: "idx_sesori_todos_profile_status", columns: {#profileId, #status})
class SesoriTodosTable() extends Table {
  @override
  String get tableName => "sesori_todos";

  TextColumn get id => text()();
  TextColumn get profileId => text().references(SesoriProfilesTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get title => text()();

  /// Markdown; Sesori may replace or extend it while the To-do is open.
  TextColumn get details => text()();

  /// Sesori's one-line summary for the list row. Null when it gave none: the
  /// app shows the first line of [details] instead.
  TextColumn get summary => text().nullable()();
  TextColumn get priority => textEnum<SesoriInboxPriority>()();

  /// The agent the To-do is for, as a display tag; the outcome goes to Sesori.
  TextColumn get forAgentId => text().nullable().references(SesoriAgentsTable, #id, onDelete: KeyAction.setNull)();
  TextColumn get status => textEnum<SesoriTodoStatus>()();

  /// The user's note; required for can't do.
  TextColumn get note => text().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// UTC milliseconds; set exactly when the To-do is no longer open.
  IntColumn get settledAt => integer().nullable()();

  /// When Sesori was told the outcome, in UTC milliseconds. A To-do Sesori
  /// withdrew needs no telling, so it is stamped as it settles.
  IntColumn get notifiedAt => integer().nullable()();

  /// When Sesori last changed the To-do, in UTC milliseconds. Null for one it
  /// never updated. No earlier version is kept.
  IntColumn get updatedAt => integer().nullable()();

  /// The user's latest question about the To-do; a new one replaces it.
  TextColumn get question => text().nullable()();

  /// UTC milliseconds; set exactly when [question] is.
  IntColumn get askedAt => integer().nullable()();

  /// Counts the user's questions on the To-do, so the latest one has a number
  /// no earlier one had; set exactly when [question] is. Sesori names it when
  /// it answers, and delivery stamps the question it names.
  IntColumn get questionRevision => integer().nullable()();

  /// When Sesori was told [question], in UTC milliseconds.
  IntColumn get questionNotifiedAt => integer().nullable()();

  /// When Sesori answered [question] by updating the To-do, in UTC
  /// milliseconds. Null while the question is open.
  IntColumn get answeredAt => integer().nullable()();

  /// Sesori's optional short reply to [question].
  TextColumn get reply => text().nullable()();

  /// Sesori's reason; set exactly when the To-do is withdrawn.
  TextColumn get withdrawReason => text().nullable()();

  /// For a To-do asking the user to sign in to an MCP server: the server's key
  /// in the MCP inventory of [forAgentId]'s session, which settles the To-do
  /// once a sign-in to it succeeds. Null for any other To-do.
  TextColumn get mcpServerKey => text().nullable()();

  /// For a To-do asking the user to sign in to an MCP server: the server's
  /// display name in that inventory when the To-do was filed. Null when none
  /// was known, and for any other To-do.
  TextColumn get mcpServerName => text().nullable()();

  /// For an issue report an agent drafted: its excerpt and versions, already
  /// redacted; its title and description are [title] and [details]. Null for
  /// any other To-do.
  TextColumn get issueReport => text().nullable().map(const IssueReportConverter())();

  /// For a notification an agent or Sesori sent the user: its kind and
  /// reason; its title and body are [title] and [details]. Null for any other
  /// To-do.
  TextColumn get notification => text().nullable().map(const TodoNotificationConverter())();

  /// For an approval the bridge needs before it acts, such as a run with a
  /// secret: what it would do, never a secret's value. Its outcome goes to
  /// the asking session, never to Sesori, so it is stamped told as it
  /// settles. Null for any other To-do.
  TextColumn get approval => text().nullable().map(const TodoApprovalConverter())();

  /// When the user last read the To-do, in UTC milliseconds. Null while
  /// unread: Sesori changing the To-do, the user marking it unread and a
  /// snooze ending all clear it.
  IntColumn get readAt => integer().nullable()();

  /// When the user last read the To-do, in UTC milliseconds; null when they
  /// never did. Unlike [readAt] nothing clears it, so an unread To-do that
  /// changed since is told from one never opened.
  IntColumn get lastReadAt => integer().nullable()();

  /// When the snoozed To-do comes back unread, in UTC milliseconds; null when
  /// it is not snoozed.
  IntColumn get snoozedUntil => integer().nullable()();

  /// When the To-do last came back from a snooze, in UTC milliseconds; null when
  /// it never did, and for one that did before v68.
  IntColumn get returnedAt => integer().nullable()();

  /// When the To-do was last announced to the user again, in UTC milliseconds:
  /// it came back from a snooze or Sesori gave it back. Null while its filing
  /// is the only announcement. Tells one announcement of the To-do from the next.
  IntColumn get announcedAt => integer().nullable()();

  /// When the user's answer went to Sesori or the agent the To-do is for, in
  /// UTC milliseconds, while its work item is not completed yet. Null before
  /// that and once it settled, and always for one the bridge carries out.
  IntColumn get handedOverAt => integer().nullable()();

  /// The line on what was done about the user's answer, which completing its
  /// work item stores; null until then, and for one settled before v64.
  TextColumn get result => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK ((status = 'open') = (settled_at IS NULL))",
    "CHECK (status != 'cantDo' OR note IS NOT NULL)",
    "CHECK ((status = 'withdrawn') = (withdraw_reason IS NOT NULL))",
    "CHECK ((question IS NULL) = (asked_at IS NULL))",
    "CHECK ((question IS NULL) = (question_revision IS NULL))",
  ];

  @override
  bool get withoutRowId => true;
}
