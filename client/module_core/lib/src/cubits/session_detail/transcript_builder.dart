import "package:meta/meta.dart";
import "package:sesori_shared/sesori_shared.dart";

/// Where a transcript step is in its lifecycle. A cancelled or unknown tool
/// counts as finished: only a failure carries a signal.
enum TranscriptStepStatus() {
  running,
  finished,
  failed,
}

/// One tool, thinking or sub-agent part inside a [TranscriptGroupBlock].
@immutable
sealed class const TranscriptStep({required final TranscriptStepStatus status}) {
  String get id;
}

final class const TranscriptThinkingStep({
  required final MessagePartReasoning part,

  /// The streamed text while it streams, else the part's own text.
  required final String text,
  required super.status,
}) extends TranscriptStep {
  @override
  String get id => part.id;
}

final class const TranscriptToolStep({
  required final MessagePartTool part,
  required super.status,
}) extends TranscriptStep {
  @override
  String get id => part.id;
}

final class const TranscriptSubAgentStep({
  required final MessagePartSubtask part,

  /// The child session running the sub-agent, or null while none is known.
  required final Session? childSession,
  required super.status,
}) extends TranscriptStep {
  @override
  String get id => part.id;
}

/// One piece of an assistant message's row.
@immutable
sealed class const TranscriptBlock();

/// Parts that render on their own, in order: text, files, agent switches and
/// retries, plus hidden parts that keep attachment runs apart.
final class const TranscriptPartsBlock({required final List<MessagePart> parts}) extends TranscriptBlock;

/// Consecutive tool, thinking, step and sub-agent parts. A group ends at every
/// piece of text, so steps, a sentence and more steps keep their order, and it
/// may span several assistant messages.
final class const TranscriptGroupBlock({
  /// The first grouped part's id, stable while the group grows.
  required final String id,
  required final List<TranscriptStep> steps,
}) extends TranscriptBlock {
  /// What the group's summary counts: every finished thinking block, tool call
  /// and sub-agent is one step. Running steps show as live rows until they
  /// finish.
  List<TranscriptStep> get finishedSteps => [
    for (final step in steps)
      if (step.status != TranscriptStepStatus.running) step,
  ];

  List<TranscriptStep> get runningSteps => [
    for (final step in steps)
      if (step.status == TranscriptStepStatus.running) step,
  ];
}

/// A run of messages between Sesori and its agents, folded into one line that
/// opens in place. It may span several messages, like a group.
final class const TranscriptAgentTalkBlock({
  /// The first line's id, stable while the talk grows.
  required final String id,
  required final List<AgentTalkLine> lines,

  /// The reply to each of [lines] that has one, by the line's id: the next
  /// message the other way between Sesori and the same agent, anywhere later
  /// in the transcript.
  required final Map<String, AgentTalkLine> repliesByLineId,
}) extends TranscriptBlock;

/// One message inside a [TranscriptAgentTalkBlock].
@immutable
sealed class const AgentTalkLine({
  required final String id,

  /// When the transcript message holding it was created, in epoch ms, or null
  /// when the backend gave no time.
  required final int? sentAt,
});

/// An agent's message to Sesori.
final class const AgentTalkFromAgent({
  required super.id,
  required super.sentAt,
  required final String agentId,
  required final String agentName,
  required final String text,
}) extends AgentTalkLine;

/// Sesori's message to an agent.
final class const AgentTalkFromSesori({
  required super.id,
  required super.sentAt,

  /// Who it went to and what it said, or null while the call runs or when the
  /// bridge sent no detail for it.
  required final ({String agentId, String agentName, String text})? message,

  /// The work item the message handed the agent, or null when it handed none
  /// or the bridge did not say.
  required final SesoriWorkItemRef? workItem,

  /// Whether [message]'s text is only the start of what Sesori sent: the
  /// bridge's preview of it, which a longer message fills to the limit, when
  /// the bridge sent no whole text.
  required final bool isPreview,
  required final TranscriptStepStatus status,
}) extends AgentTalkLine;

