import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" show jsonDecodeMap;

import "../../models/claude_subagent_session_id.dart";
import "../../models/claude_task_notification.dart";
import "../../models/claude_task_status.dart";
import "../../models/claude_tool_use_result.dart";
import "../mappers/claude_sesori_tool_mapper.dart";
import "../mappers/claude_shell_command_mapper.dart";
import "../mappers/claude_task_status_mapping.dart";
import "../mappers/claude_tool_title_mapper.dart";

/// An immutable presentation snapshot of one Claude tool call.
sealed class const ClaudeTrackedTool({
  required final String id,

  /// The rendered session that owns this call's part: the root, or a child
  /// session when the call was made by a sub-agent.
  required final String sessionId,
  required final String messageId,
  required final String name,
  required final Object? input,
  required final PluginToolState state,

  /// Whether this update should emit the session's one-shot diff signal.
  required final bool sessionDiffRequired,

  /// Whether this terminal update invalidates the session's todo projection.
  required final bool todoRefreshRequired,
}) {
  /// The one part shape for this call, shared by live dispatch and replay.
  ///
  /// A task renders only once its input carries the description and prompt
  /// the subtask part requires; while the input is still streaming there is
  /// nothing honest to show, so the caller emits no part.
  PluginMessagePart? toPart() => switch (this) {
    ClaudeTrackedToolCall() => PluginMessagePart.tool(
      id: id,
      sessionID: sessionId,
      messageID: messageId,
      tool: name,
      state: state,
      sesoriTool: ClaudeSesoriToolMapper.map(name: name),
    ),
    ClaudeTrackedTask(:final childSessionId) => switch (input) {
      {"description": final String description, "prompt": final String prompt} => PluginMessagePart.subtask(
        id: id,
        sessionID: sessionId,
        messageID: messageId,
        prompt: prompt,
        description: description,
        // The CLI runs the general-purpose agent when the call names none.
        agent: switch (input) {
          {"subagent_type": final String agent} when agent.isNotEmpty => agent,
          _ => "general-purpose",
        },
        taskState: state,
        childSessionID: childSessionId,
      ),
      _ => null,
    },
  };
}

/// An ordinary tool call, rendered as a tool part.
final class const ClaudeTrackedToolCall({
  required super.id,
  required super.sessionId,
  required super.messageId,
  required super.name,
  required super.input,
  required super.state,
  required super.sessionDiffRequired,
  required super.todoRefreshRequired,
}) extends ClaudeTrackedTool;

/// An `Agent` launch, rendered as a subtask part.
final class const ClaudeTrackedTask({
  /// The sub-agent's transcript id (`agent-<agentId>`) once a task frame or
  /// tool result named it.
  required final String? childSessionId,
  required super.id,
  required super.sessionId,
  required super.messageId,
  required super.name,
  required super.input,
  required super.state,
  required super.sessionDiffRequired,
  required super.todoRefreshRequired,
}) extends ClaudeTrackedTool;

/// A sub-agent run this process started without having seen its launch:
/// Claude resumed an agent whose launching process had exited (idle shutdown,
/// stop, respawn or bridge restart). It has no tile, since the launch's tile
/// keeps its earlier outcome; it moves only the child session's status.
final class const ClaudeResumedTask({
  /// The session whose process reported the run.
  required final String sessionId,
  required final String childSessionId,

  /// The sub-agent's description as the task frame reports it: the CLI reads
  /// it from the agent's meta file, which also supplies its catalog title.
  required final String? title,
});

/// Tracks Claude `tool_use` blocks from their streamed start through the
/// matching `tool_result` block.
///
/// `Agent` calls and background `Bash` commands are tracked as tasks in a
/// second per-session map that survives [beginTurn], because their completion
/// notification arrives after the turn that launched them; only [cancelAll]
/// and [forgetSession] clear it.
final class ClaudeToolTracker() {
  final Map<String, _SessionTools> _sessions = {};

