import "package:freezed_annotation/freezed_annotation.dart";

import "session_prompt_index.dart";

part "session_prompt_page.freezed.dart";
part "session_prompt_page.g.dart";

/// The body of `POST /session/prompts/page`: up to [limit] prompts of the
/// session's history at [position].
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class SessionPromptPageRequest with _$SessionPromptPageRequest {
  const factory({
    required String sessionId,
    required int limit,
    required SessionPromptPagePosition position,
  }) = _SessionPromptPageRequest;

  factory fromJson(Map<String, dynamic> json) => _$SessionPromptPageRequestFromJson(json);
}

/// Where a page of prompts lies. A bridge refuses a kind it doesn't know,
/// since any other page would be the wrong one.
@Freezed(unionKey: "kind", fromJson: true, toJson: true, copyWith: false)
sealed class SessionPromptPagePosition with _$SessionPromptPagePosition {
  /// The newest prompts.
  @FreezedUnionValue("newest")
  const factory newest() = SessionPromptPageNewest;

  /// The closest prompts older than [seq], a page's `olderCursor`.
  @FreezedUnionValue("before")
  const factory before({required int seq}) = SessionPromptPageBefore;

  /// The closest prompts newer than [seq], a page's `newerCursor`.
  @FreezedUnionValue("after")
  const factory after({required int seq}) = SessionPromptPageAfter;

  /// The first prompt written at or after [at], in milliseconds since the
  /// epoch, and the ones after it; the newest prompts when there is none.
  @FreezedUnionValue("date")
  const factory date({required int at}) = SessionPromptPageDate;

  factory fromJson(Map<String, dynamic> json) => _$SessionPromptPagePositionFromJson(json);
}

/// One page of the session's prompts, oldest first.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class SessionPromptPageResponse with _$SessionPromptPageResponse {
  const factory({
    required List<SessionPromptIndexEntry> entries,

    /// Null when no older prompt exists.
    required int? olderCursor,

    /// Null when no newer prompt exists.
    required int? newerCursor,

    /// How many prompts the whole session has.
    required int total,
  }) = _SessionPromptPageResponse;

  factory fromJson(Map<String, dynamic> json) => _$SessionPromptPageResponseFromJson(json);
}
