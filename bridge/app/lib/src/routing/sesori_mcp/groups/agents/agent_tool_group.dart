import "package:sesori_shared/sesori_shared.dart"
    show PromptModel, ProviderListResponse, SesoriToolDetail, SessionVariant;
import "package:sesori_tool_interface/sesori_tool_interface.dart";

import "../../../../repositories/learning_repository.dart";
import "../../../../repositories/mappers/plugin_to_shared_mapping.dart";
import "../../../../repositories/models/agent_worktree.dart";
import "../../../../repositories/models/harness_start_blocker.dart";
import "../../../../repositories/models/sesori_agent.dart";
import "../../../../repositories/models/sesori_tool_group_ids.dart";
import "../../../../repositories/models/work_item.dart";
import "../../../../services/agent_outage_service.dart";
import "../../../../services/agent_worktree_service.dart";
import "../../../../services/harness_account_not_found_exception.dart";
import "../../../../services/one_off_task_service.dart";
import "../../../../services/outside_session_service.dart";
import "../../../../services/sesori_agent_account_choice.dart";
import "../../../../services/sesori_agent_service.dart";
import "../../models/sesori_mcp_tool_arguments.dart";
import "../messages/undelivered_messages_formatter.dart";
import "agent_tool.dart";
import "sesori_playbook.dart";