  /// Tasks by tool-use id, across sessions: a nested sub-agent's lifecycle
  /// frames arrive from the root process without the rendered session that
  /// carried its `tool_use`, so tasks resolve by the process-unique tool id
  /// and remember the session that owns their part.
  final Map<String, _TrackedTool> _tasks = {};

  /// Running [ClaudeResumedTask]s by task id. They stay out of [_tasks], so no
  /// tool result or `<task-notification>` envelope can claim them: the
  /// resumed run's envelope names the call that resumed it and stays its own
  /// Automation step, as it does on replay.
  final Map<String, ClaudeResumedTask> _resumedTasks = {};

  ClaudeTrackedTool start({
    required String sessionId,
    required String messageId,
    required int blockIndex,
    required String toolId,
    required String name,
    required Object? input,
  }) {
    final session = _sessions.putIfAbsent(sessionId, _SessionTools.new);
    final block = session.block(messageId: messageId, blockIndex: blockIndex)..toolId = toolId;
    final tool = _track(
      sessionId: sessionId,
      session: session,
      toolId: toolId,
      messageId: messageId,
      name: name,
      input: input,
      status: block.partialInput.isEmpty ? PluginToolStatus.pending : PluginToolStatus.running,
    );
    if (input != null) tool.input = input;
    if (!_isTerminal(tool.status) && block.partialInput.isNotEmpty) tool.status = PluginToolStatus.running;
    return tool.snapshot(sessionDiffRequired: false);
  }

  /// Applies the complete tool block carried by an assistant message.
  ///
  /// Complete assistant messages arrive before `content_block_stop`, so this
  /// enriches the tracked call without treating it as completed.
  ClaudeTrackedTool upsertCompleteBlock({
    required String sessionId,
    required String messageId,
    required int blockIndex,
    required String toolId,
    required String name,
    required Object? input,
  }) {
    final session = _sessions.putIfAbsent(sessionId, _SessionTools.new);
    session.block(messageId: messageId, blockIndex: blockIndex)
      ..toolId = toolId
      ..hasCompleteInput = true;
    final tool = _track(
      sessionId: sessionId,
      session: session,
      toolId: toolId,
      messageId: messageId,
      name: name,
      input: input,
      status: PluginToolStatus.running,
    );
    tool.input = input;
    _trackTask(tool);
    if (!_isTerminal(tool.status)) tool.status = PluginToolStatus.running;
    return tool.snapshot(sessionDiffRequired: false);
  }

  _TrackedTool _track({
    required String sessionId,
    required _SessionTools session,
    required String toolId,
    required String messageId,
    required String name,
    required Object? input,
    required PluginToolStatus status,
  }) {
    final tool = session.tools.putIfAbsent(
      toolId,
      () => _TrackedTool(
        id: toolId,
        sessionId: sessionId,
        messageId: messageId,
        name: name,
        input: input,
        status: status,
      ),
    );
    tool.name = name;
    _trackTask(tool);
    return tool;
  }

  /// Registers [tool] once its input shows it outlives its turn.
  void _trackTask(_TrackedTool tool) {
    if (tool.isTask || tool.isBackgroundCommand) _tasks.putIfAbsent(tool.id, () => tool);
  }

  /// Buffers one `input_json_delta` fragment in wire order.
  ClaudeTrackedTool? appendInput({
    required String sessionId,
    required String messageId,
    required int blockIndex,
    required String partialJson,
  }) {
    final session = _sessions.putIfAbsent(sessionId, _SessionTools.new);
    final block = session.block(messageId: messageId, blockIndex: blockIndex);
    if (partialJson.isNotEmpty) block.partialInput.write(partialJson);
    final toolId = block.toolId;
    if (toolId == null) return null;
    final tool = session.tools[toolId];
    if (tool == null) return null;
    if (!_isTerminal(tool.status)) tool.status = PluginToolStatus.running;
    return tool.snapshot(sessionDiffRequired: false);
  }

