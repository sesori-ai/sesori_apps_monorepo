import "package:freezed_annotation/freezed_annotation.dart";

import "catalog_import_progress.dart";
import "desktop_update.dart";
import "host_update.dart";
import "mcp.dart";
import "message.dart";
import "message_part.dart";
import "plugin_management.dart";
import "project_activity_summary.dart";
import "question.dart";
import "queued_prompt.dart";
import "session.dart";
import "session_status.dart";
import "weekly_allowance.dart";

part "sesori_sse_event.freezed.dart";

part "sesori_sse_event.g.dart";

/// Marker sealed type for all SSE events that are scoped to a specific session.
///
/// Any [SesoriSseEvent] variant that carries a session context implements this.
/// Use [ConnectionService.sessionEvents] to obtain a filtered stream already
/// typed as [SesoriSessionEvent], enabling exhaustive switching over only
/// the events that can ever be received for a given session.
sealed class SesoriSessionEvent();

/// Typed representation of all known SSE event payloads.
///
/// Uses Freezed [unionKey] on the `"type"` field to auto-deserialize from JSON.
/// Unknown event types cause [fromJson] to throw so transport callers can skip
/// events introduced by newer peers without hiding malformed known payloads.
@Freezed(unionKey: "type", fromJson: true, toJson: true)
sealed class SesoriSseEvent with _$SesoriSseEvent {
  // ---------------------------------------------------------------------------
  // System
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("server.connected")
  const factory serverConnected() = SesoriServerConnected;

  @FreezedUnionValue("server.heartbeat")
  const factory serverHeartbeat() = SesoriServerHeartbeat;

  @FreezedUnionValue("server.instance.disposed")
  const factory serverInstanceDisposed({
    String? directory,
  }) = SesoriServerInstanceDisposed;

  @FreezedUnionValue("global.disposed")
  const factory globalDisposed() = SesoriGlobalDisposed;

  @FreezedUnionValue("catalog.import.progress")
  const factory catalogImportProgress({
    required CatalogImportProgress progress,
  }) = SesoriCatalogImportProgress;

  @FreezedUnionValue("plugin.management.changed")
  const factory pluginManagementChanged({
    required String snapshotToken,
  }) = SesoriPluginManagementChanged;

  @FreezedUnionValue("mcp.inventory.changed")
  const factory mcpInventoryChanged({required String pluginId, required McpScope scope}) = SesoriMcpInventoryChanged;

  /// Invalidation only: authorization URLs and callbacks stay request-scoped.
  @FreezedUnionValue("mcp.authentication.changed")
  const factory mcpAuthenticationChanged() = SesoriMcpAuthenticationChanged;

  /// Invalidation only: the computer's scheduled tasks or a task's run history
  /// changed, so open task screens refetch.
  @FreezedUnionValue("scheduledTasks.changed")
  const factory scheduledTasksChanged() = SesoriScheduledTasksChanged;

  /// Invalidation only: a PR watch on this computer started, changed status
  /// or ended, so open PR lists refetch `GET /pull-request-watches`.
  @FreezedUnionValue("pullRequestWatches.changed")
  const factory pullRequestWatchesChanged() = SesoriPullRequestWatchesChanged;

  /// Invalidation only: an item or subtask on the work list of Sesori or of
  /// its agent [agentId] changed, so a screen showing that list refetches
  /// `GET /agents/:id/work`.
  @FreezedUnionValue("workList.changed")
  const factory workListChanged({required String agentId}) = SesoriWorkListChanged;

  /// How many question pages and To-dos wait for the user in one Sesori
  /// profile, sent whenever one is filed, settled, changed, read, marked
  /// unread, snoozed or back from a snooze. Open inbox screens refetch
  /// `GET /inbox`.
  @FreezedUnionValue("sesori.inbox.counts")
  const factory sesoriInboxCounts({
    required String profileId,
    required int questions,
    required int todos,

    /// How many of those are unread and not snoozed.
    // COMPATIBILITY 2026-12-16 (v2.0.0): bridges before read state omit it, which reads as null; apps then
    // count the waiting items. Remove the nullability once no supported bridge predates read state.
    required int? unread,
  }) = SesoriInboxCounts;

