import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPriority;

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
});

sealed class const TodoState();

final class const TodoOpen() extends TodoState;

final class const TodoDone({required final String? note, required final DateTime settledAt}) extends TodoState;

/// The user can't do it, and says why.
final class const TodoCantDo({required final String note, required final DateTime settledAt}) extends TodoState;

/// Sesori took it back, for [reason], before the user settled it.
final class const TodoWithdrawn({required final String reason, required final DateTime settledAt}) extends TodoState;

/// A question the user asked about a To-do.
sealed class const TodoQuestion({required final String text, required final DateTime askedAt});

/// Waiting for Sesori to answer by updating the To-do.
final class const TodoQuestionOpen({required super.text, required super.askedAt}) extends TodoQuestion;

/// Sesori updated the To-do after the question, with an optional short
/// [reply].
final class const TodoQuestionAnswered({
  required super.text,
  required super.askedAt,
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
