import "package:sesori_shared/sesori_shared.dart" show SesoriToolDetail;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/mappers/plugin_to_shared_mapping.dart";

import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../services/sesori_message_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "message_tool.dart";

/// Messages between a profile's orchestrator and its agents.
class MessageToolGroup({required final SesoriMessageService _messages}) implements SesoriToolGroup {
  static const SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(nestedPlaces: {}, kindFields: {});

  /// How much of a message to an agent its result repeats for the app's line.
  /// Short enough that the detail line, JSON escaping included, stays within
  /// the 500 runes plugins keep of a tool's output for any ordinary message.
  static const _previewLength = 200;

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
    }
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
        final agent = await _messages.messageAgent(caller: caller, agentId: args.agentId, text: text);
        final detail = SesoriToolDetail.messageAgent(
          agentId: agent.id,
          agentName: agent.name,
          preview: String.fromCharCodes(text.trim().runes.take(_previewLength)),
        );
        return detail.leading(
          text: switch (agent.pause) {
            final pause? =>
              "${agent.name} is paused (${pause.reason}), so your message waits until you resume it with "
                  "resume_agent.",
            null => "Your message to ${agent.name} is on its way.",
          },
        );
      case MessageTool.messageSesori:
        final args = _arguments.parse(json: arguments, fromJson: MessageSesoriArguments.fromJson);
        await _messages.messageSesori(
          caller: caller,
          text: requiredToolText(value: args.text, field: "text"),
        );
        return "Your message to Sesori is on its way.";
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