/// Sesori shared the skill [name] ([skillId]) with everyone in its profile,
/// which the user can undo.
final class const TranscriptSkillShareBlock({
  required final String id,
  required final String skillId,
  required final String name,
}) extends TranscriptBlock;

/// Sesori or an agent started the one-off [task], which has its own session.
final class const TranscriptOneOffTaskBlock({
  required final String id,
  required final SesoriToolDetailStartedOneOffTask task,
}) extends TranscriptBlock;

/// The loaded messages arranged for rendering.
final class const Transcript({
  /// Blocks for each assistant or error message row. A group that spans messages sits
  /// in the row of the message it started in, so later rows may be empty.
  required final Map<String, List<TranscriptBlock>> blocksByMessageId,

  /// The newest running step, which the jump button names while the reader
  /// is scrolled away from it; null when nothing runs.
  required final TranscriptStep? liveStep,

  /// Whether the newest group or agent talk is still open, so a step that
  /// arrives next joins it.
  required final bool endsInOpenGroup,
}) {
  List<TranscriptBlock> blocksFor({required String messageId}) => blocksByMessageId[messageId] ?? const [];
}

/// Groups and counts transcript steps. Pure and stateless: it reads messages
/// and returns blocks, so the message list can run it over whatever it renders,
/// including the snapshot it holds while the reader is scrolled away.
class const TranscriptBuilder() {
  Transcript build({
    required List<MessageWithParts> messages,
    required Map<String, String> streamingText,
    required List<Session> children,
    required Map<String, SessionStatus> childStatuses,
  }) {
    final pendingByMessageId = <String, List<_PendingBlock>>{};
    _OpenGroup? group;
    // While a talk is open, every other step joins one group right after it,
    // so thinking between messages does not split the fold.
    _OpenTalk? talk;
    TranscriptStep? liveStep;

    for (final message in messages) {
      // Whether the message's steps may join the open group, and whether its
      // own last group stays open for the next message's steps.
      final bool joinsGroup;
      final bool leavesGroupOpen;
      switch (message.info) {
        case MessageUser():
          group = null;
          talk = null;
          continue;
        // An agent's message joins the open talk, or starts one in its own
        // row, which then shows nothing else.
        case MessageAssistant(:final SesoriNoticeAgentMessage notice):
          final blocks = pendingByMessageId[message.info.id] = [];
          var open = talk;
          if (open == null) {
            group = null;
            open = talk = _OpenTalk(id: message.info.id, row: blocks);
            blocks.add(open);
          }
          open.lines.addAll(_noticeLines(message: message, notice: notice));
          continue;
        // Automation messages render in their own frame, so their steps never
        // join a group from outside it.
        case MessageAssistant(:final sender):
          joinsGroup = leavesGroupOpen = sender == MessageSender.agent;
        // A stopped or failed turn keeps what it streamed before it ended; its
        // end row closes the turn, so later steps start a group of their own.
        case MessageError():
          joinsGroup = true;
          leavesGroupOpen = false;
      }
      if (!joinsGroup) group = talk = null;
      final blocks = pendingByMessageId[message.info.id] = [];

      for (final part in message.parts) {
        if (part case MessagePartTool(:final state, :final sesoriTool, :final sesoriDetail)) {
          if (sesoriDetail case final SesoriToolDetailStartedOneOffTask task) {
            group = talk = null;
            blocks.add(
              _Ready(
                block: TranscriptOneOffTaskBlock(id: part.id, task: task),
              ),
            );
            continue;
          }
          if (sesoriDetail case SesoriToolDetailShareSkill(:final skillId, :final name)) {
            group = talk = null;
            blocks.add(
              _Ready(
                block: TranscriptSkillShareBlock(id: part.id, skillId: skillId, name: name),
              ),
            );
            continue;
          }
          if (sesoriTool == _messageAgentTool) {
            var open = talk;
            if (open == null) {
              group = null;
              open = talk = _OpenTalk(id: part.id, row: blocks);
              blocks.add(open);
            }
            final status = _toolStatus(status: state.status);
            // The fold's header is live meanwhile; the jump button names the call.
            if (status == TranscriptStepStatus.running) {
              liveStep =
                  _stepFor(
                    part: part,
                    streamingText: streamingText,
                    children: children,
                    childStatuses: childStatuses,
                  ) ??
                  liveStep;
            }
            open.lines.add(
              AgentTalkFromSesori(
                id: part.id,
                sentAt: message.info.time?.created,
                message: switch (sesoriDetail) {
                  SesoriToolDetailMessageAgent(:final agentId, :final agentName, :final text, :final preview) => (
                    agentId: agentId,
                    agentName: agentName,
                    text: text ?? preview,
                  ),
                  null ||
                  SesoriToolDetailShareSkill() ||
                  SesoriToolDetailWatchPr() ||
                  SesoriToolDetailFiledQuestionPage() ||
                  SesoriToolDetailCreatedDuty() ||
                  SesoriToolDetailStartedOneOffTask() ||
                  SesoriToolDetailUnknown() => null,
                },
                workItem: switch (sesoriDetail) {
                  SesoriToolDetailMessageAgent(:final workItem) => workItem,
                  null ||
                  SesoriToolDetailShareSkill() ||
                  SesoriToolDetailWatchPr() ||
                  SesoriToolDetailFiledQuestionPage() ||
                  SesoriToolDetailCreatedDuty() ||
                  SesoriToolDetailStartedOneOffTask() ||
                  SesoriToolDetailUnknown() => null,
                },
                isPreview: switch (sesoriDetail) {
                  SesoriToolDetailMessageAgent(text: null, :final truncated) => truncated,
                  null ||
                  SesoriToolDetailMessageAgent() ||
                  SesoriToolDetailShareSkill() ||
                  SesoriToolDetailWatchPr() ||
                  SesoriToolDetailFiledQuestionPage() ||
                  SesoriToolDetailCreatedDuty() ||
                  SesoriToolDetailStartedOneOffTask() ||
                  SesoriToolDetailUnknown() => false,
                },
                status: status,
              ),
            );
            continue;
          }
        }
        final step = _stepFor(
          part: part,
          streamingText: streamingText,
          children: children,
          childStatuses: childStatuses,
        );
        if (step != null) {
          var open = group;
          if (open == null) {
            open = group = _OpenGroup(id: part.id);
            (talk?.row ?? blocks).add(open);
          }
          open.steps.add(step);
          if (step.status == TranscriptStepStatus.running) liveStep = step;
          continue;
        }
        if (_isHidden(part: part, streamingText: streamingText)) {
          // Hidden parts never end a group, but they still separate the
          // attachment runs of the parts block they fall in.
          if (blocks.lastOrNull case _PendingParts(:final parts)) parts.add(part);
          continue;
        }
        group = talk = null;
        if (blocks.lastOrNull case _PendingParts(:final parts)) {
          parts.add(part);
        } else {
          blocks.add(_PendingParts(parts: [part]));
        }
      }

      if (!leavesGroupOpen) group = talk = null;
    }

    final replies = _replies(
      lines: [
        for (final blocks in pendingByMessageId.values)
          for (final block in blocks)
            if (block case _OpenTalk(:final lines)) ...lines,
      ],
    );
    return Transcript(
      liveStep: liveStep,
      endsInOpenGroup: group != null || talk != null,
      blocksByMessageId: {
        for (final MapEntry(:key, :value) in pendingByMessageId.entries)
          key: [
            for (final block in value)
              switch (block) {
                _PendingParts(:final parts) => TranscriptPartsBlock(parts: List.unmodifiable(parts)),
                _OpenGroup() => block.close(),
                _OpenTalk() => block.close(replies: replies),
                _Ready(:final block) => block,
              },
          ],
      },
    );
  }