  /// Finalizes the buffered input for one content block.
  ClaudeTrackedTool? stopInput({
    required String sessionId,
    required String messageId,
    required int blockIndex,
  }) {
    final session = _sessions[sessionId];
    final block = session?.blocks[messageId]?[blockIndex];
    if (session == null || block == null) return null;
    final toolId = block.toolId;
    if (toolId == null) return null;
    final tool = session.tools[toolId];
    if (tool == null) return null;

    if (!block.hasCompleteInput && block.partialInput.isNotEmpty) {
      try {
        tool.input = jsonDecodeMap(block.partialInput.toString());
      } on FormatException {
        // The exception embeds the partial JSON, which can contain source code
        // or paths and has no diagnostic value beyond the failed decode.
        Log.w(
          "[claude] streamed tool input could not be decoded; retaining the tool without partial input",
        );
      }
    }
    _trackTask(tool);
    if (!_isTerminal(tool.status)) tool.status = PluginToolStatus.running;
    return tool.snapshot(sessionDiffRequired: false);
  }

  /// Applies a normalized `tool_result`. Unknown ids do not create orphan tool
  /// cards because their originating message identity is unavailable.
  ///
  /// For a task the result is a fallback: an async launch never finalizes and
  /// only binds the child id, any other result finalizes per [isError] unless
  /// a task notification already did, and a later notification replaces it.
  ClaudeTrackedTool? complete({
    required String sessionId,
    required String toolId,
    required String? output,
    required bool isError,
    required List<PluginMessageAttachment> attachments,
    required ClaudeToolUseResult result,
  }) {
    final tool = _sessions[sessionId]?.tools[toolId] ?? _tasks[toolId];
    if (tool == null) return null;
    if (tool.isTask) {
      switch (result) {
        case ClaudeToolUseResultAsyncLaunched(:final agentId):
          tool.taskId ??= agentId;
          return _markTaskRunning(tool);
        case ClaudeToolUseResultCompleted(:final agentId):
          tool.taskId ??= agentId;
        case ClaudeToolUseResultAbsent() || ClaudeToolUseResultUnknown():
          break;
      }
      if (tool.notified) return tool.snapshot(sessionDiffRequired: false);
    }
    if (_isTerminal(tool.status)) {
      return tool.snapshot(sessionDiffRequired: false, todoRefreshRequired: false);
    }
    tool
      ..status = isError ? PluginToolStatus.error : PluginToolStatus.completed
      ..output = isError ? null : output
      ..error = isError ? output : null
      ..attachments = List.unmodifiable(attachments);
    final sessionDiffRequired = tool.isEdit && !tool.diffEmitted;
    if (sessionDiffRequired) tool.diffEmitted = true;
    return tool.snapshot(
      sessionDiffRequired: sessionDiffRequired,
      todoRefreshRequired: tool.isTodoWrite,
    );
  }

  /// Binds a `task_started` frame to its launching call.
  ///
  /// Claude can resume the same background agent after it previously stopped.
  /// A repeated start therefore reopens the task rather than leaving its prior
  /// terminal presentation in place.
  ClaudeTrackedTool? taskStarted({required String toolUseId, required String taskId}) {
    final task = _lifecycleTask(toolUseId: toolUseId, taskId: taskId);
    if (task == null) return null;
    task.taskId ??= taskId;
    return _markTaskRunning(task);
  }

  /// The task a typed `task_started` or `task_notification` frame names.
  ///
  /// A `SendMessage` resume reports the `SendMessage` call as the frame's
  /// tool-use id (verified on CLI 2.1.310), so a task the launch already bound
  /// is also found by its task id, the sub-agent id.
  _TrackedTool? _lifecycleTask({required String toolUseId, required String taskId}) =>
      _tasks[toolUseId] ?? _tasks.values.where((task) => task.taskId == taskId).firstOrNull;

  /// Reconciles a replayed task with the resident process's current lifecycle.
  ClaudeTrackedTool? markTaskRunning({required String toolUseId}) {
    final task = _tasks[toolUseId];
    return task == null ? null : _markTaskRunning(task);
  }

  ClaudeTrackedTool _markTaskRunning(_TrackedTool task) {
    task
      ..notified = false
      ..status = PluginToolStatus.running
      ..output = null
      ..error = null
      ..attachments = const [];
    return task.snapshot(sessionDiffRequired: false);
  }

