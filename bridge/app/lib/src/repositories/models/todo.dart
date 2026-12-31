import "package:sesori_shared/sesori_shared.dart"
    show SesoriInboxApproval, SesoriInboxIssueReport, SesoriInboxPriority, SesoriInboxTodoNotification;

/// A To-do Sesori filed for the user in one profile: something only the
/// user can do.
final class const Todo({
  required final String id,
  required final String profileId,
  required final String title,

  /// Markdown.
  required final String details,

  /// Sesori's one-line summary for the list row; null when it gave none.
  required final String? summary,
  required final SesoriInboxPriority priority,

  /// The id of the agent the To-do is for. Null for none, or once the
  /// agent is gone.
  required final String? forAgentId,
  required final DateTime createdAt,

  /// When Sesori last changed it; null if it never did.
  required final DateTime? updatedAt,

  /// The user's latest question about it; null if they never asked.
  required final TodoQuestion? question,
  required final TodoState state,

  required final TodoKind kind,

  /// When the user last read it; null while unread.
  required final DateTime? readAt,

  /// When the user last read it, kept while it is unread again; null when they
  /// never did.
  required final DateTime? lastReadAt,

  /// When it comes back from a snooze, unread; null when not snoozed.
  required final DateTime? snoozedUntil,

  /// When it last came back from a snooze; null when it never did.
  required final DateTime? returnedAt,

  /// When it was last announced to the user again; null while its filing is
  /// the only announcement.
  required final DateTime? announcedAt,

  /// When the user's answer went to its owner, who has not settled it yet; null
  /// before that and once settled.
  required final DateTime? handedOverAt,

  /// What its owner did about the user's answer; null until settled so.
  required final String? result,
});

/// What a To-do asks of the user besides Done or Can't do.
sealed class const TodoKind();

/// A To-do the user settles with Done or Can't do alone.
final class const TodoOrdinary() extends TodoKind;

/// Asks the user to sign in to the MCP server [serverKey]: its key in the MCP
/// inventory of the To-do's agent's session, or of Sesori's own session when
/// it is for no agent. [serverName] is its display name in that inventory
/// when filed, or null when none was known.
final class const TodoMcpSignIn({required final String serverKey, required final String? serverName}) extends TodoKind;

/// An issue report an agent drafted, for the user to review and send or
/// discard. The To-do's title and details are the report's title and
/// description; [report] holds the rest. All of it is already redacted.
final class const TodoIssueReport({required final SesoriInboxIssueReport report}) extends TodoKind;

/// A notification an agent or Sesori sent the user's phone, kept so a
/// dismissed push is not lost. The To-do's title and details are its title
/// and body, and its agent is the sender, none for Sesori. Settling it tells
/// no one.
final class const TodoNotification({required final SesoriInboxTodoNotification notification}) extends TodoKind;

/// Something the bridge does only once the user approves it, such as a run
/// with a secret. Only the bridge files, settles or withdraws it; its outcome
/// goes to the session that asked, never to Sesori.
final class const TodoApproval({required final SesoriInboxApproval approval}) extends TodoKind;

sealed class const TodoState();

final class const TodoOpen() extends TodoState;

final class const TodoDone({required final String? note, required final DateTime settledAt}) extends TodoState;

/// The user can't do it, and says why.
final class const TodoCantDo({required final String note, required final DateTime settledAt}) extends TodoState;

/// Sesori took it back, for [reason], before the user settled it.
final class const TodoWithdrawn({required final String reason, required final DateTime settledAt}) extends TodoState;

/// A question the user asked about a To-do. [revision] counts the questions
/// on the To-do, so it tells this one from any it replaced.
sealed class const TodoQuestion({
  required final String text,
  required final DateTime askedAt,
  required final int revision,
});

/// Waiting for Sesori to answer by updating the To-do.
final class const TodoQuestionOpen({
  required super.text,
  required super.askedAt,
  required super.revision,
}) extends TodoQuestion;

/// Sesori updated the To-do after the question, with an optional short
/// [reply].
final class const TodoQuestionAnswered({
  required super.text,
  required super.askedAt,
  required super.revision,
  required final String? reply,
  required final DateTime answeredAt,
}) extends TodoQuestion;

/// How the user settles a To-do.
sealed class const TodoOutcome();

final class const TodoOutcomeDone({required final String? note}) extends TodoOutcome;

final class const TodoOutcomeCantDo({required final String note}) extends TodoOutcome;

/// How Sesori changes an open To-do's details.
sealed class const TodoDetailsChange();

final class const TodoDetailsReplaced({required final String details}) extends TodoDetailsChange;

/// [text] goes after the current details, separated by a blank line.
final class const TodoDetailsAppended({required final String text}) extends TodoDetailsChange;

/// What [TodoRepository.update] did.
sealed class const TodoUpdateResult();

/// [givenBack] is whether it was handed over and waits for the user again.
final class const TodoUpdated({required final Todo todo, required final bool givenBack}) extends TodoUpdateResult;

final class const TodoUpdateRefused({required final TodoUpdateRefusal reason}) extends TodoUpdateResult;

/// Why [TodoRepository.update] left a To-do as it was.
enum TodoUpdateRefusal() {
  /// The To-do is missing, or neither open nor handed over; or it waits for
  /// the user while only a handed-over one may change.
  notOpen,

  /// The details would be longer than allowed.
  detailsTooLong,

  /// A reply was given, but no question is open: none was asked, or it is
  /// already answered.
  noOpenQuestion,

  /// The question the update names is not the open one: the user asked a
  /// newer one, or the update names none while one is open.
  questionChanged,

  /// The update names a question, but none is open and it is not the one
  /// already answered.
  questionNotOpen,

  /// The update appends and names the question already answered: most likely
  /// a retry of the answer that already appended.
  questionAnswered,
}