  /// The reply to each of [lines], in transcript order, that has one: the
  /// next line the other way with the same agent. A message Sesori failed to
  /// send, or whose recipient is not known, neither has nor is a reply.
  static Map<String, AgentTalkLine> _replies({required List<AgentTalkLine> lines}) {
    final replies = <String, AgentTalkLine>{};
    // Each agent's lines still waiting for a reply, all going one way.
    final waiting = <String, List<AgentTalkLine>>{};
    for (final line in lines) {
      final agentId = switch (line) {
        AgentTalkFromAgent(:final agentId) => agentId,
        AgentTalkFromSesori(status: TranscriptStepStatus.failed) || AgentTalkFromSesori(message: null) => null,
        AgentTalkFromSesori(message: (:final agentId, agentName: _, text: _)?) => agentId,
      };
      if (agentId == null) continue;
      final open = waiting[agentId] ?? [];
      if (open.firstOrNull case final first? when (first is AgentTalkFromAgent) != (line is AgentTalkFromAgent)) {
        for (final asked in open) {
          replies[asked.id] = line;
        }
        open.clear();
      }
      open.add(line);
      waiting[agentId] = open;
    }
    return replies;
  }

  /// The bridge's name for Sesori's tool that messages one of its agents.
  static const _messageAgentTool = "message_agent";