/// The roster of a profile: its orchestrator starts, lists, resumes and
/// retires agents, an agent pauses itself, and both read their brief and
/// make the git worktrees they work in and start one-off tasks.
class AgentToolGroup({
  required final SesoriAgentService _agents,
  required final OutsideSessionService _outsideSessions,
  required final AgentWorktreeService _worktrees,
  required final AgentOutageService _outages,
  required final OneOffTaskService _oneOffTasks,
}) implements SesoriToolGroup {
  static const String _addedServersHeading =
      "Services the user added for you. list_added_tools shows their tools, call_added_tool uses one. Using them for "
      "your work is approved; only publishing or sending something that people outside see follows the ask-first rule "
      "above:";

  static const SesoriToolArgumentParser _arguments = SesoriToolArgumentParser(nestedPlaces: {}, kindFields: {});
  static const UndeliveredMessagesFormatter _undelivered = UndeliveredMessagesFormatter();

  @override
  SesoriToolGroupId get id => SesoriToolGroupIds.agents;

  @override
  String get title => "Agents";

  @override
  String get summary => "Sesori starts and manages its long-lived agents.";

  @override
  String get instructions =>
      "In Sesori's own sessions, call get_brief when your conversation starts and again after every compaction: "
      "it holds who you are and your instructions. Prefer create_worktree for git worktrees; Sesori removes one once "
      "its PR merged, it is clean and your work is done. If your instructions name another worktree folder, follow "
      "them.";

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
    } on SesoriHarnessUnavailableException catch (error) {
      return SesoriToolFailure(
        text: "That harness cannot start a session now: ${_blockerText(blocker: error.blocker)}.",
      );
    } on OutsideSessionRefusedException catch (error) {
      return SesoriToolFailure(text: _outsideSessionRefusal(reason: error.reason));
    } on OneOffTaskLimitException catch (error) {
      return SesoriToolFailure(
        text:
            "${OneOffTaskService.maxWorking} one-off tasks work on this computer already: "
            "${error.working.map((name) => "“$name”").join(", ")}. Start this one once one of them is done.",
      );
    } on SesoriAgentMoveRefusedException catch (error) {
      return SesoriToolFailure(text: _moveRefusal(reason: error.reason));
    } on AgentWorktreeRefusedException catch (error) {
      return SesoriToolFailure(text: _worktreeRefusal(reason: error.reason));
    } on HarnessAccountNotFoundException catch (error) {
      return SesoriToolFailure(
        text: await _unknownAccount(caller: caller, pluginId: error.pluginId),
      );
    }
  }

  /// Refuses an account [pluginId] lacks, naming the ones it has.
  Future<String> _unknownAccount({required SesoriToolCaller caller, required String pluginId}) async {
    final harnesses = await _agents.listHarnesses(caller: caller);
    final accounts = [
      for (final (:harness, blocker: _, :accounts) in harnesses)
        if (harness.pluginId == pluginId)
          for (final account in accounts) "${account.label} (account: ${account.id})",
    ];
    if (accounts.isEmpty) return "That harness has no such account; it has no added accounts.";
    return "That harness has no such account. Its accounts: ${accounts.join(", ")}.";
  }

  /// The model and effort arguments of a new session.
  ({PromptModel? model, SessionVariant? variant}) _modelPick({required String? model, required String? effort}) {
    final picked = promptModelArgument(text: optionalToolText(value: model));
    final variant = optionalToolText(value: effort);
    if (picked == null && variant != null) {
      throw const InvalidToolArguments(reason: "effort needs a model. Give model too, or leave effort out.");
    }
    return (model: picked, variant: variant == null ? null : SessionVariant(id: variant));
  }

  /// Each model [providers] can run now as `provider/model`, with its efforts.
  String _modelsText({required ProviderListResponse? providers}) {
    if (providers == null) return "  Its models could not be read now.";
    final models = [
      for (final provider in providers.items)
        for (final model in provider.models.values)
          if (model.isAvailable)
            [
              "  - ${provider.id}/${model.id}",
              if (model.variants.isNotEmpty) "; efforts: ${model.variants.join(", ")}",
              if (model.defaultVariant case final variant?) " (default: $variant)",
            ].join(),
    ];
    return models.isEmpty ? "  It lists no models now." : ["  Models:", ...models].join("\n");
  }

  String _moveRefusal({required SesoriAgentMoveRefusal reason}) {
    return switch (reason) {
      SesoriAgentMoveRefusal.agentGone => "Your profile has no such agent. Find ids with list_agents.",
      SesoriAgentMoveRefusal.unknownProfile => "No profile has that id. Find ids with list_profiles.",
      SesoriAgentMoveRefusal.profileArchived => "That profile is archived, so it takes no agents.",
      SesoriAgentMoveRefusal.sameProfile => "That agent is in that profile already.",
      SesoriAgentMoveRefusal.nameTaken =>
        "A member of that profile has the agent's name already. Agents of one profile need distinct names.",
    };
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
        final args = _arguments.parse(json: arguments, fromJson: ListHarnessesArguments.fromJson);
        final pluginId = optionalToolText(value: args.harness);
        final providers = pluginId == null ? null : await _agents.listModels(caller: caller, pluginId: pluginId);
        final harnesses = await _agents.listHarnesses(caller: caller);
        if (harnesses.isEmpty) return "No harness on this computer can run an agent.";
        return [
          for (final (:harness, :blocker, :accounts) in harnesses)
            if (pluginId == null || harness.pluginId == pluginId)
              [
                "- ${harness.name} (harness: ${harness.pluginId})",
                if (blocker != null) ", cannot start now: ${_blockerText(blocker: blocker)}",
                if (accounts.isNotEmpty)
                  "; accounts: ${[for (final account in accounts) "${account.label} (account: ${account.id})"].join(", ")}",
              ].join(),
          if (pluginId != null) _modelsText(providers: providers),
        ].join("\n");
      case AgentTool.createAgent:
        final args = _arguments.parse(json: arguments, fromJson: CreateAgentArguments.fromJson);
        final (:model, :variant) = _modelPick(model: args.model, effort: args.effort);
        final agent = await _agents.createAgent(
          caller: caller,
          name: requiredToolText(value: args.name, field: "name"),
          role: requiredToolText(value: args.role, field: "role"),
          pluginId: requiredToolText(value: args.harness, field: "harness"),
          model: model,
          variant: variant,
          folder: optionalToolText(value: args.folder),
          label: optionalToolText(value: args.label),
          accountId: optionalToolText(value: args.account),
        );
        return "Created ${agent.name} (id: ${agent.id}). Its role is saved as its instructions.";
      case AgentTool.startOneOffTask:
        final args = _arguments.parse(json: arguments, fromJson: StartOneOffTaskArguments.fromJson);
        final (:model, :variant) = _modelPick(model: args.model, effort: args.effort);
        final name = requiredToolText(value: args.name, field: "name");
        if (name.length > OneOffTaskService.maxNameLength) {
          throw const InvalidToolArguments(
            reason: "name is longer than ${OneOffTaskService.maxNameLength} characters. Shorten it.",
          );
        }
        final session = await _oneOffTasks.start(
          caller: caller,
          name: name,
          prompt: requiredToolText(value: args.prompt, field: "prompt"),
          pluginId: requiredToolText(value: args.harness, field: "harness"),
          accountId: optionalToolText(value: args.account),
          model: model,
          variant: variant,
          folder: optionalToolText(value: args.folder),
        );
        return SesoriToolDetail.startedOneOffTask(
          sessionId: session.id,
          projectId: session.projectID,
          name: name,
          harnessName: _agents.harnessName(pluginId: session.pluginId),
        ).leading(
          text:
              "Started (session_id: ${session.id}). Its answer comes to you as a notice when it is done. Go on with "
              "other work or end your turn; don't poll.",
        );
      case AgentTool.listAgents:
        final agents = await _agents.listAgents(caller: caller);
        if (agents.isEmpty) return "Your profile has no agents yet. Start one with create_agent.";
        return [
          for (final (:agent, :undelivered) in agents) ...[
            _agentLine(agent: agent),
            ...await _statusLines(agent: agent),
            if (undelivered != null) "  ${_undelivered.format(undelivered: undelivered, recipientName: agent.name)}",
          ],
        ].join("\n");
      case AgentTool.updateAgent:
        final args = _arguments.parse(json: arguments, fromJson: UpdateAgentArguments.fromJson);
        final name = optionalToolText(value: args.name);
        final label = optionalToolText(value: args.label);
        if (name == null && label == null) throw const InvalidToolArguments(reason: "Give name, label or both.");
        final agent = await _agents.updateAgent(caller: caller, agentId: args.agentId, name: name, label: label);
        return "Updated the agent:\n${_agentLine(agent: agent)}";
      case AgentTool.setAgentModel:
        final args = _arguments.parse(json: arguments, fromJson: SetAgentModelArguments.fromJson);
        final model = promptModelArgument(text: optionalToolText(value: args.model));
        final effort = optionalToolText(value: args.effort);
        final harness = optionalToolText(value: args.harness);
        final accountId = optionalToolText(value: args.account);
        final account = switch ((accountId, args.computerLogin ?? false)) {
          (final String _, true) => throw const InvalidToolArguments(
            reason: "Give account or computer_login, not both.",
          ),
          (final String id, false) => SesoriAgentAccountChoice.named(accountId: id),
          (null, true) => const SesoriAgentAccountChoice.computerLogin(),
          (null, false) => const SesoriAgentAccountChoice.keep(),
        };
        final (:agent, :moved, account: runsOnAccount) = await _agents.setAgentModel(
          caller: caller,
          agentId: args.agentId,
          model: model,
          variant: effort == null ? null : SessionVariant(id: effort),
          pluginId: harness,
          account: account,
        );
        final runsOn = model == null
            ? "the harness's default model"
            : "${model.providerID}/${model.modelID} at "
                  "${effort == null ? "the model's default effort" : "$effort effort"}";
        // The login it runs on now: a move falls back to the computer's own one when the account was removed.
        final onAccount = switch (runsOnAccount) {
          SesoriAgentNamedAccount(accountId: final id) => " on the account $id",
          SesoriAgentComputerLogin() => " on the computer's own login",
          SesoriAgentKeepAccount() => "",
        };
        if (moved) {
          return "${agent.name} moved to $harness$onAccount in a new conversation and runs on $runsOn. It was told to "
              "read its brief and go on with its open work.";
        }
        if (model == null) return "${agent.name} runs$onAccount from its next turn.";
        return "${agent.name} runs on $runsOn$onAccount from its next turn.";
      case AgentTool.pauseAgent:
        final args = _arguments.parse(json: arguments, fromJson: PauseAgentArguments.fromJson);
        final (:agent, :pause, :stopped) = await _agents.pauseAgent(
          caller: caller,
          agentId: args.agentId,
          reason: requiredToolText(value: args.reason, field: "reason"),
        );
        // The agent as it was before the call, and the pause that holds: one
        // already there, or the user's that landed first, stays.
        final paused = switch ((agent.pause, pause.pausedBy)) {
          (null, SesoriAgentPauser.sesori) => "Paused ${agent.name}. Resume it with resume_agent.",
          _ => "${agent.name} was already ${_pausedText(pause: pause)}; that pause stays.",
        };
        return stopped
            ? paused
            : "$paused It takes no new work, but its current turn could not be stopped; "
                  "call pause_agent again to retry.";
      case AgentTool.resumeAgent:
        final args = _arguments.parse(json: arguments, fromJson: AgentIdArguments.fromJson);
        final agent = await _agents.resumeAgent(caller: caller, agentId: args.agentId);
        return "Resumed ${agent.name}.";
      case AgentTool.retireAgent:
        final args = _arguments.parse(json: arguments, fromJson: AgentIdArguments.fromJson);
        return _retirementText(
          retirement: await _agents.retireAgent(caller: caller, agentId: args.agentId),
        );
      case AgentTool.mergeAgent:
        final args = _arguments.parse(json: arguments, fromJson: MergeAgentArguments.fromJson);
        final merge = await _agents.mergeAgent(caller: caller, agentId: args.agentId, intoAgentId: args.intoAgentId);
        return "Merging ${merge.source.name} into ${merge.target.name}: ${merge.source.name} is writing its handoff "
            "summary. You get a notice once ${merge.target.name} has it, or if the merge fails.";
      case AgentTool.listProfiles:
        final (:profiles, :ownProfileId) = await _agents.listProfiles(caller: caller);
        return [
          for (final profile in profiles)
            [
              "- ${profile.name} (id: ${profile.id})",
              if (profile.id == ownProfileId) ", yours",
              if (profile.archivedAt != null) ", archived",
            ].join(),
        ].join("\n");
      case AgentTool.moveAgent:
        final args = _arguments.parse(json: arguments, fromJson: MoveAgentArguments.fromJson);
        final request = await _agents.moveAgent(caller: caller, agentId: args.agentId, toProfileId: args.toProfileId);
        return "Asked the user to approve moving ${request.agent.name} to ${request.target.name} on the page "
            "${request.page.page.id}. Nothing moves until they decide; you get a notice with the outcome.";
      case AgentTool.listOutsideSessions:
        final args = _arguments.parse(json: arguments, fromJson: ListOutsideSessionsArguments.fromJson);
        final list = await _outsideSessions.list(
          caller: caller,
          pluginId: optionalToolText(value: args.harness),
          folder: optionalToolText(value: args.folder),
          limit: (args.limit ?? OutsideSessionService.defaultLimit).clamp(1, OutsideSessionService.maxLimit),
          rescan: args.rescan ?? false,
        );
        return _outsideSessionsText(list: list);
      case AgentTool.createAgentFromSession:
        final args = _arguments.parse(json: arguments, fromJson: CreateAgentFromSessionArguments.fromJson);
        final agent = await _agents.createAgentFromSession(
          caller: caller,
          sessionId: requiredToolText(value: args.sessionId, field: "session_id"),
          name: requiredToolText(value: args.name, field: "name"),
          role: requiredToolText(value: args.role, field: "role"),
          label: optionalToolText(value: args.label),
        );
        return "${agent.name} (id: ${agent.id}) now owns that session. Its role is saved as its instructions.";
      case AgentTool.createWorktree:
        final args = _arguments.parse(json: arguments, fromJson: CreateWorktreeArguments.fromJson);
        final worktree = await _worktrees.createWorktree(
          caller: caller,
          folder: optionalToolText(value: args.folder),
          branch: args.branch,
          base: optionalToolText(value: args.base),
        );
        return "Made a worktree on ${worktree.branch} at ${worktree.path}. Work there; Sesori removes it once its pull "
            "request merged, it is clean and your work is done.";
      case AgentTool.listWorktrees:
        final args = _arguments.parse(json: arguments, fromJson: ListWorktreesArguments.fromJson);
        final listings = await _worktrees.listWorktrees(
          caller: caller,
          agentId: optionalToolText(value: args.agentId),
        );
        if (listings.isEmpty) return "No worktrees made with create_worktree.";
        return [for (final listing in listings) _worktreeLine(listing: listing)].join("\n");
      case AgentTool.removeWorktree:
        final args = _arguments.parse(json: arguments, fromJson: RemoveWorktreeArguments.fromJson);
        return switch (await _worktrees.removeWorktree(caller: caller, path: args.path)) {
          AgentWorktreeRemovable() => "Removed the worktree at ${args.path}. Its branch stays.",
          AgentWorktreeFolderGone() => "Its folder was already gone, so Sesori stopped tracking it.",
          AgentWorktreeKept(:final reason) => "Kept the worktree at ${args.path}: ${_keepReasonText(reason: reason)}.",
        };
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
      switch (member.role) {
        SesoriAgentRole.orchestrator => sesoriPlaybook,
        SesoriAgentRole.agent => sesoriAgentPlaybook,
      },
      if (member.pause case final pause?)
        switch (pause.pausedBy) {
          SesoriAgentPauser.user => "The user paused you. Do nothing until you are resumed.",
          SesoriAgentPauser.sesori => "Sesori paused you (${pause.reason}). Do nothing until you are resumed.",
          SesoriAgentPauser.self => "You paused yourself (${pause.reason}). Do nothing until you are resumed.",
        },
      if (instructions == null) "You have no instructions yet." else "Your instructions:\n\n$instructions",
      if (brief.openWork.isNotEmpty)
        ["Your open work:", for (final item in brief.openWork) _openWorkLine(item: item)].join("\n"),
      brief.skillIndex ?? "You have no skills yet.",
      // After the playbook, which holds the ask-first rule it names.
      if (brief.addedServers.isNotEmpty)
        [
          _addedServersHeading,
          for (final server in brief.addedServers) "- $server",
        ].join("\n"),
    ].join("\n\n");
  }

  String _openWorkLine({required WorkItem item}) {
    final open = item.subtasks.where((subtask) => subtask.completedAt == null).length;
    final blocked = switch (item.state) {
      WorkItemBlocked(:final block) => ", blocked: ${block.reason}",
      WorkItemOpen() || WorkItemCompleted() => "",
    };
    return "- ${item.name} (id: ${item.id})"
        "${item.subtasks.isEmpty ? "" : ", $open of ${item.subtasks.length} subtasks open"}$blocked";
  }

  String _retirementText({required SesoriAgentRetirement retirement}) {
    final name = retirement.agent.name;
    return [
      "Retired $name.",
      if (retirement.duties.isEmpty)
        "$name owned no duties."
      else
        [
          "$name's duties are yours now; give each to another agent with update_duty, or delete it:",
          for (final duty in retirement.duties) "- ${duty.name} (id: ${duty.id})",
        ].join("\n"),
      ?retirement.inboxItemsLine,
      if (retirement.openWork.isNotEmpty)
        [
          "These open items stay on $name's list as history; add what still matters to another agent's list:",
          for (final item in retirement.openWork) _openWorkLine(item: item),
        ].join("\n"),
    ].join("\n\n");
  }

  String _agentLine({required SesoriAgent agent}) {
    return [
      "- ${agent.name} (id: ${agent.id})",
      if (agent.label case final label?) "  label: $label",
      "  harness: ${agent.pluginId}",
      if (agent.pause case final pause?) "  ${_pausedText(pause: pause)}" else "  running",
    ].join("\n");
  }

  /// The login an agent runs on, and why it can't work if so.
  Future<List<String>> _statusLines({required SesoriAgent agent}) async {
    final (:account, :outage) = await _outages.statusOf(agent: agent);
    return ["  account: $account", if (outage != null) "  $outage"];
  }

  /// Who paused an agent, and why when Sesori or the agent gave a reason.
  static String _pausedText({required SesoriAgentPause pause}) => switch (pause.pausedBy) {
    SesoriAgentPauser.user => "paused by the user",
    SesoriAgentPauser.sesori => "paused by Sesori (${pause.reason})",
    SesoriAgentPauser.self => "paused by itself (${pause.reason})",
  };

  String _outsideSessionsText({required OutsideSessionList list}) {
    final stillImporting = list.importStillRunning
        ? "A rescan is still importing; call again in a minute for the sessions it brings."
        : null;
    return [
      ?stillImporting,
      if (list.sessions.isEmpty)
        "No sessions started outside Sesori match."
      else
        [for (final outside in list.sessions) _outsideSessionLine(outside: outside)].join("\n"),
    ].join("\n\n");
  }

  String _outsideSessionLine({required OutsideSession outside}) {
    final session = outside.session;
    final lastActivity = switch (session.time) {
      final time? => DateTime.fromMillisecondsSinceEpoch(time.updated, isUtc: true).toIso8601String(),
      null => "unknown",
    };
    return [
      "- ${session.title ?? "Untitled"} (session_id: ${session.id})",
      "  harness: ${session.pluginId}",
      "  folder: ${session.directory}",
      "  last activity: $lastActivity",
      if (outside.running) "  running" else "  idle",
    ].join("\n");
  }

  String _outsideSessionRefusal({required OutsideSessionRefusal reason}) {
    return switch (reason) {
      OutsideSessionRefusal.notSesori => "Only Sesori and its agents use these tools.",
      OutsideSessionRefusal.orchestratorOnly => "Only Sesori, the orchestrator, can do this.",
      OutsideSessionRefusal.folderNotAbsolute => "folder must be an absolute path.",
      OutsideSessionRefusal.unknownHarness => "No harness has that id. Find harness ids with list_harnesses.",
      OutsideSessionRefusal.unknownSession =>
        "No imported session has that id. Find ids with list_outside_sessions, or pass rescan when it is new.",
      OutsideSessionRefusal.notRootSession => "That session is a subagent of another session; hand over its parent.",
      OutsideSessionRefusal.sessionArchived => "That session is archived.",
      OutsideSessionRefusal.sessionIsSesoris =>
        "That session is already Sesori's: an orchestrator's or an agent's, of this profile or another.",
    };
  }

  String _worktreeLine({required AgentWorktreeListing listing}) {
    return [
      "- ${listing.worktree.branch}",
      "  path: ${listing.worktree.path}",
      "  made by: ${listing.agent.name}",
      "  ${_verdictText(verdict: listing.verdict)}",
    ].join("\n");
  }

  String _verdictText({required AgentWorktreeVerdict verdict}) => switch (verdict) {
    AgentWorktreeRemovable() => "would remove",
    AgentWorktreeFolderGone() => "would forget: its folder is gone",
    AgentWorktreeKept(:final reason) => "kept: ${_keepReasonText(reason: reason)}",
  };

  String _keepReasonText({required AgentWorktreeKeepReason reason}) => switch (reason) {
    AgentWorktreeKeepReason.outsideRoot => "outside Sesori's worktrees folder",
    AgentWorktreeKeepReason.otherAgentInside => "another agent's session works in it",
    AgentWorktreeKeepReason.agentPaused => "its agent is paused",
    AgentWorktreeKeepReason.agentRunning => "its agent is working",
    AgentWorktreeKeepReason.agentHasOpenWork => "its agent has open work",
    AgentWorktreeKeepReason.uncommittedChanges => "uncommitted changes",
    AgentWorktreeKeepReason.ownEnvFiles =>
      "an ignored .env file in it is missing from the main checkout or differs there; "
          "save what is needed, then delete that file",
    AgentWorktreeKeepReason.commitsOnNoBranch => "commits on no branch",
    AgentWorktreeKeepReason.noPullRequest => "no PR for its branch",
    AgentWorktreeKeepReason.pullRequestOpen => "PR not merged",
    AgentWorktreeKeepReason.pullRequestClosed => "PR closed without merging",
    AgentWorktreeKeepReason.commitsAfterMerge => "commits after the PR merged",
    AgentWorktreeKeepReason.pullRequestUnchecked => "could not check its PR",
    AgentWorktreeKeepReason.removalFailed => "git could not remove it",
  };

  String _worktreeRefusal({required AgentWorktreeRefusal reason}) {
    return switch (reason) {
      AgentWorktreeRefusal.notSesori => "Only Sesori and its agents use these tools.",
      AgentWorktreeRefusal.orchestratorOnly => "Only Sesori, the orchestrator, can list another agent's worktrees.",
      AgentWorktreeRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
      AgentWorktreeRefusal.blankBranch => "branch is empty.",
      AgentWorktreeRefusal.folderNotAbsolute => "folder must be an absolute path.",
      AgentWorktreeRefusal.folderNotFound => "folder does not exist.",
      AgentWorktreeRefusal.folderNotDirectory => "folder is not a directory.",
      AgentWorktreeRefusal.projectless => "You work in no project; pass folder, the git repository to use.",
      AgentWorktreeRefusal.notGitRepository =>
        "That folder is not a git repository with at least one commit, or git isn't installed on this computer.",
      AgentWorktreeRefusal.pathTaken =>
        "Something is already at that branch's worktree path; list_worktrees shows the worktrees you made.",
      AgentWorktreeRefusal.noBase => "The default branch could not be found; pass base.",
      AgentWorktreeRefusal.gitFailed =>
        "git could not add the worktree, for example because the branch is checked out in another worktree or "
            "base is not a commit.",
      AgentWorktreeRefusal.unknownWorktree =>
        "You made no worktree at that path with create_worktree; list_worktrees shows the ones you made.",
    };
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
      SesoriAgentRefusal.modelNotOffered =>
        "That harness does not offer that model. list_harnesses with harness lists its models.",
      SesoriAgentRefusal.effortNotOffered =>
        "That model does not offer that effort. Leave effort out for the model's default.",
      SesoriAgentRefusal.folderNotAbsolute => "folder must be an absolute path.",
      SesoriAgentRefusal.folderNotFound => "folder does not exist.",
      SesoriAgentRefusal.folderNotDirectory => "folder is not a directory.",
      SesoriAgentRefusal.unknownAgent => "Your profile has no agent of that id. Find ids with list_agents.",
      SesoriAgentRefusal.notPaused => "That agent is not paused.",
      SesoriAgentRefusal.pausedByUser =>
        "The user paused that agent, so only they can resume it, from the app. Ask them in your chat if it should go "
            "on.",
      SesoriAgentRefusal.sameAgent => "An agent cannot be merged into itself.",
      SesoriAgentRefusal.modelRequired => "Give a model, a harness, an account, or several.",
      SesoriAgentRefusal.sameHarness => "The agent runs on that harness already.",
      SesoriAgentRefusal.turnNotStopped =>
        "The agent's running turn did not stop, so it stays on its harness. Try again in a moment.",
      SesoriAgentRefusal.moveInProgress => "The agent is moving to another harness already.",
      SesoriAgentRefusal.agentMoved =>
        "The agent moved to another conversation meanwhile, so nothing changed. Check it with list_agents and try "
            "again.",
      SesoriAgentRefusal.processKept =>
        "The agent's harness process is still held, so it stays on its account. Try again in a moment.",
      SesoriAgentRefusal.targetPaused =>
        "The agent to merge into is paused; it must be resumed first (resume_agent, or the user if they paused it).",
    };
  }

  /// Why a harness cannot start now, and what gets it going, for Sesori to
  /// pass on to the user.
  String _blockerText({required HarnessStartBlocker blocker}) {
    const settings = "in the Sesori app under Settings > Harnesses";
    return switch (blocker) {
      HarnessStartBlocker.installing => "it is still installing; try again once it finishes",
      HarnessStartBlocker.notInstalled => "it is not installed; the user can install it $settings",
      HarnessStartBlocker.outdated => "its installed version is too old; the user can update it $settings",
      HarnessStartBlocker.signInRequired => "it needs sign-in; the user can sign in $settings",
      HarnessStartBlocker.unusable =>
        "it is installed but cannot be used on this computer; the user can check it $settings",
      HarnessStartBlocker.failed => "it failed to start; the user can restart it $settings",
      HarnessStartBlocker.stopping => "it is stopping or restarting; try again shortly",
      HarnessStartBlocker.turnedOff => "it is turned off; the user can turn it on $settings",
      HarnessStartBlocker.checking => "it is still being checked; try again shortly",
      HarnessStartBlocker.setupUnknown => "its setup could not be checked; the user can check it $settings",
    };
  }
}
