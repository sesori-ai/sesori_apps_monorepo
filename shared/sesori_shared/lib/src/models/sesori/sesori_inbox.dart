import "package:freezed_annotation/freezed_annotation.dart";

import "added_mcp_servers.dart";
import "mcp.dart";
import "pending_page.dart";

part "sesori_inbox.freezed.dart";
part "sesori_inbox.g.dart";

/// How soon Sesori wants the user to look at a question page or To-do. Only
/// urgent items push.
enum SesoriInboxPriority() {
  @JsonValue("urgent")
  urgent,
  @JsonValue("high")
  high,
  @JsonValue("normal")
  normal,
  @JsonValue("whenever")
  whenever,
  // Forward-compatible fallback for priorities added by newer bridges.
  @JsonValue("unknown")
  unknown,
}

/// `GET /inbox?profile=&settledLimit=`: the question pages and To-dos Sesori
/// filed for the user in one profile. Each list holds the waiting items,
/// oldest first, then the `settledLimit` (50 when omitted) most recently
/// settled ones, newest first.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriInbox with _$SesoriInbox {
  const factory({
    required List<SesoriInboxPage> pages,
    required List<SesoriInboxTodo> todos,

    /// How many settled pages and To-dos the profile has in all, for the
    /// "Answered" header.
    required int settledPageCount,
    required int settledTodoCount,

    /// Opaque cursors for `GET /inbox/pages/settled` and
    /// `GET /inbox/todos/settled`: where the older settled items continue.
    /// Null when the lists already hold every settled item of that kind.
    required String? olderPages,
    required String? olderTodos,

    /// How many waiting pages and To-dos are unread and not snoozed, as
    /// `sesori.inbox.counts` counts them.
    // COMPATIBILITY 2026-12-16 (v2.0.0): bridges before read state omit it, which reads as null; apps then
    // show no read state. Remove the nullability once no supported bridge predates read state.
    required int? unread,

    /// Every page and To-do still handed over to its owner, however old. One
    /// the user settled also counts as settled, and is in [pages] or [todos]
    /// while recent enough; one sent back to refine or answered in part is
    /// among their waiting items too, for apps that predate these lists.
    // COMPATIBILITY 2026-12-28 (v2.0.2): bridges before handovers omit both, which read as null; apps then
    // list every settled item as closed. Remove the nullability once no supported bridge predates handovers.
    required List<SesoriInboxPage>? handedOverPages,
    required List<SesoriInboxTodo>? handedOverTodos,
  }) = _SesoriInbox;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxFromJson(json);
}

/// `GET /inbox/pages/settled?profile=&before=&limit=`: the settled pages
/// older than the `before` cursor, newest first.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriInboxSettledPages with _$SesoriInboxSettledPages {
  const factory({
    required List<SesoriInboxPage> pages,

    /// Where the next older settled pages start, or null after the oldest.
    required String? older,
  }) = _SesoriInboxSettledPages;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxSettledPagesFromJson(json);
}

/// `GET /inbox/todos/settled?profile=&before=&limit=`: the settled To-dos
/// older than the `before` cursor, newest first.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriInboxSettledTodos with _$SesoriInboxSettledTodos {
  const factory({
    required List<SesoriInboxTodo> todos,

    /// Where the next older settled To-dos start, or null after the oldest.
    required String? older,
  }) = _SesoriInboxSettledTodos;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxSettledTodosFromJson(json);
}

/// What the user can send for a page.
enum SesoriInboxPageReplyMode() {
  /// A refine request or some of the answers with
  /// [ReturnInboxPageRequest], or a submit or reject.
  @JsonValue("parts")
  parts,

  /// One decision: only a submit or a reject.
  @JsonValue("decision")
  decision,

  // Forward-compatible fallback for modes added by newer bridges.
  @JsonValue("unknown")
  unknown,
}

/// A question the user answered on a page, as it was asked but without its
/// images, and their [answer].
@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class SesoriInboxSentPart with _$SesoriInboxSentPart {
  const factory({required PageQuestion question, required PageAnswer answer}) = _SesoriInboxSentPart;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxSentPartFromJson(json);
}

