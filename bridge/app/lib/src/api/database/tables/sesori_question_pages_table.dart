import "package:drift/drift.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../converters/pending_page_converter.dart";
import "sesori_agents_table.dart";
import "sesori_profiles_table.dart";

enum SesoriQuestionPageStatus() {
  pending,
  answered,

  /// Sesori took the page back before the user answered it.
  withdrawn,

  /// The user rejected the whole page.
  rejected,
}

/// The question pages Sesori filed for the user, per profile. They never
/// block a session: the user answers them from the inbox whenever they like.
@DataClassName("SesoriQuestionPageDto")
@TableIndex(name: "idx_sesori_question_pages_profile_status", columns: {#profileId, #status})
class SesoriQuestionPagesTable() extends Table {
  @override
  String get tableName => "sesori_question_pages";

  TextColumn get id => text()();
  TextColumn get profileId => text().references(SesoriProfilesTable, #id, onDelete: KeyAction.cascade)();
  TextColumn get pageJson => text().map(const PendingPageConverter())();
  TextColumn get priority => textEnum<SesoriInboxPriority>()();

  /// The agent the page is for, as a display tag; the answers go to Sesori.
  TextColumn get forAgentId => text().nullable().references(SesoriAgentsTable, #id, onDelete: KeyAction.setNull)();
  TextColumn get status => textEnum<SesoriQuestionPageStatus>()();

  /// How the page settled, as JSON whose shape [status] names: the answers,
  /// Sesori's withdraw reason or the user's reject note. Set exactly when the
  /// page settles.
  TextColumn get outcomeJson => text().nullable()();

  /// UTC milliseconds.
  IntColumn get createdAt => integer()();

  /// When the user first opened the page, in UTC milliseconds. Sesori adds
  /// questions only before then.
  IntColumn get openedAt => integer().nullable()();

  /// UTC milliseconds; set exactly when the page settles.
  IntColumn get settledAt => integer().nullable()();

  /// When Sesori was told how the page settled, in UTC milliseconds. A page
  /// Sesori withdrew needs no telling, so it is stamped as it settles.
  IntColumn get notifiedAt => integer().nullable()();

  /// When Sesori last replaced the page's content, in UTC milliseconds. Null
  /// for a page it never updated.
  IntColumn get updatedAt => integer().nullable()();

  /// Counts the changes to the page's content: 0 as filed, then bumped in
  /// the same write by every update and every addition. A submit names the
  /// revision the user saw and settles only while it is still current.
  IntColumn get revision => integer().withDefault(const Constant(0))();

  /// What the bridge does once the user decides the page, as JSON, for a
  /// page the bridge filed itself rather than Sesori; null for Sesori's
  /// pages. Sesori cannot change or withdraw a page that has one.
  TextColumn get actionJson => text().nullable()();

  /// When the user last read the page, in UTC milliseconds; opening it reads
  /// it. Null while unread: Sesori changing the page, the user marking it
  /// unread and a snooze ending all clear it. Separate from [openedAt], which
  /// marking it unread leaves alone.
  IntColumn get readAt => integer().nullable()();

  /// When the user last read the page, in UTC milliseconds; null when they
  /// never did. Unlike [readAt] nothing clears it, so an unread page that
  /// changed since is told from one never opened.
  IntColumn get lastReadAt => integer().nullable()();

  /// When the snoozed page comes back unread, in UTC milliseconds; null when
  /// it is not snoozed.
  IntColumn get snoozedUntil => integer().nullable()();

  /// When the page last came back from a snooze, in UTC milliseconds; null when
  /// it never did, and for one that did before v68.
  IntColumn get returnedAt => integer().nullable()();

  /// When the page was last announced to the user again, in UTC milliseconds:
  /// it came back from a snooze or Sesori gave it back. Null while its filing
  /// is the only announcement. Tells one announcement of the page from the next.
  IntColumn get announcedAt => integer().nullable()();

  /// When the user's answer went to Sesori or the agent the page is for, in
  /// UTC milliseconds, while its work item is not completed yet. Null before
  /// that and once it settled, and always for one the bridge carries out.
  IntColumn get handedOverAt => integer().nullable()();

  /// The line on what was done about the user's answer, which completing its
  /// work item stores; null until then, and for one settled before v64. On a
  /// page that came back to the user, the line on what changed.
  TextColumn get result => text().nullable()();

  /// Each question the user answered in a round that did not end the page,
  /// with its answer and without images, as a JSON list; null for none.
  TextColumn get sentParts => text().nullable()();

  /// The message the user sent the page back with; null for none, and again
  /// once the page came back.
  TextColumn get refineNote => text().nullable()();

  /// Which of the first run's two pages it is, which the app shows as a
  /// one-tap card in the chat; null for every other page.
  TextColumn get opening => textEnum<SesoriOpeningPage>().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    "CHECK ((status = 'pending') = (outcome_json IS NULL))",
    "CHECK ((status = 'pending') = (settled_at IS NULL))",
  ];

  @override
  bool get withoutRowId => true;
}
