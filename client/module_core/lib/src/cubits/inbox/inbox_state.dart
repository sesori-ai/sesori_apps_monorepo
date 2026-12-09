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

    /// One-tap answers sent from the list, by page id, until the bridge takes
    /// them.
    required Map<String, InboxSend<String>> quickAnswers,

    /// To-do outcomes sent from the list, by To-do id, until the bridge takes
    /// them.
    required Map<String, InboxSend<TodoOutcomeKind>> todoOutcomes,
  }) = InboxLoaded;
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

enum TodoOutcomeKind() {
  done,
  cantDo,
}