  /// Applies the authoritative terminal notification for a task, replacing
  /// any tool-result fallback. Returns null when the frame names no known
  /// task, so callers keep an unmatched envelope visible.
  ClaudeTrackedTool? taskNotified({
    required String toolUseId,
    required String taskId,
    required ClaudeTaskStatus status,
    required String? summary,
    required String? result,
  }) {
    final task = _lifecycleTask(toolUseId: toolUseId, taskId: taskId);
    if (task == null) return null;
    final mapped = status.toPluginToolStatus();
    task
      ..taskId ??= taskId
      ..notified = true
      ..status = mapped
      ..output = mapped == PluginToolStatus.completed ? _bounded(result ?? summary) : null
      ..error = mapped == PluginToolStatus.error ? _bounded(summary) : null;
    return task.snapshot(sessionDiffRequired: false);
  }

  /// [taskNotified] for a `<task-notification>` envelope; null when it names
  /// no known task, including an envelope without a tool-use id. Only the
  /// tool-use id matches: a `SendMessage`-resumed agent's envelope names the
  /// `SendMessage` call and stays its own row, as it does on replay.
  ClaudeTrackedTool? envelopeNotified({required ClaudeTaskNotification notification}) =>
      switch (notification.toolUseId) {
        final toolUseId? when isKnownTask(toolUseId: toolUseId) => taskNotified(
          toolUseId: toolUseId,
          taskId: notification.taskId,
          status: notification.status,
          summary: notification.summary,
          result: notification.result,
        ),
        _ => null,
      };

  /// Starts a [ClaudeResumedTask] for a sub-agent `task_started` frame that
  /// names no known task.
  ClaudeResumedTask resumedTaskStarted({
    required String sessionId,
    required String taskId,
    required String? title,
  }) => _resumedTasks[taskId] = ClaudeResumedTask(
    sessionId: sessionId,
    childSessionId: ClaudeSubagentSessionId.fromAgentId(taskId),
    title: title,
  );

  /// Ends the resumed run [taskId] names; null when it names none.
  ClaudeResumedTask? resumedTaskEnded({required String taskId}) => _resumedTasks.remove(taskId);

  bool isKnownTask({required String toolUseId}) => _tasks.containsKey(toolUseId);

  ClaudeTrackedTool? task({required String toolUseId}) => _tasks[toolUseId]?.snapshot(sessionDiffRequired: false);

  /// The child session a sub-agent frame's `parent_tool_use_id` belongs to,
  /// once the launching task knows its sub-agent id.
  String? childSessionIdForToolUse({required String toolUseId}) => switch (_tasks[toolUseId]) {
    _TrackedTool(taskId: final id?) => ClaudeSubagentSessionId.fromAgentId(id),
    _ => null,
  };

  /// The tool-use ids of tasks owned by [sessionId] that are still running.
  Set<String> runningTaskToolUseIds({required String sessionId}) => {
    for (final task in _tasks.values)
      if (task.sessionId == sessionId && !_isTerminal(task.status)) task.id,
  };

  /// Marks one running task cancelled; null when it is unknown or already done.
  ClaudeTrackedTool? cancelTask({required String toolUseId}) {
    final task = _tasks[toolUseId];
    if (task == null || _isTerminal(task.status)) return null;
    task.status = PluginToolStatus.cancelled;
    return task.snapshot(sessionDiffRequired: false);
  }

  /// Marks every running task owned by [sessionId] cancelled — the process
  /// that hosted them is gone — and forgets those tasks. Returns the updated
  /// snapshots.
  List<ClaudeTrackedTool> cancelAll({required String sessionId}) {
    final cancelled = [
      for (final toolUseId in runningTaskToolUseIds(sessionId: sessionId)) ?cancelTask(toolUseId: toolUseId),
    ];
    _tasks.removeWhere((_, task) => task.sessionId == sessionId);
    return cancelled;
  }

