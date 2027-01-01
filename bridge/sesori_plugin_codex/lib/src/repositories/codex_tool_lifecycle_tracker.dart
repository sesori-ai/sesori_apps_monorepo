import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/codex_command_execution_dto.dart";
import "../api/models/codex_correlatable_item_event_dto.dart";
import "../api/models/codex_image_bearing_item_dto.dart";
import "../api/models/codex_rollout_dto.dart";
import "../codex_app_server_client.dart";
import "../models/codex_replay_tool_disposition.dart";
import "mappers/codex_rollout_tool_mapper.dart";
import "models/codex_projected_tool.dart";

/// Reduces Codex's rollout and app-server evidence into canonical tool state.
///
/// Codex persists a `call_*` rollout id but emits a separate `exec-*`
/// app-server id for code-mode commands and file changes. Those operations
/// execute sequentially within a turn, making the pending same-turn FIFO the
/// narrow common identity between the streams.
class CodexToolLifecycleTracker({
  required final CodexRolloutToolMapper _rolloutToolMapper,
}) {
  final Map<String, _ThreadToolLifecycle> _threads = {};
  final Map<String, Map<String, _TrackedTool>> _retainedCommandsByThread = {};

  /// App-server item ids, per thread, whose approval the user rejected through
  /// our own card. The declined command or file-change item that follows is
  /// relabelled as the user's choice instead of a bare failure. Consumed once,
  /// when that item terminates.
  final Map<String, Set<String>> _userRefusedItemsByThread = {};

  /// Records that the user refused the command or file-change item [itemId] of
  /// [threadId] by rejecting its approval. The reject is our own certain
  /// signal, so no model or Codex text is matched.
  void markUserRefused({required String threadId, required String itemId}) {
    (_userRefusedItemsByThread[threadId] ??= {}).add(itemId);
  }

  bool _consumeUserRefused({required String threadId, required String itemId}) {
    final refused = _userRefusedItemsByThread[threadId];
    if (refused == null || !refused.remove(itemId)) return false;
    if (refused.isEmpty) _userRefusedItemsByThread.remove(threadId);
    return true;
  }

  /// Applies one typed rollout record and returns complete canonical upserts.
  List<CodexProjectedTool> observeRolloutLine({
    required String threadId,
    required CodexRolloutLineDto line,
  }) {
    final thread = _threads.putIfAbsent(threadId, _ThreadToolLifecycle.new);
    final time = _rolloutTime(raw: line.timestamp);
    return switch (line) {
      CodexRolloutResponseItemLineDto(:final payload) => _observeRolloutPayload(
        thread: thread,
        payload: payload,
        time: time,
      ),
      CodexRolloutEventMessageLineDto(payload: final event) => _observeRolloutEvent(
        thread: thread,
        event: event,
        time: time,
      ),
      CodexRolloutSessionMetadataLineDto() ||
      CodexRolloutTurnContextLineDto() ||
      CodexRolloutInterAgentCommunicationMetadataLineDto() ||
      CodexRolloutCompactedLineDto() ||
      CodexRolloutUnknownLineDto() => const [],
    };
  }

  /// Applies a typed app-server command or file-change item when it can be
  /// correlated with durable rollout evidence.
  ///
  /// A null result means the item must keep its native app-server identity
  /// and continue through the existing native event mapping.
  CodexProjectedTool? observeCorrelatableAppServerItem({
    required CodexCorrelatableItemEventDto event,
    required CodexServerNotification notification,
  }) {
    if (event.lifecycle == CodexCorrelatableItemLifecycle.completed) {
      if (_retainedCommandsByThread[event.threadId] case final retainedCommands?) {
        if (retainedCommands.remove(event.itemId) case final retainedTool?) {
          if (retainedCommands.isEmpty) {
            _retainedCommandsByThread.remove(event.threadId);
          }
          _recordAppServerTime(tool: retainedTool, notification: notification);
          return _applyCorrelatableAppServerItem(
            tool: retainedTool,
            event: event,
            useAggregatedOutput: true,
          );
        }
      }
    }

    final thread = _threads[event.threadId];
    if (thread == null) return null;

    var canonicalId = thread.appServerItemAliases[event.itemId];
    final turnId = event.turnId;
    if (canonicalId == null && turnId != null && event is CodexCommandExecutionEventDto) {
      final pending = thread.pendingShellCallsByTurn[turnId];
      if (pending != null && pending.isNotEmpty) {
        canonicalId = pending.removeAt(0);
        thread.appServerItemAliases[event.itemId] = canonicalId;
        if (pending.isEmpty) thread.pendingShellCallsByTurn.remove(turnId);
      }
    }
    if (canonicalId == null && turnId != null && event is CodexCommandExecutionEventDto) {
      final pending = thread.pendingCodeModeShellCallsByTurn[turnId];
      if (pending != null && pending.isNotEmpty) {
        canonicalId = pending.removeAt(0);
        thread.appServerItemAliases[event.itemId] = canonicalId;
        if (pending.isEmpty) {
          thread.pendingCodeModeShellCallsByTurn.remove(turnId);
        }
      }
    }
    if (canonicalId == null && turnId != null && event is CodexFileChangeEventDto) {
      final pending = thread.pendingCodeModeFileCallsByTurn[turnId];
      if (pending != null && pending.isNotEmpty) {
        canonicalId = pending.removeAt(0);
        thread.appServerItemAliases[event.itemId] = canonicalId;
        if (pending.isEmpty) {
          thread.pendingCodeModeFileCallsByTurn.remove(turnId);
        }
      }
    }
    if (canonicalId == null && thread.tools.containsKey(event.itemId)) {
      canonicalId = event.itemId;
      thread.appServerItemAliases[event.itemId] = canonicalId;
    }
    if (canonicalId == null) return null;
    final tool = thread.tools[canonicalId];
    if (tool == null || !tool.isRolloutCall) return null;

    _recordAppServerTime(tool: tool, notification: notification);
    final snapshot = _applyCorrelatableAppServerItem(
      tool: tool,
      event: event,
    );
    if (event.lifecycle == CodexCorrelatableItemLifecycle.completed) {
      thread.appServerItemAliases.remove(event.itemId);
    }
    return snapshot;
  }

  CodexProjectedTool _applyCorrelatableAppServerItem({
    required _TrackedTool tool,
    required CodexCorrelatableItemEventDto event,
    bool useAggregatedOutput = false,
  }) {
    if (event case CodexCommandExecutionEventDto(:final command, :final aggregatedOutput)) {
      tool.shellCommand = _rolloutToolMapper.logicalCommandTitle(command: command) ?? tool.shellCommand;
      tool.title ??= tool.shellCommand;
      if (aggregatedOutput != null) {
        final clippedOutput = _rolloutToolMapper.clipOutput(output: aggregatedOutput);
        tool.appServerOutput = clippedOutput;
        if (useAggregatedOutput && clippedOutput != null && clippedOutput.isNotEmpty) {
          tool.rolloutOutput = clippedOutput;
        }
      }
    }
    tool.status = _mergeStatus(
      previous: tool.status,
      current: _rolloutToolMapper.appServerItemStatus(event: event),
    );
    if (tool.status == PluginToolStatus.error && _consumeUserRefused(threadId: event.threadId, itemId: event.itemId)) {
      tool.userRefused = true;
    }
    return tool.snapshot();
  }

  /// Applies image and dynamic-tool app-server evidence. Command and
  /// file-change items take the typed [observeCorrelatableAppServerItem] path.
  CodexProjectedTool? observeUncorrelatedAppServerItem({
    required CodexServerNotification notification,
    required CodexImageGenerationItemDto? imageGeneration,
  }) {
    if (notification.method != "item/started" && notification.method != "item/completed") {
      return null;
    }
    final params = notification.params;
    final item = params["item"];
    if (item is! Map) return null;
    final itemId = _usefulText(value: item["id"]);
    final threadId = _usefulText(value: params["threadId"]);
    if (itemId == null || threadId == null) return null;
    if (imageGeneration != null) {
      final thread = _threads.putIfAbsent(
        threadId,
        _ThreadToolLifecycle.new,
      );
      final generation = _rolloutToolMapper.mapAppServerImageGeneration(
        item: imageGeneration,
        completed: notification.method == "item/completed",
      );
      final generationId = generation.id;
      if (generationId == null) return null;
      final turnId = _usefulText(value: params["turnId"]);
      final tool = thread.tools.putIfAbsent(
        generationId,
        () => _TrackedTool(
          id: generationId,
          tool: "image_generation",
          presentation: const CodexOrdinaryToolPresentation(),
          title: null,
          turnId: turnId,
          chronologySegment: thread.chronologySegment,
          isRolloutCall: false,
          sesoriTool: null,
        ),
      );
      tool.turnId ??= turnId;
      _recordAppServerTime(tool: tool, notification: notification);
      tool.status = _mergeStatus(
        previous: tool.status,
        current: generation.status,
      );
      if (tool.attachments.isEmpty) {
        _mergeAttachments(
          accumulated: tool.attachments,
          current: generation.attachments,
        );
      }
      return tool.snapshot();
    }

    final thread = _threads[threadId];
    if (thread == null) return null;

    if (item["type"] == "dynamicToolCall") {
      final tool = thread.tools[itemId];
      if (tool == null || !tool.hasRolloutResult) return null;
      _recordAppServerTime(tool: tool, notification: notification);
      tool.status = _mergeStatus(
        previous: tool.status,
        current: _appServerStatus(
          raw: item["status"],
          completed: notification.method == "item/completed",
        ),
      );
      return tool.snapshot();
    }
    return null;
  }

  void prepareRolloutReplay({
    required String threadId,
    required Iterable<CodexRolloutLineDto> lines,
  }) {
    final thread = _threads.putIfAbsent(threadId, _ThreadToolLifecycle.new);
    thread.durableImageResults.addAll([
      for (final line in lines)
        if (line
            case CodexRolloutEventMessageLineDto(
              payload: CodexRolloutImageGenerationEndEventDto(:final result),
            )
            when result.isNotEmpty)
          result,
    ]);
  }

  List<CodexProjectedTool> finishRolloutReplay({
    required String threadId,
    required CodexReplayToolDisposition disposition,
  }) {
    final thread = _threads[threadId];
    if (thread == null) return const [];
    return switch (disposition) {
      CodexReplayToolDisposition.preserveRunning => const [],
      CodexReplayToolDisposition.terminalize => _advanceChronologySegment(
        thread: thread,
        includeNonRolloutCalls: true,
        nextTurnId: null,
      ),
    };
  }

  bool shouldReplayLegacyImage({
    required String threadId,
    required CodexRolloutImageGenerationDto image,
  }) {
    final id = image.id?.trim();
    return (id != null && id.isNotEmpty) || !(_threads[threadId]?.durableImageResults.contains(image.result) ?? false);
  }

  void clearThread({required String threadId}) {
    _threads.remove(threadId);
    _retainedCommandsByThread.remove(threadId);
    _userRefusedItemsByThread.remove(threadId);
  }

  /// Settles terminal tools and discards state unless a started item can finish.
  List<CodexProjectedTool> observeTerminalNotification({
    required CodexServerNotification notification,
  }) {
    final threadId = _usefulText(value: notification.params["threadId"]);
    if (threadId == null) return const [];
    final terminalStatus = switch (notification.method) {
      "turn/completed" => _turnCompletionStatus(
        params: notification.params,
      ),
      "error" || "thread/closed" || "thread/status/changed" => PluginToolStatus.error,
      _ => throw ArgumentError.value(
        notification.method,
        "notification.method",
        "Expected a terminal app-server notification",
      ),
    };
    final thread = _threads[threadId];
    final notificationTurnId = _notificationTurnId(
      params: notification.params,
    );
    if (thread?.activeTurnId case final activeTurnId?
        when notificationTurnId != null && activeTurnId != notificationTurnId) {
      return const [];
    }
    _threads.remove(threadId);
    final updates = <CodexProjectedTool>[];
    if (thread != null) {
      for (final tool in thread.tools.values) {
        if (tool.status != PluginToolStatus.running) {
          continue;
        }
        tool.status = terminalStatus;
        updates.add(tool.snapshot());
      }
      if (thread.appServerItemAliases.isNotEmpty) {
        final retainedCommands = _retainedCommandsByThread.putIfAbsent(
          threadId,
          () => {},
        );
        for (final MapEntry(key: itemId, value: canonicalId) in thread.appServerItemAliases.entries) {
          final tool = thread.tools[canonicalId];
          if (tool != null) retainedCommands[itemId] = tool;
        }
        if (retainedCommands.isEmpty) {
          _retainedCommandsByThread.remove(threadId);
        }
      }
    }
    // A refusal whose declined item never arrived can only still be consumed by
    // a retained command that can still complete; drop every other one so the
    // set does not grow over a long-lived session.
    if (_userRefusedItemsByThread[threadId] case final refused?) {
      final retainedItemIds = _retainedCommandsByThread[threadId]?.keys.toSet() ?? const <String>{};
      refused.retainWhere(retainedItemIds.contains);
      if (refused.isEmpty) _userRefusedItemsByThread.remove(threadId);
    }
    return updates;
  }

  void clear() {
    _threads.clear();
    _retainedCommandsByThread.clear();
    _userRefusedItemsByThread.clear();
  }

  List<CodexProjectedTool> _observeRolloutPayload({
    required _ThreadToolLifecycle thread,
    required CodexRolloutResponseItemDto payload,
    required PluginMessageTime? time,
  }) {
    if (payload case final CodexRolloutImageGenerationDto item) {
      final generation = _rolloutToolMapper.mapImageGeneration(item: item);
      final id = generation.id;
      if (id == null) return const [];
      final tool = thread.tools.putIfAbsent(
        id,
        () => _TrackedTool(
          id: id,
          tool: "image_generation",
          presentation: const CodexOrdinaryToolPresentation(),
          title: null,
          turnId: null,
          chronologySegment: thread.chronologySegment,
          isRolloutCall: false,
          sesoriTool: null,
        ),
      );
      tool.time ??= time;
      tool.status = _mergeStatus(
        previous: tool.status,
        current: generation.status,
      );
      _mergeAttachments(
        accumulated: tool.attachments,
        current: generation.attachments,
      );
      return [tool.snapshot()];
    }

    final wait = _rolloutToolMapper.mapWaitCall(payload: payload);
    if (wait != null) {
      thread.internalCalls.add(wait.callId);
      final turnId = wait.turnId ?? thread.activeTurnId;
      final target =
          (turnId == null ? null : thread.visibleCallByCell[_cellKey(turnId: turnId, cellId: wait.cellId)]) ??
          thread.visibleCallByThreadCell[wait.cellId];
      if (target != null) thread.waitTargetByCall[wait.callId] = target;
      thread.waitCellByCall[wait.callId] = wait.cellId;
      return const [];
    }

    final internalCallId = _rolloutToolMapper.internalCallId(payload: payload);
    if (internalCallId != null) {
      thread.internalCalls.add(internalCallId);
      return const [];
    }

    final call = _rolloutToolMapper.mapCall(payload: payload);
    if (call != null) {
      final effectiveTurnId = call.turnId ?? thread.activeTurnId;
      final fileChangePatch = _rolloutToolMapper.codeModeFileChangePatch(
        payload: payload,
      );
      final tool = thread.tools.putIfAbsent(
        call.id,
        () => _TrackedTool(
          id: call.id,
          tool: call.tool,
          presentation: call.presentation,
          title: call.title,
          turnId: effectiveTurnId,
          chronologySegment: thread.chronologySegment,
          isRolloutCall: true,
          sesoriTool: call.sesoriTool,
        ),
      );
      tool.time ??= time;
      tool.title ??= call.title;
      tool.shellCommand = call.shellCommand ?? tool.shellCommand;
      tool.runsSingleCommandOnce = _rolloutToolMapper.runsSingleCommandOnce(payload: payload);
      if (fileChangePatch != null) {
        tool.rolloutOutput ??= _rolloutToolMapper.clipOutput(output: fileChangePatch);
        thread.codeModeFileCallIds.add(call.id);
      }
      Map<String, List<String>>? pendingByTurn;
      if (_rolloutToolMapper.isCommandExecutionCall(payload: payload)) {
        pendingByTurn = thread.pendingShellCallsByTurn;
      } else if (fileChangePatch != null) {
        pendingByTurn = thread.pendingCodeModeFileCallsByTurn;
      } else if (_rolloutToolMapper.isSingleCodeModeCommandExecutionCall(
        payload: payload,
      )) {
        pendingByTurn = thread.pendingCodeModeShellCallsByTurn;
      }
      if (effectiveTurnId != null && pendingByTurn != null) {
        final pending = pendingByTurn.putIfAbsent(effectiveTurnId, () => []);
        if (!pending.contains(call.id) && !thread.appServerItemAliases.containsValue(call.id)) {
          pending.add(call.id);
        }
      }
      return [tool.snapshot()];
    }

    final result = _rolloutToolMapper.mapResult(payload: payload);
    if (result == null) return const [];
    final waitTarget = thread.waitTargetByCall[result.callId];
    if (thread.internalCalls.contains(result.callId) && waitTarget == null) {
      return const [];
    }
    final canonicalId = waitTarget ?? result.callId;
    final tool = thread.tools[canonicalId];
    if (tool == null || !tool.isRolloutCall) return const [];
    tool.time ??= time;

    final cellIds = switch (result) {
      CodexRolloutToolRunningResult(:final cellIds) => cellIds,
      CodexRolloutToolErrorWithRunningCellsResult(:final cellIds) => cellIds,
      CodexRolloutToolCompletedResult() || CodexRolloutToolErrorResult() => const <String>[],
    };
    tool.outstandingCellIds.addAll(cellIds);
    for (final cellId in cellIds) {
      thread.visibleCallByThreadCell[cellId] = canonicalId;
      final turnId = tool.turnId;
      if (turnId != null) {
        thread.visibleCallByCell[_cellKey(turnId: turnId, cellId: cellId)] = canonicalId;
      }
    }

    final waitedCell = thread.waitCellByCall[result.callId];
    if (waitTarget != null &&
        waitedCell != null &&
        (result.status != PluginToolStatus.running || !cellIds.contains(waitedCell))) {
      tool.outstandingCellIds.remove(waitedCell);
    }
    if (result.status != PluginToolStatus.running && waitTarget == null) {
      tool.outstandingCellIds.clear();
    }

    if (!thread.codeModeFileCallIds.contains(canonicalId) || result.status == PluginToolStatus.error) {
      tool.rolloutOutput = _mergeOutput(
        previous: tool.rolloutOutput,
        current: result.output,
      );
    }
    tool.hasRolloutResult = true;
    _mergeAttachments(
      accumulated: tool.attachments,
      current: result.attachments,
    );
    final resultStatus = result.status == PluginToolStatus.completed && tool.outstandingCellIds.isNotEmpty
        ? PluginToolStatus.running
        : result.status;
    tool.status = _mergeStatus(
      previous: tool.status,
      current: resultStatus,
    );
    return [tool.snapshot()];
  }

  List<CodexProjectedTool> _observeRolloutEvent({
    required _ThreadToolLifecycle thread,
    required CodexRolloutEventDto event,
    required PluginMessageTime? time,
  }) {
    return switch (event) {
      CodexRolloutUserMessageEventDto() =>
        thread.activeTurnId == null ? _advanceChronologySegment(thread: thread, nextTurnId: null) : const [],
      CodexRolloutTaskStartedEventDto(:final turnId) => _startTurn(
        thread: thread,
        turnId: turnId,
      ),
      CodexRolloutTaskCompleteEventDto(:final turnId) => _finishTurn(
        thread: thread,
        turnId: turnId,
        status: PluginToolStatus.completed,
      ),
      CodexRolloutTurnAbortedEventDto(:final turnId) => _finishTurn(
        thread: thread,
        turnId: turnId ?? thread.activeTurnId,
        status: PluginToolStatus.error,
      ),
      CodexRolloutItemCompletedEventDto(
        :final turnId,
        item: CodexRolloutCompletedCommandExecutionDto(:final command, :final status),
      ) =>
        _observeCommandOutcome(thread: thread, turnId: turnId, command: command, status: status),
      CodexRolloutItemCompletedEventDto() => const [],
      CodexRolloutImageGenerationEndEventDto() => _observeImageGenerationEnd(
        thread: thread,
        event: event,
        time: time,
      ),
      CodexRolloutThreadRolledBackEventDto() || CodexRolloutUnknownEventDto() => const [],
    };
  }

  /// Marks the call whose command failed. A code-mode script completes whatever
  /// its command did, so its own output cannot tell.
  List<CodexProjectedTool> _observeCommandOutcome({
    required _ThreadToolLifecycle thread,
    required String turnId,
    required String? command,
    required CodexCommandExecutionStatus status,
  }) {
    final tool = _callOfCommand(
      calls: [
        for (final tool in thread.tools.values)
          if (tool.isRolloutCall && tool.turnId == turnId) tool,
      ],
      command: command?.trim(),
    );
    if (tool == null) return const [];
    tool.hasCommandOutcome = true;
    switch (status) {
      case CodexCommandExecutionStatus.failed || CodexCommandExecutionStatus.declined:
        tool.status = PluginToolStatus.error;
        return [tool.snapshot()];
      case CodexCommandExecutionStatus.completed ||
          CodexCommandExecutionStatus.inProgress ||
          CodexCommandExecutionStatus.unknown:
        return const [];
    }
  }

  /// The one of the turn's [calls] that ran [command], or null when that is not
  /// certain: a command's item does not name its call.
  _TrackedTool? _callOfCommand({required List<_TrackedTool> calls, required String? command}) {
    final waiting = calls.where((tool) => !tool.hasCommandOutcome);
    if (command != null) {
      final texts = {command, _rolloutToolMapper.logicalCommandTitle(command: command)};
      if (calls.any((tool) => texts.contains(tool.shellCommand))) {
        return waiting.where((tool) => texts.contains(tool.shellCommand)).singleOrNull;
      }
    }
    // A script whose command its text does not tell takes the outcome only when
    // no other call is open or could still get one.
    final only = waiting
        .where(
          (tool) => tool.status == PluginToolStatus.running || tool.shellCommand != null || tool.runsSingleCommandOnce,
        )
        .singleOrNull;
    return only != null &&
            only.status == PluginToolStatus.running &&
            only.runsSingleCommandOnce &&
            only.shellCommand == null
        ? only
        : null;
  }

  List<CodexProjectedTool> _observeImageGenerationEnd({
    required _ThreadToolLifecycle thread,
    required CodexRolloutImageGenerationEndEventDto event,
    required PluginMessageTime? time,
  }) {
    final generation = _rolloutToolMapper.mapImageGenerationEnd(event: event);
    final id = generation.id;
    if (id == null) return const [];
    final tool = thread.tools.putIfAbsent(
      id,
      () => _TrackedTool(
        id: id,
        tool: "image_generation",
        presentation: const CodexOrdinaryToolPresentation(),
        title: null,
        turnId: null,
        chronologySegment: thread.chronologySegment,
        isRolloutCall: false,
        sesoriTool: null,
      ),
    );
    tool.time ??= time;
    tool.status = _mergeStatus(
      previous: tool.status,
      current: generation.status,
    );
    tool.attachments.clear();
    _mergeAttachments(
      accumulated: tool.attachments,
      current: generation.attachments,
    );
    return [tool.snapshot()];
  }

  List<CodexProjectedTool> _startTurn({
    required _ThreadToolLifecycle thread,
    required String turnId,
  }) {
    final usefulTurnId = _usefulText(value: turnId);
    final updates = _advanceChronologySegment(
      thread: thread,
      nextTurnId: usefulTurnId,
    );
    thread.activeTurnId = usefulTurnId;
    return updates;
  }

  List<CodexProjectedTool> _advanceChronologySegment({
    required _ThreadToolLifecycle thread,
    bool includeNonRolloutCalls = false,
    required String? nextTurnId,
  }) {
    final updates = <CodexProjectedTool>[];
    for (final tool in thread.tools.values) {
      final appliesToCurrentReplay = tool.isRolloutCall
          ? tool.chronologySegment == thread.chronologySegment
          : includeNonRolloutCalls || (nextTurnId != null && tool.turnId != null && tool.turnId != nextTurnId);
      if (!appliesToCurrentReplay || tool.status != PluginToolStatus.running) {
        continue;
      }
      tool.status = PluginToolStatus.error;
      updates.add(tool.snapshot());
    }
    thread
      ..chronologySegment += 1
      ..activeTurnId = null;
    _clearCorrelationState(thread: thread);
    return updates;
  }

  List<CodexProjectedTool> _finishTurn({
    required _ThreadToolLifecycle thread,
    required String? turnId,
    required PluginToolStatus status,
  }) {
    final usefulTurnId = _usefulText(value: turnId);
    final updates = <CodexProjectedTool>[];
    for (final tool in thread.tools.values) {
      if (!tool.isRolloutCall || tool.status != PluginToolStatus.running) {
        continue;
      }
      final applies = tool.turnId == null
          ? (thread.activeTurnId == null || thread.activeTurnId == usefulTurnId) &&
                tool.chronologySegment == thread.chronologySegment
          : tool.turnId == usefulTurnId;
      if (!applies) continue;
      tool.status = status;
      updates.add(tool.snapshot());
    }
    if (thread.activeTurnId == null || thread.activeTurnId == usefulTurnId) {
      thread
        ..activeTurnId = null
        ..chronologySegment += 1;
      _clearCorrelationState(thread: thread);
    }
    return updates;
  }

  void _clearCorrelationState({required _ThreadToolLifecycle thread}) {
    // A command process can outlive an aborted turn. Its alias retires when the
    // app-server eventually emits `item/completed`.
    thread
      ..pendingShellCallsByTurn.clear()
      ..pendingCodeModeShellCallsByTurn.clear()
      ..pendingCodeModeFileCallsByTurn.clear()
      ..codeModeFileCallIds.clear()
      ..visibleCallByCell.clear()
      ..visibleCallByThreadCell.clear()
      ..waitTargetByCall.clear()
      ..waitCellByCall.clear()
      ..internalCalls.clear();
    for (final tool in thread.tools.values) {
      tool.outstandingCellIds.clear();
    }
  }

  PluginToolStatus _appServerStatus({
    required Object? raw,
    required bool completed,
  }) {
    return switch (raw) {
      "failed" || "declined" => PluginToolStatus.error,
      "completed" => PluginToolStatus.completed,
      "inProgress" || "in_progress" => PluginToolStatus.running,
      _ => completed ? PluginToolStatus.completed : PluginToolStatus.running,
    };
  }

  PluginToolStatus _turnCompletionStatus({
    required Map<String, dynamic> params,
  }) {
    final turn = params["turn"];
    final rawStatus = turn is Map ? turn["status"] : null;
    return switch (rawStatus) {
      "failed" || "interrupted" => PluginToolStatus.error,
      _ => PluginToolStatus.completed,
    };
  }

  PluginToolStatus _mergeStatus({
    required PluginToolStatus previous,
    required PluginToolStatus current,
  }) {
    if (previous == PluginToolStatus.error || current == PluginToolStatus.error) {
      return PluginToolStatus.error;
    }
    if (previous == PluginToolStatus.completed || current == PluginToolStatus.completed) {
      return PluginToolStatus.completed;
    }
    return PluginToolStatus.running;
  }

  String? _mergeOutput({
    required String? previous,
    required String? current,
  }) {
    if (previous == null || previous.isEmpty) {
      return _rolloutToolMapper.clipOutput(output: current);
    }
    if (current == null || current.isEmpty) return previous;
    final currentRunes = current.runes.toList(growable: false);
    if (currentRunes.length >= maxToolOutputLength) {
      return String.fromCharCodes(currentRunes.take(maxToolOutputLength));
    }
    return String.fromCharCodes([
      ...previous.runes.take(maxToolOutputLength - currentRunes.length),
      ...currentRunes,
    ]);
  }

  void _mergeAttachments({
    required List<PluginMessageAttachment> accumulated,
    required Iterable<PluginMessageAttachment> current,
  }) {
    final bounded = _rolloutToolMapper.boundAttachments(
      attachments: [...accumulated, ...current],
    );
    accumulated
      ..clear()
      ..addAll(bounded);
  }

  String _cellKey({required String turnId, required String cellId}) => "$turnId\u0000$cellId";

  String? _notificationTurnId({required Map<String, dynamic> params}) {
    final turn = params["turn"];
    return _usefulText(
      value: turn is Map ? turn["id"] : params["turnId"],
    );
  }

  String? _usefulText({required Object? value}) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  void _recordAppServerTime({
    required _TrackedTool tool,
    required CodexServerNotification notification,
  }) {
    final previous = tool.time;
    final created = _milliseconds(value: notification.params["startedAtMs"]) ?? previous?.created;
    if (created == null) return;
    tool.time = PluginMessageTime(
      created: created,
      completed: notification.method == "item/completed"
          ? _milliseconds(value: notification.params["completedAtMs"]) ?? previous?.completed
          : previous?.completed,
    );
  }

  PluginMessageTime? _rolloutTime({required String? raw}) {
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
}

class _ThreadToolLifecycle() {
  final Map<String, _TrackedTool> tools = {};
  final Map<String, List<String>> pendingShellCallsByTurn = {};
  final Map<String, List<String>> pendingCodeModeShellCallsByTurn = {};
  final Map<String, List<String>> pendingCodeModeFileCallsByTurn = {};
  final Set<String> codeModeFileCallIds = {};
  final Map<String, String> visibleCallByCell = {};
  final Map<String, String> visibleCallByThreadCell = {};
  final Map<String, String> waitTargetByCall = {};
  final Map<String, String> waitCellByCall = {};
  final Set<String> internalCalls = {};
  final Map<String, String> appServerItemAliases = {};
  final Set<String> durableImageResults = {};

  String? activeTurnId;
  int chronologySegment = 0;
}

class _TrackedTool({
  required final String id,
  required final String tool,
  required var CodexToolPresentation presentation,
  required var String? title,
  required var String? turnId,
  required final int chronologySegment,
  required final bool isRolloutCall,
  required final String? sesoriTool,
}) {
  PluginToolStatus status = PluginToolStatus.running;
  String? shellCommand;
  String? rolloutOutput;
  String? appServerOutput;
  PluginMessageTime? time;
  bool hasRolloutResult = false;
  bool hasCommandOutcome = false;
  bool runsSingleCommandOnce = false;

  /// Set once the user refused this step through its approval card. It wins
  /// over any raw output for as long as the step is a failure, so a later
  /// rollout result cannot merge Codex's own denial back onto the card.
  bool userRefused = false;
  final List<PluginMessageAttachment> attachments = [];
  final Set<String> outstandingCellIds = {};

  CodexProjectedTool snapshot() => CodexProjectedTool(
    canonicalId: id,
    tool: tool,
    presentation: presentation,
    title: title,
    shellCommand: shellCommand,
    status: status,
    output: userRefused && status == PluginToolStatus.error
        ? PluginPermissionEnd.refusedInSesori.notRunText
        : rolloutOutput ?? appServerOutput,
    time: time,
    attachments: attachments,
    sesoriTool: sesoriTool,
  );
}
