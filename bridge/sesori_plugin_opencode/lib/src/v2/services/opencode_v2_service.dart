import "dart:async";
import "dart:io" show Directory, FileSystemException, HttpStatus;

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;

import "../mappers/v2_form_answer_mapper.dart";
import "../mappers/v2_form_answer_validator.dart";
import "../models/openapi/form_info.g.dart";
import "../models/openapi/form_reply.g.dart";
import "../models/openapi/permission_request.g.dart";
import "../models/openapi/permission_source.g.dart";
import "../models/v2_agent_names.dart";
import "../models/v2_event.g.dart";
import "../models/v2_execution_interrupt_reason.dart";
import "../models/v2_message_filter.dart";
import "../repositories/opencode_v2_activity_tracker.dart";
import "../repositories/opencode_v2_command_echo_tracker.dart";
import "../repositories/opencode_v2_compaction_tracker.dart";
import "../repositories/opencode_v2_repository.dart";
import "../repositories/opencode_v2_turn_usage_tracker.dart";
import "../repositories/v2_message_mapper.dart";
import "../repositories/v2_model_mapper.dart";
import "../sse/v2_event_mapper.dart";
import "v2_mcp_authentication_service.dart";
import "v2_sesori_tools_service.dart";

/// The transport consumer serializes refresh and event handling. This service
/// owns their orchestration, not a stream, queue, transcript cache or lifecycle.
class OpenCodeV2Service({
  required final OpenCodeV2Repository _repository,
  required final OpenCodeV2ActivityTracker _tracker,
  required final OpenCodeV2CompactionTracker _compactions,
  required final OpenCodeV2CommandEchoTracker _commandEchoes,
  required final OpenCodeV2TurnUsageTracker _turnUsage,
  required final V2EventMapper _mapper,
  required final V2ModelMapper _modelMapper,
  required final V2FormAnswerMapper _formAnswerMapper,
  required final V2FormAnswerValidator _formAnswerValidator,
  required final V2McpAuthenticationService _mcpAuthentication,

  /// Null when the OpenCode server predates client MCP.
  required final V2SesoriToolsService? _sesoriTools,

  /// Whether a folder can be read without an OS privacy prompt.
  required final PathAccessGuard _pathAccess,
}) {
  static const compactionCommandName = "compact";
  static const _anthropicProviderId = "anthropic";
  static const _folderReadDelay = Duration(milliseconds: 250);

  /// About 15 s, which leaves a send time to answer within the app's 30 s.
  static const _folderLoadReads = 60;

  /// About 5 s.
  static const _emptyModelsReads = 20;

  /// The owner OpenCode names for a form of an MCP server, which belongs to a
  /// folder and no session.
  static const _folderFormSessionId = "global";

  /// The messages admitted to each session since its last turn ended. Null
  /// stands for those of a turn that began while no event could tell of them.
  final Map<String, Set<String?>> _turnMessageIds = {};

  /// The messages sent from here without a prompt id, which their id would name.
  final Set<String> _unnamedMessageIds = {};

  /// The forms of MCP servers given to a chat: its root session, and the
  /// folder OpenCode keeps the form in.
  final Map<String, ({String rootSessionId, String directory})> _folderForms = {};

  PluginWorkState get workState => _tracker.workState;

  /// Replaces the activity baseline and returns the status changes it reveals.
  /// After a stream gap, a turn that ended unseen settles as its terminal event
  /// would have: idle, then its newest assistant message.
  Future<List<BridgeSseEvent>> coldStart() async {
    _tracker.invalidateBaseline();
    // Live state is read after the slow metadata read, so sessions and folders
    // that another client starts or loads meanwhile are still included.
    final sessions = await _repository.getSessionMetadata();
    // Query only loaded folders: a directory-scoped read would load (and keep
    // loaded) a folder that cannot hold pending input anyway.
    final (active, directories) = await shared.wait2(
      _repository.getActiveSessionIds(),
      _repository.getLoadedDirectories(),
    );
    _sesoriTools?.reconnect(loaded: directories);
    final pending = await Future.wait(directories.map((directory) => _pendingInput(directory: directory)));
    final changes = _tracker.seed(
      sessions: sessions,
      activeSessionIds: active,
      permissions: [for (final (permissions, _) in pending) ...permissions],
      forms: [for (final (_, forms) in pending) ...forms],
    );
    _turnMessageIds
      ..clear()
      ..addEntries(active.map((id) => MapEntry(id, {null})));
    _folderForms.removeWhere((id, _) => !_tracker.forms.any((form) => form.id == id));
    for (final (_, forms) in pending) {
      for (final form in forms) {
        if (_folderForms[form.id] case (:final rootSessionId, directory: _)) {
          _tracker.rememberForm(form: form.copyWith(sessionID: rootSessionId));
        }
      }
    }
    final leftBehind = _declineLeftBehind();
    // A session that started after the listing has no metadata, and the
    // activity summary cannot place a session without it.
    await Future.wait([
      for (final id in _tracker.workingSessionIds)
        if (id != _folderFormSessionId && _tracker.session(sessionId: id) == null) _rememberSession(sessionId: id),
    ]);
    final settled = await Future.wait(
      changes.entries.map(
        (change) async => [
          _mapper.mapStatus(sessionId: change.key, status: change.value),
          if (change.value is PluginSessionStatusIdle) ..._endedTurnUsage(sessionId: change.key),
          if (change.value is PluginSessionStatusIdle) ...await _latestReply(sessionId: change.key),
        ],
      ),
    );
    return [...leftBehind, for (final events in settled) ...events];
  }

  List<BridgeSseEvent> _endedTurnUsage({required String sessionId}) => [
    if (_turnUsage.takeTurn(sessionId: sessionId) case final usage?) BridgeSseTurnUsage(usage: usage),
  ];

  Future<List<BridgeSseEvent>> _latestReply({required String sessionId}) async {
    final directory = _tracker.session(sessionId: sessionId)?.directory;
    if (directory == null) return const [];
    try {
      final message = await _repository.getLatestMessage(
        sessionId: sessionId,
        filter: V2MessageFilter.assistant,
        directory: directory,
      );
      return message == null ? const [] : _mapper.mapMissedReply(message: message);
    } catch (error, stack) {
      // The baseline is already in place; a missing reply must not fail the refresh.
      Log.w("OpenCode v2 reply snapshot failed for $sessionId after a refresh", error, stack);
      return const [];
    }
  }

  Future<(List<PermissionRequest>, List<FormInfo>)> _pendingInput({required String directory}) async {
    try {
      return await shared.wait2(
        _repository.getPendingPermissions(directory: directory),
        _repository.getPendingForms(directory: directory),
      );
    } on PluginOperationException catch (error) {
      // OpenCode keeps sessions whose folder was deleted and answers 404 for that
      // folder. It can hold no pending input, so it must not fail the baseline
      // and with it the event stream for every other session.
      if (error.statusCode != 404) rethrow;
      Log.w("OpenCode v2 skipped pending input for missing directory $directory", error);
      return (const <PermissionRequest>[], const <FormInfo>[]);
    }
  }

  void reset() {
    _tracker.reset();
    _compactions.reset();
    _commandEchoes.reset();
    _turnMessageIds.clear();
    _unnamedMessageIds.clear();
    _turnUsage.reset();
  }

  void invalidateBaseline() => _tracker.invalidateBaseline();

  Future<PluginMcpAuthenticationOperation> beginMcpAuthentication({required PluginMcpServerTarget target}) async {
    final directory = await _mcpDirectory(scope: target.scope);
    if (directory == null) {
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.unsupportedScope,
      );
    }
    return await _mcpAuthentication.begin(directory: directory, target: target);
  }

  Future<PluginMcpActionEffectScope> forgetMcpAuthentication({required PluginMcpServerTarget target}) async {
    final directory = await _mcpDirectory(scope: target.scope);
    if (directory == null) {
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.unsupportedScope,
      );
    }
    return await _mcpAuthentication.forget(directory: directory, target: target);
  }

  Future<void> disposeMcpAuthentication() => _mcpAuthentication.dispose();
  bool get carriesSesoriTools => _sesoriTools != null;

  Future<void> disposeSesoriTools() async => await _sesoriTools?.dispose();
  Future<PluginMcpInventoryResult> getMcpInventory({required PluginMcpScope scope}) async {
    try {
      final directory = await _mcpDirectory(scope: scope);
      if (directory == null) {
        return const PluginMcpInventoryUnavailable(
          reason: PluginMcpInventoryUnavailableReason.unsupportedScope,
          message: "Open MCP from a project or session.",
        );
      }
      return await _repository.getMcpInventory(directory: directory, scope: scope);
    } on Exception catch (error, stackTrace) {
      return PluginMcpInventoryReadFailed(cause: error, causeStackTrace: stackTrace);
    }
  }

  Future<PluginMcpActionResult> executeMcpServerAction({
    required PluginMcpServerTarget target,
    required PluginMcpServerAction action,
  }) async {
    try {
      final directory = await _mcpDirectory(scope: target.scope);
      if (directory == null) {
        return const PluginMcpActionUnavailable(reason: PluginMcpActionUnavailableReason.unsupportedScope);
      }
      final inventory = await _repository.getMcpInventory(directory: directory, scope: target.scope);
      if (!inventory.entries.whereType<PluginMcpServerSnapshot>().any(
        (server) => server.target.serverKey == target.serverKey,
      )) {
        return const PluginMcpActionUnavailable(reason: PluginMcpActionUnavailableReason.targetNotFound);
      }
      switch (action) {
        case PluginMcpServerAction.reconnect || PluginMcpServerAction.enable:
          await _repository.connectMcpServer(directory: directory, name: target.serverKey);
        case PluginMcpServerAction.disable:
          await _repository.disconnectMcpServer(directory: directory, name: target.serverKey);
      }
      return const PluginMcpActionCompleted(effectScope: PluginMcpActionEffectScope.project);
    } on Exception catch (error, stackTrace) {
      return PluginMcpActionFailed(cause: error, causeStackTrace: stackTrace);
    }
  }

  Future<String?> _mcpDirectory({required PluginMcpScope scope}) async => switch (scope) {
    PluginMcpHarnessScope() => null,
    PluginMcpProjectScope(:final projectId) => await _realPath(directory: projectId),
    PluginMcpSessionScope(:final sessionId) => await _repository.getSessionDirectory(sessionId: sessionId),
  };

  Future<List<PluginProject>> getProjects() => _repository.getProjects();
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({required PluginCatalogCancellationSignal cancellation}) =>
      _repository.readCatalogSnapshot(cancellation: cancellation);
  // The project keeps the path the user opened.
  Future<PluginProject> getProject({required String projectId}) async =>
      (await _repository.getProject(directory: await _listingPath(directory: projectId)))
          .copyWith(directory: projectId);
  Future<List<PluginAgent>> getAgents({required String projectId}) async {
    final directory = await _realPath(directory: projectId);
    await _folderLoad(directory: directory);
    return await _repository.getAgents(directory: directory);
  }

  Future<PluginProvidersResult> getProviders({required String projectId}) async {
    final directory = await _realPath(directory: projectId);
    await _folderLoad(directory: directory);
    return await _listedProviders(directory: directory);
  }

  Future<List<PluginSession>> getChildSessions({required String sessionId}) =>
      _repository.getChildSessions(sessionId: sessionId);
  Future<List<PluginMessageWithParts>> getMessages({required String sessionId}) =>
      _repository.getMessages(sessionId: sessionId);

  /// Lets a taken-over session's folder list Sesori's agent tools when its
  /// socket was opened before Sesori had a profile. Never throws.
  Future<PluginSessionRelease> releaseSession({required String sessionId}) async {
    final tools = _sesoriTools;
    if (tools == null) return PluginSessionRelease.notHeld;
    tools.forgetStaleGrant(sessionId: sessionId);
    final String directory;
    try {
      directory = await _directory(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      // A session OpenCode no longer has leaves nothing to wait for.
      if (error case PluginOperationException(statusCode: HttpStatus.notFound)) return PluginSessionRelease.notHeld;
      Log.w("OpenCode v2 could not find the folder of session $sessionId", error, stackTrace);
      return PluginSessionRelease.kept;
    }
    try {
      return await tools.releaseFor(
        directory: directory,
        // The tracker also counts a prompt OpenCode accepted but does not
        // list as active yet, as [compactIfQuiet] does.
        folderBusy: () async {
          final working = {..._tracker.workingSessionIds, ...await _repository.getActiveSessionIds()};
          final directories = await Future.wait([for (final id in working) _directoryIfKnown(sessionId: id)]);
          return directories.contains(directory);
        },
      );
    } on Object catch (error, stackTrace) {
      Log.w("OpenCode v2 could not refresh the Sesori tools of session $sessionId", error, stackTrace);
      return PluginSessionRelease.kept;
    }
  }

  /// The folder of [sessionId], or null when OpenCode no longer has it, so a
  /// session deleted meanwhile does not fail the busy-folder check.
  Future<String?> _directoryIfKnown({required String sessionId}) async {
    try {
      return await _directory(sessionId: sessionId);
    } on PluginOperationException catch (error) {
      if (error.statusCode == HttpStatus.notFound) return null;
      rethrow;
    }
  }

  Future<PluginSessionSelection> getSessionSelection({required String sessionId}) =>
      _repository.getSessionSelection(sessionId: sessionId);

  Future<List<PluginSession>> getSessions({required String projectId}) async =>
      await _repository.getSessions(directory: await _listingPath(directory: projectId));

  Future<Map<String, PluginSessionStatus>> getSessionStatuses() async => {
    for (final id in await _repository.getActiveSessionIds())
      id: _tracker.status(sessionId: id) ?? const PluginSessionStatus.busy(),
  };

  Future<DateTime?> newestTurnFinishedAt({required String sessionId}) =>
      _repository.newestTurnFinishedAt(sessionId: sessionId);

  /// Starts a native compaction of [sessionId] unless it runs or waits for an
  /// answer, and returns whether it started. The check runs directly before
  /// the request, with no catalog or selection read between them.
  Future<bool> compactIfQuiet({required String sessionId, required String promptId}) async {
    final active = await _repository.getActiveSessionIds();
    if (active.contains(sessionId) || _tracker.workingSessionIds.contains(sessionId)) return false;
    await _repository.compact(sessionId: sessionId, promptId: promptId);
    return true;
  }

  Future<Set<String>> interruptActiveWork() async {
    final ids = _tracker.workingSessionIds;
    await Future.wait([for (final id in ids) _repository.interrupt(sessionId: id, resume: false)]);
    return ids;
  }

  Future<List<PluginCommand>> getCommands({required String? projectId}) async {
    final directory = projectId == null ? null : await _realPath(directory: projectId);
    if (directory != null) await _folderLoad(directory: directory);
    final (commands, skills) = await shared.wait2(
      _repository.getCommands(directory: directory),
      _repository.getSkills(directory: directory),
    );
    final names = {for (final command in commands) command.name};
    return [
      ...commands,
      if (!names.contains(compactionCommandName)) PluginCommand.compaction(name: compactionCommandName),
      // sendCommand runs a native command or compaction for a name it shares
      // with a skill, so such a skill is not offered.
      for (final skill in skills)
        if (!names.contains(skill.name) && skill.name != compactionCommandName) skill,
    ];
  }

  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({required String projectId}) async {
    final directory = await _realPath(directory: projectId);
    await _folderLoad(directory: directory);
    final providers = await _listedProviders(directory: directory);
    final (agents, commands) = await shared.wait2(
      _repository.getAgents(directory: directory),
      getCommands(projectId: projectId),
    );
    return PluginSessionOptionsDiscoveryResult.observed(
      options: PluginSessionOptions(
        agents: agents,
        providers: providers,
        commands: commands,
        completeness: PluginSessionOptionsCompleteness.complete,
      ),
    );
  }

  Future<PluginSession> createSession({
    required String directory,
    required String? parentSessionId,
    required List<PluginPromptPart> parts,
    required String? agent,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
  }) async {
    if (parentSessionId != null) {
      throw const PluginOperationException(
        operation: "createSession",
        statusCode: 501,
        message:
            "Sesori does not implement child-session creation for OpenCode v2. Create a standalone session instead.",
      );
    }
    final location = await _realPath(directory: directory);
    final selection = model == null
        ? null
        : PluginAgentModel(providerID: model.providerID, modelID: model.modelID, variant: variant?.id);
    if (selection != null) {
      await _validateModel(directory: location, model: selection);
    } else if (variant != null) {
      // The first prompt waits to apply an effort; a refusal then would leave the session behind.
      await _folderLoad(directory: location);
    }
    final session = await _judgedOnceLoaded(
      directory: location,
      check: () => _repository.createSession(directory: location, title: null, agent: agent, model: selection),
    );
    if (parts.isNotEmpty) {
      await sendPrompt(
        sessionId: session.id,
        promptId: null,
        parts: parts,
        agent: null,
        model: null,
        variant: model == null ? variant : null,
      );
    }
    return session;
  }

  Future<void> sendPrompt({
    required String sessionId,
    required String? promptId,
    required List<PluginPromptPart> parts,
    required String? agent,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
  }) async {
    await _select(sessionId: sessionId, agent: agent, model: model, variant: variant);
    await _attachSesoriTools(sessionId: sessionId);
    final messageId = await _repository.sendPrompt(sessionId: sessionId, promptId: promptId, parts: parts);
    if (promptId == null) _unnamedMessageIds.add(messageId);
    // Native events own activity; acceptance can arrive after a fast terminal event.
  }

  Future<void> sendCommand({
    required String sessionId,
    required String? promptId,
    required String command,
    required String arguments,
    required String? userVisibleArguments,
    required String? agent,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
  }) async {
    final directory = await _directory(sessionId: sessionId);
    // A command loaded later can win over the one the lookup finds now.
    await _folderLoad(directory: directory);
    final kind = await _commandKind(directory: directory, command: command);
    await _select(sessionId: sessionId, agent: agent, model: model, variant: variant);
    await _sesoriTools?.attach(directory: directory);
    switch (kind) {
      case _V2CommandKind.native:
        // Its message can arrive before the request returns.
        if (promptId != null) _commandEchoes.expect(sessionId: sessionId, promptId: promptId);
        try {
          await _repository.sendCommand(sessionId: sessionId, command: command, arguments: arguments);
        } on PluginOperationException catch (error) {
          // Only a definite refusal proves no message is coming; after a
          // timeout or 5xx the command may still run and echo.
          if ((promptId, error.statusCode) case (final promptId?, final status?) when status >= 400 && status < 500) {
            _commandEchoes.forget(sessionId: sessionId, promptId: promptId);
          }
          rethrow;
        }
      case _V2CommandKind.skill:
        await _repository.sendSkill(sessionId: sessionId, promptId: promptId, skillId: command, arguments: arguments);
      case _V2CommandKind.compaction:
        if (arguments.trim().isNotEmpty) {
          await _repository.addSyntheticMessage(
            sessionId: sessionId,
            text: arguments,
            description: userVisibleArguments ?? "Compaction instructions",
            resume: false,
          );
        }
        await _repository.compact(sessionId: sessionId, promptId: promptId);
    }
  }

  /// A native command wins over the compaction fallback and a skill of the same name.
  Future<_V2CommandKind> _commandKind({required String directory, required String command}) async {
    if ((await _repository.getCommands(directory: directory)).any((candidate) => candidate.name == command)) {
      return _V2CommandKind.native;
    }
    if (command == compactionCommandName) return _V2CommandKind.compaction;
    if ((await _repository.getSkills(directory: directory)).any((candidate) => candidate.name == command)) {
      return _V2CommandKind.skill;
    }
    throw const PluginStaleOptionsException(
      operation: "sendCommand",
      message: "OpenCode no longer offers the selected command.",
    );
  }

  /// How long the provider of [sessionId]'s model keeps its prompt cache.
  /// OpenCode sends Anthropic no cache lifetime, so it gets Anthropic's
  /// 5-minute default. Other providers' lives are unknown.
  Future<Duration?> promptCacheLife({required String sessionId}) async =>
      (await _repository.getSessionModel(sessionId: sessionId))?.providerID == _anthropicProviderId
      ? const Duration(minutes: 5)
      : null;

  Future<void> _select({
    required String sessionId,
    required String? agent,
    required ({String providerID, String modelID})? model,
    required PluginSessionVariant? variant,
  }) async {
    if (agent == null && model == null && variant == null) return;
    final directory = await _directory(sessionId: sessionId);
    // A variant alone goes to the current model, which can be the folder's default.
    if (model == null && variant != null) await _folderLoad(directory: directory);
    final selection = model != null
        ? PluginAgentModel(providerID: model.providerID, modelID: model.modelID, variant: variant?.id)
        : variant == null
        ? null
        : (await _repository.getSessionModel(sessionId: sessionId))?.copyWith(variant: variant.id);
    if (model == null && variant != null && selection == null) {
      throw const PluginStaleOptionsException(
        operation: "selectModel",
        message: "OpenCode has no current model for the selected variant.",
      );
    }
    if (selection != null) await _validateModel(directory: directory, model: selection);
    if (agent != null) {
      await _judgedOnceLoaded(
        directory: directory,
        check: () => _repository.switchAgent(sessionId: sessionId, directory: directory, agent: agent),
      );
    }
    if (selection != null) await _repository.switchModel(sessionId: sessionId, model: selection);
  }

  Future<void> _validateModel({required String directory, required PluginAgentModel model}) => _judgedOnceLoaded(
    directory: directory,
    check: () async {
      final providers = await _listedProviders(directory: directory);
      final candidate = providers.providers
          .where((provider) => provider.id == model.providerID)
          .firstOrNull
          ?.models
          .where((candidate) => candidate.id == model.modelID && candidate.isAvailable)
          .firstOrNull;
      if (candidate == null || (model.variant != null && !candidate.variants.contains(model.variant))) {
        throw const PluginStaleOptionsException(
          operation: "selectModel",
          message: "OpenCode no longer offers the selected model or variant.",
        );
      }
    },
  );

  /// Runs [check], which refuses a choice OpenCode does not list before it
  /// changes anything. Only a refusal costs more: the choice may just not be
  /// loaded yet, so it is checked again once [directory] has loaded.
  Future<T> _judgedOnceLoaded<T>({required String directory, required Future<T> Function() check}) async {
    try {
      return await check();
    } on PluginStaleOptionsException {
      await _folderLoad(directory: directory);
      return await check();
    }
  }

  /// The providers of [directory] once OpenCode lists any of their models. An
  /// empty list is asked again even in a loaded folder, since a gateway's
  /// models can arrive after the load.
  Future<PluginProvidersResult> _listedProviders({required String directory}) async {
    for (var read = 1; ; read++) {
      final providers = await _repository.getProviders(directory: directory);
      if (read == _emptyModelsReads || providers.providers.any((provider) => provider.models.isNotEmpty)) {
        return providers;
      }
      await Future<void>.delayed(_folderReadDelay);
    }
  }

  /// Waits until OpenCode has loaded [directory]. Until then, as right after
  /// OpenCode started, its models, agents, commands and skills read back
  /// incomplete, so nothing may be called withdrawn or corrected by them. A
  /// folder that takes too long is refused as still starting instead.
  Future<void> _folderLoad({required String directory}) async {
    for (var read = 1; !await _repository.isFolderLoaded(directory: directory); read++) {
      if (read == _folderLoadReads) {
        throw const PluginRefusalException(
          operation: "loadFolder",
          userFacingReason: "OpenCode is still starting. Try again in a moment.",
          cause: null,
        );
      }
      await Future<void>.delayed(_folderReadDelay);
    }
  }

  Future<PluginSession> renameSession({required String sessionId, required String title}) =>
      _repository.renameSession(sessionId: sessionId, title: title);
  Future<void> deleteSession({required String sessionId}) => _repository.deleteSession(sessionId: sessionId);
  Future<void> deleteWorkspace({required String projectId, required String worktreePath}) async =>
      await _repository.deleteWorktree(
        directory: await _realPath(directory: projectId),
        worktreePath: worktreePath,
        force: false,
      );
  // The bridge database owns archival. OpenCode 2.1.0+ can archive natively
  // (`PATCH /api/session/{id}` with `archived`), but the 2.0.11 minimum cannot,
  // so Sesori does not sync it.
  Future<void> archiveSession({required String sessionId}) async {}

  Future<PluginAbortResult> abortSession({
    required String sessionId,
    required PluginAbortSubAgentPolicy subAgents,
  }) async {
    // Working sub-agents at any depth, so a background grandchild is confirmed,
    // kept and stopped like a child, from Stop and from archive alike.
    final subAgentIds = _tracker.workingDescendantIds(sessionId: sessionId);
    final mainRunning = _tracker.status(sessionId: sessionId) != null;
    if (subAgentIds.isNotEmpty) {
      if (subAgents == PluginAbortSubAgentPolicy.confirm ||
          (subAgents == PluginAbortSubAgentPolicy.keep && mainRunning)) {
        return PluginAbortRejectedSubAgentsRunning(
          runningSubAgentCount: subAgentIds.length,
          mainAgentRunning: mainRunning,
          mainAgentOnlySupported: false,
        );
      }
      if (subAgents == PluginAbortSubAgentPolicy.keep) {
        return const PluginAbortAccepted(workKept: true, subAgentsHandled: false);
      }
    }
    await Future.wait([
      for (final id in [sessionId, ...subAgentIds]) _repository.interrupt(sessionId: id, resume: false),
    ]);
    return const PluginAbortAccepted(workKept: false, subAgentsHandled: false);
  }

  Future<List<PluginPendingQuestion>> getPendingQuestions({required String sessionId}) async => [
    for (final form in _tracker.forms)
      if (form.sessionID == sessionId || _tracker.rootSessionId(sessionId: form.sessionID) == sessionId)
        ?_modelMapper.mapForm(
          form: form,
          displaySessionId: _tracker.rootSessionId(sessionId: form.sessionID),
        ),
  ];

  Future<List<PluginPendingPermission>> getPendingPermissions({required String sessionId}) async {
    final pending = <PluginPendingPermission>[];
    for (final permission in _tracker.permissions.toList()) {
      final displaySessionId = _tracker.rootSessionId(sessionId: permission.sessionID);
      if (permission.sessionID != sessionId && displaySessionId != sessionId) continue;
      final (:shellCommand, :mcpServer) = await _permissionDetails(permission: permission);
      pending.add(
        _modelMapper.mapPermission(
          permission: permission,
          displaySessionId: displaySessionId,
          shellCommand: shellCommand,
          mcpServer: mcpServer,
        ),
      );
    }
    return pending;
  }

  /// What OpenCode knows about [permission] beyond the request: the command of
  /// the shell call it names as its source, read from the chat, and the server
  /// of the MCP tool it asks for. Null for other requests or when not found.
  Future<({String? shellCommand, String? mcpServer})> _permissionDetails({
    required PermissionRequest? permission,
  }) async {
    if (permission != null) {
      try {
        if (permission case PermissionRequest(:final PermissionSource00Inline source)
            when V2MessageMapper.isShellTool(name: permission.action)) {
          final message = await _repository.getMessage(
            sessionId: permission.sessionID,
            messageId: source.messageID,
            directory: await _directory(sessionId: permission.sessionID),
          );
          for (final part in message?.parts ?? const <PluginMessagePart>[]) {
            if (part case PluginMessagePartTool(:final id, :final state) when id == source.id) {
              return (shellCommand: state.shellCommand, mcpServer: null);
            }
          }
        } else if (V2ModelMapper.mcpToolArguments(permission: permission) != null) {
          final server = await _repository.mcpServerForAction(
            directory: await _directory(sessionId: permission.sessionID),
            action: permission.action,
          );
          return (shellCommand: null, mcpServer: server);
        }
      } catch (error) {
        Log.w("OpenCode v2 could not look up what a permission request is about: ${error.runtimeType}");
      }
    }
    return (shellCommand: null, mcpServer: null);
  }

  Future<void> replyToQuestion({
    required String questionId,
    required String sessionId,
    required List<List<String>> answers,
  }) async {
    final known = _tracker.forms.where((form) => form.id == questionId).firstOrNull;
    final form =
        known ??
        (await _repository.getPendingForms(directory: await _directory(sessionId: sessionId)))
            .where((form) => form.id == questionId)
            .firstOrNull;
    if (form == null) {
      throw const PluginOperationException(
        operation: "replyToQuestion",
        statusCode: 404,
        message: "OpenCode form is no longer pending.",
      );
    }
    final answer = _formAnswerMapper.map(form: form, answers: answers);
    _formAnswerValidator.validate(form: form, answer: answer);
    final folderForm = _folderForms[questionId];
    await _repository.replyToForm(
      sessionId: folderForm == null ? form.sessionID : _folderFormSessionId,
      formId: questionId,
      body: FormReply(answer: answer),
      directory: folderForm?.directory,
    );
    _tracker.removeForm(formId: questionId);
  }

  Future<void> rejectQuestion({required String questionId, required String? sessionId}) async {
    final owner = sessionId ?? _tracker.forms.where((form) => form.id == questionId).firstOrNull?.sessionID;
    if (owner == null) {
      throw const PluginOperationException(
        operation: "rejectQuestion",
        statusCode: 404,
        message: "OpenCode form is no longer pending.",
      );
    }
    final folderForm = _folderForms[questionId];
    await _repository.cancelForm(
      sessionId: folderForm == null ? owner : _folderFormSessionId,
      formId: questionId,
      directory: folderForm?.directory,
    );
    _tracker.removeForm(formId: questionId);
  }

  /// [event] with the chat of a form that names only its folder.
  V2EventData _withFormChat({required V2EventData event, required String? directory}) {
    if (event case V2FormCreated(:final form)) {
      return V2FormCreated(
        form: _withChat(form: form, directory: directory),
      );
    }
    if (event case V2FormReplied(:final id, :final answer)) {
      if (_folderForms[id] case (:final rootSessionId, directory: _)) {
        return V2FormReplied(id: id, sessionID: rootSessionId, answer: answer);
      }
    }
    if (event case V2FormCancelled(:final id)) {
      if (_folderForms[id] case (:final rootSessionId, directory: _)) {
        return V2FormCancelled(id: id, sessionID: rootSessionId);
      }
    }
    return event;
  }

  /// Gives a form of an MCP server to the chat that asked, which is certain
  /// only when it is the one chat at work in [directory]. Its sub-agents count
  /// as the chat. One whose turn got a message elsewhere may be in use there, so
  /// its form stays there.
  FormInfo _withChat({required FormInfo form, required String? directory}) {
    if (form.sessionID != _folderFormSessionId || directory == null) return form;
    final chats = _tracker.runningRootIds(directory: directory);
    final chat = chats.firstOrNull;
    if (chats.length != 1 || chat == null || !_isOurTurn(sessionId: chat)) return form;
    _folderForms[form.id] = (rootSessionId: chat, directory: directory);
    return form.copyWith(sessionID: chat);
  }

  /// Declines [form] when nobody can answer it here, so its agent doesn't wait:
  /// Sesori can show none of its fields, or can't tell which chat it is for.
  ///
  /// Another client of a shared server can answer it, so it stays when a turn
  /// that didn't get all its messages from here may have asked.
  void _declineUnanswerable({required FormInfo form, required String? directory}) {
    final isUnclaimed = form.sessionID == _folderFormSessionId;
    if (!isUnclaimed && V2ModelMapper.visibleFormFields(form: form).isNotEmpty) return;
    final chats = switch (directory) {
      final directory? when isUnclaimed => _tracker.runningRootIds(directory: directory),
      _ => {_tracker.rootSessionId(sessionId: form.sessionID) ?? form.sessionID},
    };
    if (chats.isEmpty || !chats.every((chat) => chat != null && _isOurTurn(sessionId: chat))) return;
    unawaited(
      _decline(
        formId: form.id,
        sessionId: _folderForms.containsKey(form.id) ? _folderFormSessionId : form.sessionID,
        directory: directory,
        reason: isUnclaimed ? "Sesori can't tell which chat it is for" : "it has no field Sesori can show",
      ),
    );
  }

  /// Whether every message of [sessionId]'s running turn was sent from here.
  bool _isOurTurn({required String sessionId}) =>
      _turnMessageIds[sessionId]?.every(
        (id) =>
            id != null &&
            (V2MessageMapper.promptIdForMessage(messageId: id) != null ||
                _commandEchoes.promptIdFor(messageId: id) != null ||
                _unnamedMessageIds.contains(id)),
      ) ??
      false;

  /// Declines the forms of chats that stopped working. OpenCode keeps an MCP
  /// server's form open after a Stop, though nothing waits for it. Returns the
  /// events that take them off the chats.
  List<BridgeSseEvent> _declineLeftBehind() {
    final events = <BridgeSseEvent>[];
    for (final MapEntry(key: id, value: (:rootSessionId, :directory)) in _folderForms.entries.toList()) {
      if (_tracker.runningRootIds(directory: directory).contains(rootSessionId)) continue;
      _folderForms.remove(id);
      _tracker.removeForm(formId: id);
      unawaited(
        _decline(formId: id, sessionId: _folderFormSessionId, directory: directory, reason: "its chat stopped"),
      );
      events.add(
        BridgeSseQuestionRejected(requestID: id, sessionID: rootSessionId, displaySessionId: rootSessionId),
      );
    }
    return events;
  }

  Future<void> _decline({
    required String formId,
    required String sessionId,
    required String? directory,
    required String reason,
  }) async {
    try {
      await _repository.cancelForm(sessionId: sessionId, formId: formId, directory: directory);
      Log.w("OpenCode v2 form $formId declined: $reason");
    } catch (error, stack) {
      Log.w("OpenCode v2 form $formId could not be declined", error, stack);
    }
  }

  Future<void> replyToPermission({
    required String requestId,
    required String sessionId,
    required PluginPermissionReply reply,
  }) async {
    await _repository.replyToPermission(sessionId: sessionId, requestId: requestId, reply: reply);
    _tracker.removePermission(requestId: requestId);
  }

  /// OpenCode 2.2.7 watches only a location's real path, so a project the
  /// bridge opens through a symlink would miss its config, agent and command
  /// file edits (anomalyco/opencode#58904). Only paths the bridge hands in are
  /// resolved: a session's or loaded location's directory stays as OpenCode
  /// reported it, because pending input and MCP state live per location.
  Future<String> _realPath({required String directory}) async {
    try {
      return await Directory(directory).resolveSymbolicLinks();
    } on FileSystemException catch (error, stack) {
      Log.w("OpenCode v2 opens $directory without resolving symlinks", error, stack);
      return directory;
    }
  }

  /// [_realPath] for the project and session lookups the bridge also runs in
  /// the background, such as its catalog import. A folder [_pathAccess]
  /// refuses stays as given: resolving a link in it would raise a privacy
  /// prompt for work the user did not start. What the user starts, such as
  /// creating a session, always resolves.
  Future<String> _listingPath({required String directory}) async =>
      await _pathAccess.mayRead(path: directory) ? await _realPath(directory: directory) : directory;

  /// Gives a prompt about to run the folder's Sesori tools from its first step.
  Future<void> _attachSesoriTools({required String sessionId}) async {
    final tools = _sesoriTools;
    if (tools != null) await tools.attach(directory: await _directory(sessionId: sessionId));
  }

  Future<String> _directory({required String sessionId}) async =>
      _tracker.session(sessionId: sessionId)?.directory ??
      (await _repository.getSession(sessionId: sessionId)).directory;

  Future<List<BridgeSseEvent>> handleEvent({required V2EventEnvelope envelope}) async {
    final event = _withFormChat(event: envelope.data, directory: envelope.location?.directory);
    final sessionId = switch (event) {
      V2FormCreated(form: FormInfo(sessionID: _folderFormSessionId)) ||
      V2FormReplied(sessionID: _folderFormSessionId) ||
      V2FormCancelled(sessionID: _folderFormSessionId) => null,
      final V2SessionEventData scoped => _sessionId(event: scoped),
      V2ServerConnected() ||
      V2ProjectUpdated() ||
      V2AgentUpdated() ||
      V2CommandUpdated() ||
      V2ProviderUpdated() ||
      V2ModelUpdated() ||
      V2SkillUpdated() => null,
    };
    if ((event, envelope.location?.directory) case (V2SessionEventData(), final directory?)) {
      _sesoriTools?.touch(directory: directory);
    }
    final deleted = event is V2SessionDeleted ? _tracker.session(sessionId: event.sessionID) : null;
    var changed = _tracker.apply(event: event);
    if (event
        case V2SessionInboxEnqueued(:final sessionID, :final inboxID) ||
            V2SessionInboxDelivered(:final sessionID, :final inboxID)) {
      (_turnMessageIds[sessionID] ??= {}).add(inboxID);
    }
    if (event case V2FormCreated(:final form)) {
      _declineUnanswerable(form: form, directory: envelope.location?.directory);
    } else if (event case V2FormReplied(:final id) || V2FormCancelled(:final id)) {
      _folderForms.remove(id);
    }
    final leftBehind = _declineLeftBehind();
    changed = changed || leftBehind.isNotEmpty;
    final result = _mapper.map(envelope: envelope)..addAll(leftBehind);
    _turnUsage.observe(event: event);
    if (V2EventMapper.status(event: event) case (:final sessionId, status: PluginSessionStatusIdle())) {
      _turnMessageIds.remove(sessionId);
      result.addAll(_endedTurnUsage(sessionId: sessionId));
    }
    if (event case V2SessionExecutionInterrupted(
      :final sessionID,
      reason: V2ExecutionInterruptReason.user ||
          V2ExecutionInterruptReason.superseded ||
          V2ExecutionInterruptReason.inactivity,
    )) {
      // An interrupted execution drops its pending permissions without a
      // `permission.replied` event (observed on 2.2.7), so retire their cards.
      for (final permission in _tracker.withdrawPermissions(sessionId: sessionID)) {
        changed = true;
        result.add(
          BridgeSsePermissionReplied(
            requestID: permission.id,
            sessionID: permission.sessionID,
            displaySessionId: _tracker.rootSessionId(sessionId: permission.sessionID),
            reply: PluginPermissionReply.reject.name,
          ),
        );
      }
    }

    if (sessionId != null &&
        event is! V2SessionDeleted &&
        (_tracker.session(sessionId: sessionId) == null || event is V2SessionCreated || event is V2SessionRenamed)) {
      changed = await _rememberSession(sessionId: sessionId) || changed;
    }
    if (sessionId != null) {
      final session = deleted ?? _tracker.session(sessionId: sessionId);
      if (session != null) {
        if (_mapper.mapSession(event: event, session: session) case final projected?) result.add(projected);
      }
    }
    final (:shellCommand, :mcpServer) = await _permissionDetails(
      permission: event is V2PermissionAsked
          ? _tracker.permissions.where((permission) => permission.id == event.id).firstOrNull
          : null,
    );
    result.addAll(
      _mapper.mapInput(
        event: event,
        displaySessionId: sessionId == null ? null : _tracker.rootSessionId(sessionId: sessionId),
        shellCommand: shellCommand,
        mcpServer: mcpServer,
      ),
    );
    try {
      result.addAll(
        await _enrich(
          envelope: envelope,
          directory: sessionId == null
              ? null
              : _tracker.session(sessionId: sessionId)?.directory ?? envelope.location?.directory,
        ),
      );
    } catch (error, stack) {
      Log.w(
        "OpenCode v2 event enrichment failed (${event.runtimeType}, session=$sessionId, event=${envelope.id})",
        error,
        stack,
      );
    }
    // Creation is authoritative even when its full session details are unavailable.
    if (changed || event is V2SessionCreated) result.add(const BridgeSseProjectUpdated());
    return result;
  }

  /// Reads and keeps the session's metadata; returns whether it changed.
  Future<bool> _rememberSession({required String sessionId}) async {
    try {
      final session = await _repository.getSessionDetails(sessionId: sessionId);
      return session != null && _tracker.rememberSession(session: session);
    } catch (error, stack) {
      // A metadata lookup must not suppress a native status or input request.
      Log.w("OpenCode v2 session metadata failed for $sessionId", error, stack);
      return false;
    }
  }

  Future<List<BridgeSseEvent>> _enrich({required V2EventEnvelope envelope, required String? directory}) async {
    final event = envelope.data;
    if (event is V2SessionSynthetic) {
      return _mapper.mapNotice(
        envelope: envelope,
        agentNames: const V2AgentNames(namesById: {}),
      );
    }
    if (event is V2SessionCompactionDelta) {
      // After a reconnect mid-compaction no start was seen, so the first delta loads and publishes the running row.
      final recovered = _compactions.running(sessionId: event.sessionID) == null && directory != null
          ? await _repository.getLatestMessage(
              sessionId: event.sessionID,
              filter: V2MessageFilter.compaction,
              directory: directory,
            )
          : null;
      if (recovered != null) _compactions.observe(message: recovered);
      final running = _compactions.running(sessionId: event.sessionID);
      return [
        // A settled snapshot was already published by its own terminal event.
        if (recovered != null && running != null) ..._mapper.mapMessageSnapshot(message: recovered),
        ..._mapper.mapCompactionDelta(event: event, running: running),
      ];
    }
    if (directory == null) return const [];
    switch (event) {
      case V2SessionStepStarted():
        final agentNames = await _repository.getAgentNames(directory: directory);
        // Every step repeats its selection; the bridge skips one it already stores.
        return [
          ..._mapper.mapAssistantStarted(event: event, agentNames: agentNames),
          _mapper.mapStepPromptDefaults(event: event, agentNames: agentNames),
        ];
      case V2SessionAgentSelected():
        return _mapper.mapNotice(
          envelope: envelope,
          agentNames: await _repository.getAgentNames(directory: directory),
        );
      case V2SessionToolCalled(:final sessionID, :final assistantMessageID, :final id) ||
          V2SessionToolProgress(:final sessionID, :final assistantMessageID, :final id) ||
          V2SessionToolSuccess(:final sessionID, :final assistantMessageID, :final id) ||
          V2SessionToolFailed(:final sessionID, :final assistantMessageID, :final id):
        final message = await _repository.getMessage(
          sessionId: sessionID,
          messageId: assistantMessageID,
          directory: directory,
        );
        return message == null ? const [] : _mapper.mapToolSnapshot(toolId: id, message: message);
      case V2SessionStepEnded(:final sessionID, :final assistantMessageID) ||
          V2SessionStepFailed(:final sessionID, :final assistantMessageID):
        final message = await _repository.getMessage(
          sessionId: sessionID,
          messageId: assistantMessageID,
          directory: directory,
        );
        return message == null ? const [] : _mapper.mapAssistantSnapshot(message: message);
      case V2SessionExecutionSucceeded(:final sessionID) ||
          V2SessionExecutionFailed(:final sessionID) ||
          V2SessionExecutionInterrupted(:final sessionID):
        final message = await _repository.getLatestMessage(
          sessionId: sessionID,
          filter: V2MessageFilter.assistant,
          directory: directory,
        );
        return message == null ? const [] : _mapper.mapAssistantSnapshot(message: message);
      case V2SessionCompactionStarted(:final sessionID) ||
          V2SessionCompactionEnded(:final sessionID) ||
          V2SessionCompactionFailed(:final sessionID):
        final message = await _repository.getLatestMessage(
          sessionId: sessionID,
          filter: V2MessageFilter.compaction,
          directory: directory,
        );
        if (message == null) return const [];
        _compactions.observe(message: message);
        return _mapper.mapMessageSnapshot(message: message);
      case V2SessionInboxEnqueued(:final sessionID, :final inboxID):
        _commandEchoes.observeAdmitted(sessionId: sessionID, messageId: inboxID);
        return const [];
      case V2SessionInboxDelivered():
        final message = await _repository.getMessage(
          sessionId: event.sessionID,
          messageId: event.inboxID,
          directory: directory,
        );
        return message == null ? const [] : _mapper.mapMessageSnapshot(message: _withCommandPromptId(message: message));
      case V2ServerConnected() ||
          V2SessionCreated() ||
          V2SessionRenamed() ||
          V2SessionDeleted() ||
          V2SessionExecutionStarted() ||
          V2SessionInboxCancelled() ||
          V2SessionInboxDeliveryChanged() ||
          V2SessionSynthetic() ||
          V2SessionTextStarted() ||
          V2SessionTextDelta() ||
          V2SessionTextEnded() ||
          V2SessionReasoningStarted() ||
          V2SessionReasoningDelta() ||
          V2SessionReasoningEnded() ||
          V2SessionToolInputStarted() ||
          V2SessionToolInputDelta() ||
          V2SessionToolInputEnded() ||
          V2SessionRetryScheduled() ||
          V2SessionCompactionDelta() ||
          V2PermissionAsked() ||
          V2PermissionReplied() ||
          V2FormCreated() ||
          V2FormReplied() ||
          V2FormCancelled() ||
          V2ProjectUpdated() ||
          V2AgentUpdated() ||
          V2CommandUpdated() ||
          V2ProviderUpdated() ||
          V2ModelUpdated() ||
          V2SkillUpdated():
        return const [];
    }
  }

  /// A native command's message carries its prompt once it is matched to it.
  PluginMessageWithParts _withCommandPromptId({required PluginMessageWithParts message}) {
    if (message.info case final PluginMessageUser user when user.promptId == null) {
      if (_commandEchoes.promptIdFor(messageId: user.id) case final promptId?) {
        return message.copyWith(info: user.copyWith(promptId: promptId));
      }
    }
    return message;
  }

  // The generated session marker has no common getter; forms nest their ID.
  String _sessionId({required V2SessionEventData event}) => switch (event) {
    V2FormCreated(:final form) => form.sessionID,
    V2SessionCreated(:final sessionID) ||
    V2SessionRenamed(:final sessionID) ||
    V2SessionDeleted(:final sessionID) ||
    V2SessionExecutionStarted(:final sessionID) ||
    V2SessionExecutionSucceeded(:final sessionID) ||
    V2SessionExecutionFailed(:final sessionID) ||
    V2SessionExecutionInterrupted(:final sessionID) ||
    V2SessionInboxEnqueued(:final sessionID) ||
    V2SessionInboxDelivered(:final sessionID) ||
    V2SessionInboxCancelled(:final sessionID) ||
    V2SessionInboxDeliveryChanged(:final sessionID) ||
    V2SessionAgentSelected(:final sessionID) ||
    V2SessionSynthetic(:final sessionID) ||
    V2SessionStepStarted(:final sessionID) ||
    V2SessionStepEnded(:final sessionID) ||
    V2SessionStepFailed(:final sessionID) ||
    V2SessionTextStarted(:final sessionID) ||
    V2SessionTextDelta(:final sessionID) ||
    V2SessionTextEnded(:final sessionID) ||
    V2SessionReasoningStarted(:final sessionID) ||
    V2SessionReasoningDelta(:final sessionID) ||
    V2SessionReasoningEnded(:final sessionID) ||
    V2SessionToolInputStarted(:final sessionID) ||
    V2SessionToolInputDelta(:final sessionID) ||
    V2SessionToolInputEnded(:final sessionID) ||
    V2SessionToolCalled(:final sessionID) ||
    V2SessionToolProgress(:final sessionID) ||
    V2SessionToolSuccess(:final sessionID) ||
    V2SessionToolFailed(:final sessionID) ||
    V2SessionRetryScheduled(:final sessionID) ||
    V2SessionCompactionStarted(:final sessionID) ||
    V2SessionCompactionDelta(:final sessionID) ||
    V2SessionCompactionEnded(:final sessionID) ||
    V2SessionCompactionFailed(:final sessionID) ||
    V2PermissionAsked(:final sessionID) ||
    V2PermissionReplied(:final sessionID) ||
    V2FormReplied(:final sessionID) ||
    V2FormCancelled(:final sessionID) => sessionID,
  };

  List<PluginProjectActivitySummary> buildSummary() {
    // Match the bridge's root + direct-child activity contract, including an
    // input-only child while the root itself is idle.
    final groups = <String, ({String firstMemberProjectId, Set<String> members})>{};
    for (final id in _tracker.workingSessionIds) {
      final session = _tracker.session(sessionId: id);
      if (session == null) continue;
      groups
          .putIfAbsent(session.parentID ?? id, () => (firstMemberProjectId: session.projectID, members: {}))
          .members
          .add(id);
    }
    final projects = <String, List<PluginActiveSession>>{};
    final byRoot = groups.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    for (final MapEntry(key: root, value: (:firstMemberProjectId, :members)) in byRoot) {
      final children = members.where((id) => id != root).toList()..sort();
      projects
          .putIfAbsent(_tracker.session(sessionId: root)?.projectID ?? firstMemberProjectId, () => [])
          .add(
            PluginActiveSession(
              id: root,
              mainAgentRunning: _tracker.status(sessionId: root) != null,
              awaitingInput:
                  _tracker.hasPendingInput(sessionId: root) ||
                  children.any((id) => _tracker.hasPendingInput(sessionId: id)),
              isRetrying:
                  _tracker.status(sessionId: root) is PluginSessionStatusRetry ||
                  children.any((id) => _tracker.status(sessionId: id) is PluginSessionStatusRetry),
              childSessionIds: children,
            ),
          );
    }
    final byProject = projects.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    return [
      for (final MapEntry(key: id, value: activeSessions) in byProject)
        PluginProjectActivitySummary(id: id, activeSessions: activeSessions),
    ];
  }
}

enum _V2CommandKind() {
  native,
  skill,
  compaction,
}
