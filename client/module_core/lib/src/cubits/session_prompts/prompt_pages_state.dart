import "package:freezed_annotation/freezed_annotation.dart";

import "../session_detail/transcript_prompt_list.dart";

part "prompt_pages_state.freezed.dart";

/// The prompts of a session as the Prompts screen has paged them in.
@Freezed()
sealed class PromptPagesState with _$PromptPagesState {
  const factory loading() = PromptPagesLoading;

  /// The first page could not be loaded; already logged.
  const factory failed() = PromptPagesFailed;

  /// The bridge has no pages, so the screen lists every prompt at once instead.
  const factory unsupported() = PromptPagesUnsupported;

  const factory loaded({
    /// Which jump these pages came from. Pages joining them keep it, so a new
    /// number means another place in the history.
    required int jump,

    /// The first prompt of the date jumped to; null at the newest prompts.
    required String? targetMessageId,

    /// A gapless stretch of the session's prompts.
    required TranscriptPromptList list,

    /// How many prompts the whole session has.
    required int total,
    required PromptPageEdge older,
    required PromptPageEdge newer,

    /// How the latest jump away from here is going.
    required PromptJump pendingJump,
  }) = PromptPagesLoaded;
}

/// What lies beyond one end of the loaded prompts.
enum PromptPageEdge() {
  /// Nothing: the list ends where the session's prompts do.
  end,

  /// More prompts, not asked for yet.
  more,
  loading,

  /// Asking failed; already logged. Asking again may succeed.
  failed,
}

enum PromptJump() {
  none,
  loading,
  failed,
}