  /// One line per message of an agent-message notice. Its summary joins the
  /// messages with a rule; when the pieces do not match the messages, the
  /// summary is one line.
  static List<AgentTalkLine> _noticeLines({
    required MessageWithParts message,
    required SesoriNoticeAgentMessage notice,
  }) {
    final summary = [
      for (final part in message.parts)
        if (part case MessagePartText(:final text)) text,
    ].join();
    final pieces = summary.split(sesoriAgentMessageSeparator);
    final messages = pieces.length == notice.messageIds.length
        ? [for (final (index, id) in notice.messageIds.indexed) (id: id, text: pieces[index])]
        : [(id: message.info.id, text: summary)];
    final sentAt = message.info.time?.created;
    return [
      for (final (:id, :text) in messages)
        switch (notice.direction) {
          SesoriMessageDirection.toSesori => AgentTalkFromAgent(
            id: id,
            sentAt: sentAt,
            agentId: notice.agentId,
            agentName: notice.agentName,
            text: text,
          ),
          SesoriMessageDirection.toAgent => AgentTalkFromSesori(
            id: id,
            sentAt: sentAt,
            message: (agentId: notice.agentId, agentName: notice.agentName, text: text),
            // A notice names no work item; Sesori's own call does.
            workItem: null,
            isPreview: false,
            status: TranscriptStepStatus.finished,
          ),
        },
    ];
  }

  /// The child session a sub-agent runs in.
  ///
  /// A backend that names it on the part is authoritative, so only the id is
  /// matched then; its absence is normal while the child is still being
  /// published. Backends that name no child fall back to matching the
  /// description against child titles.
  Session? childSessionFor({required MessagePartSubtask part, required List<Session> children}) {
    if (part.childSessionID case final childSessionID?) {
      return children.where((child) => child.id == childSessionID).firstOrNull;
    }
    if (children.isEmpty) return null;
    // If there's only one child, it's likely the one.
    if (children.length == 1) return children.first;

    final description = part.description.isNotEmpty
        ? part.description
        : part.prompt.isNotEmpty
        ? part.prompt
        : null;
    if (description == null) return null;

    final exact = children.where((child) => child.title == description).firstOrNull;
    if (exact != null) return exact;

    final lower = description.toLowerCase();
    final caseInsensitive = children.where((child) => child.title?.toLowerCase() == lower).firstOrNull;
    if (caseInsensitive != null) return caseInsensitive;

    return children.where((child) {
      final title = child.title?.toLowerCase();
      return title != null && (title.contains(lower) || lower.contains(title));
    }).firstOrNull;
  }

