import "bridge_sse_event.dart";
import "lifecycle/plugin_session_release.dart";
import "models/plugin_abort.dart";
import "models/plugin_agent.dart";
import "models/plugin_catalog_snapshot.dart";
import "models/plugin_command.dart";
import "models/plugin_compaction_result.dart";
import "models/plugin_message.dart";
import "models/plugin_pending_permission.dart";
import "models/plugin_pending_question.dart";
import "models/plugin_project.dart";
import "models/plugin_project_activity_summary.dart";
import "models/plugin_prompt_hold.dart";
import "models/plugin_prompt_origin.dart";
import "models/plugin_prompt_part.dart";
import "models/plugin_provider.dart";
import "models/plugin_queued_prompt.dart";
import "models/plugin_sesori_prompt_reach.dart";
import "models/plugin_session.dart";
import "models/plugin_session_options.dart";
import "models/plugin_session_readiness.dart";
import "models/plugin_session_selection.dart";
import "models/plugin_session_status.dart";
import "models/plugin_session_variant.dart";
import "plugin_permission_reply.dart";
import "plugin_session_history_busy_exception.dart";
import "plugin_session_unrestorable_exception.dart";
import "plugin_stale_options_exception.dart";

// Note: as far as architecture goes, this MUST be treated as part of API layer
/// The backend contract every bridge plugin fulfils.
///
/// Sealed so that project ownership is expressed in the type system: a plugin
/// is either a [NativeProjectsPluginApi] (its backend owns the project list)
/// or a [BridgeDerivedProjectsPluginApi] (the bridge derives projects from the
/// plugin's sessions). Bridge code switches over the two subtypes — there is
/// no capability enum to keep in sync and no `UnsupportedError` stubs for
/// members a plugin cannot honour.
sealed class BridgePluginApi() {
  /// Unique plugin identifier (e.g., "opencode", "codex")
  String get id;

  /// Stream of bridge SSE events. Buffered until the first listener subscribes,
  /// then broadcast to every attached listener.
  Stream<BridgeSseEvent> get events;

  /// Get sessions for a project directory.
  Future<List<PluginSession>> getSessions({required String projectId});

  /// Get the slash commands available to the current project.
  Future<List<PluginCommand>> getCommands({required String? projectId});

