import "dart:io" show HttpStatus;

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show normalizeProjectDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;

import "api/models/codex_correlatable_item_event_dto.dart";
import "api/models/codex_file_change_dto.dart";
import "api/models/codex_image_bearing_item_dto.dart";
import "api/models/codex_rate_limits_dto.dart";
import "api/models/codex_rollout_dto.dart";
import "api/models/codex_turn_dto.dart";
import "api/parsers/codex_image_bearing_item_parser.dart";
import "codex_app_server_client.dart";
import "codex_config_reader.dart";
import "repositories/mappers/codex_image_attachment_mapper.dart";
import "repositories/mappers/codex_quota_reset_mapper.dart";
import "repositories/mappers/codex_rollout_tool_mapper.dart";
import "repositories/mappers/codex_stopped_turn_mapper.dart";
import "repositories/mappers/codex_tool_part_mapper.dart";
import "repositories/mappers/codex_user_content_mapper.dart";
import "repositories/mappers/codex_weekly_allowance_mapper.dart";
import "repositories/models/codex_projected_tool.dart";
import "repositories/models/codex_thread_record.dart";

/// One started app-server of an added account. The computer's own login has none.
typedef _CodexAccountServer = ({String accountId, int number});

/// Translates `codex app-server` `ServerNotification` frames into
/// bridge-neutral [BridgeSseEvent]s.
///
/// The bridge event pipeline requires the `info`/`status` maps on session and
/// message events to be
/// **sesori-schema JSON** — parseable by `Session.fromJson`,
/// `Message.fromJson` and `SessionStatus.fromJson`. Codex's native
/// `thread`/`item`/`status` objects use a different shape, so this mapper
/// builds the typed `sesori_shared` models and serialises them — the same
/// approach the opencode plugin's mapper uses (`model.toJson()`).
///
/// A single codex notification can fan out to several bridge events (an
/// `item/*` notification yields a message envelope plus its content part),
/// so [map] returns a list. An empty list drops the notification — codex
/// has 50+ notification methods and only a subset has a mobile-facing
/// representation today.
class CodexEventMapper({
  required final String pluginId,

  /// The bridge launch CWD — codex's single synthesised project id. Used as
  /// the `projectID` for sessions, and as the `directory` fallback when a
  /// notification does not carry the thread's own cwd.
  required final String projectCwd,
  required final CodexImageAttachmentMapper _imageAttachmentMapper,
  required final CodexImageBearingItemParser _imageBearingItemParser,
  required final CodexRolloutToolMapper _rolloutToolMapper,
  required final CodexUserContentMapper _userContentMapper,
  required final ServerClock _clock,

  /// Global model/provider fallback from `~/.codex/config.toml`. Live
  /// `item`/`turn` notifications do not carry the model, so streaming
  /// assistant messages are stamped with this until the session is re-fetched
  /// from its rollout (the authoritative per-session source).
  required final CodexConfigDefaults config,
}) {
  static const _weeklyAllowanceMapper = CodexWeeklyAllowanceMapper();

  /// Per-thread provider captured from `thread/started.modelProvider`, used to
  /// stamp streaming assistant messages.
  final Map<String, String> _threadProvider = {};

  /// Per-thread model id, fed by the plugin from the authoritative codex source
  /// (`thread/start` / `thread/resume` responses and `turn/start` model
  /// overrides). Live `item`/`turn` notifications do not carry the model, so
  /// without this every streamed assistant message would be stamped with the
  /// global [config] default — making a model switch look like it never took
  /// effect even though codex honoured it. Falls back to [config] when unknown.
  final Map<String, String> _threadModel = {};

  /// Per-thread reasoning effort, fed alongside [_threadModel] and stamped as
  /// the assistant message `variant`, the way history replay reads it from
  /// `turn_context`. Unknown until codex or the user names one.
  final Map<String, String> _threadEffort = {};

  /// Last-known thread times, used to turn activity notifications into a
  /// timestamp-bearing `session.updated` payload. Codex sends the activity
  /// time on the turn, not on a thread/session event.
  final Map<String, int> _threadCreatedAt = {};
  final Map<String, int> _threadUpdatedAt = {};

  /// Live app-server updates carry item lifecycle timestamps separately from
  /// the item itself. Retain them so completion and canonical tool upserts do
  /// not replace a timestamped message envelope with an undated one.
  final Map<({String threadId, String itemId}), PluginMessageTime> _itemTimes = {};

  /// The text streamed so far into each agent message still in flight. Codex
  /// sends an interrupted message no final snapshot and records none in its
  /// rollout, so a Stop snapshots this text for the chat history to keep. It
  /// outlives a transport drop: the app-server keeps the turn running and the
  /// plugin reconnects to it, so the text the user saw before the drop stays.
  /// The reply's time is kept with it, because the drop clears [_itemTimes].
  final Map<({String threadId, String itemId}), ({StringBuffer text, PluginMessageTime? time})> _streamedReplies = {};

  /// The turn of each thread that already shows its own failed row, until its
  /// `turn/completed` arrives.
  final Map<String, String> _turnsWithFailedRow = {};

  /// Per thread, the sentence with which Codex's own approvals reviewer is
  /// ending the running turn. The turn itself then ends without a reason.
  final Map<String, String> _reviewerEndings = {};

  /// The last rate-limit update of each login's app-server, until that server's
  /// next turn ends. A turn refused for a used-up window sends its own right
  /// before it fails; one refused for used-up credits sends none, and must not
  /// get an earlier turn's.
  final Map<_CodexAccountServer?, CodexRateLimitSnapshotDto> _pendingRateLimits = {};

  /// Records the model codex resolved for [threadId] so subsequent
  /// live-streamed assistant messages are stamped with the model actually in
  /// use. Passing a null/empty [model] clears the override (falls back to the
  /// global config default).
  void setThreadModel({required String threadId, required String? model}) {
    if (model == null || model.isEmpty) {
      _threadModel.remove(threadId);
    } else {
      _threadModel[threadId] = model;
    }
  }

  /// The reasoning effort [threadId] last ran with, when known.
  String? threadEffort({required String threadId}) => _threadEffort[threadId];

  /// Records the reasoning effort for [threadId]. Passing a null/empty
  /// [effort] clears it.
  void setThreadEffort({required String threadId, required String? effort}) {
    if (effort == null || effort.isEmpty) {
      _threadEffort.remove(threadId);
    } else {
      _threadEffort[threadId] = effort;
    }
  }

  /// Records the provider codex resolved for [threadId]. Normally fed by the
  /// `thread/started` notification, but a thread resumed from a prior bridge
  /// run never re-emits that notification, so the plugin feeds the provider
  /// from the `thread/resume` response here. Passing a null/empty [provider]
  /// clears the override (falls back to the global config provider).
  void setThreadProvider({required String threadId, required String? provider}) {
    if (provider == null || provider.isEmpty) {
      _threadProvider.remove(threadId);
    } else {
      _threadProvider[threadId] = provider;
    }
  }

  /// Per-thread normalized project directory, fed by the plugin from the cwd it
  /// learns on `thread/start` / `thread/resume`. Live session events carry a
  /// session's own cwd-derived project id — not the launch cwd — so the mobile
  /// session list, opened on that derived project, does not drop them as a
  /// project mismatch. Falls back to [projectCwd] when unknown (e.g. a session
  /// the current bridge run never started or resumed).
  final Map<String, String> _threadDirectory = {};

  /// Direct parent for a live child thread. Minimal updates must preserve this
  /// relationship or the bridge rejects them against the stored child row.
  final Map<String, String> _threadParent = {};

  void setThreadParent({required String threadId, required String? parentId}) {
    if (parentId == null || parentId.isEmpty) {
      _threadParent.remove(threadId);
    } else {
      _threadParent[threadId] = parentId;
    }
  }

  /// Records the normalized project [directory] the plugin resolved for
  /// [threadId]. Passing a null/empty [directory] clears the override (falls
  /// back to [projectCwd]).
  void setThreadDirectory({required String threadId, required String? directory}) {
    if (directory == null || directory.isEmpty) {
      _threadDirectory.remove(threadId);
    } else {
      _threadDirectory[threadId] = directory;
    }
  }

  /// Retains the earliest creation and latest update time seen for [record].
  void setThreadTime({required CodexThreadRecord record}) {
    final createdAt = record.createdAt;
    final previousCreatedAt = _threadCreatedAt[record.id];
    if (createdAt != null && (previousCreatedAt == null || createdAt < previousCreatedAt)) {
      _threadCreatedAt[record.id] = createdAt;
    }
    final updatedAt = record.updatedAt;
    final previousUpdatedAt = _threadUpdatedAt[record.id];
    if (updatedAt != null && (previousUpdatedAt == null || updatedAt > previousUpdatedAt)) {
      _threadUpdatedAt[record.id] = updatedAt;
    }
  }

  void forgetThread({required String threadId}) {
    _threadCreatedAt.remove(threadId);
    _threadUpdatedAt.remove(threadId);
    _threadModel.remove(threadId);
    _threadEffort.remove(threadId);
    _threadProvider.remove(threadId);
    _threadDirectory.remove(threadId);
    _threadParent.remove(threadId);
    _reviewerEndings.remove(threadId);
    _forgetItemTimes(threadId: threadId);
  }

  void resetLiveItemTimes() => _itemTimes.clear();

  /// The project id a live session event should carry for [threadId]: the
  /// plugin-fed directory, else the notification's own [cwd], else the launch
  /// cwd — always normalized to match the bridge's derived project id.
  String _projectIdForThread({required String threadId, required String? cwd}) =>
      normalizeProjectDirectory(directory: _threadDirectory[threadId] ?? cwd ?? projectCwd);

  /// Maps a repository-normalized `thread/started` record.
  List<BridgeSseEvent> mapThreadStarted({required CodexThreadRecord record}) {
    setThreadTime(record: record);
    setThreadProvider(threadId: record.id, provider: record.modelProvider);
    setThreadDirectory(threadId: record.id, directory: record.directory);
    setThreadParent(threadId: record.id, parentId: record.parentId);
    return [
      BridgeSseSessionCreated(info: _threadToSession(thread: record).toJson()),
    ];
  }

  /// Maps a non-thread-start notification to zero or more bridge events.
  ///
  /// [correlatableItem] is the notification's command or file-change item,
  /// already parsed by the caller; those items render only from it.
  List<BridgeSseEvent> map({
    required CodexServerNotification notification,
    required CodexCorrelatableItemEventDto? correlatableItem,
  }) {
    final method = notification.method;
    final params = notification.params;
    final _CodexAccountServer? accountServer = switch (notification) {
      CodexAccountServerNotification(:final accountId, :final server) => (accountId: accountId, number: server),
      _ => null,
    };

    switch (method) {
      case "thread/name/updated":
        final threadId = _optionalString(map: params, key: "threadId");
        if (threadId == null) return const [];
        return [
          BridgeSseSessionUpdated(
            info: _minimalSession(
              id: threadId,
              title: _optionalString(map: params, key: "threadName"),
              time: null,
            ).toJson(),
            titleChanged: true,
          ),
        ];

      case "thread/status/changed":
        final threadId = _optionalString(map: params, key: "threadId");
        if (threadId == null) return const [];
        return [
          BridgeSseSessionStatus(
            sessionID: threadId,
            status: _codexStatusToSessionStatus(raw: params["status"]),
          ),
        ];

      case "turn/started":
        final threadId = _optionalString(map: params, key: "threadId");
        if (threadId == null) return const [];
        _reviewerEndings.remove(threadId);
        return [
          _sessionActivityUpdated(
            threadId: threadId,
            timestampSeconds: _asMap(value: params["turn"])?["startedAt"],
          ),
          BridgeSseSessionStatus(
            sessionID: threadId,
            status: const PluginSessionStatus.busy(),
          ),
        ];

      // Sent for each refusal too; only the last sentence of a turn says that
      // Codex ends it.
      case "guardianWarning":
        final threadId = _optionalString(map: params, key: "threadId");
        final message = _optionalString(map: params, key: "message");
        if (threadId != null && message != null && message.endsWith("; interrupting the turn.")) {
          _reviewerEndings[threadId] = message;
        }
        return const [];

      case "turn/completed":
        final rateLimits = _pendingRateLimits.remove(accountServer);
        final threadId = _optionalString(map: params, key: "threadId");
        if (threadId == null) return const [];
        final turn = _asMap(value: params["turn"]);
        final turnId = _optionalString(map: turn, key: "id");
        // A turn whose own failed row is already shown keeps it.
        final shownTurnId = _turnsWithFailedRow.remove(threadId);
        final rowShown = shownTurnId != null && shownTurnId == turnId;
        final failureEvents = switch (_turnErrorMessage(threadId: threadId, turn: turn)) {
          _ when rowShown => const <BridgeSseEvent>[],
          final errorMessage? => [BridgeSseMessageUpdated(info: errorMessage)],
          null when turnId != null && turnId.trim().isNotEmpty && _isFailedTurn(turn: turn) => _failedTurnEvents(
            threadId: threadId,
            turnId: turnId,
            time: _turnMessageTime(turn: turn),
          ),
          null => const <BridgeSseEvent>[],
        };
        _forgetStreamedReplies(threadId: threadId);
        final now = _clock.now().toUtc();
        return [
          _sessionActivityUpdated(
            threadId: threadId,
            timestampSeconds: turn?["completedAt"],
          ),
          ...failureEvents,
          if (turnId != null && _isUsageLimitError(error: _asMap(value: turn?["error"])))
            BridgeSseSessionQuotaBlocked(
              sessionID: threadId,
              interruption: PluginQuotaInterruption(
                errorMessageId: turnId,
                observedAt: now,
                reset: const CodexQuotaResetMapper().map(lastSnapshot: rateLimits, observedAt: now),
                limitedModel: null,
              ),
            ),
          BridgeSseSessionIdle(sessionID: threadId),
        ];

      case "item/started":
      case "item/completed":
        final item = _asMap(value: params["item"]);
        final threadId = _optionalString(map: params, key: "threadId");
        if (item == null || threadId == null) return const [];
        final itemId = _optionalString(map: item, key: "id");
        _recordAppServerItemTime(
          params: params,
          threadId: threadId,
          itemId: itemId,
          completed: method == "item/completed",
          // The running compaction row's timer counts from the message's
          // creation time, so a compaction without `startedAtMs` is stamped.
          stampMissingStart: item["type"] == "contextCompaction",
        );
        final events = _itemToEvents(
          item: item,
          correlatableItem: correlatableItem,
          threadId: threadId,
          completed: method == "item/completed",
        );
        if (method == "item/completed" && itemId != null) {
          _itemTimes.remove((threadId: threadId, itemId: itemId));
          _streamedReplies.remove((threadId: threadId, itemId: itemId));
        }
        return events;

      case "item/agentMessage/delta":
        final threadId = _optionalString(map: params, key: "threadId");
        final itemId = _optionalString(map: params, key: "itemId");
        final delta = _optionalString(map: params, key: "delta");
        if (threadId != null && itemId != null && delta != null) {
          final key = (threadId: threadId, itemId: itemId);
          _streamedReplies.putIfAbsent(key, () => (text: StringBuffer(), time: _itemTimes[key])).text.write(delta);
        }
        return _deltaEvent(params: params, partSuffix: "text");

      case "item/reasoning/textDelta":
      case "item/reasoning/summaryTextDelta":
        return _deltaEvent(params: params, partSuffix: "reasoning");

      case "error":
        final threadId = _optionalString(map: params, key: "threadId");
        final signInFailed = switch (_asMap(value: params["error"])?["codexErrorInfo"]) {
          // The login could not be renewed, or the provider refused the key.
          "unauthorized" || {"httpConnectionFailed": {"httpStatusCode": HttpStatus.unauthorized}} => true,
          _ => false,
        };
        return [
          BridgeSseSessionError(sessionID: threadId),
          if (threadId != null && signInFailed) BridgeSseSessionSignInFailed(sessionID: threadId, failsHarness: false),
        ];

      case "thread/closed":
        final threadId = _optionalString(map: params, key: "threadId");
        if (threadId != null) _forgetItemTimes(threadId: threadId);
        return const [];

      case "skills/changed":
        return const [BridgeSseCommandCatalogUpdated()];

      // Sent after each turn, once per metered bucket.
      case "account/rateLimits/updated":
        // A damaged update fails to decode; the one before it is outdated either way.
        _pendingRateLimits.remove(accountServer);
        final snapshot = CodexRateLimitsUpdatedDto.fromJson(params).rateLimits;
        _pendingRateLimits[accountServer] = snapshot;
        if (snapshot.rateLimitReachedType == CodexRateLimitReachedType.unknown) {
          final type = _asMap(value: params["rateLimits"])?["rateLimitReachedType"];
          Log.e("[codex] account/rateLimits/updated has an unknown reached type: $type");
        }
        // The weekly allowance is the computer login's; an added account's limits are its own.
        if (accountServer != null) return const [];
        final allowance = _weeklyAllowanceMapper.fromSnapshot(
          snapshot: snapshot,
          readStartedAt: _clock.now(),
        );
        return allowance == null ? const [] : [BridgeSseWeeklyAllowanceChanged(allowance: allowance)];
    }

    // Everything else is dropped intentionally:
    //   - mcpServer/startupStatus/updated — MCP tool availability is read on
    //     demand; no client reacts to the notice.
    //   - thread/tokenUsage/updated — CodexTurnUsageTracker counts it per turn.
    //   - thread/archived | unarchived — the bridge DB is authoritative for
    //     archive state.
    //   - thread/closed — a lifecycle detail, not a user-facing delete.
    //   - turn/diff/updated — the bridge does not track per-session changes.
    //   - item/commandExecution/outputDelta, command/exec/outputDelta —
    //     streaming command output; the full `aggregatedOutput` arrives on the
    //     `item/completed` tool item, which we DO map (see _itemToEvents).
    //   - item/autoApprovalReview/started — approvals arrive separately via
    //     ApprovalRegistry as permission/question events.
    //   - other account/*, fs/changed, configWarning, realtime/* … — no analog.
    return const [];
  }

  /// Whether a failed turn's [error] says that the account's allowance is
  /// used up. Every other kind, a spend limit included, is a plain failure.
  static bool _isUsageLimitError({required Map<String, dynamic>? error}) {
    return error != null && CodexTurnErrorDto.fromJson(error).codexErrorInfo == CodexErrorKind.usageLimitExceeded;
  }

  PluginMessage? _turnErrorMessage({
    required String threadId,
    required Map<String, dynamic>? turn,
  }) {
    final turnId = _optionalString(map: turn, key: "id");
    final error = _asMap(value: turn?["error"]);
    final reviewerEnding = _reviewerEndings.remove(threadId);
    final message =
        _optionalString(map: error, key: "message") ??
        (_optionalString(map: turn, key: "status") == "interrupted" ? reviewerEnding : null);
    if (turnId == null || turnId.trim().isEmpty || message == null || message.trim().isEmpty) {
      return null;
    }
    return PluginMessage.error(
      id: turnId,
      sessionID: threadId,
      agent: "codex",
      modelID: _threadModel[threadId] ?? config.model,
      providerID: _threadProvider[threadId] ?? config.effectiveModelProvider,
      variant: _threadEffort[threadId],
      kind: PluginErrorKind.failure,
      errorName: "CodexError",
      errorMessage: message,
      time: _turnMessageTime(turn: turn),
    );
  }

  /// The stopped row for a `turn/completed` whose turn ended `interrupted`,
  /// after a final snapshot of each reply it was streaming, so the chat history
  /// stores the text the user saw; empty for any other status. The plugin calls
  /// it only for a turn a user Stop interrupted, so shutdown and delete
  /// interrupts never reach it. The row takes the turn id, which the rollout's
  /// `turn_aborted` record carries too, so a reload folds it with its replay.
  List<BridgeSseEvent> mapStoppedTurn({required String threadId, required Map<String, dynamic> params}) {
    _reviewerEndings.remove(threadId);
    final turn = _asMap(value: params["turn"]);
    final turnId = _optionalString(map: turn, key: "id");
    if (turnId == null || _optionalString(map: turn, key: "status") != "interrupted") return const [];
    return [
      ...snapshotStreamedReplies(threadId: threadId),
      BridgeSseMessageUpdated(
        info: codexStoppedTurnMessage(
          id: turnId,
          sessionId: threadId,
          modelId: _threadModel[threadId] ?? config.model,
          providerId: _threadProvider[threadId] ?? config.effectiveModelProvider,
          variant: _threadEffort[threadId],
          time: _turnMessageTime(turn: turn),
        ),
      ),
    ];
  }

  /// A final snapshot of each reply [threadId] is streaming, so the chat
  /// history stores the text the user saw before its turn ends early. It
  /// sends the message too, as a normal end does: a chat opened mid-reply was
  /// imported after the message's last update, so with the part alone the next
  /// import would take the reply for one Codex removed.
  List<BridgeSseEvent> snapshotStreamedReplies({required String threadId}) => [
    for (final MapEntry(:key, value: (:text, :time)) in _streamedReplies.entries)
      if (key.threadId == threadId) ...[
        BridgeSseMessageUpdated(
          info: _assistantMessage(itemId: key.itemId, threadId: threadId, time: time),
        ),
        BridgeSseMessagePartUpdated(
          part: PluginMessagePart.text(
            id: "${key.itemId}-text",
            sessionID: threadId,
            messageID: key.itemId,
            text: text.toString(),
          ),
        ),
      ],
  ];

  /// The failed row for a turn cut short because its added account was
  /// removed, worded like the Claude plugin's. It stays the turn's one row:
  /// the turn's failed `turn/completed` adds no generic row over it.
  BridgeSseMessageUpdated accountRemoved({required String threadId, required String turnId}) {
    _turnsWithFailedRow[threadId] = turnId;
    return BridgeSseMessageUpdated(
      info: PluginMessage.error(
        id: turnId,
        sessionID: threadId,
        agent: "codex",
        modelID: _threadModel[threadId] ?? config.model,
        providerID: _threadProvider[threadId] ?? config.effectiveModelProvider,
        variant: _threadEffort[threadId],
        kind: PluginErrorKind.failure,
        errorName: "AccountRemoved",
        errorMessage: accountRemovedMessage,
        time: null,
      ),
    );
  }

  static const String accountRemovedMessage =
      "This turn was stopped because its Codex account was removed from Sesori.";

  /// The row of a turn that failed without saying why, or whose app-server
  /// exited under it.
  static const String turnFailedMessage = "Codex could not complete the request.";

  /// Ends a turn cut off with no `turn/completed`, as when its app-server
  /// exited: a final snapshot of each reply it was streaming, then its failed
  /// row.
  List<BridgeSseEvent> endFailedTurn({required String threadId, required String turnId}) {
    _pendingRateLimits.clear();
    final shownTurnId = _turnsWithFailedRow.remove(threadId);
    final events = shownTurnId == turnId
        ? const <BridgeSseEvent>[]
        : _failedTurnEvents(threadId: threadId, turnId: turnId, time: null);
    _forgetStreamedReplies(threadId: threadId);
    return events;
  }

  List<BridgeSseEvent> _failedTurnEvents({
    required String threadId,
    required String turnId,
    required PluginMessageTime? time,
  }) => [
    ...snapshotStreamedReplies(threadId: threadId),
    BridgeSseMessageUpdated(
      info: PluginMessage.error(
        id: turnId,
        sessionID: threadId,
        agent: "codex",
        modelID: _threadModel[threadId] ?? config.model,
        providerID: _threadProvider[threadId] ?? config.effectiveModelProvider,
        variant: _threadEffort[threadId],
        kind: PluginErrorKind.failure,
        errorName: "CodexError",
        errorMessage: turnFailedMessage,
        time: time,
      ),
    ),
  ];

  bool _isFailedTurn({required Map<String, dynamic>? turn}) {
    final raw = _optionalString(map: turn, key: "status");
    if (raw == null) return false;
    switch (CodexTurnStatus.values.asNameMap()[raw] ?? CodexTurnStatus.unknown) {
      case CodexTurnStatus.failed:
        return true;
      case CodexTurnStatus.completed || CodexTurnStatus.interrupted || CodexTurnStatus.inProgress:
        return false;
      case CodexTurnStatus.unknown:
        Log.e("[codex] turn/completed has an unknown turn status: $raw");
        return false;
    }
  }

  /// The failed row of a turn whose rollout recorded its error. It stays the
  /// turn's one row: a message-less failed `turn/completed` adds no generic
  /// row over it.
  BridgeSseMessageUpdated mapRolloutTerminalError({
    required String threadId,
    required String turnId,
    required String message,
    required String? timestamp,
  }) {
    _turnsWithFailedRow[threadId] = turnId;
    return BridgeSseMessageUpdated(
      info: PluginMessage.error(
        id: turnId,
        sessionID: threadId,
        agent: "codex",
        modelID: _threadModel[threadId] ?? config.model,
        providerID: _threadProvider[threadId] ?? config.effectiveModelProvider,
        variant: _threadEffort[threadId],
        kind: PluginErrorKind.failure,
        errorName: "CodexError",
        errorMessage: message,
        time: _rolloutMessageTime(raw: timestamp),
      ),
    );
  }

  /// Renders a complete repository-owned canonical tool upsert.
  List<BridgeSseEvent> mapProjectedTool({
    required String threadId,
    required CodexProjectedTool tool,
  }) => [
    BridgeSseMessageUpdated(
      info: _assistantMessage(itemId: tool.canonicalId, threadId: threadId, time: tool.time),
    ),
    BridgeSseMessagePartUpdated(
      part: const CodexToolPartMapper().map(sessionId: threadId, tool: tool),
    ),
  ];

  /// `item/*/delta` notifications stream text into an already-known part.
  List<BridgeSseEvent> _deltaEvent({
    required Map<String, dynamic> params,
    required String partSuffix,
  }) {
    final threadId = _optionalString(map: params, key: "threadId");
    final itemId = _optionalString(map: params, key: "itemId");
    final delta = _optionalString(map: params, key: "delta");
    if (threadId == null || itemId == null || delta == null) return const [];
    return [
      BridgeSseMessagePartDelta(
        sessionID: threadId,
        messageID: itemId,
        partID: "$itemId-$partSuffix",
        field: "text",
        delta: delta,
      ),
    ];
  }

  /// Translates a codex `item` into a message envelope plus its content part.
  ///
  /// [completed] is true for `item/completed` notifications, used to derive a
  /// status for tool items that don't carry one (e.g. `webSearch`).
  List<BridgeSseEvent> _itemToEvents({
    required Map<String, dynamic> item,
    required CodexCorrelatableItemEventDto? correlatableItem,
    required String threadId,
    required bool completed,
  }) {
    final itemId = _optionalString(map: item, key: "id");
    if (itemId == null || itemId.isEmpty) return const [];
    final time = _itemTimes[(threadId: threadId, itemId: itemId)];

    switch (correlatableItem) {
      case CodexCommandExecutionEventDto(:final command, :final aggregatedOutput):
        final commandTitle = _rolloutToolMapper.logicalCommandTitle(command: command);
        return _toolItemEvents(
          threadId: threadId,
          itemId: itemId,
          tool: "shell",
          shellCommand: commandTitle,
          title: commandTitle,
          status: _rolloutToolMapper.appServerItemStatus(event: correlatableItem),
          time: time,
          output: _rolloutToolMapper.clipOutput(output: aggregatedOutput),
          error: null,
          attachments: const [],
          sesoriTool: null,
        );
      case CodexFileChangeEventDto(:final changes):
        return _toolItemEvents(
          threadId: threadId,
          itemId: itemId,
          tool: "edit",
          shellCommand: null,
          title: _fileChangeTitle(changes: changes),
          status: _rolloutToolMapper.appServerItemStatus(event: correlatableItem),
          time: time,
          output: _fileChangeOutput(changes: changes),
          error: null,
          attachments: const [],
          sesoriTool: null,
        );
      case null:
        break;
    }

    final imageBearingItem = _imageBearingItemParser.parse(item: item);
    switch (imageBearingItem) {
      case CodexMcpToolCallItemDto(
        :final server,
        :final tool,
        :final status,
        :final content,
        :final error,
      ):
        return _toolItemEvents(
          threadId: threadId,
          itemId: itemId,
          tool: tool ?? "mcp",
          shellCommand: null,
          title: _mcpToolTitle(server: server, tool: tool),
          sesoriTool: _rolloutToolMapper.sesoriToolForMcpItem(server: server, tool: tool),
          status: _parsedToolStatus(status: status, completed: completed),
          time: time,
          output: _imageBearingToolOutput(content: content),
          error: error,
          attachments: _imageAttachmentMapper.map(
            candidates: [
              for (final item in content)
                if (item case CodexMcpImageContentDto(:final data, :final mimeType))
                  CodexImageAttachmentCandidate.base64(
                    data: data,
                    mime: mimeType,
                    filenameHint: null,
                  ),
            ],
          ),
        );
      case CodexDynamicToolCallItemDto(
        :final tool,
        :final arguments,
        :final status,
        :final content,
      ):
        return _toolItemEvents(
          threadId: threadId,
          itemId: itemId,
          tool: tool,
          shellCommand: null,
          title: _dynamicToolTitle(arguments: arguments),
          status: _parsedToolStatus(
            status: status,
            completed: completed,
          ),
          time: time,
          output: _rolloutToolMapper.clipOutput(
            output: _imageBearingToolOutput(content: content),
          ),
          error: null,
          attachments: _imageAttachmentMapper.map(
            candidates: [
              for (final item in content)
                if (item case CodexDynamicImageContentDto(:final imageUrl))
                  CodexImageAttachmentCandidate.imageUrl(
                    imageUrl: imageUrl,
                  ),
            ],
          ),
          sesoriTool: null,
        );
      // The tool lifecycle tracker projects every image generation before the
      // plugin reaches this mapper.
      case CodexImageGenerationItemDto() || CodexUnknownImageBearingItemDto() || null:
        break;
    }

    switch (_optionalString(map: item, key: "type")) {
      case "userMessage":
        final submittedText = _userContentMapper.mapSubmittedTextParts(
          textParts: _contentTexts(content: item["content"]),
        );
        final skillNames = _contentSkillNames(content: item["content"]);
        return _userMessageEvents(
          threadId: threadId,
          itemId: itemId,
          message: PluginMessage.user(
            id: itemId,
            sessionID: threadId,
            agent: null,
            time: time == null ? null : PluginMessageTime(created: time.created, completed: null),
            // Codex echoes the id the bridge sent with turn/start, so an
            // item caused by a bridge send names its prompt; one typed in the
            // Codex CLI carries none.
            promptId: _optionalString(map: item, key: "clientId"),
            // Named as a reload names it from the rollout, so a skill picked
            // in the Codex CLI keeps one shape too.
            invocation: _userContentMapper.mapCommandInvocation(text: submittedText, skillNames: skillNames),
          ),
          text: _userContentMapper.mapSkillInvocation(text: submittedText, skillNames: skillNames),
          attachments: _extractUserContentAttachments(content: item["content"]),
        );
      case "agentMessage":
        return _messageEvents(
          threadId: threadId,
          itemId: itemId,
          message: _assistantMessage(itemId: itemId, threadId: threadId, time: time),
          partType: PluginMessagePartType.text,
          partSuffix: "text",
          text: _optionalString(map: item, key: "text") ?? _extractContentText(content: item["content"]),
        );
      case "reasoning":
        return _messageEvents(
          threadId: threadId,
          itemId: itemId,
          message: _assistantMessage(itemId: itemId, threadId: threadId, time: time),
          partType: PluginMessagePartType.reasoning,
          partSuffix: "reasoning",
          text: _extractReasoningText(item: item),
        );
      case "webSearch":
        return _toolItemEvents(
          threadId: threadId,
          itemId: itemId,
          tool: "web_search",
          shellCommand: null,
          title: _optionalString(map: item, key: "query"),
          // webSearch items carry no status field.
          status: completed ? PluginToolStatus.completed : PluginToolStatus.running,
          time: time,
          output: null,
          error: null,
          attachments: const [],
          sesoriTool: null,
        );
      case "contextCompaction":
        // Codex reports no failure, tokens, trigger or live summary: a missing
        // completion is left to the bridge's idle sweep.
        return [
          BridgeSseMessageUpdated(
            info: _assistantMessage(itemId: itemId, threadId: threadId, time: time),
          ),
          // One part id from start to finish, so the row settles in place.
          BridgeSseMessagePartUpdated(
            part: PluginMessagePart.compaction(
              id: "$itemId-tool",
              sessionID: threadId,
              messageID: itemId,
              compactionState: completed
                  ? const .completed(summary: null, freedTokens: null, trigger: null)
                  : const .running(summary: null),
            ),
          ),
          if (completed) BridgeSseSessionCompacted(sessionID: threadId),
        ];
      default:
        // todoList, hookPrompt, … — codex item kinds with no mobile
        // representation yet. Dropped rather than surfaced as broken or empty
        // messages.
        return const [];
    }
  }

  /// Emits an assistant message envelope plus a single `tool` part for a codex
  /// tool/exec/file-change item, so mobile renders the agent's actions (not
  /// just its prose). Mirrors the opencode plugin's tool-part mapping; the
  /// status vocabulary matches what the mobile `ToolPartWidget` renders
  /// (`running`/`completed`/`error`). A failed tool without its own [error]
  /// carries its [output] as the error, and only there: in both fields it
  /// would show twice.
  List<BridgeSseEvent> _toolItemEvents({
    required String threadId,
    required String itemId,
    required String tool,
    required String? shellCommand,
    required PluginToolStatus status,
    required PluginMessageTime? time,
    required List<PluginMessageAttachment> attachments,
    required String? title,
    required String? output,
    required String? error,
    required String? sesoriTool,
  }) {
    final failedWithoutError = error == null && status == PluginToolStatus.error;
    return [
      BridgeSseMessageUpdated(
        info: _assistantMessage(itemId: itemId, threadId: threadId, time: time),
      ),
      BridgeSseMessagePartUpdated(
        part: PluginMessagePart.tool(
          id: "$itemId-tool",
          sessionID: threadId,
          messageID: itemId,
          tool: tool,
          state: PluginToolState(
            status: status,
            title: title,
            shellCommand: shellCommand,
            output: failedWithoutError ? null : output,
            error: failedWithoutError ? output : error,
            attachments: attachments,
          ),
          sesoriTool: sesoriTool,
        ),
      ),
    ];
  }

  PluginToolStatus _parsedToolStatus({
    required CodexToolCallStatus status,
    required bool completed,
  }) {
    return switch (status) {
      CodexToolCallStatus.inProgress => PluginToolStatus.running,
      CodexToolCallStatus.completed => PluginToolStatus.completed,
      CodexToolCallStatus.failed || CodexToolCallStatus.declined => PluginToolStatus.error,
      CodexToolCallStatus.unknown => completed ? PluginToolStatus.completed : PluginToolStatus.running,
    };
  }

  /// A short title for a `fileChange` item: the touched paths (codex's
  /// `changes` are `{path, kind, diff}` entries).
  String? _fileChangeTitle({required List<CodexFileChangeEntryDto> changes}) {
    if (changes.isEmpty) return null;
    final paths = [
      for (final CodexFileChangeEntryDto(:path) in changes) ?path,
    ];
    if (paths.isEmpty) return "${changes.length} file change(s)";
    final shown = paths.take(3).join(", ");
    return paths.length > 3 ? "$shown +${paths.length - 3} more" : shown;
  }

  /// The concatenated unified diffs of a `fileChange` item, if present.
  String? _fileChangeOutput({required List<CodexFileChangeEntryDto> changes}) {
    final buffer = StringBuffer();
    for (final CodexFileChangeEntryDto(:diff) in changes) {
      if (diff != null && diff.isNotEmpty) buffer.writeln(diff);
    }
    final result = buffer.toString().trim();
    return result.isEmpty ? null : result;
  }

  /// A short title for an `mcpToolCall` item (`server/tool`).
  String? _mcpToolTitle({
    required String? server,
    required String? tool,
  }) {
    if (server != null && tool != null) return "$server/$tool";
    return tool ?? server;
  }

  /// A concise rendering of the JSON-compatible arguments attached to a
  /// `dynamicToolCall` item. Codex already decoded the app-server payload, so
  /// maps and lists use their readable Dart representation here.
  String? _dynamicToolTitle({required Object? arguments}) {
    if (arguments == null) return null;
    final rendered = arguments is String ? arguments : "$arguments";
    if (rendered.isEmpty) return null;
    return rendered.length > 120 ? rendered.substring(0, 120) : rendered;
  }

  String? _imageBearingToolOutput({
    required List<CodexImageBearingContentDto> content,
  }) {
    final texts = [
      for (final item in content)
        if (item case CodexMcpTextContentDto(:final text) || CodexDynamicTextContentDto(:final text)
            when text.isNotEmpty)
          text,
    ];
    return texts.isEmpty ? null : texts.join();
  }

  /// Builds an assistant message stamped with codex's agent/model/provider.
  ///
  /// Model comes from the per-thread model the plugin recorded via
  /// [setThreadModel] (sourced from codex's `thread/start` / `turn/start`
  /// responses), falling back to the global config model when unknown; the
  /// variant is the per-thread effort from [setThreadEffort]. Provider
  /// comes from the thread's `thread/started.modelProvider`. The persisted
  /// rollout path is authoritative on re-fetch.
  PluginMessage _assistantMessage({
    required String itemId,
    required String threadId,
    required PluginMessageTime? time,
  }) {
    return PluginMessage.assistant(
      id: itemId,
      sessionID: threadId,
      agent: "codex",
      modelID: _threadModel[threadId] ?? config.model,
      providerID: _threadProvider[threadId] ?? config.effectiveModelProvider,
      variant: _threadEffort[threadId],
      sender: PluginMessageSender.agent,
      time: time,
    );
  }

  PluginMessageTime? _recordAppServerItemTime({
    required Map<String, dynamic> params,
    required String threadId,
    required String? itemId,
    required bool completed,
    required bool stampMissingStart,
  }) {
    if (itemId == null || itemId.isEmpty) return null;
    final key = (threadId: threadId, itemId: itemId);
    final previous = _itemTimes[key];
    final completedAt = completed ? _milliseconds(value: params["completedAtMs"]) : null;
    final created =
        _milliseconds(value: params["startedAtMs"]) ??
        previous?.created ??
        (stampMissingStart ? completedAt ?? _clock.now().millisecondsSinceEpoch : null);
    if (created == null) return previous;
    final time = PluginMessageTime(created: created, completed: completedAt ?? previous?.completed);
    _itemTimes[key] = time;
    return time;
  }

  PluginMessageTime? _turnMessageTime({required Map<String, dynamic>? turn}) {
    final completed = _secondsToMilliseconds(value: turn?["completedAt"]);
    final created = completed ?? _secondsToMilliseconds(value: turn?["startedAt"]);
    if (created == null) return null;
    return PluginMessageTime(
      created: created,
      completed: completed,
    );
  }

  PluginMessageTime? _rolloutMessageTime({required String? raw}) {
    if (raw == null || raw.isEmpty) return null;
    final parsed = DateTime.tryParse(raw);
    return parsed == null
        ? null
        : PluginMessageTime(
            created: parsed.millisecondsSinceEpoch,
            completed: null,
          );
  }

  int? _milliseconds({required Object? value}) => value is num ? value.round() : null;

  int? _secondsToMilliseconds({required Object? value}) =>
      value is num ? (value * Duration.millisecondsPerSecond).round() : null;

  void _forgetItemTimes({required String threadId}) {
    _itemTimes.removeWhere((key, _) => key.threadId == threadId);
    _forgetStreamedReplies(threadId: threadId);
  }

  void _forgetStreamedReplies({required String threadId}) =>
      _streamedReplies.removeWhere((key, _) => key.threadId == threadId);

  /// Emits the message envelope and its (single) content part. The part id
  /// matches the `$itemId-$partSuffix` convention used by [_deltaEvent] so
  /// streaming deltas land on the same part.
  List<BridgeSseEvent> _messageEvents({
    required String threadId,
    required String itemId,
    required PluginMessage message,
    required PluginMessagePartType partType,
    required String partSuffix,
    required String? text,
  }) {
    final partId = "$itemId-$partSuffix";
    // The part exists from the item's start so streamed deltas land on it;
    // until text arrives its content is genuinely empty.
    final content = text ?? "";
    return [
      BridgeSseMessageUpdated(info: message),
      BridgeSseMessagePartUpdated(
        part: switch (partType) {
          PluginMessagePartType.text => PluginMessagePart.text(
            id: partId,
            sessionID: threadId,
            messageID: itemId,
            text: content,
          ),
          PluginMessagePartType.reasoning => PluginMessagePart.reasoning(
            id: partId,
            sessionID: threadId,
            messageID: itemId,
            text: content,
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
          PluginMessagePartType.unknown => throw StateError("Codex message part cannot use $partType"),
        },
      ),
    ];
  }

  List<BridgeSseEvent> _userMessageEvents({
    required String threadId,
    required String itemId,
    required PluginMessage message,
    required String? text,
    required List<PluginMessageAttachment> attachments,
  }) {
    return [
      BridgeSseMessageUpdated(info: message),
      if (text != null)
        BridgeSseMessagePartUpdated(
          part: PluginMessagePart.text(
            id: "$itemId-text",
            sessionID: threadId,
            messageID: itemId,
            text: text,
          ),
        ),
      for (var index = 0; index < attachments.length; index++)
        BridgeSseMessagePartUpdated(
          part: PluginMessagePart.file(
            id: "$itemId-file-${index + 1}",
            sessionID: threadId,
            messageID: itemId,
            attachment: attachments[index],
          ),
        ),
    ];
  }

  /// Builds a full [shared.Session] from a normalized Codex thread record.
  shared.Session _threadToSession({required CodexThreadRecord thread}) {
    final projectId = _projectIdForThread(
      threadId: thread.id,
      cwd: thread.directory,
    );
    return shared.Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: null,
      id: thread.id,
      pluginId: pluginId,
      projectID: projectId,
      directory: projectId,
      parentID: thread.parentId,
      title: thread.name,
      time: _threadTime(thread: thread),
      promptDefaults: null,
      lastUserActivityAt: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    );
  }

  BridgeSseSessionUpdated _sessionActivityUpdated({
    required String threadId,
    required Object? timestampSeconds,
  }) {
    final observedAt = timestampSeconds is num
        ? (timestampSeconds * Duration.millisecondsPerSecond).round()
        : DateTime.now().millisecondsSinceEpoch;
    final previousUpdated = _threadUpdatedAt[threadId];
    final updatedAt = previousUpdated != null && previousUpdated > observedAt ? previousUpdated : observedAt;
    _threadUpdatedAt[threadId] = updatedAt;
    return BridgeSseSessionUpdated(
      info: _minimalSession(
        id: threadId,
        title: null,
        time: shared.SessionTime(
          created: _threadCreatedAt[threadId] ?? updatedAt,
          updated: updatedAt,
          archived: null,
        ),
      ).toJson(),
      titleChanged: false,
    );
  }

  /// Builds a minimal [shared.Session] for notifications that only carry an
  /// id (and maybe a title). The bridge enrichment + the mobile client merge
  /// this against existing session state, so the missing fields are filled
  /// in downstream.
  shared.Session _minimalSession({
    required String id,
    required String? title,
    required shared.SessionTime? time,
  }) {
    final projectId = _projectIdForThread(threadId: id, cwd: null);
    return shared.Session(
      approvalOverride: null,
      autoContinuation: null,
      branchName: null,
      id: id,
      pluginId: pluginId,
      projectID: projectId,
      directory: projectId,
      parentID: _threadParent[id],
      title: title,
      time: time,
      promptDefaults: null,
      lastUserActivityAt: null,
      pinOrder: null,
      scheduledTask: null,
      interruption: null,
      forkedFrom: null,
      accountId: null,
    );
  }

  shared.SessionTime? _threadTime({required CodexThreadRecord thread}) {
    final created = thread.createdAt;
    final updated = thread.updatedAt;
    if (created == null || updated == null) return null;
    return shared.SessionTime(
      created: created,
      updated: updated,
      archived: null,
    );
  }

  /// Maps a codex thread status object onto the [PluginSessionStatus] union.
  /// Idle and unloaded threads have no running work; other statuses stay busy.
  PluginSessionStatus _codexStatusToSessionStatus({required Object? raw}) {
    return isIdleThreadStatus(raw: raw) ? const PluginSessionStatus.idle() : const PluginSessionStatus.busy();
  }

  /// Parses the direct and nested status shapes emitted by codex.
  bool isIdleThreadStatus({required Object? raw}) {
    final map = _asMap(value: raw);
    final type =
        _optionalString(map: map, key: "type") ??
        _optionalString(
          map: _asMap(value: map?["status"]),
          key: "type",
        );
    return type == "idle" || type == "notLoaded";
  }

  /// Concatenates the `text` of every text-bearing entry in a codex `content`
  /// list (`text` / `input_text` / `output_text`).
  String? _extractContentText({required Object? content}) {
    final result = _contentTexts(content: content).join();
    return result.isEmpty ? null : result;
  }

  /// The `text` of every text-bearing entry in a codex `content` list.
  List<String> _contentTexts({required Object? content}) {
    if (content is! List) return const [];
    final texts = <String>[];
    for (final entry in content) {
      final map = _asMap(value: entry);
      if (map == null) continue;
      final type = _optionalString(map: map, key: "type");
      if (type == "text" || type == "input_text" || type == "output_text") {
        final text = map["text"];
        if (text is String) texts.add(text);
      }
    }
    return texts;
  }

  List<String> _contentSkillNames({required Object? content}) {
    if (content is! List) return const [];
    return [
      for (final entry in content)
        if (_asMap(value: entry) case final map?)
          if (CodexUserInputDto.fromJson(map) case CodexSkillUserInputDto(:final name)) name,
    ];
  }

  List<PluginMessageAttachment> _extractUserContentAttachments({required Object? content}) {
    if (content is! List) return const [];
    final entries = content.cast<Object?>();
    return _imageAttachmentMapper.map(
      candidates: [
        for (final entry in entries)
          if (entry case {"type": "image", "url": final String imageUrl})
            CodexImageAttachmentCandidate.imageUrl(imageUrl: imageUrl),
      ],
    );
  }

  /// Pulls reasoning text out of a codex `reasoning` item's `content` and
  /// `summary` lists. Entries may be plain strings or `{text: …}` maps.
  String? _extractReasoningText({required Map<String, dynamic> item}) {
    final buffer = StringBuffer();
    for (final key in const ["content", "summary"]) {
      final list = item[key];
      if (list is! List) continue;
      for (final entry in list) {
        if (entry is String) {
          buffer.write(entry);
        } else {
          final text = _asMap(value: entry)?["text"];
          if (text is String) buffer.write(text);
        }
      }
    }
    final result = buffer.toString();
    return result.isEmpty ? null : result;
  }

  Map<String, dynamic>? _asMap({required Object? value}) {
    if (value is Map) return value.cast<String, dynamic>();
    return null;
  }

  /// Reads an optional string field. Another type is a protocol violation that
  /// fails the whole notification, which the plugin logs and drops.
  String? _optionalString({required Map<String, dynamic>? map, required String key}) => switch (map?[key]) {
    null => null,
    final String value => value,
    _ => throw FormatException("Codex field '$key' is not a string"),
  };
}