  TranscriptStep? _stepFor({
    required MessagePart part,
    required Map<String, String> streamingText,
    required List<Session> children,
    required Map<String, SessionStatus> childStatuses,
  }) {
    switch (part) {
      case MessagePartTool(:final state):
        return TranscriptToolStep(
          part: part,
          status: _toolStatus(status: state.status),
        );
      case MessagePartReasoning(:final text):
        final streaming = streamingText[part.id];
        if (streaming != null) {
          return TranscriptThinkingStep(part: part, text: streaming, status: TranscriptStepStatus.running);
        }
        if (text.isEmpty) return null;
        return TranscriptThinkingStep(part: part, text: text, status: TranscriptStepStatus.finished);
      case MessagePartSubtask(:final taskState):
        final childSession = childSessionFor(part: part, children: children);
        final TranscriptStepStatus status;
        if (taskState != null) {
          // A backend that reports the sub-agent's own lifecycle is authoritative.
          status = _toolStatus(status: taskState.status);
        } else if (childSession != null) {
          status = switch (childStatuses[childSession.id]) {
            SessionStatusBusy() || SessionStatusRetry() => TranscriptStepStatus.running,
            SessionStatusIdle() || null => TranscriptStepStatus.finished,
          };
        } else {
          status = TranscriptStepStatus.finished;
        }
        return TranscriptSubAgentStep(part: part, childSession: childSession, status: status);
      case MessagePartText() ||
          MessagePartFile() ||
          MessagePartAgent() ||
          MessagePartRetry() ||
          MessagePartStepStart() ||
          MessagePartStepFinish() ||
          MessagePartSnapshot() ||
          MessagePartPatch() ||
          MessagePartCompaction():
        return null;
    }
  }

  /// Whether [part] shows nothing, so it neither ends a group nor starts a
  /// parts block. Empty reasoning never reaches here; it is dropped as a step.
  bool _isHidden({required MessagePart part, required Map<String, String> streamingText}) => switch (part) {
    MessagePartText(:final text) => text.trim().isEmpty && !streamingText.containsKey(part.id),
    MessagePartFile(:final attachment) => attachment is MessageAttachmentUnknown,
    MessagePartReasoning() ||
    MessagePartStepStart() ||
    MessagePartStepFinish() ||
    MessagePartSnapshot() ||
    MessagePartPatch() => true,
    MessagePartAgent() ||
    MessagePartRetry() ||
    MessagePartCompaction() ||
    MessagePartTool() ||
    MessagePartSubtask() => false,
  };

  static TranscriptStepStatus _toolStatus({required ToolStatus status}) => switch (status) {
    ToolStatus.pending || ToolStatus.running => TranscriptStepStatus.running,
    ToolStatus.error => TranscriptStepStatus.failed,
    ToolStatus.completed || ToolStatus.cancelled || ToolStatus.unknown => TranscriptStepStatus.finished,
  };
}

/// A block still being built.
sealed class const _PendingBlock();

/// A parts block still collecting parts; frozen into [TranscriptPartsBlock].
final class const _PendingParts({required final List<MessagePart> parts}) extends _PendingBlock;

/// A group still collecting steps; frozen into [TranscriptGroupBlock].
final class _OpenGroup({required final String id}) extends _PendingBlock {
  final List<TranscriptStep> steps = [];

  TranscriptGroupBlock close() => TranscriptGroupBlock(id: id, steps: List.unmodifiable(steps));
}

/// A talk still collecting lines; frozen into [TranscriptAgentTalkBlock]. It
/// keeps the [row] it sits in, where the steps between its lines group.
final class _OpenTalk({required final String id, required final List<_PendingBlock> row}) extends _PendingBlock {
  final List<AgentTalkLine> lines = [];

  TranscriptAgentTalkBlock close({required Map<String, AgentTalkLine> replies}) => TranscriptAgentTalkBlock(
    id: id,
    lines: List.unmodifiable(lines),
    repliesByLineId: {
      for (final line in lines) line.id: ?replies[line.id],
    },
  );
}

/// A block that is complete as soon as it is read.
final class const _Ready({required final TranscriptBlock block}) extends _PendingBlock;
