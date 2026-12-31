import "package:freezed_annotation/freezed_annotation.dart";

import "session_prompt_search.dart";

part "session_search.freezed.dart";
part "session_search.g.dart";

/// Who wrote a message that a search can find.
enum SessionSearchAuthor() {
  @JsonValue("user")
  user,
  @JsonValue("sesori")
  sesori,

  /// An author the other side added later.
  @JsonValue("unknown")
  unknown,
}

/// The body of `POST /session/search`: finds [query] in the user's messages
/// and the replies of one of Sesori's own chats, ignoring case and accents.
@Freezed(fromJson: true, toJson: true, copyWith: false, toStringOverride: false)
sealed class SessionSearchRequest with _$SessionSearchRequest {
  const factory({
    required String sessionId,
    required String query,

    /// Null searches the messages of both. A bridge refuses an author it
    /// doesn't know.
    @JsonKey(unknownEnumValue: SessionSearchAuthor.unknown) required SessionSearchAuthor? author,
    required int limit,

    /// A page's `nextCursor`, or null for the newest matches.
    required int? before,
  }) = _SessionSearchRequest;

  factory fromJson(Map<String, dynamic> json) => _$SessionSearchRequestFromJson(json);
}

@Freezed(
  unionKey: "kind",
  fallbackUnion: "unknown",
  fromJson: true,
  toJson: true,
  copyWith: false,
  toStringOverride: false,
)
sealed class SessionSearchResponse with _$SessionSearchResponse {
  @FreezedUnionValue("results")
  const factory results({
    /// Newest first, one per message.
    required List<SessionSearchMatch> matches,

    /// Null when no older match exists.
    required int? nextCursor,

    /// How many messages of the whole chat match.
    required int total,
  }) = SessionSearchResults;

  /// The bridge has no text index of this chat, or not yet: search its prompts
  /// with `POST /session/prompts/search` instead.
  @FreezedUnionValue("notIndexed")
  const factory notIndexed() = SessionSearchNotIndexed;

  /// An answer a newer bridge added; read it as [SessionSearchNotIndexed].
  @FreezedUnionValue("unknown")
  const factory unknown() = SessionSearchUnknown;

  factory fromJson(Map<String, dynamic> json) => _$SessionSearchResponseFromJson(json);
}

/// A message that holds the query, and the words around its first match.
@Freezed(fromJson: true, toJson: true, copyWith: false, toStringOverride: false)
sealed class SessionSearchMatch with _$SessionSearchMatch {
  const factory({
    required String messageId,
    required int seq,
    required int? createdAt,
    @JsonKey(unknownEnumValue: SessionSearchAuthor.unknown) required SessionSearchAuthor author,
    required SessionPromptExcerpt excerpt,
  }) = _SessionSearchMatch;

  factory fromJson(Map<String, dynamic> json) => _$SessionSearchMatchFromJson(json);
}
