import "package:freezed_annotation/freezed_annotation.dart";

import "agent_info.dart";
import "message_part.dart";
import "plugin_identity.dart";
import "pull_request_watch.dart";
import "scheduled_task.dart";
import "session_approval_override.dart";
import "session_auto_continuation.dart";
import "session_interruption.dart";
import "session_wake_up.dart";

part "session.freezed.dart";

part "session.g.dart";

/// Response from `GET /session`.
@Freezed(fromJson: true, toJson: true)
sealed class SessionListResponse with _$SessionListResponse {
  const factory({
    required List<Session> items,
  }) = _SessionListResponse;

  factory fromJson(Map<String, dynamic> json) => _$SessionListResponseFromJson(json);
}

/// Request body for `POST /sessions`.
@Freezed(fromJson: true, toJson: true)
sealed class SessionListRequest with _$SessionListRequest {
  const factory({
    required String projectId,
    required int? start,
    required int? limit,
  }) = _SessionListRequest;

  factory fromJson(Map<String, dynamic> json) => _$SessionListRequestFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class const Session._() with _$Session {
  const factory({
    required String id,
    // COMPATIBILITY 2026-07-13 (v1.5.0): Old sessions omit pluginId and mean OpenCode. Remove the default and require
    // pluginId once public bridges older than v1.5.1 are unsupported.
    @Default(legacyMissingPluginId) String pluginId,
    required String projectID,
    required String directory,
    required String? parentID,
    required String? title,
    required SessionTime? time,
    required SessionPromptDefaults? promptDefaults,
    // The branch the bridge created for this session's dedicated worktree.
    // Null means the bridge created none: the session has no dedicated
    // worktree, its worktree started on a detached HEAD, or it came from a
    // bridge that predates branch reporting.
    // COMPATIBILITY 2026-11-03 (v1.12.0): Apps v1.6.0 to v1.9.1 show this branch on session rows; current apps no
    // longer read it. Remove once public apps older than v1.10.1 are unsupported.
    required String? branchName,
    @Default(false) bool hasWorktree,
    // Whether this session has unseen activity (new changes the user has not
    // viewed). Backend-computed; advances on activity and is cleared by viewing
    // the session or an explicit mark-as-read. Defaults to false so older
    // payloads (and the baseline) deserialize as "seen".
    @Default(false) bool unseen,
    // COMPATIBILITY 2026-08-13 (v1.8.0): Older bridges omit lastUserActivityAt, which means no durable marker is known. Remove this comment after the minimum supported bridge always sends this field.
    required int? lastUserActivityAt,
    // COMPATIBILITY 2026-09-24 (v1.9.0): Older bridges omit the continuation view. Retire null when the minimum supported bridge reports feature availability.
    required SessionAutoContinuationView? autoContinuation,
    // How this session answers permission requests when it differs from the
    // bridge-wide YOLO setting. Null follows that setting. An unknown mode
    // from a newer bridge also reads as null.
    // COMPATIBILITY 2026-09-25 (v1.9.1): Bridges before per-session approval omit approvalOverride, which reads as null because their sessions always follow the bridge setting. Remove this comment once the minimum supported bridge always reports YoloSettingsResponse.supportsSessionOverride.
    @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) required SessionApprovalMode? approvalOverride,
    // The bridge's ordering key for this pinned root session within the
    // pinned group, which lists above the time-ordered rest, highest first;
    // null when it is not pinned. Values mean something only relative to each
    // other. The bridge stores it, gives a new pin a value above the current
    // highest, and clears it on archive; an app may compute provisional values
    // for a move with SessionPinOrderCalculator until the bridge answers.
    // Bridges before pinning omit it, which reads as null: they cannot pin.
    required int? pinOrder,
    // The task whose run started this session. Null means it is not a task
    // run, which is also what bridges before scheduled tasks mean.
    required SessionScheduledTaskMark? scheduledTask,
    // The latest turn a bridge stop cut off. Null means none, which is also
    // what bridges before interruption records mean.
    required SessionInterruption? interruption,
    // Where this session was forked from, or null when it is not a fork.
    // Bridges before forking omit it, which reads as null: they made no forks.
    required SessionForkOrigin? forkedFrom,
    // The wake-ups agents set for this root session, soonest first.
    // COMPATIBILITY 2026-11-24 (v1.16.0): Bridges before wake-ups omit the list, which honestly means none. Remove the default once the minimum supported bridge always sends it.
    @Default(<SessionWakeUp>[]) List<SessionWakeUp> wakeUps,
    // COMPATIBILITY 2026-11-24 (v1.16.0): Bridges before arming omit it, so the app keeps the plain task mark. Remove the default and the unreported variant once the minimum supported bridge always sends it.
    @Default(SessionArming.unreported()) SessionArming arming,
    // The PRs the bridge's PR monitor watches for this root session, merged ones included.
    // COMPATIBILITY 2026-11-25 (v1.16.0): Bridges before the PR monitor omit the list, which honestly means none. Remove the default once the minimum supported bridge always sends it.
    @Default(<SessionPullRequestWatch>[]) List<SessionPullRequestWatch> pullRequestWatches,
    // The added harness account this session runs on, or null for the
    // computer's own login. An account removed later falls back to that login.
    // COMPATIBILITY 2026-12-14 (v2.0.0): Bridges before harness accounts omit
    // accountId, which reads as null: their sessions all run on the computer's
    // own login. Nothing to remove, since null keeps that meaning.
    required String? accountId,
  }) = _Session;