/// The agent an item is for, as a display tag. Answers still go to Sesori.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriInboxAgentTag with _$SesoriInboxAgentTag {
  const factory({required String id, required String name}) = _SesoriInboxAgentTag;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxAgentTagFromJson(json);
}

/// Sesori's first-run questions, which the chat's opening shows as one-tap
/// cards instead of leaving them to the Inbox.
enum SesoriOpeningPage() {
  /// "Learn from your past sessions?"
  @JsonValue("pastSessions")
  pastSessions,

  /// Sesori's first offer, with its other ideas.
  @JsonValue("offer")
  offer,

  // Forward-compatible fallback for pages added by newer bridges.
  @JsonValue("unknown")
  unknown,
}

@Freezed(fromJson: true, toJson: true)
sealed class SesoriInboxPage with _$SesoriInboxPage {
  const factory({
    /// The page, shown with the same screen as an agent's page. Its
    /// `sessionId` is the orchestrator session that filed it.
    required PendingPage page,
    @JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) required SesoriInboxPriority priority,

    /// Null when the page is for no agent in particular, or its agent is gone.
    required SesoriInboxAgentTag? forAgent,

    /// UTC milliseconds.
    required int createdAt,

    /// When the user first opened it, in UTC milliseconds. From then on Sesori
    /// can no longer add questions to it.
    required int? openedAt,

    /// When Sesori last replaced the page's content, in UTC milliseconds. Null
    /// for a page Sesori never updated.
    required int? updatedAt,

    /// Counts the changes to the page's content, 0 as filed: every update and
    /// every added question moves it on. A submit sends the one it shows.
    required int revision,
    required SesoriInboxPageState state,

    /// When the user last read the page, in UTC milliseconds: opening it reads
    /// it. Null while unread: filed, marked unread, changed by Sesori or back
    /// from a snooze since. Older bridges never send it.
    required int? readAt,

    /// When the user last read it, in UTC milliseconds, kept while it is
    /// unread again. Null when they never did.
    // COMPATIBILITY 2026-12-25 (v2.0.0): older bridges omit it, which reads as null; apps then show an item
    // that changed since as unread. Remove this note once no supported bridge predates it.
    required int? lastReadAt,

    /// When a snoozed page comes back unread, in UTC milliseconds; null when
    /// it is not snoozed.
    required int? snoozedUntil,

    /// When the page last came back from a snooze, in UTC milliseconds; null when
    /// it never did.
    // COMPATIBILITY 2026-12-31 (v2.0.3): older bridges omit it, which reads as null; apps then keep a returned
    // item at its old place, without a label. Remove this note once no supported bridge predates it.
    required int? returnedAt,

    /// The [inboxNotificationId] of its last announcement, so an app can clear
    /// that notification once the user dealt with the item.
    // COMPATIBILITY 2026-12-31 (v2.0.3): older bridges omit it, which reads as null; apps then clear only a
    // notification with the number of the item's filing. Remove the nullability once no supported bridge predates it.
    required int? notificationId,

    /// Which of Sesori's first-run questions this page is, shown as a one-tap
    /// card in the chat's opening. Null for every other page; older bridges
    /// never send it.
    @JsonKey(unknownEnumValue: SesoriOpeningPage.unknown) required SesoriOpeningPage? opening,

    /// When the user's answer went to Sesori or the agent the page is for, in UTC
    /// milliseconds, while they have not settled it yet; null otherwise.
    // COMPATIBILITY 2026-12-28 (v2.0.2): older bridges omit it and [result], which reads as null; apps then
    // show a settled item without either. Remove this note once no supported bridge predates them.
    required int? handedOverAt,

    /// The line on what they did about the answer, once they settled it. On a
    /// waiting page, the line on what changed since the user sent it back.
    required String? result,

    /// What the user sent before the page came back, and with a [handedOverAt]
    /// pending page also what they just sent: those questions are still on
    /// [page]. Oldest first, one per question.
    // COMPATIBILITY 2026-12-28 (v2.0.2): older bridges omit it, [refineNote] and [replyMode], which read as
    // null; apps then offer only a submit or reject. Remove the nullability of this and [replyMode] once no
    // supported bridge predates them.
    required List<SesoriInboxSentPart>? sentParts,

    /// The message the user sent the page back with, until it comes back.
    required String? refineNote,
    @JsonKey(unknownEnumValue: SesoriInboxPageReplyMode.unknown) required SesoriInboxPageReplyMode? replyMode,
  }) = _SesoriInboxPage;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxPageFromJson(json);
}

