import "package:freezed_annotation/freezed_annotation.dart";

import "../../converters/strict_int_json_converter.dart";
import "session.dart";

part "session_page.freezed.dart";
part "session_page.g.dart";

/// Which sessions a page lists: the live ones or the archived ones.
@JsonEnum()
enum SessionPageMode() {
  active,
  archived,
}

/// The session list chip a page is narrowed by.
@JsonEnum()
enum SessionPageFilter() {
  all,
  running,
  unread,
}

/// The body of `POST /sessions/page`: one page of root sessions across the
/// bridge's visible projects, newest first.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class SessionPageRequest with _$SessionPageRequest {
  const factory({
    required SessionPageMode mode,

    /// Null lists every visible project.
    required String? projectId,

    /// Null means no search; a query must hold at least one word.
    required String? query,
    required SessionPageFilter filter,

    /// The previous page's [SessionPageResponse.nextCursor]; null for the
    /// first page.
    required String? cursor,

    /// From 0 to 1000. Zero asks for the counts only.
    @strictIntJsonConverter required int limit,

    /// Whether an active page lists pinned sessions before the rest, each
    /// group newest first. Archived pages ignore it: no archived session is
    /// pinned.
    // COMPATIBILITY 2026-11-14 (v1.14.0): Apps before pinning omit pinnedFirst and expect pure time order. Remove the field and always order pinned first once no supported app predates pinning.
    @Default(false) bool pinnedFirst,
  }) = _SessionPageRequest;

  factory fromJson(Map<String, dynamic> json) => _$SessionPageRequestFromJson(json);
}

/// One page of root sessions in display order, and the counts behind the
/// chips.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class SessionPageResponse with _$SessionPageResponse {
  const factory({
    required List<Session> items,

    /// Null when no rows follow this page, and for a counts-only request.
    required String? nextCursor,
    required SessionPageCounts counts,
  }) = _SessionPageResponse;

  factory fromJson(Map<String, dynamic> json) => _$SessionPageResponseFromJson(json);
}

/// How many sessions each chip holds under the request's mode, project and
/// query, whatever chip the request itself asked for.
@Freezed(fromJson: true, toJson: true, copyWith: false)
sealed class SessionPageCounts with _$SessionPageCounts {
  const factory({
    required int all,

    /// How many rows [all] makes once each recurring task's runs fold into
    /// its newest run's row, as the app lists them without a query: an older
    /// run still counts on its own while it is pinned, works, waits for the
    /// user or was cut off.
    // COMPATIBILITY 2026-12-08 (v1.17.0): bridges before folded counts omit
    // this field, and the app counts [all] instead. Make it required and
    // non-null once no supported bridge predates folded counts.
    required int? allFolded,
    required int running,
    required int unread,
  }) = _SessionPageCounts;

  factory fromJson(Map<String, dynamic> json) => _$SessionPageCountsFromJson(json);
}