  factory fromJson(Map<String, dynamic> json) => _$SessionFromJson(json);

  /// Whether the user pinned this session.
  bool get pinned => pinOrder != null;
}

/// The session a fork was made from, as it was when the fork was made.
@Freezed(fromJson: true, toJson: true)
sealed class SessionForkOrigin with _$SessionForkOrigin {
  const factory({
    /// The origin's id, or null once the origin was deleted.
    required String? sessionId,

    /// The origin's displayed title when the fork was made, or null when it
    /// was untitled. A later rename of the origin is not reflected.
    required String? title,
  }) = _SessionForkOrigin;

  factory fromJson(Map<String, dynamic> json) => _$SessionForkOriginFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SessionPromptDefaults with _$SessionPromptDefaults {
  const factory({
    required String? agent,
    required AgentModel? model,

    /// Whether the session's turns run in the backend's fast mode.
    // COMPATIBILITY 2026-09-23 (v1.9.0): Bridges before fast mode omit fastMode, and their sessions never run in fast mode. Remove @Default and require the field once the minimum supported bridge always sends it.
    @Default(false) bool fastMode,
  }) = _SessionPromptDefaults;

  factory fromJson(Map<String, dynamic> json) => _$SessionPromptDefaultsFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SessionTime with _$SessionTime {
  const factory({
    required int created,
    required int updated,
    required int? archived,
  }) = _SessionTime;

  factory fromJson(Map<String, dynamic> json) => _$SessionTimeFromJson(json);
}

@Freezed(fromJson: true, toJson: true)
sealed class SessionIdRequest with _$SessionIdRequest {
  const factory({
    required String sessionId,
  }) = _SessionIdRequest;

  factory fromJson(Map<String, dynamic> json) => _$SessionIdRequestFromJson(json);
}

/// Request body for `POST /session/messages`.
///
/// A superset of [SessionIdRequest]: every field beyond the session id is
/// optional, so an older app's body still decodes and an older bridge ignores
/// what it does not know.
/// Omitting [limit] returns the whole transcript, which is the pre-pagination
/// behavior.
@Freezed(fromJson: true, toJson: true)
sealed class SessionMessagesRequest with _$SessionMessagesRequest {
  const factory({
    required String sessionId,

    /// Maximum messages to return, newest-first from [before]. Null means the
    /// full transcript.
    // COMPATIBILITY 2026-08-08 (v1.8.0): Apps that predate pagination omit limit and mean the full transcript. Make this required and drop the unpaged read path once those apps are unsupported.
    required int? limit,

    /// Exclusive cursor: return messages ordered strictly before this one.
    /// Null starts from the newest message.
    required int? before,

    // COMPATIBILITY 2026-08-10 (v1.8.0): Apps predating stored transcript images omit attachmentDelivery and require inline payloads. Remove @Default after the minimum supported app sends this field.
    @Default(MessageAttachmentDelivery.inline) MessageAttachmentDelivery attachmentDelivery,

    /// Serve the transcript from the bridge's store alone, never fetching it
    /// from the harness. The reply reports whether the store was behind the
    /// harness through `awaitingHarnessSync`.
    ///
    /// This is what a client asks for when it cannot afford to wake the
    /// harness — because it is disabled, needs authentication, or is simply
    /// slow right after a start.
    // COMPATIBILITY 2026-09-09 (v1.8.4): Apps that predate the store-only read omit storedOnly and expect the harness-backed backfill. Make this required once those apps are unsupported.
    @Default(false) bool storedOnly,

    /// Whether finished tools arrive with their output and error, or as
    /// summaries whose detail the app fetches when a row expands.
    // COMPATIBILITY 2026-10-07 (v1.9.1): v1.9.0 apps omit it and expect full tool parts. Drop the default once no supported app predates the field.
    @Default(ToolOutputDelivery.inline) ToolOutputDelivery toolOutputDelivery,

    /// The app refetches the open page when the bridge sends
    /// `session.history-refreshed`, so a transcript that is behind its harness
    /// can be served from the store at once while the bridge re-reads it.
    // COMPATIBILITY 2026-11-12 (v1.13.0): Older apps omit it and expect a read behind the harness to wait for the re-read. Make this required once no supported app predates the field.
    @Default(false) bool backgroundRefresh,
  }) = _SessionMessagesRequest;

  factory fromJson(Map<String, dynamic> json) => _$SessionMessagesRequestFromJson(json);
}

/// Request body for `POST /session/messages/through`: every message from
/// [throughSeq] up to, but not including, [before], in one response.
///
/// The app sends it to load everything between its oldest loaded message and
/// a prompt it has not loaded yet. [throughSeq] must be lower than [before].
/// The other fields mean what they mean on [SessionMessagesRequest].
@Freezed(fromJson: true, toJson: true)
sealed class SessionMessagesThroughRequest with _$SessionMessagesThroughRequest {
  const factory({
    required String sessionId,
    required int throughSeq,
    required int before,
    required MessageAttachmentDelivery attachmentDelivery,
    required bool storedOnly,
    required ToolOutputDelivery toolOutputDelivery,
  }) = _SessionMessagesThroughRequest;

  factory fromJson(Map<String, dynamic> json) => _$SessionMessagesThroughRequestFromJson(json);
}