@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriInboxPageState with _$SesoriInboxPageState {
  const factory unknown() = SesoriInboxPageUnknown;
  const factory pending() = SesoriInboxPagePending;

  /// Submitted, possibly with only some questions answered.
  const factory answered({
    required List<PageAnswer> answers,
    required String? note,

    /// UTC milliseconds.
    required int settledAt,
  }) = SesoriInboxPageAnswered;

  /// Sesori took the page back, for [reason], before the user answered it.
  const factory withdrawn({
    required String reason,

    /// UTC milliseconds.
    required int settledAt,
  }) = SesoriInboxPageWithdrawn;

  /// The user rejected the whole page, with an optional [note]; none of its
  /// questions were answered.
  const factory rejected({
    required String? note,

    /// UTC milliseconds.
    required int settledAt,
  }) = SesoriInboxPageRejected;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxPageStateFromJson(json);
}

// toJson is written below: [kind] spreads over two optional keys.
@Freezed(fromJson: true, toJson: false)
sealed class const SesoriInboxTodo._() with _$SesoriInboxTodo {
  // ignore: invalid_annotation_target, Freezed forwards this to the generated class.
  @JsonSerializable(createToJson: true)
  const factory({
    required String id,
    required String title,

    /// Markdown.
    required String details,

    /// Sesori's one-line summary for the list row. Null when it gave none:
    /// show the first line of [details] instead.
    required String? summary,
    @JsonKey(unknownEnumValue: SesoriInboxPriority.unknown) required SesoriInboxPriority priority,

    /// Null when the To-do is for no agent in particular, or its agent is gone.
    required SesoriInboxAgentTag? forAgent,

    /// UTC milliseconds.
    required int createdAt,

    /// When Sesori last changed the To-do in place, in UTC milliseconds. Null
    /// for a To-do Sesori never updated.
    required int? updatedAt,

    /// The user's latest question about the To-do; null if they never asked.
    required SesoriInboxTodoQuestion? question,
    required SesoriInboxTodoState state,

    /// When the user last read the To-do, in UTC milliseconds. Null while
    /// unread: filed, marked unread, changed by Sesori or back from a snooze
    /// since. Older bridges never send it.
    required int? readAt,

    /// When the user last read it, in UTC milliseconds, kept while it is
    /// unread again. Null when they never did.
    // COMPATIBILITY 2026-12-25 (v2.0.0): older bridges omit it, which reads as null; apps then show an item
    // that changed since as unread. Remove this note once no supported bridge predates it.
    required int? lastReadAt,

    /// When a snoozed To-do comes back unread, in UTC milliseconds; null when
    /// it is not snoozed.
    required int? snoozedUntil,

    /// When the To-do last came back from a snooze, in UTC milliseconds; null when
    /// it never did.
    // COMPATIBILITY 2026-12-31 (v2.0.3): older bridges omit it, which reads as null; apps then keep a returned
    // item at its old place, without a label. Remove this note once no supported bridge predates it.
    required int? returnedAt,

    /// The [inboxNotificationId] of its last announcement, so an app can clear
    /// that notification once the user dealt with the item.
    // COMPATIBILITY 2026-12-31 (v2.0.3): older bridges omit it, which reads as null; apps then clear only a
    // notification with the number of the item's filing. Remove the nullability once no supported bridge predates it.
    required int? notificationId,

    /// When the user's answer went to Sesori or the agent the To-do is for, in UTC
    /// milliseconds, while they have not settled it yet; null otherwise.
    // COMPATIBILITY 2026-12-28 (v2.0.2): older bridges omit it and [result], which reads as null; apps then
    // show a settled item without either. Remove this note once no supported bridge predates them.
    required int? handedOverAt,

    /// The line on what they did about the answer; null until they settled it.
    required String? result,

    /// What the To-do asks of the user besides Done or Can't do. On the wire an
    /// ordinary To-do has none of the kind keys, an MCP sign-in has
    /// `mcpSignIn`, an issue report `issueReport`, a notification
    /// `notification` and an approval `approval`, so apps that only know
    /// `mcpSignIn` keep reading it.
    // COMPATIBILITY 2026-12-11 (v2.0.0): bridges before MCP sign-in or
    // issue-report To-dos omit every kind key, which reads as ordinary.
    @JsonKey(readValue: _readTodoKindKeys, fromJson: _todoKindFromJson, includeToJson: false)
    required SesoriInboxTodoKind kind,
  }) = _SesoriInboxTodo;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoFromJson(json);

