import "package:sesori_shared/sesori_shared.dart" show SesoriInboxPriority;

/// A To-do Sesori filed for the user in one profile: something only the
/// user can do.
final class const Todo({
  required final String id,
  required final String profileId,
  required final String title,

  /// Markdown.
  required final String details,
  required final SesoriInboxPriority priority,

  /// The agent the To-do is for, as a display tag. Null for none, or once
  /// the agent is gone.
  required final String? forAgentId,
  required final DateTime createdAt,
  required final TodoState state,
});

sealed class const TodoState();

final class const TodoOpen() extends TodoState;

final class const TodoDone({required final String? note, required final DateTime settledAt}) extends TodoState;

/// The user can't do it, and says why.
final class const TodoCantDo({required final String note, required final DateTime settledAt}) extends TodoState;

/// How the user settles a To-do.
sealed class const TodoOutcome();

final class const TodoOutcomeDone({required final String? note}) extends TodoOutcome;

final class const TodoOutcomeCantDo({required final String note}) extends TodoOutcome;
