import "dart:math" as math;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show maxToolOutputLength;
import "package:sesori_shared/sesori_shared.dart" show SesoriToolDetail, SesoriWorkItemRef;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/mappers/plugin_to_shared_mapping.dart";

import "../../../../repositories/models/sesori_agent.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../repositories/models/work_item.dart";
import "../../../../services/agent_outage_service.dart";
import "../../../../services/sesori_message_service.dart";
import "../../../../services/work_list_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../work/work_list_refusal_formatter.dart";
import "message_tool.dart";
import "undelivered_messages_formatter.dart";

/// Messages between a profile's orchestrator and its agents.
class MessageToolGroup({
  required final SesoriMessageService _messages,
  required final AgentOutageService _outages,
}) implements SesoriToolGroup {
  // Keyed by Freezed's generated class, so a renamed model fails to compile.
  static final SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(
    nestedPlaces: {"_$MessageWorkItemArgument": "work_item."},
    kindFields: {},
  );
  static const WorkListRefusalFormatter _workRefusals = WorkListRefusalFormatter();
  static const UndeliveredMessagesFormatter _undelivered = UndeliveredMessagesFormatter();

  /// How much of a message to an agent its result repeats for the app's line,
  /// at most: [_fitted] shortens it further when the encoded detail line
  /// would pass the [maxToolOutputLength] runes plugins keep of a tool's
  /// output, which would lose the whole line.
  static const _previewLength = 200;

  /// How much of a handed-over work item's name the detail line repeats, so
  /// the line stays within that limit with the preview beside it.
  static const _itemNameLength = 60;

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.messages;

  @override
  String get title => "Messages";

  @override
  String get summary => "Sesori and its agents message each other.";

  @override
  String get instructions =>
      "Sesori and its agents talk only through message_agent and message_sesori. A message arrives in the other's "
      "conversation as a Sesori notice; text you only write in your own reply reaches no one else.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in MessageTool.values) tool.definition];

  /// None: the tool descriptions say enough.
  @override
  SesoriToolGuide? get guide => null;

  @override
  Future<void> start() async {}

  @override
  Future<void> dispose() async {}

  @override
  Future<SesoriToolResult> call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    try {
      return SesoriToolSuccess(
        text: await _call(tool: tool, caller: caller, arguments: arguments),
      );
    } on SesoriMessageRefusedException catch (error) {
      return SesoriToolFailure(text: _refusal(reason: error.reason));
    } on WorkListRefusedException catch (error) {
      return SesoriToolFailure(text: _workRefusals.format(reason: error.reason));
    } on SesoriAgentPausedException catch (error) {
      return SesoriToolFailure(
        text: _pausedRefusal(agent: error.agent, pause: error.pause),
      );
    }
  }

  /// What message_agent returns for [text] sent to an agent, led by the
  /// detail line apps read and handing over [item] when it is set.
  static String sentResult({
    required String agentId,
    required String agentName,
    required String text,
    required SesoriWorkItemRef? item,
    required String messageId,
  }) {
    final workItem = switch (item) {
      final item? => item.copyWith(name: String.fromCharCodes(item.name.runes.take(_itemNameLength))),
      null => null,
    };
    final detail = _fitted(
      text: text.trim().runes.toList(),
      detailOf: ({required preview, required truncated}) => SesoriToolDetail.messageAgent(
        agentId: agentId,
        agentName: agentName,
        preview: preview,
        workItem: workItem,
        truncated: truncated,
        messageId: messageId,
        // Never in the output, which plugins cut; the bridge reads it by
        // [messageId] when it hands the part to apps.
        text: null,
      ),
    );
    final sending = "Your message to $agentName is on its way.";
    return detail.leading(
      text: switch (item) {
        final item? => "$sending Added “${item.name}” (id: ${item.id}) to $agentName's work list.",
        null => sending,
      },
    );
  }

  /// The detail for the longest start of [text], up to [_previewLength]
  /// runes, whose encoded line fits the kept tool output.
  static SesoriToolDetail _fitted({
    required List<int> text,
    required SesoriToolDetail Function({required String preview, required bool truncated}) detailOf,
  }) {
    SesoriToolDetail kept({required int length}) =>
        detailOf(preview: String.fromCharCodes(text.take(length)), truncated: length < text.length);
    // The line ends where the result text, here none, would start.
    bool fits({required int length}) => kept(length: length).leading(text: "").runes.length - 1 <= maxToolOutputLength;
    // The line only grows with the preview, so the longest fit is searched.
    var low = 0;
    var high = math.min(text.length, _previewLength);
    while (low < high) {
      final mid = (low + high + 1) ~/ 2;
      if (fits(length: mid)) {
        low = mid;
      } else {
        high = mid - 1;
      }
    }
    return kept(length: low);
  }

  /// Why a paused agent takes no message, naming who paused it and how it
  /// goes on.
  static String _pausedRefusal({required SesoriAgent agent, required SesoriAgentPause pause}) {
    const resume = "so it takes no messages. Resume it with resume_agent first, then send the message.";
    return switch (pause.pausedBy) {
      SesoriAgentPauser.user =>
        "${agent.name} is paused by the user, so it takes no messages. Only the user can resume it, from the app; "
            "ask them in your chat if it should go on.",
      SesoriAgentPauser.sesori => "${agent.name} is paused by you (${pause.reason}), $resume",
      SesoriAgentPauser.self => "${agent.name} paused itself (${pause.reason}), $resume",
    };
  }

  Future<String> _call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    switch (MessageTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
      case MessageTool.messageAgent:
        final args = _arguments.parse(json: arguments, fromJson: MessageAgentArguments.fromJson);
        final text = requiredToolText(value: args.text, field: "text");
        final sent = await _messages.messageAgent(
          caller: caller,
          agentId: args.agentId,
          text: text,
          workItem: switch (args.workItem) {
            final item? => WorkItemDraft(
              name: requiredToolText(value: item.name, field: "work_item.name"),
              summary: optionalToolText(value: item.summary),
              details: optionalToolText(value: item.details),
              subtasks: [
                for (final text in item.subtasks ?? const <String>[])
                  requiredToolText(value: text, field: "work_item.subtasks"),
              ],
              dutyId: null,
              inboxItemId: null,
            ),
            null => null,
          },
        );
        final result = sentResult(
          agentId: sent.agent.id,
          agentName: sent.agent.name,
          text: text,
          item: switch (sent.item) {
            final item? => SesoriWorkItemRef(id: item.id, name: item.name),
            null => null,
          },
          messageId: sent.messageId,
        );
        return [
          result,
          ?await _outages.messageWaits(agent: sent.agent),
          if (sent.undelivered case final undelivered?)
            _undelivered.format(undelivered: undelivered, recipientName: sent.agent.name),
        ].join(" ");
      case MessageTool.messageSesori:
        final args = _arguments.parse(json: arguments, fromJson: MessageSesoriArguments.fromJson);
        final undelivered = await _messages.messageSesori(
          caller: caller,
          text: requiredToolText(value: args.text, field: "text"),
        );
        const sending = "Your message to Sesori is on its way.";
        return undelivered == null
            ? sending
            : "$sending ${_undelivered.format(undelivered: undelivered, recipientName: "Sesori")}";
    }
  }

  String _refusal({required SesoriMessageRefusal reason}) {
    return switch (reason) {
      SesoriMessageRefusal.notSesori => "Only Sesori and its agents use these tools.",
      SesoriMessageRefusal.orchestratorOnly => "Only Sesori, the orchestrator, can message an agent.",
      SesoriMessageRefusal.agentOnly => "Only an agent can message Sesori.",
      SesoriMessageRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
      SesoriMessageRefusal.textTooLong => "text is longer than ${SesoriMessageService.maxTextLength} characters.",
      SesoriMessageRefusal.noticeMarker =>
        "text cannot contain [SESORI NOTICE], [FOR THE AGENT] or [END SESORI NOTICE]; reword it without them.",
    };
  }
}