  Map<String, dynamic> toJson() => switch (this) {
    final _SesoriInboxTodo todo => {
      ..._$SesoriInboxTodoToJson(todo),
      ...switch (kind) {
        SesoriInboxTodoOrdinary() => const <String, dynamic>{},
        final SesoriInboxTodoMcpSignIn signIn => {_mcpSignInKey: signIn.toJson()},
        final SesoriInboxIssueReport report => {_issueReportKey: report.toJson()},
        final SesoriInboxTodoNotification notification => {_notificationKey: notification.toJson()},
        final SesoriInboxApproval approval => {_approvalKey: approval.toJson()},
      },
    },
  };
}

const String _mcpSignInKey = "mcpSignIn";
const String _issueReportKey = "issueReport";
const String _notificationKey = "notification";
const String _approvalKey = "approval";

/// The whole To-do object: [SesoriInboxTodo.kind] reads its kind keys.
// ignore: no_slop_linter/prefer_required_named_parameters, no_slop_linter/prefer_specific_type, json_serializable readValue signature
Object? _readTodoKindKeys(Map<dynamic, dynamic> json, String key) => json;

SesoriInboxTodoKind _todoKindFromJson(Map<String, dynamic> json) => switch (json) {
  {_mcpSignInKey: final Map<String, dynamic> signIn} => SesoriInboxTodoMcpSignIn.fromJson(signIn),
  {_issueReportKey: final Map<String, dynamic> report} => SesoriInboxIssueReport.fromJson(report),
  {_notificationKey: final Map<String, dynamic> notification} => SesoriInboxTodoNotification.fromJson(notification),
  {_approvalKey: final Map<String, dynamic> approval} => SesoriInboxApproval.fromJson(approval),
  _ => const SesoriInboxTodoOrdinary(),
};

/// What a To-do asks of the user besides Done or Can't do: nothing more
/// ([SesoriInboxTodoOrdinary]), an MCP sign-in, reviewing and sending an
/// issue report, or reading a notification.
sealed class const SesoriInboxTodoKind();

/// A To-do the user settles with Done or Can't do alone.
final class const SesoriInboxTodoOrdinary() implements SesoriInboxTodoKind;

/// An issue report an agent drafted for the user to review and send: what it
/// attaches besides its title and description, which are the To-do's
/// [SesoriInboxTodo.title] and [SesoriInboxTodo.details]. All of it is already
/// redacted by the bridge.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriInboxIssueReport with _$SesoriInboxIssueReport implements SesoriInboxTodoKind {
  const factory({
    /// The error output the agent quoted; null when it quoted none.
    required String? excerpt,
    required IssueReportVersions versions,
  }) = _SesoriInboxIssueReport;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxIssueReportFromJson(json);
}

/// The versions in play when an agent drafted an issue report.
@Freezed(fromJson: true, toJson: true)
sealed class IssueReportVersions with _$IssueReportVersions {
  const factory({
    required String bridgeVersion,

    /// The plugin id of the agent's harness, such as `claude`. A string, not
    /// a `Harness`, so a newer bridge's harness reaches an older app intact.
    required String harness,

    /// Null when the harness did not report its version.
    required String? harnessVersion,

    /// The bridge computer's operating system and version.
    required String os,
  }) = _IssueReportVersions;

  factory fromJson(Map<String, dynamic> json) => _$IssueReportVersionsFromJson(json);
}

/// A notification an agent or Sesori sent the user's phone, kept as a To-do so
/// a dismissed push is not lost. Its title and body are the To-do's
/// [SesoriInboxTodo.title] and [SesoriInboxTodo.details]; the To-do's agent is
/// the sender, none for Sesori.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriInboxTodoNotification with _$SesoriInboxTodoNotification implements SesoriInboxTodoKind {
  const factory({
    @JsonKey(unknownEnumValue: SesoriNotificationKind.unknown) required SesoriNotificationKind kind,

    /// Why the sender notified the user: for [SesoriNotificationKind.requested],
    /// what the user asked to be told about.
    required String reason,
  }) = _SesoriInboxTodoNotification;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoNotificationFromJson(json);
}

