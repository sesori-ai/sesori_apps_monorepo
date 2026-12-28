import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../models/added_mcp_call.dart";
import "../../../../repositories/models/added_mcp_server.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../repositories/models/todo.dart";
import "../../../../services/added_mcp_setup_service.dart";
import "../../../../services/added_tool_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "added_server_text_builder.dart";
import "added_tool.dart";
import "added_tool_text_builder.dart";

/// Agents use the tools of the MCP servers the user added in Sesori, and Sesori
/// decides which agents may.
class AddedToolGroup({
  required final AddedToolService _tools,
  required final AddedToolTextBuilder _texts,
  required final AddedMcpSetupService _setup,
  required final AddedServerTextBuilder _serverTexts,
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
        case AddedTool.requestAddedServer:
          final args = _arguments.parse(json: arguments, fromJson: RequestAddedServerArguments.fromJson);
          final todo = await _request(caller: caller, args: args);
          return SesoriToolSuccess(text: _serverTexts.requested(todo: todo));
        case AddedTool.updateAddedServer:
          final args = _arguments.parse(json: arguments, fromJson: UpdateAddedServerArguments.fromJson);
          final giveTo = args.giveTo ?? const [];
          final takeFrom = args.takeFrom ?? const [];
          final toAll = args.allAgents ?? false;
          final purpose = optionalToolText(value: args.purpose);
          if (toAll && (giveTo.isNotEmpty || takeFrom.isNotEmpty)) {
            throw const InvalidToolArguments(reason: "Give all_agents, or give_to and take_from, not both.");
          }
          if (!toAll && giveTo.isEmpty && takeFrom.isEmpty && purpose == null) {
            throw const InvalidToolArguments(reason: "Give all_agents, give_to, take_from or purpose.");
          }
          final use = await _setup.updateServer(
            caller: caller,
            serverName: requiredToolText(value: args.server, field: "server"),
            toAll: toAll,
            giveTo: giveTo,
            takeFrom: takeFrom,
            purpose: purpose,
          );
          return SesoriToolSuccess(text: _serverTexts.use(use: use));
      }
    } on AddedMcpSetupRefusedException catch (error) {
      return SesoriToolFailure(text: _serverTexts.refusal(refusal: error.refusal));
    } on AddedMcpRefusedException catch (error) {
      return SesoriToolFailure(text: _serverTexts.notStorable(refusal: error.refusal));
    } on AddedToolException catch (error) {
      final problem = _texts.problem(serverName: error.serverName, problem: error.problem);
      return SesoriToolFailure(
        text: switch ((called, error.problem)) {
          (AddedTool.callAddedTool, AddedToolServerFailed(callMayHaveRun: true)) =>
            "$problem ${AddedToolTextBuilder.mayHaveRun}",
          (AddedTool.callAddedTool, _) => "Nothing was called. $problem",
          (AddedTool.listAddedTools || AddedTool.requestAddedServer || AddedTool.updateAddedServer, _) => problem,
        },
      );
    }
  }

  Future<Todo> _request({required SesoriToolCaller caller, required RequestAddedServerArguments args}) async {
    final name = requiredToolText(value: args.name, field: "name");
    final address = requiredToolText(value: args.address, field: "address");
    final why = requiredToolText(value: args.why, field: "why");
    final needsKey = switch (args.signIn) {
      "none" => false,
      "key" => true,
      "browser" => throw const InvalidToolArguments(
        reason: "A service that signs in through the browser can't be added yet.",
      ),
      _ => throw const InvalidToolArguments(reason: "sign_in must be none or key."),
    };
    final toAll = args.allAgents ?? false;
    final agentIds = args.agentIds ?? const [];
    final purpose = optionalToolText(value: args.purpose);
    if (args.changeAddress ?? false) {
      if (toAll || agentIds.isNotEmpty || purpose != null) {
        throw const InvalidToolArguments(
          reason: "With change_address, leave out all_agents, agent_ids and purpose; update_added_server sets those.",
        );
      }
      return await _setup.requestAddressChange(
        caller: caller,
        name: name,
        address: address,
        needsKey: needsKey,
        why: why,
      );
    }
    if (toAll == agentIds.isNotEmpty) {
      throw const InvalidToolArguments(reason: "Give all_agents or agent_ids, one of them.");
    }
    return await _setup.requestServer(
      caller: caller,
      name: name,
      address: address,
      needsKey: needsKey,
      toAll: toAll,
      agentIds: agentIds,
      purpose: requiredToolText(value: purpose ?? "", field: "purpose"),
      why: why,
    );
  }
}