  /// Invalidation only: a Sesori profile was added on this computer, its
  /// orchestrator moved to another harness, or its agents or added MCP servers
  /// changed. Every surface reloads `GET /sesori` and lists the profile or
  /// follows its new chat, an open agent list reloads `GET /agents`, and an
  /// open MCP servers page `GET /added-mcp-servers`.
  // COMPATIBILITY 2026-12-17 (v2.0.0): Clients before this event skip the
  // unknown event type and list the profile after their next connect. Nothing
  // to remove.
  @FreezedUnionValue("sesori.profiles.changed")
  const factory sesoriProfilesChanged() = SesoriProfilesChanged;

  /// The Desktop-supervised bridge's update offer changed. Only supervised
  /// bridges emit it.
  @FreezedUnionValue("desktopUpdate.changed")
  const factory desktopUpdateChanged({required DesktopUpdateOffer offer}) = SesoriDesktopUpdateChanged;

  /// A client's "restart when idle" fired: the supervised bridge asked Desktop
  /// to restart into [update]. It comes before the offer reads ready again,
  /// so clients tell the drop that follows from a disconnect.
  // COMPATIBILITY 2026-12-20 (v2.0.0): Clients before this event skip the
  // unknown event type and show the drop as a disconnect. Older bridges never
  // send it. Nothing to remove.
  @FreezedUnionValue("desktopUpdate.restartStarted")
  const factory desktopUpdateRestartStarted({required DesktopUpdateVersion update}) = SesoriDesktopUpdateRestartStarted;

  /// Where a client-started update check of this computer stands changed.
  @FreezedUnionValue("hostUpdate.changed")
  const factory hostUpdateChanged({required HostUpdateStatus status}) = SesoriHostUpdateChanged;

  /// Progress of a phone-triggered managed runtime install for one plugin.
  /// [percent] is only meaningful while [PluginInstallPhase.downloading] with a
  /// known total; [receivedBytes] and [totalBytes] mean the same as on
  /// [PluginInstallProgress]; [message] carries a sanitized failure
  /// description only on [PluginInstallPhase.failed].
  @FreezedUnionValue("plugin.install.progress")
  const factory pluginInstallProgress({
    required String pluginId,
    @JsonKey(unknownEnumValue: PluginInstallPhase.unknown) required PluginInstallPhase phase,
    // COMPATIBILITY 2026-12-11 (v2.0.0): Older clients read only percent, so the
    // bridge keeps sending it next to the bytes. Remove percent once the minimum
    // supported client reads receivedBytes and totalBytes.
    required int? percent,
    // Older bridges omit the bytes, which reads as null; clients then fall back
    // to percent.
    required int? receivedBytes,
    required int? totalBytes,
    required String? message,
  }) = SesoriPluginInstallProgress;

  /// A harness reported a new weekly allowance for one of its logins, after a
  /// turn. Screens showing allowances replace that login's entry.
  // COMPATIBILITY 2026-12-14 (v2.0.0): Clients before weekly allowances skip
  // this unknown event type. Nothing to remove.
  @FreezedUnionValue("weeklyAllowance.changed")
  const factory weeklyAllowanceChanged({required WeeklyAllowance allowance}) = SesoriWeeklyAllowanceChanged;

  /// Terminal progress for one plugin authentication operation. Challenges are
  /// request-scoped and never enter SSE replay or persistence.
  @FreezedUnionValue("plugin.authentication.progress")
  const factory pluginAuthenticationProgress({
    required String pluginId,
    required PluginAuthenticationProgress progress,
  }) = SesoriPluginAuthenticationProgress;

  /// The bridge committed a new session-options snapshot (agents, models,
  /// variants, slash commands) for one plugin, so any screen showing those
  /// options can re-read the cache without discovering again.
  ///
  /// [projectId] is null for a plugin-scoped catalog, which applies to every
  /// project; a project-scoped catalog names the project it was captured for.
  @FreezedUnionValue("session.options_updated")
  const factory sessionOptionsUpdated({
    required String pluginId,
    required String? projectId,
  }) = SesoriSessionOptionsUpdated;

  // ---------------------------------------------------------------------------
  // Session — all implement SesoriSessionEvent
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("session.created")
  @Implements<SesoriSessionEvent>()
  const factory sessionCreated({
    required Session info,
  }) = SesoriSessionCreated;

  @FreezedUnionValue("session.updated")
  @Implements<SesoriSessionEvent>()
  const factory sessionUpdated({
    required Session info,
  }) = SesoriSessionUpdated;

  @FreezedUnionValue("session.deleted")
  @Implements<SesoriSessionEvent>()
  const factory sessionDeleted({
    required Session info,
  }) = SesoriSessionDeleted;

  @FreezedUnionValue("session.error")
  @Implements<SesoriSessionEvent>()
  const factory sessionError({
    required String? sessionID,
  }) = SesoriSessionError;