/// Why an agent or Sesori notified the user.
enum SesoriNotificationKind() {
  /// The user asked to be told about this.
  @JsonValue("requested")
  requested,

  /// Something critical that can't wait for the user to open the app.
  @JsonValue("urgent")
  urgent,

  // Forward-compatible fallback for kinds added by newer bridges.
  @JsonValue("unknown")
  unknown,
}

/// Something the bridge does only once the user approves it in the To-dos:
/// Approve, Deny, or Always allow where the action offers it. The To-do's
/// [SesoriInboxTodo.details] describe it for an app that does not know the
/// action. Its outcome goes to the session that asked, for
/// [SesoriApprovalMcpServerSetup] to Sesori.
@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriInboxApproval with _$SesoriInboxApproval implements SesoriInboxTodoKind {
  /// An action this build does not know: the app can't answer it.
  const factory unknown() = SesoriApprovalUnknown;

  /// Run [command] in [folder] with the secret [secretId], titled
  /// [secretTitle], in its environment: `SESORI_SECRET` for a key,
  /// `SESORI_USERNAME` and `SESORI_PASSWORD` for a login. The run's result
  /// goes back to the asking session with the secret masked.
  const factory secretRun({
    required String command,

    /// The absolute folder it runs in.
    required String folder,
    required String secretId,
    required String secretTitle,
    @JsonKey(unknownEnumValue: PageSecretForm.unknown) required PageSecretForm form,
    @JsonKey(unknownEnumValue: PageSecretRetention.unknown) required PageSecretRetention retention,

    /// The asking session, and its title; null when it has none.
    required String sessionId,
    required String? sessionTitle,

    /// Why the agent asks, in one short sentence of its own; null when it gave
    /// none.
    required String? reason,

    /// What the user may allow for a time; null from a bridge that can't.
    required SesoriSecretTimeOffer? timeOffer,
  }) = SesoriApprovalSecretRun;

  /// Let the PR monitor run [command] each time it posts a PR reply, and
  /// post with the token it prints. Approve or Deny only.
  const factory replyTokenCommand({
    /// The command as the user reads it: its arguments shell-quoted, with
    /// hidden characters escaped.
    required String command,

    /// The asking session, and its title; null when it has none.
    required String sessionId,
    required String? sessionTitle,
  }) = SesoriApprovalReplyTokenCommand;

  /// Run [command] in [folder] and save what it prints as a new key secret
  /// titled [secretTitle], kept for [retention], for the asking session. The
  /// session learns only the secret's id, title and length. Approve or Deny
  /// only.
  const factory secretSave({
    required String command,

    /// The absolute folder it runs in.
    required String folder,
    required String secretTitle,
    @JsonKey(unknownEnumValue: PageSecretRetention.unknown) required PageSecretRetention retention,

    /// The asking session, and its title; null when it has none.
    required String sessionId,
    required String? sessionTitle,
  }) = SesoriApprovalSecretSave;

  /// Add the MCP server [serverName] for the profile's agents, or change where
  /// it is, as Sesori asked. Approve, which tries the server first, or Deny,
  /// each with an optional note. All its tools then run without asking. What
  /// it shows never changes: a new request replaces it.
  const factory mcpServerSetup({
    required String serverName,
    required McpServerSetupConnection connection,

    /// The added server it changes; null for a new one. When both this and
    /// [connection] sign in with a key, the user has to enter it again.
    required McpServerSetupReplaced? replaces,
    required McpServerSetupAccess access,

    /// Sesori's line on what the server is for; null when it has none.
    required String? purpose,

    /// Why Sesori asks, in its own words.
    required String why,
  }) = SesoriApprovalMcpServerSetup;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxApprovalFromJson(json);
}

