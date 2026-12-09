import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "inbox_state.freezed.dart";

/// The open profile's Questions and To-dos.
@Freezed()
sealed class InboxState with _$InboxState {
  const factory loading() = InboxLoading;

  /// The first load failed; a list already shown stays through later failures.
  const factory loadFailed() = InboxLoadFailed;

  const factory loaded({
    /// The pages that wait for an answer, most urgent first, then oldest first.
    required List<SesoriInboxPage> waitingPages,

    /// The recently settled pages, newest first: answered, rejected by the
    /// user, or withdrawn by Sesori.
    required List<SesoriInboxPage> answeredPages,

    /// The To-dos that wait, most urgent first, then oldest first.
    required List<SesoriInboxTodo> openTodos,

    /// The recently settled To-dos, newest first.
    required List<SesoriInboxTodo> settledTodos,

    /// One-tap answers sent from the list, by page id, until the bridge takes
    /// them.
    required Map<String, InboxSend<String>> quickAnswers,

    /// To-do outcomes sent from the list, by To-do id, until the bridge takes
    /// them.
    required Map<String, InboxSend<TodoOutcomeKind>> todoOutcomes,
  }) = InboxLoaded;
}

extension InboxLoadedTodos on InboxLoaded {
  /// The To-do [id], open or recently settled, or null when neither list has it.
  SesoriInboxTodo? todoById({required String id}) =>
      [...openTodos, ...settledTodos].where((todo) => todo.id == id).firstOrNull;
}

/// The user's choice on one item: an option id for a one-tap answer, or a
/// To-do's outcome.
@Freezed()
sealed class InboxSend<T> with _$InboxSend<T> {
  const factory sending({required T choice}) = InboxSending<T>;

  /// The bridge could not be reached or answered in a way this app doesn't
  /// know; the item still waits.
  const factory failed({required T choice}) = InboxSendFailed<T>;

  /// Sesori changed the page after it was shown, so the one-tap answer was
  /// not sent; the item now shows the new version to answer again. Only
  /// question pages change.
  const factory changed({required T choice}) = InboxSendChanged<T>;
}

/// What the user did with a To-do. Done and reject close it; refine sends it
/// back to Sesori to change, and it stays open.
enum TodoOutcomeKind() {
  done,

  /// Sent on the wire as "can't do".
  reject,

  /// Sent on the wire as a question about the To-do.
  refine,
}

/// What came of sending a To-do's outcome.
enum TodoOutcomeResult() {
  /// The bridge took the outcome.
  sent,

  /// Sesori, or another surface, closed the To-do first, so the outcome was
  /// not taken. The lists show how it closed once reloaded.
  alreadySettled,

  /// The computer could not be reached, or answered in a way this app
  /// doesn't know; the To-do waits, marked failed.
  failed,
}

/// What came of sending a To-do back to Sesori to refine.
enum TodoRefineResult() {
  /// Sesori has the request.
  sent,

  /// The To-do was settled before the request reached the computer, so it
  /// was not sent.
  settled,

  /// The computer could not be reached, or answered in a way this app
  /// doesn't know; the To-do is marked failed.
  failed,
}
