import "package:sesori_plugin_interface/sesori_plugin_interface.dart";
import "package:sesori_shared/sesori_shared.dart" as shared;

import "../../models/open_code_mcp_login_challenge.dart";
import "../../opencode_message_id.dart";
import "../api/opencode_v2_api.dart";
import "../models/openapi/connection_info.g.dart";
import "../models/openapi/form_info.g.dart";
import "../models/openapi/form_reply.g.dart";
import "../models/openapi/integration_attempt_encoded.g.dart";
import "../models/openapi/integration_attempt_status.g.dart";
import "../models/openapi/integration_info.g.dart";
import "../models/openapi/integration_method.g.dart";
import "../models/openapi/location_public_ref.g.dart";
import "../models/openapi/mcp_status_failed.g.dart";
import "../models/openapi/mcp_status_needs_auth.g.dart";
import "../models/openapi/model_ref.g.dart";
import "../models/openapi/permission_reply.g.dart";
import "../models/openapi/permission_request.g.dart";
import "../models/openapi/project.g.dart";
import "../models/openapi/prompt_input_file_attachment.g.dart";
import "../models/openapi/prompt_input_skill_attachment.g.dart";
import "../models/openapi/session_info.g.dart";
import "../models/openapi/session_message_info.g.dart";
import "../models/openapi/worktree_remove_input.g.dart";
import "../models/v2_agent_names.dart";
import "../models/v2_mcp_api_exception.dart";
import "../models/v2_mcp_authentication.dart";
import "../models/v2_message_filter.dart";
import "../models/v2_request_bodies.dart";
import "v2_mcp_mapper.dart";
import "v2_message_mapper.dart";
import "v2_model_mapper.dart";

