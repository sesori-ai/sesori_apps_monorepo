import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show normalizeProjectDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;

import "acp_protocol.dart";
import "acp_session_configuration_tracker.dart";
import "acp_stdio_client.dart";
import "repositories/mappers/acp_content_mapper.dart";
import "repositories/trackers/acp_child_session_tracker.dart";
import "repositories/trackers/acp_content_tracker.dart";
import "repositories/trackers/acp_tool_content_tracker.dart";

/// Adapter-owned command extraction shared by live mapping and history replay.
typedef AcpShellCommandResolver = String? Function({required Map<String, dynamic> update});

/// Adapter-owned tool name shared by live mapping and history replay.
typedef AcpToolNameResolver = String? Function({required Map<String, dynamic> update});

/// Adapter-owned recognition of Sesori's own tools, shared by live mapping and
/// history replay.
typedef AcpSesoriToolResolver = String? Function({required Map<String, dynamic> update});

/// Pure envelope normalization shared by live mapping and history replay.
typedef AcpSessionUpdateNormalizer = Map<String, dynamic> Function({required Map<String, dynamic> params});

sealed class const AcpToolCallSessionLookup();

final class const AcpToolCallSessionNotFound() extends AcpToolCallSessionLookup;

final class const AcpToolCallSessionAmbiguous() extends AcpToolCallSessionLookup;

final class const AcpToolCallSessionFound({required final String sessionId}) extends AcpToolCallSessionLookup;

/// A backend "halt notice": the agent ended a turn without doing the requested
/// work and instead streamed a terminal notice telling the user to change
/// something (account, plan, model, or settings). Cursor's account/plan gate
/// ("Check your settings to continue") is the canonical case.
///
/// On the wire such a notice is an ordinary `agent_message_chunk` ending with
/// `stopReason: end_turn` — indistinguishable from real assistant prose — so a
/// backend that knows its own gate wording recognizes it (see
/// [AcpEventMapper.classifyHaltNotice]) and it is surfaced as a
/// [PluginMessage.error] instead of quiet assistant text, giving the user an
/// explicit "the turn did not run" signal. Classification carries no replacement
/// message; the mapper always forwards the original backend text unchanged.
class const AcpHaltNotice({
  /// Short stable label for the halt class (e.g. "cursor_gate"), carried in
  /// the error message's `errorName`.
  required final String errorName,

  /// Whether the notice reports a failed turn or the user's stop.
  required final PluginErrorKind kind,
});

