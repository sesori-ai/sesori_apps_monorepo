import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../models/added_mcp_call.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../services/added_tool_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "added_tool.dart";
import "added_tool_text_builder.dart";

/// `list_added_tools` and `call_added_tool`: agents use the tools of the MCP
/// servers the user added in Sesori.
class AddedToolGroup({
  required final AddedToolService _tools,
  required final AddedToolTextBuilder _texts,
}) implements SesoriToolGroup {
  static const SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(nestedPlaces: {}, kindFields: {});

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.addedTools;

  @override
  String get title => "Added tools";

  @override
  String get summary => "Agents use the tools of the MCP servers you added in Sesori.";

  @override
  String get instructions =>
      "list_added_tools lists the tools of other services the user added for you in Sesori, and call_added_tool "
      "calls one.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in AddedTool.values) tool.definition];

  /// None: the tool descriptions say enough.
  @override
  SesoriToolGuide? get guide => null;

  /// Nothing to start: servers are connected on their first use.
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
    final called = AddedTool.values.firstWhere((candidate) => candidate.wireName == tool);
    try {
      switch (called) {
        case AddedTool.listAddedTools:
          final args = _arguments.parse(json: arguments, fromJson: ListAddedToolsArguments.fromJson);
          final wanted = optionalToolText(value: args.tool);
          final listings = await _tools.list(
            caller: caller,
            serverName: optionalToolText(value: args.server),
          );
          return SesoriToolSuccess(
            text: wanted == null ? _texts.list(listings: listings) : _texts.one(tool: wanted, listings: listings),
          );
        case AddedTool.callAddedTool:
          final args = _arguments.parse(json: arguments, fromJson: CallAddedToolArguments.fromJson);
          final toolName = requiredToolText(value: args.tool, field: "tool");
          final (:serverName, :outcome) = await _tools.call(
            caller: caller,
            serverName: requiredToolText(value: args.server, field: "server"),
            tool: toolName,
            arguments: args.arguments ?? const {},
          );
          return switch (outcome) {
            AddedMcpUnknownTool(:final toolNames) => SesoriToolFailure(
              text: _texts.unknownTool(serverName: serverName, tool: toolName, toolNames: toolNames),
            ),
            AddedMcpWrongInputs() => SesoriToolFailure(
              text: _texts.wrongInputs(serverName: serverName, outcome: outcome),
            ),
            AddedMcpCallResult(isError: true) => SesoriToolFailure(
              text: _texts.result(serverName: serverName, result: outcome),
            ),
            AddedMcpCallResult() => SesoriToolSuccess(
              text: _texts.result(serverName: serverName, result: outcome),
            ),
          };
      }
    } on AddedToolException catch (error) {
      final problem = _texts.problem(serverName: error.serverName, problem: error.problem);
      return SesoriToolFailure(
        text: switch ((called, error.problem)) {
          (AddedTool.callAddedTool, AddedToolServerFailed(callMayHaveRun: true)) =>
            "$problem ${AddedToolTextBuilder.mayHaveRun}",
          (AddedTool.callAddedTool, _) => "Nothing was called. $problem",
          (AddedTool.listAddedTools, _) => problem,
        },
      );
    }
  }
}
