import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/learning_repository.dart";
import "../../../../repositories/models/sesori_agent.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../services/sesori_agent_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "agent_tool.dart";
import "sesori_playbook.dart";

/// The roster of a profile: its orchestrator starts, lists and resumes
/// agents, an agent pauses itself, and both read their brief.
class AgentToolGroup({required final SesoriAgentService _agents}) implements SesoriToolGroup {
  static const SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(nestedPlaces: {}, kindFields: {});

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.agents;

  @override
  String get title => "Agents";

  @override
  String get summary => "Sesori starts and manages its long-lived agents.";

  @override
  String get instructions =>
      "In Sesori's own sessions, call get_brief when your conversation starts and again after every compaction: "
      "it holds who you are and your instructions.";

  @override
  List<SesoriToolDefinition> get tools => [for (final tool in AgentTool.values) tool.definition];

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
    } on SesoriAgentRefusedException catch (error) {
      return SesoriToolFailure(text: _refusal(reason: error.reason));
    }
  }

  Future<String> _call({
    required String tool,
    required SesoriToolCaller caller,
    required Map<String, Object?> arguments,
  }) async {
    switch (AgentTool.values.firstWhere((candidate) => candidate.wireName == tool)) {
      case AgentTool.getBrief:
        return _brief(brief: await _agents.brief(caller: caller));
      case AgentTool.listHarnesses:
        final harnesses = await _agents.listHarnesses(caller: caller);
        if (harnesses.isEmpty) return "No harness on this computer can run an agent.";
        return [
          for (final harness in harnesses)
            "- ${harness.name} (harness: ${harness.pluginId})${harness.available ? "" : ", cannot start now"}",
        ].join("\n");
      case AgentTool.createAgent:
        final args = _arguments.parse(json: arguments, fromJson: CreateAgentArguments.fromJson);
        final agent = await _agents.createAgent(
          caller: caller,
          name: requiredToolText(value: args.name, field: "name"),
          role: requiredToolText(value: args.role, field: "role"),
          pluginId: requiredToolText(value: args.harness, field: "harness"),
          model: promptModelArgument(text: optionalToolText(value: args.model)),
          folder: optionalToolText(value: args.folder),
          label: optionalToolText(value: args.label),
        );
        return "Created ${agent.name} (id: ${agent.id}). Its role is saved as its instructions.";
      case AgentTool.listAgents:
        final agents = await _agents.listAgents(caller: caller);
        if (agents.isEmpty) return "Your profile has no agents yet. Start one with create_agent.";
        return [for (final agent in agents) _agentLine(agent: agent)].join("\n");
      case AgentTool.resumeAgent:
        final args = _arguments.parse(json: arguments, fromJson: AgentIdArguments.fromJson);
        final agent = await _agents.resumeAgent(caller: caller, agentId: args.agentId);
        return "Resumed ${agent.name}.";
      case AgentTool.pauseSelf:
        final args = _arguments.parse(json: arguments, fromJson: PauseSelfArguments.fromJson);
        final pause = await _agents.pauseSelf(
          caller: caller,
          reason: requiredToolText(value: args.reason, field: "reason"),
        );
        return "You are paused (${pause.reason}) until Sesori resumes you. End your turn now.";
    }
  }

  String _brief({required SesoriBrief brief}) {
    final member = brief.member;
    final instructions = brief.instructions;
    return [
      switch (member.role) {
        SesoriAgentRole.orchestrator =>
          "You are Sesori, the user's orchestrator on this computer. You start and manage long-lived agents with "
              "the agent tools, and the user talks to you from the Sesori app.",
        SesoriAgentRole.agent =>
          "You are ${member.name}${member.label == null ? "" : " (${member.label})"}, one of Sesori's long-lived "
              "agents. Sesori, the user's orchestrator, gives you your work.",
      },
      if (member.role == SesoriAgentRole.orchestrator) sesoriPlaybook,
      if (member.pause case final pause?) "You are paused (${pause.reason}). Do nothing until Sesori resumes you.",
      if (instructions == null) "You have no instructions yet." else "Your instructions:\n\n$instructions",
      brief.skillIndex ?? "You have no skills yet.",
    ].join("\n\n");
  }

  String _agentLine({required SesoriAgent agent}) {
    return [
      "- ${agent.name} (id: ${agent.id})",
      if (agent.label case final label?) "  label: $label",
      "  harness: ${agent.pluginId}",
      if (agent.pause case final pause?) "  paused: ${pause.reason}" else "  running",
    ].join("\n");
  }

  String _refusal({required SesoriAgentRefusal reason}) {
    return switch (reason) {
      SesoriAgentRefusal.notSesori => "Only Sesori and its agents use these tools.",
      SesoriAgentRefusal.orchestratorOnly => "Only Sesori, the orchestrator, can do this.",
      SesoriAgentRefusal.agentOnly => "Only an agent can pause itself; Sesori cannot be paused.",
      SesoriAgentRefusal.blankName => "name is empty.",
      SesoriAgentRefusal.nameTooLong => "name is longer than ${SesoriAgentService.maxNameLength} characters.",
      SesoriAgentRefusal.nameTaken => "Your profile already has a member of that name; pick another.",
      SesoriAgentRefusal.labelTooLong => "label is longer than ${SesoriAgentService.maxLabelLength} characters.",
      SesoriAgentRefusal.blankRole => "role is empty.",
      SesoriAgentRefusal.roleTooLong => "role is longer than ${LearningRepository.maxInstructionsBytes} bytes.",
      SesoriAgentRefusal.harnessNotEligible => "That harness cannot run an agent. Pick one from list_harnesses.",
      SesoriAgentRefusal.harnessUnavailable => "That harness cannot start a session now.",
      SesoriAgentRefusal.modelNotOffered => "That harness does not offer that model. Leave model out for its default.",
      SesoriAgentRefusal.folderNotAbsolute => "folder must be an absolute path.",
      SesoriAgentRefusal.folderNotFound => "folder does not exist.",
      SesoriAgentRefusal.folderNotDirectory => "folder is not a directory.",
      SesoriAgentRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
      SesoriAgentRefusal.notPaused => "That agent is not paused.",
    };
  }
}