/// How a requested MCP server is reached and signed in to.
@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class McpServerSetupConnection with _$McpServerSetupConnection {
  /// A way this build does not know: the app can't answer the request.
  const factory unknown() = McpServerSetupConnectionUnknown;

  const factory web({
    /// The exact address.
    required String address,

    /// The app can't answer the request for [AddedMcpServerSignIn.unknown].
    @JsonKey(unknownEnumValue: AddedMcpServerSignIn.unknown) required AddedMcpServerSignIn signIn,
  }) = McpServerSetupWeb;

  factory fromJson(Map<String, dynamic> json) => _$McpServerSetupConnectionFromJson(json);
}

/// The added MCP server a request changes, as it was when Sesori asked.
@Freezed(fromJson: true, toJson: true)
sealed class McpServerSetupReplaced with _$McpServerSetupReplaced {
  const factory({required String serverId, required McpServerSetupConnection connection}) = _McpServerSetupReplaced;

  factory fromJson(Map<String, dynamic> json) => _$McpServerSetupReplacedFromJson(json);
}

/// Who may use a requested MCP server.
@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class McpServerSetupAccess with _$McpServerSetupAccess {
  /// The app can't answer the request.
  const factory unknown() = McpServerSetupAccessUnknown;

  /// Sesori and every agent of the profile, also ones that join later.
  const factory allAgents() = McpServerSetupAllAgents;
  const factory chosenAgents({required List<McpServerSetupAgent> agents}) = McpServerSetupChosenAgents;

  factory fromJson(Map<String, dynamic> json) => _$McpServerSetupAccessFromJson(json);
}

/// An agent, or Sesori itself, with its name when the request was filed.
@Freezed(fromJson: true, toJson: true)
sealed class McpServerSetupAgent with _$McpServerSetupAgent {
  const factory({required String id, required String name}) = _McpServerSetupAgent;

  factory fromJson(Map<String, dynamic> json) => _$McpServerSetupAgentFromJson(json);
}

/// The time a secret run's approval may be allowed for.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriSecretTimeOffer with _$SesoriSecretTimeOffer {
  const factory({
    /// How long the agent asked for; null when it named no time.
    required int? askedMinutes,

    /// When the secret is deleted, which ends every time; null for one kept
    /// until the user removes it.
    required int? secretExpiresAt,
  }) = _SesoriSecretTimeOffer;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSecretTimeOfferFromJson(json);
}

/// How the user answers an approval To-do.
enum SesoriApprovalDecision() {
  @JsonValue("approve")
  approve,
  @JsonValue("deny")
  deny,

  /// Approve this one and every later one of the same kind without asking,
  /// until the user revokes it: for a secret run, every run with that secret
  /// by the sessions that received it.
  @JsonValue("alwaysAllow")
  alwaysAllow,

  /// Approve this one, and every later run with that secret by the asking
  /// agent without asking for [AnswerApprovalRequest.allowForSeconds]. Only for
  /// a secret run with a [SesoriInboxApproval] time offer.
  @JsonValue("allowForTime")
  allowForTime,

  // Forward-compatible fallback for decisions added by newer apps.
  @JsonValue("unknown")
  unknown,
}

/// The MCP server an MCP sign-in To-do asks the user to sign in to: [serverKey]
/// in the inventory [inventory] answers, which is the agent's own session.
/// The bridge sends an ordinary To-do instead once the agent is gone.
/// [serverName] is the server's display name from the harness's MCP server
/// list, or null when the bridge didn't know one; the app then shows
/// [serverKey] as it is.
@Freezed(fromJson: true, toJson: true)
sealed class SesoriInboxTodoMcpSignIn with _$SesoriInboxTodoMcpSignIn implements SesoriInboxTodoKind {
  const factory({
    required McpInventoryRequest inventory,
    required String serverKey,
    // COMPATIBILITY 2026-12-14 (v1.16.0): v1.16.0 bridges omit the display name, which reads as null.
    // Keep it nullable: a bridge without the harness's server list still sends none.
    required String? serverName,
  }) = _SesoriInboxTodoMcpSignIn;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoMcpSignInFromJson(json);
}