  @FreezedUnionValue("session.compacted")
  @Implements<SesoriSessionEvent>()
  const factory sessionCompacted({
    required String sessionID,
  }) = SesoriSessionCompacted;

  /// An accepted prompt completed without a queue or transcript representation.
  @FreezedUnionValue("session.prompt-settled")
  @Implements<SesoriSessionEvent>()
  const factory sessionPromptSettled({
    required String sessionID,
    required String promptID,
  }) = SesoriSessionPromptSettled;

  @FreezedUnionValue("session.prompt_defaults_changed")
  @Implements<SesoriSessionEvent>()
  const factory sessionPromptDefaultsChanged({
    required String sessionID,
    required SessionPromptDefaults promptDefaults,
  }) = SesoriSessionPromptDefaultsChanged;

  /// The bridge re-read the session from its harness after serving a stored
  /// page that was behind it, so an open view should refetch.
  @FreezedUnionValue("session.history-refreshed")
  @Implements<SesoriSessionEvent>()
  const factory sessionHistoryRefreshed({required String sessionID}) = SesoriSessionHistoryRefreshed;

  @FreezedUnionValue("session.status")
  @Implements<SesoriSessionEvent>()
  const factory sessionStatus({
    required String sessionID,
    required SessionStatus status,
  }) = SesoriSessionStatus;

  @FreezedUnionValue("command.executed")
  @Implements<SesoriSessionEvent>()
  const factory commandExecuted({
    required String name,
    required String sessionID,
    required String arguments,
    required String messageID,
  }) = SesoriCommandExecuted;

  /// Full replacement of the session's bridge-owned queued-prompt list.
  ///
  /// Emitted whenever the queue changes (accept, cancel, dispatch, abort,
  /// failure). Carries the complete current list rather than a delta so a
  /// missed event self-heals on the next one.
  @FreezedUnionValue("session.queued-prompts")
  @Implements<SesoriSessionEvent>()
  const factory sessionQueuedPrompts({
    required String sessionID,
    required List<QueuedSessionPrompt> prompts,
  }) = SesoriSessionQueuedPrompts;

  /// Whether the session's file edits now run without asking. Carries the full
  /// value, like `editsAutoAccepted` in `POST /session/permissions`.
  @FreezedUnionValue("session.edits-auto-accepted")
  @Implements<SesoriSessionEvent>()
  const factory sessionEditsAutoAccepted({
    required String sessionID,
    required bool editsAutoAccepted,
  }) = SesoriSessionEditsAutoAccepted;

  // ---------------------------------------------------------------------------
  // Message — all implement SesoriSessionEvent
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("message.updated")
  @Implements<SesoriSessionEvent>()
  const factory messageUpdated({
    required Message info,
  }) = SesoriMessageUpdated;

  @FreezedUnionValue("message.removed")
  @Implements<SesoriSessionEvent>()
  const factory messageRemoved({
    required String sessionID,
    required String messageID,
  }) = SesoriMessageRemoved;

  @FreezedUnionValue("message.part.updated")
  @Implements<SesoriSessionEvent>()
  const factory messagePartUpdated({
    required MessagePart part,
  }) = SesoriMessagePartUpdated;

  @FreezedUnionValue("message.part.delta")
  @Implements<SesoriSessionEvent>()
  const factory messagePartDelta({
    required String sessionID,
    required String messageID,
    required String partID,
    required String field,
    required String delta,
  }) = SesoriMessagePartDelta;

  @FreezedUnionValue("message.part.removed")
  @Implements<SesoriSessionEvent>()
  const factory messagePartRemoved({
    required String sessionID,
    required String messageID,
    required String partID,
  }) = SesoriMessagePartRemoved;

  // ---------------------------------------------------------------------------
  // Permission
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("permission.asked")
  @Implements<SesoriSessionEvent>()
  const factory permissionAsked({
    required String requestID,
    required String sessionID,

    /// Top-most root session this request should be surfaced under (for a
    /// child/sub-agent session's request). Null when unknown; consumers fall
    /// back to [sessionID].
    required String? displaySessionId,
    required String tool,
    required String description,
    // COMPATIBILITY 2026-08-10 (v1.8.0): Older bridges omit this capability;
    // remove the default after the minimum supported bridge sends it.
    @Default(true) bool allowAlways,
  }) = SesoriPermissionAsked;