  /// Discovers one coherent snapshot of the options used to create a session.
  ///
  /// [discoveryMode] controls plugin-local discovery only. Durable cache,
  /// retention, and replacement policy belong to the bridge core.
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  });

  /// Create a new session in the given directory and send the first prompt.
  ///
  /// [directory] is the working directory for the session (may be a worktree
  /// path or the main project path).
  ///
  /// If [parentSessionId] is provided, the new session is created as a
  /// child (sub-session) of the specified parent.
  ///
  /// [parts] is the exact backend execution payload and may include
  /// bridge-owned context. [userVisibleText] is only the user-authored text,
  /// or `null` when no user text should be rendered. Implementations that
  /// synthesize a client-facing user message MUST use [userVisibleText], never
  /// infer it from [parts].
  ///
  /// [origin] says who wrote [parts]' first prompt; see [PluginPromptOrigin].
  Future<PluginSession> createSession({
    required String directory,
    required String? parentSessionId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required String? userVisibleText,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,

    /// The harness account the session runs on, or null for the computer's own
    /// login. Only a plugin declaring `PluginControlCapability.accounts` is ever
    /// sent a non-null id; others ignore it.
    required String? accountId,
  });

  /// Rename a session's title.
  Future<PluginSession> renameSession({required String sessionId, required String title});

  Future<void> deleteSession(String sessionId);

  /// Notify the backend that a session has been archived.
  ///
  /// This is best-effort — the local database archive state is authoritative.
  /// Archiving is final: the bridge refuses unarchive, so nothing reverses it.
  /// An archived session refuses replies through Sesori, so pending input of
  /// [sessionId] that only Sesori could answer would wait forever: cancel it.
  /// Leave input that the backend's own clients can still answer, such as
  /// requests held by OpenCode's server.
  Future<void> archiveSession({required String sessionId});

  /// Delete a workspace (git worktree / sandbox) from the backend.
  ///
  /// This is best-effort — the caller should have already removed the worktree
  /// from disk. If the workspace is already gone or the backend does not
  /// recognize it, the call should succeed silently.
  ///
  /// [worktreePath] is the specific worktree directory to remove.
  Future<void> deleteWorkspace({
    required String projectId,
    required String worktreePath,
  });

  Future<List<PluginSession>> getChildSessions(String sessionId);

  Future<Map<String, PluginSessionStatus>> getSessionStatuses();

  /// Evidence from the named session's native owner about whether it can take
  /// new work now. Unsupported harnesses explicitly return
  /// [PluginSessionReadiness.unavailable].
  Future<PluginSessionReadiness> getSessionReadiness({required String sessionId});

  /// Asks the harness to compact [sessionId]'s context, the way its own
  /// compaction command does.
  ///
  /// Completes on acceptance, as [sendCommand] does, never when the
  /// compaction finishes; the compaction then shows in the session like a
  /// compaction the user started. [promptId] carries [sendCommand]'s identity
  /// contract.
  ///
  /// It never stops work: when the plugin can tell that the session is
  /// running a turn, retrying, holding queued input or waiting for an answer,
  /// it sends nothing and returns [PluginCompactionResult.sessionBusy]. A
  /// harness that cannot compact on request returns
  /// [PluginCompactionResult.unsupported]. Dispatch failures throw, as they do
  /// for [sendCommand].
  Future<PluginCompactionResult> compactSession({
    required String sessionId,
    required String promptId,

    /// The harness account the session runs on, or null for the computer's own
    /// login. Only a plugin declaring `PluginControlCapability.accounts` is ever
    /// sent a non-null id; others ignore it.
    required String? accountId,
  });

  /// How long the harness's prompt cache keeps [sessionId]'s context after
  /// its last use, from what the plugin knows of the session's account,
  /// provider or model. Null when the plugin cannot tell.
  Future<Duration?> getPromptCacheLife({required String sessionId});

  /// Get all messages for a session.
  ///
  /// An empty list means a **genuinely empty thread** (including a backend
  /// that cannot serve history at all). Implementations MUST throw — e.g. a
  /// [PluginOperationException] — when history retrieval *fails* (transport,
  /// auth, replay errors), never swallow the failure into an empty list: the
  /// phone renders an error-with-retry state for a failed load, which must
  /// stay distinguishable from "no messages yet". When the backend refuses to
  /// restore this session's history as stored, throw the typed
  /// [PluginSessionUnrestorableException] so the bridge can serve the history
  /// it already holds with the plugin's explanation. When the backend can
  /// replay history only between turns and one is running, throw the typed
  /// [PluginSessionHistoryBusyException] so the bridge serves what it holds
  /// and reads again after the turn.
  Future<List<PluginMessageWithParts>> getSessionMessages(String sessionId);

  /// Sends a prompt to a session.
  ///
  /// The returned future MUST complete once the prompt is **accepted** —
  /// durably enqueued by the plugin or taken by the backend — not when its
  /// agent run (or the runs queued ahead of it) finishes. Callers (bridge
  /// request handlers serving phones) await this future while holding a
  /// client request open, so an implementation must never block for the
  /// duration of a turn. A prompt accepted while another turn runs is
  /// queued; queue-owning plugins expose it via [getQueuedPrompts] and
  /// surface later dispatch failures through their [events] stream.
  /// If an implementation rejects the send before acceptance because the
  /// selected agent, model, or variant is no longer offered, it throws
  /// [PluginStaleOptionsException] so the bridge can invalidate its catalog
  /// and the client can refresh and retry.
  ///
  /// [promptId] is the prompt's stable identity: queue-owning plugins key
  /// their queued entries by it and stamp it on the resulting user message's
  /// `promptId`. Plugins without a queue may ignore it. The bridge answers a
  /// repeated id itself, so each call is a new prompt.
  ///
  /// [fastMode] asks this and later turns of the session (including those
  /// started by [createSession] and [sendCommand]) to run in the backend's
  /// fast mode. The bridge sends it on every call; a plugin whose models never
  /// advertise [PluginModel.fastMode] ignores it.
  ///
  /// [origin] says who wrote the prompt; see [PluginPromptOrigin]. A
  /// [PluginPromptOrigin.sesori] prompt never stops the running turn: one the
  /// plugin can neither send now nor take into that turn throws
  /// [PluginPromptDeferredException] instead of waiting in a queue.
  Future<void> sendPrompt({
    required String sessionId,
    required String promptId,
    required List<PluginPromptPart> parts,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,

    /// The harness account the session runs on, or null for the computer's own
    /// login. Only a plugin declaring `PluginControlCapability.accounts` is ever
    /// sent a non-null id; others ignore it.
    required String? accountId,
  });

  /// Sends a slash command to a session.
  ///
  /// The returned future MUST complete once the backend has **accepted** the
  /// command for execution — not when the command's run finishes. Callers
  /// (bridge request handlers serving phones) await this future while holding
  /// a client request open, so an implementation must never block for the
  /// duration of the command's agent run. If the backend only exposes a
  /// synchronous endpoint, the implementation is responsible for detaching
  /// (and surfacing later failures through its [events] stream / logs).
  ///
  /// Dispatch failures (unknown command, missing session, backend down) MUST
  /// be thrown so callers can report the send as failed.
  /// A no-longer-offered command, agent, model, or variant uses
  /// [PluginStaleOptionsException], as documented by [sendPrompt], so callers
  /// can refresh the catalog instead of treating a deterministic rejection as
  /// a transient transport failure.
  ///
  /// [promptId] carries the same identity contract as [sendPrompt]'s.
  ///
  /// [arguments] is the exact backend execution payload and may include
  /// bridge-owned context. [userVisibleArguments] is only the user-authored
  /// portion, or `null` when none was supplied. Implementations that synthesize
  /// a client-facing command message MUST use that value, never [arguments].
  ///
  /// [origin] says who sent the command; see [PluginPromptOrigin].
  Future<void> sendCommand({
    required String sessionId,
    required String promptId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required PluginPromptOrigin origin,
    required PluginSessionVariant? variant,
    required bool fastMode,
    required String? agent,
    required ({String providerID, String modelID})? model,

    /// The harness account the session runs on, or null for the computer's own
    /// login. Only a plugin declaring `PluginControlCapability.accounts` is ever
    /// sent a non-null id; others ignore it.
    required String? accountId,
  });

  /// Returns accepted prompts retained until their user messages are visible,
  /// in dispatch order. Each entry reports its current dispatch ownership.
  /// The default is empty for plugins without retained prompt presentation.
  Future<List<PluginQueuedPrompt>> getQueuedPrompts({required String sessionId}) async => const [];

  /// Gives the plugin the [hold] of the user's prompt [promptId], right before
  /// [sendPrompt] or [sendCommand] gets it. Returns whether the plugin takes
  /// it. The default does not, for a plugin that hands every prompt to its
  /// harness at once: the harness then has it from that call on.
  ///
  /// A plugin that takes it also lets the bridge show a prompt that failed
  /// before the harness got it: it publishes no user message for that one.
  bool takePromptHold({required String promptId, required PluginPromptHold hold}) => false;

  /// Whether the prompt [promptId], which [sendPrompt] or [sendCommand] just
  /// accepted on [sessionId], reaches the agent. Null, the
  /// default, when the harness itself holds every accepted prompt.
  ///
  /// Otherwise it completes with [PluginSesoriPromptReach.dropped] once a
  /// Stop dropped the prompt before the agent read it, with
  /// [PluginSesoriPromptReach.failed] once the harness failed before the agent
  /// read it, and with [PluginSesoriPromptReach.read] once the agent read it or
  /// it ended any other way. A plugin that keeps the prompt in a queue the
  /// user can cancel completes with [PluginSesoriPromptReach.read] for that
  /// cancel.
  Future<PluginSesoriPromptReach>? sesoriPromptReachesAgent({required String sessionId, required String promptId}) =>
      null;

  /// Cancels the queued prompt [promptId] on [sessionId] before dispatch.
  ///
  /// Returns whether an entry was removed. The default is `false`: a plugin
  /// without a queue has nothing to cancel. False does not confirm cancellation:
  /// an already-dispatched entry is still governed by the running turn.
  Future<bool> cancelQueuedPrompt({required String sessionId, required String promptId}) async => false;

  /// The agent and model the backend has selected for [sessionId], which a
  /// user can change in the harness's own UI without a turn the bridge sees.
  /// The bridge reads this when a session is opened, only while the plugin
  /// runs, so it must be one cheap read with no backend mutation.
  ///
  /// The default is null: the plugin cannot tell cheaply.
  Future<PluginSessionSelection?> getSessionSelection({required String sessionId}) async => null;

  /// Whether this backend's history records turns run on [modelId] and on
  /// [otherModelId] alike, so it can't tell which of the two ran. The bridge
  /// then keeps a session's stored model when history names the other one.
  /// Must be a cheap read.
  ///
  /// The default is false: history records each model's own id.
  Future<bool> historyConflatesModels({required String modelId, required String otherModelId}) async => false;

  /// Lets go of the harness process or connection that holds the idle
  /// [sessionId], so its next prompt starts it afresh and the harness lists
  /// Sesori's tools again. The bridge calls it when a session's tools
  /// changed, as when Sesori takes over a session started outside it: a
  /// harness lists MCP tools once per launch, and Sesori's MCP server cannot
  /// push a change. Releases nothing while the session holds work a release
  /// would end, such as a turn or a background command, and answers
  /// [PluginSessionRelease.kept] then, as for a harness that cannot let go.
  /// Completes once the release ended; never throws.
  ///
  /// The default answers [PluginSessionRelease.notHeld]: the plugin holds no
  /// process per session.
  Future<PluginSessionRelease> releaseSession({required String sessionId}) async => PluginSessionRelease.notHeld;

  /// Stops the session's in-progress work. [subAgents] scopes the stop for
  /// plugins whose sessions run sub-agents; every other plugin ignores it and
  /// answers [PluginAbortAccepted].
  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
    required bool useAtomicStop,
    required Set<String> knownSubAgentSessionIds,
  });

  /// Returns the agents available for the given project.
  ///
  /// [projectId] identifies the project; its format is plugin-defined.
  Future<List<PluginAgent>> getAgents({required String projectId});

  /// Returns questions that remain unresolved for [sessionId]. Implementations
  /// consume each entry on reply/reject and clear it during abort or disposal.
  Future<List<PluginPendingQuestion>> getPendingQuestions({required String sessionId});

  /// Returns the pending permission requests to surface on [sessionId]'s
  /// screen: the session's own requests plus those of its descendant
  /// (sub-agent) sessions, whose top-most root resolves to [sessionId].
  /// Implementations consume each entry on reply and clear it during abort or
  /// disposal.
  Future<List<PluginPendingPermission>> getPendingPermissions({required String sessionId});

  /// Reply to a pending question prompt.
  ///
  /// [answers] is a `List<List<String>>` because:
  /// - The outer list contains one entry per question in the prompt
  ///   (a single prompt can ask multiple questions at once).
  /// - Each inner list contains the selected answers for that question. Multiple
  ///   values represent multi-select; an empty list means intentionally
  ///   unanswered, including a client-side decline of only that question.
  /// Implementations must resolve the backend request or retain an observable
  /// failure when consuming the pending entry.
  Future<void> replyToQuestion({
    required String questionId,
    required String sessionId,
    required List<List<String>> answers,
  });

  /// Rejects and consumes a pending question. Teardown paths that reject on the
  /// client's behalf must continue clearing state and log backend failures.
  Future<void> rejectQuestion({required String questionId, required String? sessionId});

  /// Responds to a pending permission request.
  ///
  /// [requestId] — the unique ID of the permission request
  /// [sessionId] — the session that owns this permission
  /// [reply] — once/always/reject
  /// Implementations must resolve the backend request or retain an observable
  /// failure when consuming the pending entry.
  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  });

  /// Get connected providers and their models from the backend.
  Future<PluginProvidersResult> getProviders({
    required String projectId,
  });

  /// Build a summary of the active sessions for each project.
  List<PluginProjectActivitySummary> getActiveSessionsSummary();
}