@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriInboxTodoState with _$SesoriInboxTodoState {
  const factory unknown() = SesoriInboxTodoUnknown;
  const factory open() = SesoriInboxTodoOpen;
  const factory done({
    required String? note,

    /// UTC milliseconds.
    required int settledAt,
  }) = SesoriInboxTodoDone;

  /// The user can't do it, and says why.
  const factory cantDo({
    required String note,

    /// UTC milliseconds.
    required int settledAt,
  }) = SesoriInboxTodoCantDo;

  /// Sesori took the To-do back, for [reason], before the user settled it.
  const factory withdrawn({
    required String reason,

    /// UTC milliseconds.
    required int settledAt,
  }) = SesoriInboxTodoWithdrawn;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoStateFromJson(json);
}

/// A question the user asked Sesori about a To-do. A new question replaces
/// the previous one and its answer.
@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriInboxTodoQuestion with _$SesoriInboxTodoQuestion {
  const factory unknown() = SesoriInboxTodoQuestionUnknown;

  /// Waiting for Sesori's answer.
  const factory asked({
    required String question,

    /// UTC milliseconds.
    required int askedAt,
  }) = SesoriInboxTodoQuestionAsked;

  /// Sesori answered by updating the To-do, with an optional short [reply].
  const factory answered({
    required String question,

    /// UTC milliseconds.
    required int askedAt,
    required String? reply,

    /// UTC milliseconds.
    required int answeredAt,
  }) = SesoriInboxTodoQuestionAnswered;

  factory fromJson(Map<String, dynamic> json) => _$SesoriInboxTodoQuestionFromJson(json);
}

/// `POST /inbox/page/open`: the user opened a page, so Sesori can no longer
/// add questions to it, and the page reads as read.
@Freezed(fromJson: true, toJson: true)
sealed class OpenInboxPageRequest with _$OpenInboxPageRequest {
  const factory({required String pageId}) = _OpenInboxPageRequest;

  factory fromJson(Map<String, dynamic> json) => _$OpenInboxPageRequestFromJson(json);
}

/// Which list an inbox item is in, for the routes that act on either.
enum SesoriInboxItemKind() {
  @JsonValue("page")
  page,
  @JsonValue("todo")
  todo,
  // Forward-compatible fallback for kinds added by newer apps.
  @JsonValue("unknown")
  unknown,
}

/// `POST /inbox/item/read`: the user read the page or To-do [id], or marked
/// it unread. Every surface follows through `sesoriInboxCounts`.
@Freezed(fromJson: true, toJson: true)
sealed class SetInboxItemReadRequest with _$SetInboxItemReadRequest {
  const factory({
    @JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) required SesoriInboxItemKind kind,
    required String id,
    required bool read,
  }) = _SetInboxItemReadRequest;

  factory fromJson(Map<String, dynamic> json) => _$SetInboxItemReadRequestFromJson(json);
}

/// `POST /inbox/item/snooze`: the user put the page or To-do [id] away until
/// [until], in UTC milliseconds, chosen by the app in the user's time zone.
/// It comes back unread then.
@Freezed(fromJson: true, toJson: true)
sealed class SnoozeInboxItemRequest with _$SnoozeInboxItemRequest {
  const factory({
    @JsonKey(unknownEnumValue: SesoriInboxItemKind.unknown) required SesoriInboxItemKind kind,
    required String id,
    required int until,
  }) = _SnoozeInboxItemRequest;

  factory fromJson(Map<String, dynamic> json) => _$SnoozeInboxItemRequestFromJson(json);
}

/// `POST /inbox/page/submit`: the answers of `/page/submit`, for a page in
/// the inbox. Required questions may be left unanswered. Answered with a
/// [PageSubmitResult].
@Freezed(fromJson: true, toJson: true)
sealed class SubmitInboxPageRequest with _$SubmitInboxPageRequest {
  const factory({
    required String pageId,

    /// The page's [SesoriInboxPage.revision] as the user saw it. A page Sesori
    /// has changed since answers [PageSubmitResult.changed], so answers apply
    /// only to what the user saw.
    required int revision,
    required List<PageAnswer> answers,
    required String? note,
  }) = _SubmitInboxPageRequest;

  factory fromJson(Map<String, dynamic> json) => _$SubmitInboxPageRequestFromJson(json);
}