/// V2 I/O and model projection, without runtime state or lifecycle ownership.
class OpenCodeV2Repository({
  required final OpenCodeV2Api _api,
  required final V2ModelMapper _modelMapper,
  required final V2MessageMapper _messageMapper,
}) {
  Future<PluginMcpInventorySnapshot> getMcpInventory({
    required String directory,
    required PluginMcpScope scope,
  }) async {
    final servers = await _api.listMcpServers(directory: directory);
    for (final server in servers) {
      if (server.status case McpStatusFailed(:final error) || McpStatusNeedsAuth(:final error)) {
        Log.w("[opencode-v2] MCP server ${server.name} in $directory", error);
      }
    }
    return const V2McpMapper().map(servers: servers, scope: scope);
  }

  /// The MCP server whose tool OpenCode calls [action], or null unless exactly
  /// one fits.
  Future<String?> mcpServerForAction({required String directory, required String action}) async {
    final servers = [
      for (final server in await _api.listMcpServers(directory: directory))
        if (action.startsWith(V2ModelMapper.mcpToolPrefix(server: server.name))) server.name,
    ];
    return servers.length == 1 ? servers.single : null;
  }

  Future<String> getSessionDirectory({required String sessionId}) => _api.getMcpSessionDirectory(sessionId: sessionId);

  Future<IntegrationInfo> _mcpIntegration({required String directory, required String name}) async {
    final servers = await _api.listMcpServers(directory: directory);
    final server = servers.where((server) => server.name == name).firstOrNull;
    if (server == null) {
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.targetNotFound,
      );
    }
    final integrationId = server.integrationID;
    if (integrationId == null) {
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.notSupported,
      );
    }
    return await _api.getMcpIntegration(directory: directory, integrationId: integrationId);
  }

  Future<V2McpAuthenticationTarget> prepareMcpAuthentication({required String directory, required String name}) async {
    final integration = await _mcpIntegration(directory: directory, name: name);
    final methods = integration.methods.whereType<IntegrationOAuthMethod>().toList();
    if (methods.length != 1 || methods.single.form != null) {
      throw const PluginMcpAuthenticationUnavailableException(
        reason: PluginMcpAuthenticationUnavailableReason.nativeConfigurationRequired,
      );
    }
    return V2McpAuthenticationTarget(directory: directory, integrationId: integration.id, methodId: methods.single.id);
  }

  Future<V2McpAuthenticationAttempt> startMcpAuthentication({required V2McpAuthenticationTarget target}) async {
    final IntegrationAttemptEncoded response;
    try {
      response = await _api.startMcpAuthentication(
        directory: target.directory,
        integrationId: target.integrationId,
        methodId: target.methodId,
      );
    } on V2McpStartRejectedException catch (error, stackTrace) {
      Error.throwWithStackTrace(V2McpAuthenticationStartRejected(innerError: error.innerError), stackTrace);
    }
    try {
      if (response.mode != IntegrationAttemptEncodedMode.auto) {
        throw const FormatException("OpenCode MCP requires native automatic OAuth");
      }
      return V2McpAuthenticationReady(
        attemptId: response.attemptID,
        challenge: OpenCodeMcpLoginChallenge.parse(value: response.url),
      );
    } on Object catch (error, stackTrace) {
      return V2McpAuthenticationInvalid(attemptId: response.attemptID, cause: error, stackTrace: stackTrace);
    }
  }

  Future<V2McpAuthenticationObservation> getMcpAuthenticationStatus({
    required V2McpAuthenticationTarget target,
    required String attemptId,
  }) async {
    final IntegrationAttemptStatus status;
    try {
      status = await _api.getMcpAuthenticationStatus(
        directory: target.directory,
        integrationId: target.integrationId,
        attemptId: attemptId,
      );
    } on V2McpAttemptNotFoundException catch (error, stackTrace) {
      return V2McpAuthenticationRemoved(innerError: error.innerError, stackTrace: stackTrace);
    }
    if (status case IntegrationAttemptStatusFailed(:final message)) {
      // The event wrapper stays privacy-safe; retain the original native
      // diagnostic locally for an opted-in support log.
      Log.w(
        "[opencode-v2] Native MCP authentication failed for ${target.integrationId}/$attemptId",
        redactMcpOAuthParameterSecrets(message: message),
      );
    }
    return switch (status) {
      IntegrationAttemptStatusPending() => const V2McpAuthenticationPending(),
      IntegrationAttemptStatusComplete() => const V2McpAuthenticationTerminal(
        event: PluginMcpAuthenticationCompleted(),
      ),
      IntegrationAttemptStatusExpired() => V2McpAuthenticationTerminal(
        event: PluginMcpAuthenticationFailed(
          reason: PluginMcpAuthenticationFailureReason.expired,
          cause: V2McpAuthenticationException(innerError: StateError("Native MCP authentication expired")),
          causeStackTrace: StackTrace.current,
        ),
      ),
      IntegrationAttemptStatusFailed(:final message) => V2McpAuthenticationTerminal(
        event: PluginMcpAuthenticationFailed(
          reason: PluginMcpAuthenticationFailureReason.nativeFailure,
          cause: V2McpAuthenticationException(innerError: StateError(message)),
          causeStackTrace: StackTrace.current,
        ),
      ),
      IntegrationAttemptStatusUnknown() => const V2McpAuthenticationUnknown(),
    };
  }

  Future<void> cancelMcpAuthentication({required V2McpAuthenticationTarget target, required String attemptId}) => _api
      .cancelMcpAuthentication(directory: target.directory, integrationId: target.integrationId, attemptId: attemptId);

  Future<void> submitMcpCallback({required OpenCodeMcpLoginChallenge challenge, required Uri callbackUri}) async {
    try {
      challenge.validateCallback(callback: callbackUri);
    } on FormatException catch (error, stackTrace) {
      Error.throwWithStackTrace(PluginMcpAuthenticationCallbackRejectedException(innerError: error), stackTrace);
    }
    await _api.deliverMcpCallback(callbackUri: callbackUri);
  }

  Future<void> forgetMcpAuthentication({required String directory, required String name}) async {
    final integration = await _mcpIntegration(directory: directory, name: name);
    for (final connection in integration.connections.whereType<ConnectionCredentialInfo>()) {
      await _api.removeMcpCredential(directory: directory, credentialId: connection.id);
    }
  }

  Future<void> connectMcpServer({required String directory, required String name}) =>
      _api.connectMcpServer(directory: directory, name: name);

  Future<void> disconnectMcpServer({required String directory, required String name}) =>
      _api.disconnectMcpServer(directory: directory, name: name);

  Future<List<PluginProject>> getProjects() async {
    final (projects, sessions) = await shared.wait2(
      _api.listProjects(),
      _api.listRootSessions(projectId: null),
    );
    return [
      for (final project in projects)
        _modelMapper.mapProject(
          project: project,
          activity: _activity(sessions: sessions.where((session) => session.projectID == project.id).toList()),
        ),
    ];
  }

  /// Every listed project with all of its sessions, children included, from
  /// one cursor-paged listing. Sessions of unlisted (archived) projects are
  /// skipped, as [getProjects] skips those projects.
  Future<PluginCatalogSnapshotResult> readCatalogSnapshot({
    required PluginCatalogCancellationSignal cancellation,
  }) async {
    final (projects, sessions) = await shared.wait2(
      _api.listProjects(),
      _api.listAllSessions(cancellation: cancellation),
    );
    if (cancellation.isCancelled) throw const PluginStartAbortedException();
    final sessionsByProject = <String, List<SessionInfo>>{};
    for (final session in sessions) {
      sessionsByProject.putIfAbsent(session.projectID, () => []).add(session);
    }
    final families = <PluginProjectCatalogSnapshot>[];
    for (final project in projects) {
      final projectSessions = sessionsByProject[project.id] ?? const <SessionInfo>[];
      final roots = projectSessions.where((session) => session.parentID == null).toList();
      families.add(
        PluginProjectCatalogSnapshot(
          project: _modelMapper.mapProject(
            project: project,
            activity: _activity(sessions: roots),
          ),
          sessions: List.unmodifiable([
            for (final session in projectSessions)
              _modelMapper.mapSession(session: session, projectId: project.canonical),
          ]),
          selections: Map.unmodifiable({
            for (final session in projectSessions)
              if (session.model != null)
                // Agent names are per folder, and reading them would load every
                // folder, so the catalog carries the model alone.
                session.id: _modelMapper.mapSessionSelection(session: session, agentNames: null),
          }),
        ),
      );
    }
    return PluginCatalogSnapshotAvailable(snapshot: PluginCatalogSnapshot(projects: List.unmodifiable(families)));
  }

  Future<PluginProject> getProject({required String directory}) async {
    final location = await _api.getLocation(directory: directory);
    final projects = await _api.listProjects();
    final project = projects.firstWhere((project) => project.id == location.project.id);
    return _modelMapper.mapProject(project: project, activity: null).copyWith(directory: location.directory);
  }

  Future<List<PluginSession>> getSessions({required String directory}) async {
    final location = await _api.getLocation(directory: directory);
    final sessions = await _api.listRootSessions(projectId: location.project.id);
    return [
      for (final session in sessions) _modelMapper.mapSession(session: session, projectId: location.project.canonical),
    ];
  }

  /// Global roots and children, without directory-specific option discovery.
  Future<List<shared.Session>> getSessionMetadata() async {
    final (sessions, projects) = await shared.wait2(
      _api.listSessions(directory: null, parentId: null),
      _api.listProjects(),
    );
    final projectIds = _listedProjectIds(projects: projects);
    return [
      for (final session in sessions)
        if (projectIds[session.projectID] case final projectId?)
          _modelMapper.mapSessionMetadata(session: session, projectId: projectId),
    ];
  }

  Future<List<PluginSession>> getChildSessions({required String sessionId}) async {
    final (sessions, projects) = await shared.wait2(
      _api.listSessions(directory: null, parentId: sessionId),
      _api.listProjects(),
    );
    final projectIds = _listedProjectIds(projects: projects);
    return [
      for (final session in sessions)
        if (projectIds[session.projectID] case final projectId?)
          _modelMapper.mapSession(session: session, projectId: projectId),
    ];
  }

  Future<PluginSession> getSession({required String sessionId}) async {
    final (session, projects) = await shared.wait2(_api.getSession(sessionId: sessionId), _api.listProjects());
    return _modelMapper.mapSession(
      session: session,
      projectId: _projectId(session: session, projects: projects),
    );
  }

  /// Null for a session of an archived project, which list reads skip too.
  Future<shared.Session?> getSessionDetails({required String sessionId}) async {
    final session = await _api.getSession(sessionId: sessionId);
    final (projects, names) = await shared.wait2(
      _api.listProjects(),
      getAgentNames(directory: session.location.directory),
    );
    final projectId = _listedProjectIds(projects: projects)[session.projectID];
    if (projectId == null) return null;
    return _modelMapper.mapSessionDetails(session: session, projectId: projectId, agentNames: names);
  }

  /// The agent and model [sessionId] is set to: one session read, plus its
  /// folder's agents for their display names.
  Future<PluginSessionSelection> getSessionSelection({required String sessionId}) async {
    final session = await _api.getSession(sessionId: sessionId);
    final names = await getAgentNames(directory: session.location.directory);
    return _modelMapper.mapSessionSelection(session: session, agentNames: names);
  }

  /// When the newest turn of [sessionId] succeeded, or null when it didn't or
  /// OpenCode doesn't say. While a turn runs, and after the server died during
  /// one, the session still holds the outcome of the turn before, so that one
  /// counts only when no turn started after it.
  Future<DateTime?> newestTurnFinishedAt({required String sessionId}) async {
    final session = await _api.getSession(sessionId: sessionId);
    final (startedAt, endedAt) = (session.time.busy, session.time.idle);
    if (session.outcome != SessionInfoOutcome.succeeded || startedAt == null || endedAt == null) return null;
    if (endedAt < startedAt) return null;
    return DateTime.fromMillisecondsSinceEpoch(endedAt.toInt(), isUtc: true);
  }

  Future<List<PluginMessageWithParts>> getMessages({required String sessionId}) async {
    final session = await _api.getSession(sessionId: sessionId);
    final (messages, names) = await shared.wait2(
      _api.listMessages(sessionId: sessionId),
      getAgentNames(directory: session.location.directory),
    );
    return [
      for (final message in messages)
        ?_messageMapper.mapMessage(sessionId: sessionId, message: message, agentNames: names),
    ];
  }

  /// Control inbox entries need not project a transcript message on delivery.
  Future<PluginMessageWithParts?> getMessage({
    required String sessionId,
    required String messageId,
    required String directory,
  }) async => await _mapMessage(
    sessionId: sessionId,
    message: await _api.getMessage(sessionId: sessionId, messageId: messageId),
    directory: directory,
  );

  Future<PluginMessageWithParts?> getLatestMessage({
    required String sessionId,
    required V2MessageFilter filter,
    required String directory,
  }) async => await _mapMessage(
    sessionId: sessionId,
    message: await _api.getLatestMessage(sessionId: sessionId, filter: filter),
    directory: directory,
  );

  Future<PluginMessageWithParts?> _mapMessage({
    required String sessionId,
    required SessionMessageInfo? message,
    required String directory,
  }) async => message == null
      ? null
      : _messageMapper.mapMessage(
          sessionId: sessionId,
          message: message,
          agentNames: await getAgentNames(directory: directory),
        );

  Future<List<PluginAgent>> getAgents({required String directory}) async => [
    for (final agent in await _api.listAgents(directory: directory)) _modelMapper.mapAgent(agent: agent),
  ];

  Future<V2AgentNames> getAgentNames({required String directory}) async =>
      V2AgentNames.fromAgents(agents: await _api.listAgents(directory: directory));

  /// Whether OpenCode loaded [directory], which it does on the folder's first
  /// request. Its plugins add the folder's agents, models, commands and skills
  /// one after another, and it lists the plugins, built-in ones included, only
  /// once all those on disk ran. One it still has to install comes later.
  Future<bool> isFolderLoaded({required String directory}) => _api.listsPlugins(directory: directory);

  Future<PluginProvidersResult> getProviders({required String directory}) async {
    final models = await _api.listModels(directory: directory);
    final defaultModel = await _api.getDefaultModel(directory: directory);
    final providers = await _api.listProviders(directory: directory);
    return _modelMapper.mapProviders(providers: providers, models: models, defaultModel: defaultModel);
  }

  Future<List<PluginCommand>> getCommands({required String? directory}) async => [
    for (final command in await _api.listCommands(directory: directory)) _modelMapper.mapCommand(command: command),
  ];

  Future<List<PluginCommand>> getSkills({required String? directory}) async => [
    for (final skill in await _api.listSkills(directory: directory)) _modelMapper.mapSkill(skill: skill),
  ];

  /// The native active-session endpoint is global and contains only running IDs.
  Future<Set<String>> getActiveSessionIds() async => (await _api.getActiveSessions()).keys.toSet();

  /// Pending permissions and forms live only in memory per loaded location, so
  /// these are the only directories that can hold pending input.
  Future<Set<String>> getLoadedDirectories() async => {
    for (final location in await _api.listLoadedLocations()) location.directory,
  };

  // Keep native constraints for the activity tracker and form-answer validator.
  Future<List<PermissionRequest>> getPendingPermissions({required String directory}) =>
      _api.listPermissions(directory: directory);

  Future<List<FormInfo>> getPendingForms({required String directory}) => _api.listForms(directory: directory);

  Future<PluginSession> createSession({
    required String directory,
    required String? title,
    required String? agent,
    required PluginAgentModel? model,
  }) async {
    final location = await _api.getLocation(directory: directory);
    final nativeAgent = agent == null ? null : await _nativeAgent(directory: location.directory, selection: agent);
    final session = await _api.createSession(
      body: V2CreateSessionBody(
        location: LocationPublicRef(directory: location.directory),
        title: title,
        agent: nativeAgent,
        model: model == null ? null : _modelRef(model: model),
      ),
    );
    return _modelMapper.mapSession(session: session, projectId: location.project.canonical);
  }

  Future<PluginAgentModel?> getSessionModel({required String sessionId}) async {
    final session = await _api.getSession(sessionId: sessionId);
    if (session.model case final model?) {
      return PluginAgentModel(providerID: model.providerID, modelID: model.id, variant: model.variant);
    }
    final model = await _api.getDefaultModel(directory: session.location.directory);
    return model == null ? null : PluginAgentModel(providerID: model.providerID, modelID: model.id, variant: null);
  }

  Future<void> switchAgent({required String sessionId, required String directory, required String agent}) async {
    final nativeAgent = await _nativeAgent(directory: directory, selection: agent);
    await _api.switchAgent(
      sessionId: sessionId,
      body: V2SwitchAgentBody(agent: nativeAgent),
    );
  }

  Future<void> switchModel({required String sessionId, required PluginAgentModel model}) => _api.switchModel(
    sessionId: sessionId,
    body: V2SwitchModelBody(model: _modelRef(model: model)),
  );

  /// Returns the id of the message OpenCode made of the prompt.
  Future<String> sendPrompt({
    required String sessionId,
    required String? promptId,
    required List<PluginPromptPart> parts,
  }) async {
    final message = await _api.prompt(
      sessionId: sessionId,
      body: V2PromptBody(
        id: _promptMessageId(promptId: promptId),
        text: parts.whereType<PluginPromptPartText>().map((part) => part.text).join("\n\n"),
        files: _files(parts: parts),
        agents: null,
        skills: null,
        delivery: null,
        resume: null,
      ),
    );
    return message.id;
  }

  Future<void> sendCommand({required String sessionId, required String command, required String arguments}) =>
      _api.command(
        sessionId: sessionId,
        body: V2CommandBody(name: command, text: arguments, files: null, agents: null, skills: null, delivery: null),
      );

  /// OpenCode 2 has no skill command; its clients attach the skill to a prompt,
  /// and the server adds the skill's instructions to that turn.
  Future<void> sendSkill({
    required String sessionId,
    required String? promptId,
    required String skillId,
    required String arguments,
  }) => _api.prompt(
    sessionId: sessionId,
    body: V2PromptBody(
      id: _promptMessageId(promptId: promptId),
      text: arguments,
      files: null,
      agents: null,
      skills: [PromptInputSkillAttachment(id: skillId, mention: null)],
      delivery: null,
      resume: null,
    ),
  );

  Future<PluginSession> renameSession({required String sessionId, required String title}) async {
    await _api.renameSession(
      sessionId: sessionId,
      body: V2RenameSessionBody(title: title),
    );
    return await getSession(sessionId: sessionId);
  }

  Future<void> deleteSession({required String sessionId}) => _api.deleteSession(sessionId: sessionId);

  Future<void> deleteWorktree({required String directory, required String worktreePath, required bool force}) async {
    final location = await _api.getLocation(directory: directory);
    await _api.removeWorktree(
      body: WorktreeRemoveInput(projectID: location.project.id, directory: worktreePath, force: force),
    );
  }

  Future<bool> interrupt({required String sessionId, required bool resume}) async =>
      (await _api.interrupt(sessionId: sessionId, resume: resume)).interrupted;

  Future<void> compact({required String sessionId, required String? promptId}) async {
    await _api.compact(
      sessionId: sessionId,
      body: V2CompactBody(
        id: _promptMessageId(promptId: promptId),
        delivery: null,
      ),
    );
  }

  Future<void> addSyntheticMessage({
    required String sessionId,
    required String text,
    required String? description,
    required bool resume,
  }) async {
    await _api.synthetic(
      sessionId: sessionId,
      body: V2SyntheticBody(id: null, text: text, description: description, delivery: null, resume: resume),
    );
  }

  Future<void> replyToPermission({
    required String sessionId,
    required String requestId,
    required PluginPermissionReply reply,
  }) => _api.replyPermission(
    sessionId: sessionId,
    requestId: requestId,
    body: V2PermissionReplyBody(
      decision: switch (reply) {
        PluginPermissionReply.once => PermissionReply.once,
        PluginPermissionReply.always => PermissionReply.always,
        PluginPermissionReply.reject => PermissionReply.reject,
      },
      message: null,
    ),
  );

  Future<void> replyToForm({
    required String sessionId,
    required String formId,
    required FormReply body,
    required String? directory,
  }) => _api.replyForm(sessionId: sessionId, formId: formId, body: body, directory: directory);

  Future<void> cancelForm({required String sessionId, required String formId, required String? directory}) =>
      _api.cancelForm(sessionId: sessionId, formId: formId, directory: directory);

  Future<String> _nativeAgent({required String directory, required String selection}) async {
    final names = await getAgentNames(directory: directory);
    final id = names.nativeId(selection: selection);
    if (id == null) {
      throw const PluginStaleOptionsException(
        operation: "resolveAgent",
        message: "The selected OpenCode agent is no longer offered",
      );
    }
    return id;
  }

  ModelRef _modelRef({required PluginAgentModel model}) =>
      ModelRef(providerID: model.providerID, id: model.modelID, variant: model.variant);

  String? _promptMessageId({required String? promptId}) => promptId == null
      ? null
      : V2MessageMapper.withPromptId(messageId: generateOpenCodeMessageId(), promptId: promptId);

  List<PromptInputFileAttachment> _files({required List<PluginPromptPart> parts}) {
    final files = <PromptInputFileAttachment>[];
    for (final part in parts) {
      final file = switch (part) {
        PluginPromptPartText() => null,
        PluginPromptPartFileUrl() => (uri: part.url, name: part.filename),
        PluginPromptPartFileData() => (uri: "data:${part.mime};base64,${part.base64}", name: part.filename),
      };
      if (file != null) {
        files.add(
          PromptInputFileAttachment(uri: file.uri, source: null, name: file.name, description: null, mention: null),
        );
      }
    }
    return files;
  }

  String _projectId({required SessionInfo session, required List<Project> projects}) =>
      projects.firstWhere((project) => project.id == session.projectID).canonical;

  /// Native project ID to canonical directory. OpenCode omits archived projects
  /// from this list but still lists their sessions; list reads skip those
  /// sessions, as their projects are hidden too.
  Map<String, String> _listedProjectIds({required List<Project> projects}) => {
    for (final project in projects) project.id: project.canonical,
  };

  PluginProjectActivity? _activity({required List<SessionInfo> sessions}) {
    if (sessions.isEmpty) return null;
    return PluginProjectActivity(
      createdAt: sessions.map((session) => session.time.created.toInt()).reduce((a, b) => a < b ? a : b),
      updatedAt: sessions.map((session) => session.time.updated.toInt()).reduce((a, b) => a > b ? a : b),
    );
  }
}