  @FreezedUnionValue("permission.replied")
  @Implements<SesoriSessionEvent>()
  const factory permissionReplied({
    required String requestID,
    required String sessionID,

    /// Root session this request is surfaced under; null ⇒ fall back to
    /// [sessionID].
    required String? displaySessionId,
    required String reply,
  }) = SesoriPermissionReplied;

  @FreezedUnionValue("permission.updated")
  const factory permissionUpdated() = SesoriPermissionUpdated;

  // ---------------------------------------------------------------------------
  // Question
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("question.asked")
  @Implements<SesoriSessionEvent>()
  const factory questionAsked({
    required String id,
    required String sessionID,

    /// Top-most root session this request should be surfaced under (for a
    /// child/sub-agent session's request). Null when unknown; consumers fall
    /// back to [sessionID].
    required String? displaySessionId,
    required List<QuestionInfo> questions,
    // COMPATIBILITY 2026-10-15 (v1.9.2): Released bridges omit this marker and
    // emit ordinary questions. Retire this default when those bridges are unsupported.
    @JsonKey(unknownEnumValue: QuestionInteractionKind.unknown)
    @Default(QuestionInteractionKind.question)
    QuestionInteractionKind interactionKind,
  }) = SesoriQuestionAsked;

  @FreezedUnionValue("question.replied")
  @Implements<SesoriSessionEvent>()
  const factory questionReplied({
    required String requestID,
    required String sessionID,

    /// Root session this request is surfaced under; null ⇒ fall back to
    /// [sessionID].
    required String? displaySessionId,
  }) = SesoriQuestionReplied;

  @FreezedUnionValue("question.rejected")
  @Implements<SesoriSessionEvent>()
  const factory questionRejected({
    required String requestID,
    required String sessionID,

    /// Root session this request is surfaced under; null ⇒ fall back to
    /// [sessionID].
    required String? displaySessionId,
  }) = SesoriQuestionRejected;

  // ---------------------------------------------------------------------------
  // Todo
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("todo.updated")
  @Implements<SesoriSessionEvent>()
  const factory todoUpdated({
    required String sessionID,
  }) = SesoriTodoUpdated;

  // ---------------------------------------------------------------------------
  // Project & VCS
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("projects.summary")
  const factory projectsSummary({
    required List<ProjectActivitySummary> projects,
  }) = SesoriProjectsSummary;

  @FreezedUnionValue("project.updated")
  const factory projectUpdated({
    // COMPATIBILITY 2026-07-11 (v1.4.1): Old bridges emit no payload. Require both fields and remove fallbacks once
    // public bridges older than v1.5.1 are unsupported.
    required String? projectID,
    required int? updatedAt,
  }) = SesoriProjectUpdated;

  @FreezedUnionValue("vcs.branch.updated")
  const factory vcsBranchUpdated() = SesoriVcsBranchUpdated;

  /// Real-time change to a session's list state. Carries the per-session
  /// [unseen] flag and [lastUserActivityAt] marker plus the recomputed
  /// project-level [projectHasUnseenChanges] aggregate so session and project
  /// lists can both update without a re-fetch. Cross-cutting list event (NOT a
  /// [SesoriSessionEvent]).
  @FreezedUnionValue("session.unseen_changed")
  const factory sessionUnseenChanged({
    required String projectID,
    required String sessionId,
    required bool unseen,
    required bool projectHasUnseenChanges,
    // COMPATIBILITY 2026-08-13 (v1.8.0): Older bridges omit lastUserActivityAt, which means no durable marker is known. Remove this comment after the minimum supported bridge always sends this field.
    required int? lastUserActivityAt,
  }) = SesoriSessionUnseenChanged;

  // ---------------------------------------------------------------------------
  // File
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("file.edited")
  const factory fileEdited({
    String? file,
  }) = SesoriFileEdited;

  // ---------------------------------------------------------------------------
  // Installation
  // ---------------------------------------------------------------------------

  @FreezedUnionValue("installation.update-available")
  const factory installationUpdateAvailable({
    String? version,
  }) = SesoriInstallationUpdateAvailable;

  // ---------------------------------------------------------------------------
  // TUI
  // ---------------------------------------------------------------------------

  /// Transient backend guidance. A null [sessionID] remains app-wide.
  @FreezedUnionValue("tui.toast.show")
  @Implements<SesoriSessionEvent>()
  const factory tuiToastShow({
    required String? sessionID,
    required String? title,
    required String? message,
    required String? variant,
  }) = SesoriTuiToastShow;

  factory fromJson(Map<String, dynamic> json) => _$SesoriSseEventFromJson(json);
}