/// `POST /inbox/page/return`: the user sent a page back to refine, with no
/// [answers], or some of its answers, and keeps the page: it comes back with
/// what is still to ask. [note] is their message about the whole page.
/// Answered with a [PageSubmitResult].
@Freezed(fromJson: true, toJson: true)
sealed class ReturnInboxPageRequest with _$ReturnInboxPageRequest {
  const factory({
    required String pageId,

    /// As [SubmitInboxPageRequest.revision].
    required int revision,
    required List<PageAnswer> answers,
    required String? note,
  }) = _ReturnInboxPageRequest;

  factory fromJson(Map<String, dynamic> json) => _$ReturnInboxPageRequestFromJson(json);
}

/// `POST /inbox/page/reject`: the user rejected a whole page, with an
/// optional [note], instead of answering it. Answered with a
/// [PageSubmitResult]: accepted, or already settled.
@Freezed(fromJson: true, toJson: true)
sealed class RejectInboxPageRequest with _$RejectInboxPageRequest {
  const factory({required String pageId, required String? note}) = _RejectInboxPageRequest;

  factory fromJson(Map<String, dynamic> json) => _$RejectInboxPageRequestFromJson(json);
}

/// `POST /todo/settle`: the user did a To-do, or can't.
@Freezed(fromJson: true, toJson: true)
sealed class SettleTodoRequest with _$SettleTodoRequest {
  const factory({required String todoId, required SesoriTodoOutcome outcome}) = _SettleTodoRequest;

  factory fromJson(Map<String, dynamic> json) => _$SettleTodoRequestFromJson(json);
}

/// `POST /todo/ask`: the user asks Sesori a [question] about an open To-do,
/// which stays open. Answered with a [TodoSettleResult]: accepted, or
/// already settled.
@Freezed(fromJson: true, toJson: true)
sealed class AskTodoRequest with _$AskTodoRequest {
  const factory({required String todoId, required String question}) = _AskTodoRequest;

  factory fromJson(Map<String, dynamic> json) => _$AskTodoRequestFromJson(json);
}

/// `POST /todo/approval`: the user answered the open approval To-do
/// [todoId]. Answered with a [TodoSettleResult]: accepted, already settled,
/// or for an MCP server setup, whose try can take up to 50 seconds, try
/// failed. Its [toString] never shows the key.
@Freezed(copyWith: false, fromJson: true, toJson: true, toStringOverride: false)
sealed class AnswerApprovalRequest with _$AnswerApprovalRequest {
  const factory({
    required String todoId,
    @JsonKey(unknownEnumValue: SesoriApprovalDecision.unknown) required SesoriApprovalDecision decision,

    /// How long [SesoriApprovalDecision.allowForTime] allows, from now and
    /// never past the secret's own end; null with every other decision.
    required int? allowForSeconds,

    // Only an MCP server setup has these, and older apps omit them.
    /// The user's note to Sesori, for an MCP server setup.
    required String? note,

    /// The key an MCP server setup signs in with, sent to the server as
    /// `Authorization: Bearer <key>`.
    required String? key,

    /// Made up by the app for each time an MCP server setup is allowed.
    /// `POST /added-mcp-servers/add/cancel` with it stops that try alone.
    required String? attemptId,
  }) = _AnswerApprovalRequest;

  factory fromJson(Map<String, dynamic> json) => _$AnswerApprovalRequestFromJson(json);
}

@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class SesoriTodoOutcome with _$SesoriTodoOutcome {
  const factory unknown() = SesoriTodoOutcomeUnknown;
  const factory done({required String? note}) = SesoriTodoDone;
  const factory cantDo({required String note}) = SesoriTodoCantDo;

  factory fromJson(Map<String, dynamic> json) => _$SesoriTodoOutcomeFromJson(json);
}

@Freezed(unionKey: "type", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class TodoSettleResult with _$TodoSettleResult {
  const factory unknown() = TodoSettleUnknown;
  const factory accepted() = TodoSettleAccepted;

  /// Settled already, on this or another surface.
  const factory alreadySettled() = TodoSettleAlreadySettled;

  /// The MCP server the user allowed did not work when tried. Nothing was
  /// stored, and the To-do stays open.
  const factory tryFailed({
    @JsonKey(unknownEnumValue: AddedMcpServerProblem.unknown) required AddedMcpServerProblem problem,
  }) = TodoSettleTryFailed;

  factory fromJson(Map<String, dynamic> json) => _$TodoSettleResultFromJson(json);
}