/// Translates ACP `session/update` notifications into bridge-neutral
/// [BridgeSseEvent]s.
///
/// Message envelopes are typed [PluginMessage] values; bridge core maps them to
/// the shared model once. Session payloads are still sesori-schema JSON
/// (parseable by `Session.fromJson`), so those are built as `sesori_shared`
/// models and `.toJson()`-ed.
///
/// ACP differs from codex's app-server protocol in two ways that shape this
/// mapper:
///  1. There are no `turn/started` / `turn/completed` notifications — the
///     plugin derives busy/idle from the `session/prompt` future, so this
///     mapper does not emit session-status events.
///  2. Streaming chunks (`agent_message_chunk`, …) carry no message id, so we
///     synthesize a stable per-turn id. The plugin calls [beginTurn] before
///     each `session/prompt` to advance the turn counter.
///
/// Harness-specific notifications (e.g. Cursor's `cursor/*`) are routed to
/// [mapExtension], and harness-specific `session/update` kinds to
/// [mapHarnessSessionUpdate]; subclasses override both.
class AcpEventMapper({
  required String launchDirectory,

  /// The owning plugin's id — also the `agent` stamped on every message this
  /// mapper emits (the cross-plugin convention: codex stamps "codex", pi its
  /// plugin id), and what history replay must stamp to match the live stream.
  required final String pluginId,
  required final AcpSessionConfigurationTracker _configurationTracker,

  /// The composition-owned child-session tracker shared with the plugin. The
  /// mapper only pushes lifecycle facts into it (see [mapChildSpawned] and
  /// [mapChildFinished]); the plugin reads its snapshots and clears it.
  required final AcpChildSessionTracker childSessions,
}) {
  static const AcpContentMapper _contentMapper = AcpContentMapper();

  /// The bridge launch directory (canonicalized) — the fallback project
  /// attribution for sessions whose own directory is not (yet) known. Matches
  /// the canonical project id the bridge derives for the same directory.
  final String launchDirectory = normalizeProjectDirectory(directory: launchDirectory);

  /// The model/provider to stamp on [sessionId]'s assistant messages.
  String? modelForSession({required String sessionId}) =>
      _configurationTracker.snapshotForSession(sessionId: sessionId).modelId;
  String? providerForSession({required String sessionId}) =>
      _configurationTracker.snapshotForSession(sessionId: sessionId).providerId;
  String? variantForSession({required String sessionId}) =>
      _configurationTracker.snapshotForSession(sessionId: sessionId).variantId;

  /// Identity for standard ACP. Harness overrides delegate to their Layer-2 mapper.
  /// Replay invokes the same hook before retaining any tool content.
  Map<String, dynamic> normalizeSessionUpdate({required Map<String, dynamic> params}) => params;

  /// Adapter-authoritative command from an already-normalized tool update.
  /// Standard ACP titles, execute kinds and arbitrary inputs are not authority.
  String? shellCommandForToolUpdate({required Map<String, dynamic> update}) => null;

  /// Adapter-owned tool name from an already-normalized tool update, used
  /// before the standard `kind`, then `title`. File-change detection still
  /// reads `kind`.
  String? toolNameForToolUpdate({required Map<String, dynamic> update}) => null;

  /// The bare name of the Sesori tool an already-normalized tool update calls,
  /// such as `send_page`. Standard ACP names no MCP server, so only a harness
  /// whose updates do can recognize Sesori's tools.
  String? sesoriToolForToolUpdate({required Map<String, dynamic> update}) => null;

  String _toolName({required Map<String, dynamic> update}) =>
      toolNameForToolUpdate(update: update) ?? _contentMapper.toolName(update: update);

  /// Backend extension time for a message-bearing ACP notification.
  PluginMessageTime? messageTimeForNotification({required AcpNotification notification}) => null;

  /// Time for a locally projected accepted user message.
  ///
  /// [createdAtMs] is the instant the bridge itself observed: when it
  /// dispatched the prompt, or created the session for a first prompt. ACP
  /// carries no message time, so that instant is the prompt's time; a harness
  /// whose backend reports its own time overrides this.
  PluginMessageTime localUserMessageTime({required int createdAtMs}) =>
      PluginMessageTime(created: createdAtMs, completed: null);

  /// Last-known per-session metadata (title/times), fed by the plugin from
  /// enumeration and creation (like [setSessionProject]). `session_info_update`
  /// merges against it so the emitted `session.updated` payload doesn't null
  /// out the session's time — which would make the mobile list row lose its
  /// sort position until a full refresh.
  final Map<String, _SessionSnapshot> _sessionSnapshots = {};

  /// Records the last-known [title]/[createdMs]/[updatedMs] for [sessionId].
  /// A null field leaves the prior value in place (an enumeration hit may
  /// know times but not a cleared title). Title and updated take the latest
  /// value; created keeps the earliest known (enumeration only reports
  /// last-activity time, which must not drag the creation time forward).
  void setSessionSnapshot({
    required String sessionId,
    required String? title,
    required int? createdMs,
    required int? updatedMs,
  }) {
    final snapshot = _sessionSnapshots.putIfAbsent(sessionId, _SessionSnapshot.new);
    if (title != null && title.isNotEmpty) snapshot.title = title;
    if (createdMs != null) {
      final prior = snapshot.createdMs;
      snapshot.createdMs = prior == null || createdMs < prior ? createdMs : prior;
    }
    if (updatedMs != null) {
      final prior = snapshot.updatedMs;
      snapshot.updatedMs = prior == null || updatedMs > prior ? updatedMs : prior;
    }
  }

  /// Advances session recency for accepted outbound work. ACP agents do not
  /// consistently emit a timestamp-bearing `session_info_update`, so the
  /// plugin supplies its acceptance time while preserving strict monotonicity.
  BridgeSseSessionUpdated mapSessionActivity({
    required String sessionId,
    required int updatedAtMs,
  }) {
    final snapshot = _sessionSnapshots[sessionId];
    final previousUpdatedMs = snapshot?.updatedMs ?? snapshot?.createdMs;
    final nextUpdatedMs = previousUpdatedMs == null || updatedAtMs > previousUpdatedMs
        ? updatedAtMs
        : previousUpdatedMs + 1;
    setSessionSnapshot(
      sessionId: sessionId,
      title: null,
      createdMs: null,
      updatedMs: nextUpdatedMs,
    );
    return BridgeSseSessionUpdated(
      info: _sessionUpdate(sessionId).toJson(),
      titleChanged: false,
    );
  }

  /// Per-session project directory (an ACP project id *is* its `cwd`). The
  /// plugin records it so `session_info_update` (title) events are filed under
  /// the session's real project, not the launch [launchDirectory]. The mobile
  /// session list drops `session.updated` events whose projectID does not match
  /// the active project, so a session opened outside the launch directory would
  /// otherwise have its title updates ignored (or misrouted to the launch
  /// project).
  final Map<String, String> _sessionProject = {};

  /// Records the project directory [sessionId] belongs to. A null/empty
  /// [directory] clears the override (falls back to [launchDirectory]).
  void setSessionProject({required String sessionId, required String? directory}) {
    if (directory == null || directory.isEmpty) {
      _sessionProject.remove(sessionId);
    } else {
      _sessionProject[sessionId] = directory;
    }
  }

  /// The project id/directory to stamp on [sessionId]'s session-level events.
  String projectForSession({required String sessionId}) => _sessionProject[sessionId] ?? launchDirectory;

  /// Drops every per-session cache entry for [sessionId] — called when the
  /// session is deleted so live-render state (model, project, turn counters,
  /// started parts, live tools) doesn't accumulate across a long-lived process.
  void forgetSession(String sessionId) {
    _configurationTracker.forgetSession(sessionId: sessionId);
    _sessionProject.remove(sessionId);
    _sessionSnapshots.remove(sessionId);
    _turnSeq.remove(sessionId);
    _turnMessageIds.remove(sessionId);
    _startedParts.remove(sessionId);
    _contentTrackers.remove(sessionId);
    _textPartAccumulators.remove(sessionId);
    _idlessAssistantSeq.remove(sessionId);
    _openIdlessAssistant.remove(sessionId);
    _permissionRefused.remove(sessionId);
    // Exact per-session removal — session ids are opaque agent strings that may
    // themselves contain ':', so a prefix match on a composite key could wipe a
    // different session's tools.
    _liveTools.remove(sessionId);
    _spawnToolCalls.remove(sessionId);
  }

  /// sessionId -> (toolCallId -> latest non-null `rawInput`) for tool calls the
  /// harness classified as sub-agent spawns (see [isSubagentSpawnToolCall]).
  /// Their tool card is never rendered: the tile comes from the harness's
  /// lifecycle notification, keyed by the child id, so a spawn that reports no
  /// shared id still yields exactly one tile. Bounded like [_liveTools]:
  /// cleared per turn and on [forgetSession].
  final Map<String, Map<String, Map<String, dynamic>?>> _spawnToolCalls = {};

  /// The latest `rawInput` of the spawn tool call [toolCallId] in [sessionId],
  /// for a harness whose lifecycle notification links its spawn call but does
  /// not repeat the call's input. Null when the call is unknown or carried no
  /// input. The harness parses this open ACP shape into its own model.
  Map<String, dynamic>? spawnToolCallInput({required String sessionId, required String toolCallId}) =>
      _spawnToolCalls[sessionId]?[toolCallId];

  /// Records a suppressed spawn call. A frame without `rawInput` keeps the
  /// previously retained input; streamed arguments fill in on later frames.
  void _recordSpawnToolCall({
    required String sessionId,
    required String toolCallId,
    required Map<String, dynamic> update,
  }) {
    final calls = _spawnToolCalls[sessionId] ??= {};
    final rawInput = _asMap(update["rawInput"]);
    if (rawInput != null) {
      calls[toolCallId] = rawInput;
    } else {
      calls.putIfAbsent(toolCallId, () => null);
    }
  }

  /// sessionId -> (toolCallId -> last-rendered live tool state). ACP
  /// `tool_call_update` notifications are partial, so this preserves the tool's
  /// name/title/status/content across updates that omit them. Nested (not a
  /// composite "sessionId:toolCallId" key) so cleanup is exact regardless of
  /// characters in the opaque agent-supplied ids.
  final Map<String, Map<String, _LiveTool>> _liveTools = {};

  /// Resolves the live session that owns [toolCallId], when a harness extension
  /// omits `sessionId` but carries the originating tool call id. Duplicate ids
  /// across concurrent sessions are ambiguous rather than insertion-ordered.
  AcpToolCallSessionLookup lookupSessionForToolCallId({required String? toolCallId}) {
    if (toolCallId == null || toolCallId.isEmpty) return const AcpToolCallSessionNotFound();
    final sessionIds = <String>{
      for (final entry in _liveTools.entries)
        if (entry.value.containsKey(toolCallId)) entry.key,
      for (final entry in _spawnToolCalls.entries)
        if (entry.value.containsKey(toolCallId)) entry.key,
    };
    return switch (sessionIds.toList(growable: false)) {
      [final sessionId] => AcpToolCallSessionFound(sessionId: sessionId),
      [] => const AcpToolCallSessionNotFound(),
      _ => const AcpToolCallSessionAmbiguous(),
    };
  }

  String? sessionIdForToolCallId({required String? toolCallId}) =>
      switch (lookupSessionForToolCallId(toolCallId: toolCallId)) {
        AcpToolCallSessionFound(:final sessionId) => sessionId,
        AcpToolCallSessionNotFound() || AcpToolCallSessionAmbiguous() => null,
      };

  /// sessionId -> current turn number, advanced by [beginTurn].
  final Map<String, int> _turnSeq = {};

  /// Stable user-message identity for the current dispatched turn. Unlike the
  /// process-local turn counter, this survives an agent or bridge restart via
  /// the client's prompt id and cannot overwrite an earlier id-less reply.
  final Map<String, String> _turnMessageIds = {};

  /// Per-session part ids whose envelope/part has already been emitted in the
  /// current turn. Scoped per session and pruned on [beginTurn] so it cannot
  /// grow without bound across a long-running session.
  final Map<String, Set<String>> _startedParts = {};

  /// Per-session, per-message ordered content state. Nested keys keep cleanup
  /// exact for opaque session and ACP message identifiers.
  final Map<String, Map<String, AcpContentTracker>> _contentTrackers = {};

  /// Text accumulated from ACP deltas until the serialized prompt turn settles.
  /// ACP emits an empty part snapshot followed by deltas, while chat history
  /// persists complete part snapshots only.
  final Map<String, Map<String, _TextPartAccumulator>> _textPartAccumulators = {};

  /// Fallback assistant-envelope sequence when ACP omits `messageId`.
  final Map<String, int> _idlessAssistantSeq = {};

  /// Sessions whose current id-less assistant envelope has received content.
  final Set<String> _openIdlessAssistant = {};

  /// Sessions whose current turn last saw the user refuse a permission, with no
  /// text, thinking or other new step since. The value is the set of refused
  /// step ids so far this turn (possibly empty when a request named no step),
  /// so concurrent refusals each keep their own attribution rather than only the
  /// most recent one. A present key means a refusal is still the last thing.
  final Map<String, Set<String>> _permissionRefused = {};

  /// Advance the turn counter for [sessionId]. Call before `session/prompt`
  /// so the next batch of streamed chunks groups under a fresh message id.
  /// [messageId] is the accepted user-message identity and keeps fallback ACP
  /// assistant ids unique when a new mapper starts for an existing session.
  void beginTurn({required String sessionId, required String? messageId}) {
    _turnSeq[sessionId] = (_turnSeq[sessionId] ?? 0) + 1;
    if (messageId == null) {
      _turnMessageIds.remove(sessionId);
    } else {
      _turnMessageIds[sessionId] = messageId;
    }
    // The new turn uses fresh (turn-numbered) part ids, so the prior turn's are
    // dead weight — drop them to bound memory in long sessions.
    _startedParts.remove(sessionId);
    _contentTrackers.remove(sessionId);
    _textPartAccumulators.remove(sessionId);
    _idlessAssistantSeq.remove(sessionId);
    _openIdlessAssistant.remove(sessionId);
    _permissionRefused.remove(sessionId);
    // Tool state is retained across a turn (so a reordered late `tool_call_update`
    // still merges onto its terminal state instead of blanking the card), and
    // cleared here at the turn boundary to keep it bounded.
    _liveTools.remove(sessionId);
    _spawnToolCalls.remove(sessionId);
  }

  /// Whether the current turn of [sessionId] already showed a halt notice (see
  /// [classifyHaltNotice]). That notice already explains a turn the agent then
  /// fails, so the prompt error needs no second one.
  bool showedHaltNotice({required String sessionId}) =>
      _startedParts[sessionId]?.contains(_haltNoticeId(sessionId: sessionId)) ?? false;

  /// The `errorName` of the row [mapUserStop] emits. A backend whose replay
  /// records the stop (see [classifyHaltNotice]) names its replayed notice the
  /// same, so a reload keeps the live row's wording alone.
  static const String stoppedErrorName = "acp_stopped";

  /// Ends the current turn of [sessionId], which the user stopped, with one
  /// stopped row. A turn that already showed a halt notice keeps that notice
  /// as its one outcome.
  List<BridgeSseEvent> mapUserStop({required String sessionId}) => _haltNoticeEvents(
    sessionId: sessionId,
    notice: const AcpHaltNotice(errorName: stoppedErrorName, kind: PluginErrorKind.stopped),
    message: "Stopped",
    time: null,
  );

  /// Records the user's [reply] to a permission request of [sessionId] for the
  /// step [toolCallId].
  void recordPermissionReply({
    required String sessionId,
    required String? toolCallId,
    required PluginPermissionReply reply,
  }) {
    switch (reply) {
      case PluginPermissionReply.reject:
        final refused = _permissionRefused[sessionId] ??= {};
        if (toolCallId != null) refused.add(toolCallId);
      case PluginPermissionReply.once || PluginPermissionReply.always:
        _permissionRefused.remove(sessionId);
    }
  }

  /// A step other than a refused one means the agent went on. A refused step
  /// can itself first appear with its closing update, so only a step outside
  /// the turn's refused set clears the refusal.
  void _recordNewStep({required String sessionId, required String toolCallId}) {
    final refused = _permissionRefused[sessionId];
    if (refused != null && !refused.contains(toolCallId)) _permissionRefused.remove(sessionId);
  }

  /// Ends the current turn of [sessionId] with one row saying the user did not
  /// allow a step, when that refusal was the last thing that happened in it.
  /// Empty when the agent went on after it.
  List<BridgeSseEvent> mapPermissionRefusal({required String sessionId}) {
    if (!_permissionRefused.containsKey(sessionId)) return const [];
    _permissionRefused.remove(sessionId);
    return _haltNoticeEvents(
      sessionId: sessionId,
      notice: const AcpHaltNotice(errorName: "acp_permission_refused", kind: PluginErrorKind.permissionRefused),
      message: "Stopped because the user did not allow a step",
      time: null,
    );
  }

  /// Maps a rejected `session/prompt` into a durable inline error. A session
  /// error event carries no diagnostic text, so emitting only that event would
  /// make an accepted prompt appear to finish silently.
  BridgeSseMessageUpdated mapPromptError({
    required String sessionId,
    required String message,
  }) => promptErrorEvent(sessionId: sessionId, errorName: "ACP prompt failed", message: message);

  /// The inline error [mapPromptError] emits, for an override that names a
  /// failure its backend reports in its own words.
  BridgeSseMessageUpdated promptErrorEvent({
    required String sessionId,
    required String errorName,
    required String message,
  }) => BridgeSseMessageUpdated(
    info: PluginMessage.error(
      id: "${_fallbackTurnMessageId(sessionId)}-error",
      sessionID: sessionId,
      agent: pluginId,
      modelID: modelForSession(sessionId: sessionId),
      providerID: providerForSession(sessionId: sessionId),
      variant: variantForSession(sessionId: sessionId),
      kind: PluginErrorKind.failure,
      errorName: errorName,
      errorMessage: message,
      time: null,
    ),
  );

  /// Emits complete snapshots for text and reasoning parts streamed during the
  /// current turn. The caller owns the turn boundary and must call this before
  /// the next turn starts.
  List<BridgeSseEvent> finalizeTurn({required String sessionId}) {
    // A later turn that no prompt begins, such as a Grok wake-up turn, must not
    // reuse this turn's id-less assistant message and overwrite its text.
    _closeCurrentIdlessAssistantContent(sessionId: sessionId);
    final accumulators = _textPartAccumulators.remove(sessionId);
    if (accumulators == null) return const [];

    return [
      for (final accumulator in accumulators.values)
        if (accumulator.type != PluginMessagePartType.reasoning || accumulator.isStreaming)
          BridgeSseMessagePartUpdated(
            part: _textPart(
              partId: accumulator.partId,
              messageId: accumulator.messageId,
              sessionId: sessionId,
              type: accumulator.type,
              text: accumulator.text.toString(),
            ),
          ),
    ];
  }

  /// Ends the current id-less assistant message at a user message published
  /// inside a running turn (a steered follow-up), so the turn's later chunks
  /// open a new message below it instead of appending to the one above.
  List<BridgeSseEvent> closeAssistantMessageAtUserBoundary({required String sessionId}) {
    final events = _finalizeCurrentIdlessAssistantText(sessionId: sessionId);
    _closeCurrentIdlessAssistantContent(sessionId: sessionId);
    return events;
  }

  int _turn(String sessionId) => _turnSeq[sessionId] ?? 1;

  String _fallbackTurnMessageId(String sessionId) => _turnMessageIds[sessionId] ?? "$sessionId-t${_turn(sessionId)}";

  static String initialUserMessageId(String sessionId) => "$sessionId-initial-user";

  /// Deterministic identity for a standalone tool envelope.
  ///
  /// ACP v1 defines `ToolCallId` as unique within its session:
  /// https://agentclientprotocol.com/protocol/v1/tool-calls. Per-turn live
  /// state cleanup bounds memory; it does not narrow that protocol identity.
  /// Live mapping and replay both own the typed opaque [toolCallId] here, so
  /// they can agree without parsing identities after persistence.
  static String toolMessageId({required String sessionId, required String toolCallId}) => "$sessionId-tool-$toolCallId";

  /// Deterministic identity for the sole tool part in [messageId].
  static String toolPartId({required String messageId}) => "$messageId-call";

  /// Maps the user-authored portion of a creation prompt with an identity that
  /// the same-process history replay can reuse. Matching message and part ids
  /// let the client upsert either arrival order instead of rendering both.
  List<BridgeSseEvent> mapInitialPrompt({
    required String sessionId,
    required List<PluginPromptPart> parts,
    required int createdAtMs,
  }) => _mapUserPrompt(
    sessionId: sessionId,
    messageId: initialUserMessageId(sessionId),
    promptId: null,
    parts: parts,
    time: localUserMessageTime(createdAtMs: createdAtMs),
  );

  /// Derives the durable user-message identity from the accepted prompt id.
  static String sentUserMessageId({required String promptId}) => "$promptId-user";

  /// Maps an accepted outbound prompt to its canonical live user message.
  List<BridgeSseEvent> mapSentPrompt({
    required String sessionId,
    required String messageId,
    required String promptId,
    required List<PluginPromptPart> parts,
    required int createdAtMs,
  }) => _mapUserPrompt(
    sessionId: sessionId,
    messageId: messageId,
    promptId: promptId,
    parts: parts,
    time: localUserMessageTime(createdAtMs: createdAtMs),
  );

  List<BridgeSseEvent> _mapUserPrompt({
    required String sessionId,
    required String messageId,
    required String? promptId,
    required List<PluginPromptPart> parts,
    required PluginMessageTime? time,
  }) {
    final content = <Map<String, dynamic>>[
      for (final part in parts)
        switch (part) {
          PluginPromptPartText(:final text) => {"type": "text", "text": text},
          PluginPromptPartFileData(:final mime, :final base64) => {
            "type": "image",
            "mimeType": mime,
            "data": base64,
          },
          PluginPromptPartFileUrl() => const {},
        },
    ];
    final tracker = AcpContentTracker();
    final mutations = tracker.append(
      blocks: _contentMapper.mapScoped(
        content: content.where((block) => block.isNotEmpty).toList(growable: false),
        scope: tracker.mappingScope,
      ),
    );
    if (mutations.isEmpty) return const [];
    return [
      BridgeSseMessageUpdated(
        info: _messageFor(
          role: _ChunkRole.user,
          messageId: messageId,
          sessionId: sessionId,
          promptId: promptId,
          time: time,
        ),
      ),
      for (final mutation in mutations)
        BridgeSseMessagePartUpdated(
          part: switch (mutation) {
            AcpTextDeltaMutation(:final partIdSuffix, :final delta) => _textPart(
              partId: "$messageId-$partIdSuffix",
              messageId: messageId,
              sessionId: sessionId,
              type: PluginMessagePartType.text,
              text: delta,
            ),
            AcpImageMutation(:final partIdSuffix, :final attachment) => PluginMessagePart.file(
              id: "$messageId-$partIdSuffix",
              sessionID: sessionId,
              messageID: messageId,
              attachment: attachment,
            ),
          },
        ),
    ];
  }

  /// Maps a newly created ACP session before any prompt-derived events. The
  /// bridge uses this root event to hold those events until its durable
  /// backend-to-client session binding has committed.
  BridgeSseSessionCreated mapCreatedSession({required PluginSession session}) {
    final time = session.time;
    return BridgeSseSessionCreated(
      info: shared.Session(
        approvalOverride: null,
        autoContinuation: null,
        branchName: null,
        id: session.id,
        pluginId: pluginId,
        projectID: session.projectID,
        directory: session.directory,
        parentID: session.parentID,
        title: session.title,
        time: time == null
            ? null
            : shared.SessionTime(
                created: time.created,
                updated: time.updated,
                archived: time.archived,
              ),
        promptDefaults: null,
        lastUserActivityAt: null,
        pinOrder: null,
        scheduledTask: null,
        interruption: null,
        forkedFrom: null,
        accountId: null,
      ).toJson(),
    );
  }

  /// Maps a single notification to zero or more bridge events.
  List<BridgeSseEvent> map(AcpNotification notification) {
    if (notification.method != AcpMethods.sessionUpdate) {
      return mapExtension(notification);
    }
    final params = normalizeSessionUpdate(params: notification.params);
    final sessionId = params["sessionId"];
    final update = _asMap(params["update"]);
    if (sessionId is! String || sessionId.isEmpty || update == null) {
      return const [];
    }

    final messageTime = messageTimeForNotification(notification: notification);
    switch (update["sessionUpdate"]) {
      case "agent_message_chunk":
        _permissionRefused.remove(sessionId);
        return _afterReasoning(
          sessionId: sessionId,
          events: _assistantContentChunk(sessionId: sessionId, update: update, time: messageTime),
        );
      case "agent_thought_chunk":
        _permissionRefused.remove(sessionId);
        return _textChunk(
          sessionId: sessionId,
          update: update,
          role: _ChunkRole.assistant,
          partSuffix: "reasoning",
          partType: PluginMessagePartType.reasoning,
          time: messageTime,
        );
      case "user_message_chunk":
        // When lifecycle omitted the launch prompt, a child session's first
        // user message supplies it. Trackers whose start already carried the
        // prompt ignore this echo and every later direct child prompt.
        if (childSessions.isChild(sessionId: sessionId)) {
          return _childPromptChunk(childSessionId: sessionId, update: update);
        }
        // This plugin emits the accepted prompt itself. A live user chunk is
        // the agent echoing that same prompt and would render it twice. Replay
        // is reconstructed separately by AcpReplayCollector.
        return const [];
      case "tool_call":
        return _afterReasoning(
          sessionId: sessionId,
          events: _toolCall(sessionId: sessionId, update: update, time: messageTime),
        );
      case "tool_call_update":
        return _afterReasoning(
          sessionId: sessionId,
          events: _toolCallUpdate(sessionId: sessionId, update: update, time: messageTime),
        );
      case "plan":
        return [BridgeSseTodoUpdated(sessionID: sessionId)];
      case "available_commands_update":
        // The advertised commands themselves are tracked by AcpCommandTracker
        // and served via getCommands. The options-change event retains the
        // originating session, which is what resolves the catalog to refresh.
        return [BridgeSseSessionOptionsChanged(sessionID: sessionId)];
      case "session_info_update":
        // The notification may carry `updatedAt` (ISO 8601 or epoch) — keep
        // the snapshot's recency fresh even when no title change is emitted.
        final eventUpdatedMs = _timestampMs(update["updatedAt"]);
        if (eventUpdatedMs != null) {
          setSessionSnapshot(
            sessionId: sessionId,
            title: null,
            createdMs: null,
            updatedMs: eventUpdatedMs,
          );
        }
        // The agent's auto-generated title for the thread. An explicit null or
        // empty title clears it; absent leaves the cached title unchanged.
        if (update.containsKey("title")) {
          final rawTitle = update["title"];
          _sessionSnapshots.putIfAbsent(sessionId, _SessionSnapshot.new).title =
              rawTitle is String && rawTitle.isNotEmpty ? rawTitle : null;
        }
        // Session lists must receive timestamp-only metadata updates to retain
        // their activity ordering. With neither a title nor timestamp, this
        // update carries nothing the client can render.
        if (!update.containsKey("title") && eventUpdatedMs == null) return const [];
        return [
          BridgeSseSessionUpdated(
            info: _sessionUpdate(sessionId).toJson(),
            titleChanged: update.containsKey("title"),
          ),
        ];
    }

    return mapHarnessSessionUpdate(sessionId: sessionId, update: update);
  }

  /// Hook for `session/update` kinds the base does not handle, such as a
  /// harness's own lifecycle kinds. [update] is already normalized. The base
  /// drops them: current_mode_update (the mode is surfaced as the session
  /// "variant", driven by the plugin, not a message event), and any future
  /// standard variants the mobile UI has no renderer for.
  List<BridgeSseEvent> mapHarnessSessionUpdate({
    required String sessionId,
    required Map<String, dynamic> update,
  }) => const [];

  List<BridgeSseEvent> _afterReasoning({
    required String sessionId,
    required List<BridgeSseEvent> events,
  }) {
    if (events.isEmpty) return events;
    return [
      ..._finalizeActiveTextParts(
        sessionId: sessionId,
        partType: PluginMessagePartType.reasoning,
        messageId: null,
      ),
      ...events,
    ];
  }

  List<BridgeSseEvent> _finalizeActiveTextParts({
    required String sessionId,
    required PluginMessagePartType partType,
    required String? messageId,
  }) {
    final accumulators = _textPartAccumulators[sessionId];
    if (accumulators == null) return const [];

    final events = <BridgeSseEvent>[];
    for (final accumulator in accumulators.values) {
      if (accumulator.type != partType ||
          !accumulator.isStreaming ||
          (messageId != null && accumulator.messageId != messageId)) {
        continue;
      }
      accumulator.isStreaming = false;
      events.add(
        BridgeSseMessagePartUpdated(
          part: _textPart(
            partId: accumulator.partId,
            messageId: accumulator.messageId,
            sessionId: sessionId,
            type: accumulator.type,
            text: accumulator.text.toString(),
          ),
        ),
      );
    }
    return events;
  }

  List<BridgeSseEvent> _finalizeCurrentIdlessAssistantText({required String sessionId}) {
    if (!_openIdlessAssistant.contains(sessionId)) return const [];
    return _finalizeActiveTextParts(
      sessionId: sessionId,
      partType: PluginMessagePartType.text,
      messageId: _currentIdlessAssistantMessageId(sessionId),
    );
  }

  /// Whether [notification] must remain behind an accepted prompt whose frame
  /// is still being written. Standard updates always do; a harness lifecycle
  /// extension that can synchronously follow prompt receipt overrides this.
  bool shouldBufferDuringPromptWrite({required AcpNotification notification}) =>
      notification.method == AcpMethods.sessionUpdate;

  /// Hook for non-`session/update` notifications (harness extensions such as
  /// Cursor's `cursor/update_todos`). Base implementation drops them.
  List<BridgeSseEvent> mapExtension(AcpNotification notification) => const [];

  /// Hook: whether a `tool_call` [update] is the harness's sub-agent spawn.
  /// A spawn call renders no tool card — its child's lifecycle notification
  /// opens the one tile — and its later `tool_call_update`s are dropped. Base
  /// backends spawn nothing this way; a harness mapper that recognizes its
  /// spawn tool overrides this.
  bool isSubagentSpawnToolCall({required Map<String, dynamic> update}) => false;

  /// Feeds a harness-reported sub-agent start under [sessionId] (the parent as
  /// the harness names it) to [childSessions]. The child's directory is the
  /// root's project.
  List<BridgeSseEvent> mapChildSpawned({required String sessionId, required AcpChildSpawn spawn}) {
    // Same boundary rule as [map]: an id-less session event is undeliverable.
    if (sessionId.isEmpty || spawn.childSessionId.isEmpty) return const [];
    final directory = projectForSession(sessionId: childSessions.rootOf(sessionId: sessionId));
    final result = childSessions.spawn(
      sessionId: sessionId,
      spawn: spawn,
      directory: directory,
    );
    if (result == null) return const [];
    setSessionProject(sessionId: spawn.childSessionId, directory: directory);
    return _childTileEvents(result);
  }

  /// Records the model a harness reports for a spawned child, so the child's
  /// streamed messages are stamped with it instead of the process default.
  /// The provider is the root's: a child never switches providers.
  void setChildModel({required String childSessionId, required String? modelId}) =>
      _configurationTracker.setSessionOverride(
        sessionId: childSessionId,
        modelId: modelId,
        providerId: providerForSession(sessionId: childSessions.rootOf(sessionId: childSessionId)),
      );

  List<BridgeSseEvent> _childPromptChunk({required String childSessionId, required Map<String, dynamic> update}) {
    final text = _contentMapper.text(content: update["content"]);
    if (text == null || text.isEmpty) return const [];
    final result = childSessions.appendPrompt(childSessionId: childSessionId, delta: text);
    return result == null ? const [] : _childTileEvents(result);
  }

  /// A tile's first render needs the assistant envelope it hangs from.
  List<BridgeSseEvent> _childTileEvents(AcpChildTileResult result) => [
    if (result.opensMessage) _toolEnvelope(sessionId: result.renderSessionId, messageId: result.messageId, time: null),
    ...result.events,
  ];

  /// Feeds a harness-reported sub-agent finish to [childSessions]. A child
  /// stream never runs a prompt turn, so its streamed text and reasoning are
  /// finalized here, before the tile settles.
  List<BridgeSseEvent> mapChildFinished({
    required String childSessionId,
    required PluginToolStatus status,
    required String? output,
    required String? error,
  }) => [
    ...finalizeTurn(sessionId: childSessionId),
    ...childSessions.finish(childSessionId: childSessionId, status: status, output: output, error: error),
  ];

  /// Finalizes a child while atomically replacing it with an opaque hold for a
  /// backend-driven root settlement turn that has no ACP prompt accounting.
  List<BridgeSseEvent> mapChildFinishedAndHoldRoot({
    required String childSessionId,
    required String holdId,
    required PluginToolStatus status,
    required String? output,
    required String? error,
  }) => [
    ...finalizeTurn(sessionId: childSessionId),
    ...childSessions.finishAndHoldRoot(
      childSessionId: childSessionId,
      holdId: holdId,
      status: status,
      output: output,
      error: error,
    ),
  ];

  /// Hook: classify an assistant message's [text] as a backend halt notice
  /// (see [AcpHaltNotice]) — the agent ended the turn without doing the
  /// requested work and told the user to change something. Returns the notice
  /// to surface as an error message, or null for ordinary assistant prose.
  ///
  /// Invoked with two text shapes: live, [text] is a single `agent_message_chunk`
  /// (which equals the whole message only because the notice is emitted as one
  /// atomic chunk); on history replay, [text] is the fully-accumulated message
  /// text. An override that must gate on the complete message (e.g. a backend
  /// that splits its notice across chunks) has to account for the live per-chunk
  /// shape.
  ///
  /// The returned notice classifies the text but cannot replace it; live and
  /// replay mapping retain [text] verbatim. Base backends never halt this way;
  /// harness subclasses that emit recognizable gate text (e.g. Cursor) override
  /// this. The history-replay collector also consults it so a reloaded session
  /// renders the notice the same way it did live.
  AcpHaltNotice? classifyHaltNotice({required String text}) => null;

  List<BridgeSseEvent> _assistantContentChunk({
    required String sessionId,
    required Map<String, dynamic> update,
    required PluginMessageTime? time,
  }) {
    final identity = _chunkIdentity(
      sessionId: sessionId,
      update: update,
      role: _ChunkRole.assistant,
    );
    final tracker = (_contentTrackers[sessionId] ??= {}).putIfAbsent(
      identity.messageId,
      AcpContentTracker.new,
    );
    final blocks = _contentMapper.mapScoped(
      content: update["content"],
      scope: tracker.mappingScope,
    );
    return _appendAssistantBlocks(
      sessionId: sessionId,
      identity: identity,
      tracker: tracker,
      blocks: blocks,
      time: time,
    );
  }

  /// Appends assistant image blocks normalized locally on the bridge (a harness
  /// extension that surfaces images outside standard ACP chunks) into the same
  /// ordered message state used by `agent_message_chunk`. The image-typed
  /// parameter also guarantees structurally that this path can never trip the
  /// text-only halt-notice classification in [_appendAssistantBlocks].
  List<BridgeSseEvent> appendAssistantImageBlocks({
    required String sessionId,
    required String? messageId,
    required Iterable<AcpMappedImageContentBlock> blocks,
  }) {
    final identity = _chunkIdentity(
      sessionId: sessionId,
      update: messageId == null ? const <String, dynamic>{} : <String, dynamic>{"messageId": messageId},
      role: _ChunkRole.assistant,
    );
    final tracker = (_contentTrackers[sessionId] ??= {}).putIfAbsent(
      identity.messageId,
      AcpContentTracker.new,
    );
    return _afterReasoning(
      sessionId: sessionId,
      events: _appendAssistantBlocks(
        sessionId: sessionId,
        identity: identity,
        tracker: tracker,
        blocks: blocks,
        time: null,
      ),
    );
  }

  List<BridgeSseEvent> _appendAssistantBlocks({
    required String sessionId,
    required ({String messageId, bool hasAcpMessageId}) identity,
    required AcpContentTracker tracker,
    required Iterable<AcpMappedContentBlock> blocks,
    required PluginMessageTime? time,
  }) {
    if (blocks.isEmpty) return const [];
    final hasTrackableContent = blocks.any(
      (block) => block is AcpMappedImageContentBlock || (block is AcpMappedTextContentBlock && block.text.isNotEmpty),
    );
    if (identity.hasAcpMessageId && hasTrackableContent) {
      _closeCurrentIdlessAssistantContent(sessionId: sessionId);
    }

    if (!identity.hasAcpMessageId &&
        tracker.snapshot.composition != AcpContentComposition.mixed &&
        blocks.every((block) => block is AcpMappedTextContentBlock)) {
      final text = blocks.whereType<AcpMappedTextContentBlock>().map((block) => block.text).join();
      if (text.isNotEmpty) {
        final halt = classifyHaltNotice(text: text);
        if (halt != null) return _haltNoticeEvents(sessionId: sessionId, notice: halt, message: text, time: time);
      }
    }

    final mutations = tracker.append(blocks: blocks);
    if (mutations.isEmpty) return const [];
    final events = <BridgeSseEvent>[];
    final started = _startedParts.putIfAbsent(sessionId, () => <String>{});
    if (started.add(identity.messageId)) {
      events.add(
        BridgeSseMessageUpdated(
          info: _messageFor(
            role: _ChunkRole.assistant,
            messageId: identity.messageId,
            sessionId: sessionId,
            promptId: null,
            time: time,
          ),
        ),
      );
    }
    for (final mutation in mutations) {
      final partId = "${identity.messageId}-${mutation.partIdSuffix}";
      switch (mutation) {
        case AcpTextDeltaMutation(:final delta):
          _recordTextDelta(
            sessionId: sessionId,
            messageId: identity.messageId,
            partId: partId,
            type: PluginMessagePartType.text,
            delta: delta,
          );
          if (started.add(partId)) {
            events.add(
              BridgeSseMessagePartUpdated(
                part: _textPart(
                  partId: partId,
                  messageId: identity.messageId,
                  sessionId: sessionId,
                  type: PluginMessagePartType.text,
                  text: "",
                ),
              ),
            );
          }
          events.add(
            BridgeSseMessagePartDelta(
              sessionID: sessionId,
              messageID: identity.messageId,
              partID: partId,
              field: "text",
              delta: delta,
            ),
          );
        case AcpImageMutation(:final attachment):
          started.add(partId);
          events.add(
            BridgeSseMessagePartUpdated(
              part: PluginMessagePart.file(
                id: partId,
                sessionID: sessionId,
                messageID: identity.messageId,
                attachment: attachment,
              ),
            ),
          );
      }
    }
    if (!identity.hasAcpMessageId) _openIdlessAssistant.add(sessionId);
    return events;
  }

  List<BridgeSseEvent> _textChunk({
    required String sessionId,
    required Map<String, dynamic> update,
    required _ChunkRole role,
    required String partSuffix,
    required PluginMessagePartType partType,
    required PluginMessageTime? time,
  }) {
    final text = _contentMapper.text(content: update["content"]);
    if (text == null || text.isEmpty) return const [];

    // A backend may end a turn without doing the requested work and instead
    // emit a terminal "halt" notice as an ordinary assistant message (Cursor's
    // account/plan gates: "Check your settings to continue"). Only a message
    // chunk can be such a notice, never a reasoning chunk. A recognized notice
    // is surfaced as an explicit error message so the user sees the turn did not
    // run, rather than a quiet line of assistant text. Cursor emits the notice
    // as one atomic chunk; a hypothetically split notice falls through to plain
    // text (no regression).
    if (partType == PluginMessagePartType.text) {
      final halt = classifyHaltNotice(text: text);
      if (halt != null) return _haltNoticeEvents(sessionId: sessionId, notice: halt, message: text, time: time);
    }

    // ACP v1: chunks of one message share a `messageId`; a change starts a new
    // message. Group by it when present, so an agent emitting several same-role
    // messages in one turn doesn't collapse them into one sesori message. The
    // role stays in the id so a pathological cross-role id reuse can't merge a
    // user chunk into an assistant envelope. Absent (Cursor today) → the
    // synthesized per-turn id.
    final identity = _chunkIdentity(sessionId: sessionId, update: update, role: role);
    final messageId = identity.messageId;
    final partId = "$messageId-$partSuffix";

    final events = <BridgeSseEvent>[];
    final started = _startedParts.putIfAbsent(sessionId, () => <String>{});
    if (started.add(partId)) {
      if (started.add(messageId)) {
        events.add(
          BridgeSseMessageUpdated(
            info: _messageFor(role: role, messageId: messageId, sessionId: sessionId, promptId: null, time: time),
          ),
        );
      }
      events.add(
        BridgeSseMessagePartUpdated(
          part: _textPart(
            partId: partId,
            messageId: messageId,
            sessionId: sessionId,
            type: partType,
            text: "",
          ),
        ),
      );
    }
    events.add(
      BridgeSseMessagePartDelta(
        sessionID: sessionId,
        messageID: messageId,
        partID: partId,
        field: "text",
        delta: text,
      ),
    );
    _recordTextDelta(
      sessionId: sessionId,
      messageId: messageId,
      partId: partId,
      type: partType,
      delta: text,
    );
    if (role == _ChunkRole.assistant && !identity.hasAcpMessageId) {
      _openIdlessAssistant.add(sessionId);
    }
    return events;
  }

  void _recordTextDelta({
    required String sessionId,
    required String messageId,
    required String partId,
    required PluginMessagePartType type,
    required String delta,
  }) {
    final accumulator = (_textPartAccumulators[sessionId] ??= {}).putIfAbsent(
      partId,
      () => _TextPartAccumulator(
        partId: partId,
        messageId: messageId,
        type: type,
      ),
    );
    accumulator.text.write(delta);
    accumulator.isStreaming = true;
  }

  ({String messageId, bool hasAcpMessageId}) _chunkIdentity({
    required String sessionId,
    required Map<String, dynamic> update,
    required _ChunkRole role,
  }) {
    final acpMessageId = update["messageId"];
    final hasAcpMessageId = acpMessageId is String && acpMessageId.isNotEmpty;
    final fallbackSuffix = role == _ChunkRole.assistant ? "-a${_idlessAssistantSeq[sessionId] ?? 0}" : "";
    return (
      messageId: hasAcpMessageId
          ? "$sessionId-m$acpMessageId-${role.name}"
          : "${_fallbackTurnMessageId(sessionId)}-${role.name}$fallbackSuffix",
      hasAcpMessageId: hasAcpMessageId,
    );
  }

  String _haltNoticeId({required String sessionId}) => "${_fallbackTurnMessageId(sessionId)}-halt";

  /// Emits a backend halt [notice] (see [classifyHaltNotice]) as a single
  /// error message so the client renders it with its explicit error card
  /// instead of quiet assistant prose. The notice text rides in the error
  /// message itself, so no separate part is needed. Deduped per turn: a
  /// repeated identical chunk must not stack duplicate error cards.
  List<BridgeSseEvent> _haltNoticeEvents({
    required String sessionId,
    required AcpHaltNotice notice,
    required String message,
    required PluginMessageTime? time,
  }) {
    final messageId = _haltNoticeId(sessionId: sessionId);
    final started = _startedParts.putIfAbsent(sessionId, () => <String>{});
    if (!started.add(messageId)) return const [];
    // Any id-less assistant envelope opened earlier this turn is abandoned: the
    // halt notice is the turn's outcome and stands alone. Closing it bumps the
    // fallback sequence, so a later reordered id-less chunk recomputes a fresh
    // message id and opens a new envelope rather than appending a delta to the
    // abandoned one. (The dedupe return above runs first, so a repeated halt
    // chunk can't double-bump the sequence.)
    _closeCurrentIdlessAssistantContent(sessionId: sessionId);
    return [
      BridgeSseMessageUpdated(
        info: PluginMessage.error(
          id: messageId,
          sessionID: sessionId,
          agent: pluginId,
          modelID: modelForSession(sessionId: sessionId),
          providerID: providerForSession(sessionId: sessionId),
          variant: variantForSession(sessionId: sessionId),
          kind: notice.kind,
          errorName: notice.errorName,
          errorMessage: message,
          time: time,
        ),
      ),
    ];
  }

  List<BridgeSseEvent> _toolCall({
    required String sessionId,
    required Map<String, dynamic> update,
    required PluginMessageTime? time,
  }) {
    final toolCallId = update["toolCallId"];
    if (toolCallId is! String || toolCallId.isEmpty) return const [];
    if (_spawnToolCalls[sessionId]?.containsKey(toolCallId) ?? false) {
      _recordSpawnToolCall(sessionId: sessionId, toolCallId: toolCallId, update: update);
      return const [];
    }
    final prior = _liveTools[sessionId]?[toolCallId];
    final boundaryEvents = prior == null
        ? _finalizeCurrentIdlessAssistantText(sessionId: sessionId)
        : const <BridgeSseEvent>[];
    if (prior == null) {
      _recordNewStep(sessionId: sessionId, toolCallId: toolCallId);
      _closeCurrentIdlessAssistantContent(sessionId: sessionId);
    }
    if (isSubagentSpawnToolCall(update: update)) {
      // A partial update that arrived first (no `_meta` to classify) may have
      // opened a provisional tool state; the full call retires it so later
      // updates are suppressed. The card it already rendered is accepted
      // residue of the reorder.
      _liveTools[sessionId]?.remove(toolCallId);
      return _suppressSpawnToolCall(
        sessionId: sessionId,
        toolCallId: toolCallId,
        update: update,
        boundaryEvents: boundaryEvents,
      );
    }
    final messageId = toolMessageId(sessionId: sessionId, toolCallId: toolCallId);
    final contentMutation = _contentMapper.toolContent(update: update);
    final contentTracker = prior?.contentTracker ?? AcpToolContentTracker();
    contentTracker.applyInitial(mutation: contentMutation);
    final kind = update["kind"];
    final hasKind = kind is String && kind.isNotEmpty;
    final mappedStatus = _contentMapper.toolStatus(status: update["status"]);
    final useCallTool = prior == null || (!prior.hasExplicitKind && (hasKind || prior.tool == "tool"));
    final messageTime = _earliestMessageTime(prior: prior?.time, next: time);
    final state = _LiveTool(
      // Fail-soft like the tool name and `_toolCallUpdate`'s title: a non-string
      // title (schema drift / malformed agent data) renders as null rather than
      // throwing and aborting the notification.
      tool: useCallTool ? _toolName(update: update) : prior.tool,
      title:
          prior?.title ??
          switch (update["title"]) {
            final String title => title,
            _ => null,
          },
      shellCommand: prior?.shellCommand ?? shellCommandForToolUpdate(update: update),
      sesoriTool: prior?.sesoriTool ?? sesoriToolForToolUpdate(update: update),
      status: switch (prior) {
        _LiveTool(hasExplicitStatus: true, :final status) => status,
        _ => mappedStatus ?? PluginToolStatus.pending,
      },
      contentTracker: contentTracker,
      hasExplicitKind: (prior?.hasExplicitKind ?? false) || hasKind,
      hasExplicitStatus: (prior?.hasExplicitStatus ?? false) || mappedStatus != null,
      time: messageTime,
    );
    (_liveTools[sessionId] ??= {})[toolCallId] = state;
    final events = <BridgeSseEvent>[
      ...boundaryEvents,
      if (prior == null || messageTime != prior.time)
        _toolEnvelope(sessionId: sessionId, messageId: messageId, time: messageTime),
      _toolPartEvent(
        sessionId: sessionId,
        messageId: messageId,
        state: state,
        userRefused: _userRefusedStep(sessionId: sessionId, toolCallId: toolCallId),
      ),
    ];
    return events;
  }

  /// Suppresses a spawn call's card while keeping the boundary an ordinary
  /// card would draw: reasoning streamed before the spawn is finalized, or it
  /// would stay live until the turn that may outlast the child ends.
  List<BridgeSseEvent> _suppressSpawnToolCall({
    required String sessionId,
    required String toolCallId,
    required Map<String, dynamic> update,
    required List<BridgeSseEvent> boundaryEvents,
  }) {
    _recordSpawnToolCall(sessionId: sessionId, toolCallId: toolCallId, update: update);
    return [
      ..._finalizeActiveTextParts(
        sessionId: sessionId,
        partType: PluginMessagePartType.reasoning,
        messageId: null,
      ),
      ...boundaryEvents,
    ];
  }

  List<BridgeSseEvent> _toolCallUpdate({
    required String sessionId,
    required Map<String, dynamic> update,
    required PluginMessageTime? time,
  }) {
    final toolCallId = update["toolCallId"];
    if (toolCallId is! String || toolCallId.isEmpty) return const [];
    if (_spawnToolCalls[sessionId]?.containsKey(toolCallId) ?? false) {
      _recordSpawnToolCall(sessionId: sessionId, toolCallId: toolCallId, update: update);
      return const [];
    }
    final prior = _liveTools[sessionId]?[toolCallId];
    if (prior == null) _recordNewStep(sessionId: sessionId, toolCallId: toolCallId);
    // A reordered spawn update (see the reorder note below) must not open a
    // tool card its `tool_call` would have suppressed.
    if (prior == null && isSubagentSpawnToolCall(update: update)) {
      final boundaryEvents = _finalizeCurrentIdlessAssistantText(sessionId: sessionId);
      _closeCurrentIdlessAssistantContent(sessionId: sessionId);
      return _suppressSpawnToolCall(
        sessionId: sessionId,
        toolCallId: toolCallId,
        update: update,
        boundaryEvents: boundaryEvents,
      );
    }
    final messageId = toolMessageId(sessionId: sessionId, toolCallId: toolCallId);
    // A `tool_call_update` is a PARTIAL update: an agent may send only the
    // changed fields (e.g. `{status: completed}`). Merge onto the tool's prior
    // state so omitted name/title/content/status fields aren't reset to defaults,
    // which would blank an existing tool card. Mirrors the replay collector,
    // which already merges — keeping live and history renderings consistent.
    final boundaryEvents = prior == null
        ? _finalizeCurrentIdlessAssistantText(sessionId: sessionId)
        : const <BridgeSseEvent>[];
    if (prior == null) {
      _closeCurrentIdlessAssistantContent(sessionId: sessionId);
    }
    // Only re-resolve the tool identifier when `kind` is explicitly present; a
    // title-only update must NOT overwrite the canonical id (e.g. "edit") with
    // the title text (`title` lives separately in PluginToolState.title). This
    // matches the replay collector, which preserves the original tool name.
    final kind = update["kind"];
    final hasKind = kind is String && kind.isNotEmpty;
    final contentMutation = _contentMapper.toolContent(update: update);
    final contentTracker = prior?.contentTracker ?? AcpToolContentTracker();
    contentTracker.apply(mutation: contentMutation);
    final mappedStatus = _contentMapper.toolStatus(status: update["status"]);
    final messageTime = _earliestMessageTime(prior: prior?.time, next: time);
    final state = _LiveTool(
      tool: hasKind ? _toolName(update: update) : (prior?.tool ?? _toolName(update: update)),
      title: switch (update["title"]) {
        final String title => title,
        _ => prior?.title,
      },
      shellCommand: shellCommandForToolUpdate(update: update) ?? prior?.shellCommand,
      sesoriTool: sesoriToolForToolUpdate(update: update) ?? prior?.sesoriTool,
      // A finished call stays finished: Grok reports a shell it moved to the
      // background `completed`, then streams its output `in_progress` with no
      // later final status.
      status: switch (prior?.status) {
        final finished? when finished.isTerminal => finished,
        final previous => mappedStatus ?? previous ?? PluginToolStatus.pending,
      },
      contentTracker: contentTracker,
      hasExplicitKind: (prior?.hasExplicitKind ?? false) || hasKind,
      hasExplicitStatus: (prior?.hasExplicitStatus ?? false) || mappedStatus != null,
      time: messageTime,
    );
    final events = <BridgeSseEvent>[
      ...boundaryEvents,
      // ACP events can be reordered (reconnect / resume / replay), so a
      // `tool_call_update` may arrive before its `tool_call`. When it is
      // first-seen, synthesize the message envelope — like `_textChunk` does —
      // so the client can render the part instead of receiving an orphan it
      // drops.
      if (prior == null || messageTime != prior.time)
        _toolEnvelope(sessionId: sessionId, messageId: messageId, time: messageTime),
      _toolPartEvent(
        sessionId: sessionId,
        messageId: messageId,
        state: state,
        userRefused: _userRefusedStep(sessionId: sessionId, toolCallId: toolCallId),
      ),
    ];
    // Retained (not pruned on terminal) so a late reordered update still merges
    // onto the terminal state; bounded by the [beginTurn] / [forgetSession]
    // clears.
    (_liveTools[sessionId] ??= {})[toolCallId] = state;
    return events;
  }

  void _closeIdlessAssistantEnvelope(String sessionId) {
    if (!_openIdlessAssistant.remove(sessionId)) return;
    _idlessAssistantSeq[sessionId] = (_idlessAssistantSeq[sessionId] ?? 0) + 1;
  }

  void _closeCurrentIdlessAssistantContent({required String sessionId}) {
    final messageId = _currentIdlessAssistantMessageId(sessionId);
    final sessionTrackers = _contentTrackers[sessionId];
    sessionTrackers?.remove(messageId);
    if (sessionTrackers?.isEmpty ?? false) _contentTrackers.remove(sessionId);
    _closeIdlessAssistantEnvelope(sessionId);
  }

  String _currentIdlessAssistantMessageId(String sessionId) =>
      "${_fallbackTurnMessageId(sessionId)}-${_ChunkRole.assistant.name}-a${_idlessAssistantSeq[sessionId] ?? 0}";

  BridgeSseMessageUpdated _toolEnvelope({
    required String sessionId,
    required String messageId,
    required PluginMessageTime? time,
  }) {
    return BridgeSseMessageUpdated(
      info: PluginMessage.assistant(
        id: messageId,
        sessionID: sessionId,
        agent: pluginId,
        modelID: modelForSession(sessionId: sessionId),
        providerID: providerForSession(sessionId: sessionId),
        variant: variantForSession(sessionId: sessionId),
        sender: PluginMessageSender.agent,
        time: time,
      ),
    );
  }

  PluginMessageTime? _earliestMessageTime({required PluginMessageTime? prior, required PluginMessageTime? next}) {
    if (prior == null) return next;
    if (next == null || prior.created <= next.created) return prior;
    return next;
  }

  BridgeSseMessagePartUpdated _toolPartEvent({
    required String sessionId,
    required String messageId,
    required _LiveTool state,
    // True only when the user refused this exact step in Sesori, so its failure
    // says so plainly instead of repeating the harness's own wording.
    bool userRefused = false,
  }) {
    final content = state.contentTracker.snapshot;
    final isError = state.status == PluginToolStatus.error;
    return BridgeSseMessagePartUpdated(
      part: _toolPart(
        partId: toolPartId(messageId: messageId),
        messageId: messageId,
        sessionId: sessionId,
        tool: state.tool,
        state: PluginToolState(
          status: state.status,
          title: _contentMapper.toolTitle(tool: state.tool, title: state.title),
          shellCommand: state.shellCommand,
          // A failed tool's output is its error; in both fields it would show twice.
          output: isError ? null : content.output,
          error: isError ? (userRefused ? permissionRefusedNotRunText : content.output) : null,
          attachments: content.attachments,
        ),
        sesoriTool: state.sesoriTool,
      ),
    );
  }

  /// Whether the user refused this exact step in Sesori (the bridge replied
  /// reject for [toolCallId]), so a failed tool says that rather than the
  /// harness's wording. A refusal whose request named no step is not matched,
  /// so that step keeps the harness's text.
  bool _userRefusedStep({required String sessionId, required String toolCallId}) =>
      _permissionRefused[sessionId]?.contains(toolCallId) ?? false;

  PluginMessage _messageFor({
    required _ChunkRole role,
    required String messageId,
    required String sessionId,
    required String? promptId,
    required PluginMessageTime? time,
  }) {
    return switch (role) {
      _ChunkRole.user => PluginMessage.user(
        id: messageId,
        sessionID: sessionId,
        agent: null,
        time: time,
        promptId: promptId,
        invocation: null,
      ),
      _ChunkRole.assistant => PluginMessage.assistant(
        id: messageId,
        sessionID: sessionId,
        agent: pluginId,
        modelID: modelForSession(sessionId: sessionId),
        providerID: providerForSession(sessionId: sessionId),
        variant: variantForSession(sessionId: sessionId),
        sender: PluginMessageSender.agent,
        time: time,
      ),
    };
  }

  /// The [shared.Session] emitted for a `session_info_update`. The mobile list
  /// handler REPLACES the whole session on `session.updated`, so beyond the id
  /// and new title this must carry the best-known `time` — a null time would
  /// drop the row's sort position to epoch 0 until a full refresh whenever no
  /// stored bridge row exists to enrich from (creation race, never-persisted
  /// historical session). Times come from the plugin-fed snapshot (see
  /// [setSessionSnapshot]); with no snapshot at all, time stays null.
  shared.Session _sessionUpdate(String id) {
    final project = projectForSession(sessionId: id);
    final snapshot = _sessionSnapshots[id];
    final created = snapshot?.createdMs;
    final updated = snapshot?.updatedMs ?? created;
    return shared.Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: null,
      id: id,
      pluginId: pluginId,
      projectID: project,
      directory: project,
      parentID: childSessions.parentOf(sessionId: id),
      title: snapshot?.title,
      // `updated` falls back to `created`, so it is null only when both are.
      time: updated == null
          ? null
          : shared.SessionTime(
              created: created ?? updated,
              updated: updated,
              archived: null,
            ),
      promptDefaults: null,
      lastUserActivityAt: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    );
  }

  /// Lenient timestamp: the spec sends ISO 8601 strings, live agents have
  /// shipped epoch numbers — accept both, anything else is null.
  static int? _timestampMs(Object? raw) {
    if (raw is num) return raw.round();
    if (raw is String) return DateTime.tryParse(raw)?.millisecondsSinceEpoch;
    return null;
  }

  PluginMessagePart _textPart({
    required String partId,
    required String messageId,
    required String sessionId,
    required PluginMessagePartType type,
    required String text,
  }) {
    return switch (type) {
      PluginMessagePartType.text => PluginMessagePart.text(
        id: partId,
        sessionID: sessionId,
        messageID: messageId,
        text: text,
      ),
      PluginMessagePartType.reasoning => PluginMessagePart.reasoning(
        id: partId,
        sessionID: sessionId,
        messageID: messageId,
        text: text,
      ),
      PluginMessagePartType.tool ||
      PluginMessagePartType.subtask ||
      PluginMessagePartType.stepStart ||
      PluginMessagePartType.stepFinish ||
      PluginMessagePartType.file ||
      PluginMessagePartType.snapshot ||
      PluginMessagePartType.patch ||
      PluginMessagePartType.agent ||
      PluginMessagePartType.retry ||
      PluginMessagePartType.compaction ||
      PluginMessagePartType.unknown => throw StateError("ACP text part cannot use $type"),
    };
  }

  PluginMessagePart _toolPart({
    required String partId,
    required String messageId,
    required String sessionId,
    required String tool,
    required PluginToolState state,
    required String? sesoriTool,
  }) {
    return PluginMessagePart.tool(
      id: partId,
      sessionID: sessionId,
      messageID: messageId,
      tool: tool,
      state: state,
      sesoriTool: sesoriTool,
    );
  }

  Map<String, dynamic>? _asMap(Object? value) {
    if (value is Map) return value.cast<String, dynamic>();
    return null;
  }
}

enum _ChunkRole() {
  user,
  assistant,
}

/// Last-known metadata for one session, merged into the `session.updated`
/// payload a `session_info_update` emits.
class _SessionSnapshot() {
  String? title;
  int? createdMs;
  int? updatedMs;
}

class _TextPartAccumulator({
  required final String partId,
  required final String messageId,
  required final PluginMessagePartType type,
}) {
  final StringBuffer text = StringBuffer();
  bool isStreaming = false;
}

/// The last-rendered state of one live tool call, so a partial
/// `tool_call_update` merges onto it instead of replacing it.
class _LiveTool({
  required final String? shellCommand,
  required final String? sesoriTool,
  required final String tool,
  required final String? title,
  required final PluginToolStatus status,
  required final AcpToolContentTracker contentTracker,
  required final bool hasExplicitKind,
  required final bool hasExplicitStatus,
  required final PluginMessageTime? time,
});