  /// Ends every resumed run owned by [sessionId], whose process is gone, and
  /// returns them.
  List<ClaudeResumedTask> cancelResumedTasks({required String sessionId}) {
    final cancelled = [
      for (final task in _resumedTasks.values)
        if (task.sessionId == sessionId) task,
    ];
    _resumedTasks.removeWhere((_, task) => task.sessionId == sessionId);
    return cancelled;
  }

  /// Starts a new turn with no retained block or result correlation state.
  void beginTurn({required String sessionId}) => _sessions.remove(sessionId);

  void forgetSession({required String sessionId}) {
    _sessions.remove(sessionId);
    _tasks.removeWhere((_, task) => task.sessionId == sessionId);
    _resumedTasks.removeWhere((_, task) => task.sessionId == sessionId);
  }
}

final class _SessionTools() {
  final Map<String, _TrackedTool> tools = {};
  final Map<String, Map<int, _StreamedToolBlock>> blocks = {};

  _StreamedToolBlock block({required String messageId, required int blockIndex}) =>
      blocks.putIfAbsent(messageId, () => {}).putIfAbsent(blockIndex, _StreamedToolBlock.new);
}

final class _StreamedToolBlock() {
  String? toolId;
  bool hasCompleteInput = false;
  final StringBuffer partialInput = StringBuffer();
}

final class _TrackedTool({
  required final String id,
  required final String sessionId,
  required final String messageId,
  required var String _name,
  required var Object? input,
  required var PluginToolStatus status,
}) {
  String get name => _name;
  set name(String value) {
    _name = value;
    kind = _ClaudeToolKind.parse(value);
  }

  _ClaudeToolKind kind = _ClaudeToolKind.parse(_name);
  String? output;
  String? error;
  List<PluginMessageAttachment> attachments = const [];
  bool diffEmitted = false;

  /// The sub-agent id, once a task frame or tool result named it.
  String? taskId;

  /// Whether a task notification finalized this task; a later tool result
  /// must not overwrite the authoritative status.
  bool notified = false;

  bool get isEdit => kind == _ClaudeToolKind.edit;
  bool get isTodoWrite => kind == _ClaudeToolKind.todoWrite;
  bool get isTask => kind == _ClaudeToolKind.task;

  /// A `run_in_background` shell command, which Claude reports finished
  /// through a task notification naming this call's tool-use id.
  bool get isBackgroundCommand =>
      name.toLowerCase() == "bash" &&
      switch (input) {
        {"run_in_background": true} => true,
        _ => false,
      };

  ClaudeTrackedTool snapshot({required bool sessionDiffRequired, bool todoRefreshRequired = false}) {
    final state = PluginToolState(
      status: status,
      title: ClaudeToolTitleMapper.map(input: input),
      shellCommand: ClaudeShellCommandMapper.map(name: name, input: input),
      output: output,
      error: error,
      attachments: attachments,
    );
    return isTask
        ? ClaudeTrackedTask(
            childSessionId: switch (taskId) {
              final id? => ClaudeSubagentSessionId.fromAgentId(id),
              null => null,
            },
            id: id,
            sessionId: sessionId,
            messageId: messageId,
            name: name,
            input: input,
            state: state,
            sessionDiffRequired: sessionDiffRequired,
            todoRefreshRequired: todoRefreshRequired,
          )
        : ClaudeTrackedToolCall(
            id: id,
            sessionId: sessionId,
            messageId: messageId,
            name: name,
            input: input,
            state: state,
            sessionDiffRequired: sessionDiffRequired,
            todoRefreshRequired: todoRefreshRequired,
          );
  }
}

bool _isTerminal(PluginToolStatus status) => status.isTerminal;

String? _bounded(String? value) =>
    value == null || value.isEmpty ? null : String.fromCharCodes(value.runes.take(maxToolOutputLength));

enum _ClaudeToolKind() {
  edit,
  todoWrite,
  task,
  other;

  static _ClaudeToolKind parse(String raw) => switch (raw.toLowerCase()) {
    "edit" || "multiedit" || "notebookedit" || "write" => edit,
    "todowrite" => todoWrite,
    "agent" || "task" => task,
    _ => other,
  };
}