/// A plugin whose backend owns the project list natively (e.g. OpenCode's
/// `/project` API). The bridge calls [getProjects] and treats the result as
/// authoritative.
abstract class NativeProjectsPluginApi() extends BridgePluginApi {
  /// Get the list of projects from the backend.
  Future<List<PluginProject>> getProjects();

  /// Get a project by its ID.
  Future<PluginProject> getProject(String projectId);

  /// Reads every project and every root and descendant session in one bulk
  /// listing, for catalog import.
  ///
  /// Must not call the backend once per project, session or parent.
  /// Unavailable means no complete bulk listing exists; the bridge then walks
  /// projects and child sessions. Unexpected failures throw.
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({required PluginCatalogCancellationSignal cancellation});
}

/// A plugin whose backend has no project concept (Codex and every ACP
/// backend): the bridge derives the project list by grouping the plugin's
/// sessions by directory, and owns opened-folder and rename-override
/// persistence itself — so this subtype carries no project members at all.
abstract class BridgeDerivedProjectsPluginApi() extends BridgePluginApi {
  /// Every session this plugin knows about, across all projects. The bridge
  /// groups the result by [PluginSession.directory] to build the project list,
  /// so each returned session must carry its real working directory.
  ///
  /// [knownDirectories] is every directory the bridge itself attributes to
  /// this plugin — its stored project paths (opened folders and the owning
  /// projects of bridge-created sessions) plus the dedicated-worktree paths of
  /// its stored sessions. A backend whose enumeration is directory-scoped
  /// (ACP's `session/list` filters by cwd) must include these directories in
  /// its scan, or sessions from prior runs would vanish after a restart; a
  /// backend with a global index (codex's rollout files) may ignore them.
  Future<List<PluginSession>> listAllSessions({required Set<String> knownDirectories});

  /// The plugin's launch directory. The bridge seeds this as an opened folder so
  /// it always surfaces as a project — even with no sessions yet — matching the
  /// "there is always somewhere to start a session" behaviour derive-style
  /// backends had before the bridge owned their project list.
  String get launchDirectory;

  /// Hints the bridge's stored directory attribution for [sessionId] before an
  /// operation that carries only the session id (prompt dispatch, history
  /// replay). After a bridge restart a directory-scoped backend (ACP) may not
  /// have enumerated the session yet, so without this hint it would operate in
  /// its launch directory instead of the session's own cwd — the bridge's
  /// stored row (worktree path or owning project directory) is the durable
  /// attribution it cannot self-resolve. A hint, not an override: a backend
  /// keeps its own fresher attribution when it has one. The default is a
  /// no-op for backends with a global session index.
  void primeSessionDirectory({required String sessionId, required String directory}) {}
}
