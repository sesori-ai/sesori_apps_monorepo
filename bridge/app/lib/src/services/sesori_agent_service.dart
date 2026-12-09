import "dart:async";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/learning_repository.dart";
import "../repositories/mappers/sesori_agent_mapper.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/project_catalog_identity_calculator.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "learning_service.dart";
import "outside_session_service.dart";
import "permission_auto_approval_service.dart";
import "project_mutation_service.dart";
import "sesori_message_service.dart";
import "sesori_setup_service.dart";
import "session_creation_service.dart";
import "session_mutation_dispatcher.dart";
import "session_notice_service.dart";
import "session_options_service.dart";
import "work_list_service.dart";

/// Why [SesoriAgentService] refused a call.
enum SesoriAgentRefusal() {
  /// The caller is neither an orchestrator nor an agent.
  notSesori,

  /// Only an orchestrator may do this.
  orchestratorOnly,

  /// Only an agent may do this.
  agentOnly,
  blankName,
  nameTooLong,

  /// Another member of the profile, the orchestrator included, has the name.
  nameTaken,
  labelTooLong,
  blankRole,

  /// The role does not fit in an instructions file.
  roleTooLong,

  /// The harness cannot serve Sesori's tools, or this bridge does not run it.
  harnessNotEligible,

  /// The harness cannot start a session now.
  harnessUnavailable,

  /// The harness does not offer the model asked for.
  modelNotOffered,
  folderNotAbsolute,
  folderNotFound,
  folderNotDirectory,

  /// The caller's profile has no agent of that id.
  unknownAgent,
  notPaused,
}

class const SesoriAgentRefusedException({required final SesoriAgentRefusal reason}) implements Exception {
  @override
  String toString() => "SesoriAgentRefusedException: ${reason.name}";
}

/// What [SesoriAgentService.brief] tells an orchestrator or agent about
/// itself.
final class const SesoriBrief({
  required final SesoriAgent member,

  /// Null while it has none.
  required final String? instructions,

  /// The skills it loads, and for an orchestrator its agents' skill names;
  /// null while there are none.
  required final String? skillIndex,
});

/// The roster of each profile as its orchestrator and agents manage it: the
/// `agents` tool group and `GET /agents`. Each call checks the caller's role
/// and keeps it to its own profile.
class SesoriAgentService({
  required final SesoriAgentRepository _agents,
  required final LearningService _learning,
  required final SesoriSetupService _setup,
  required final SessionCreationService _sessionCreation,
  required final SessionRepository _sessions,
  required final SessionOptionsService _options,
  required final ProjectCatalogIdentityCalculator _projectIdentity,
  required final ProjectMutationService _projects,
  required final SessionNoticeService _notices,
  required final SesoriMessageService _messages,
  required final WorkListService _work,
  required final OutsideSessionService _outsideSessions,
  required final SessionMutationDispatcher _sessionMutations,
  required final PermissionAutoApprovalService _autoApproval,
  required final Clock _clock,
}) {
  static const int maxNameLength = 40;
  static const int maxLabelLength = 40;

  /// The harnesses an agent can run on, as `GET /sesori` lists them.
  Future<List<SesoriEligibleHarness>> listHarnesses({required SesoriToolCaller caller}) async {
    await _orchestrator(caller: caller);
    return _setup.eligibleHarnesses();
  }

  /// Starts a new agent in the caller's profile: its session on [pluginId] in
  /// YOLO, in the catalog project of [folder] or project-less, with [role]
  /// as its first instructions, then sends it its opening notice.
  Future<SesoriAgent> createAgent({
    required SesoriToolCaller caller,
    required String name,
    required String role,
    required String pluginId,
    required PromptModel? model,
    required String? folder,
    required String? label,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final member = await _newMember(profileId: orchestrator.profileId, name: name, role: role, label: label);
    await _requireHarness(pluginId: pluginId);
    final projectId = folder == null ? null : await _projectOf(folder: folder);
    // A model the harness does not offer would fail only at the first prompt.
    if (model != null &&
        !await _options.offersModel(
          pluginId: pluginId,
          projectId: projectId ?? _projectIdentity.scratchRoot,
          model: model,
          context: "create_agent",
        )) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.modelNotOffered);
    }

    final session = await _sessionCreation.createSesoriSession(
      pluginId: pluginId,
      projectId: projectId,
      model: model,
      // With the session row, so the agent never exists outside the roster or
      // outside YOLO.
      register: ({required sessionId}) async {
        await _sessions.setApprovalOverride(sessionId: sessionId, approvalOverride: SessionApprovalMode.yolo);
        await _agents.addAgent(
          profileId: orchestrator.profileId,
          role: SesoriAgentRole.agent,
          name: member.name,
          label: member.label,
          sessionId: sessionId,
          pluginId: pluginId,
        );
      },
    );
    final agent =
        await _agents.agentForSession(sessionId: session.id) ??
        (throw StateError("Session ${session.id} was stored without its agent"));
    await _learning.seedInstructions(member: agent, text: member.instructions);
    // Before the tool returns, so the orchestrator's first message comes
    // after it.
    await _notices.deliver(
      sessionId: agent.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      build: () => SessionNotice(
        summary: "Sesori started ${agent.name}",
        guidance:
            "You are ${agent.name}, one of Sesori's long-lived agents. Sesori, the user's orchestrator, gives you "
            "your work with messages and you answer it with message_sesori. Call get_brief now for your "
            "instructions, then wait for Sesori's first message.",
        reference: null,
        detail: null,
      ),
      onSent: null,
    );
    return agent;
  }

  /// Makes the outside session [sessionId] the one conversation of a new
  /// agent in the caller's profile, on the session's own harness, folder and
  /// model: it runs in YOLO from now on, [role] becomes its first
  /// instructions, and an opening notice tells it who it is now once its turn
  /// ends. The agent keeps the whole conversation so far. Returns without
  /// waiting for that notice.
  Future<SesoriAgent> createAgentFromSession({
    required SesoriToolCaller caller,
    required String sessionId,
    required String name,
    required String role,
    required String? label,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final member = await _newMember(profileId: orchestrator.profileId, name: name, role: role, label: label);
    await _requireHarness(pluginId: (await _outsideSessions.requireOutsideSession(sessionId: sessionId)).pluginId);
    final agent = await _sessionMutations.changeApprovalOverride(
      sessionId: sessionId,
      change: () async {
        // Again under the session's lock, which archive and delete take too:
        // the session may have changed hands or ended while this waited.
        final session = await _outsideSessions.requireOutsideSession(sessionId: sessionId);
        // The roster row, the YOLO override and the first instructions commit
        // together, so the agent never exists without any of them.
        final (:agent, alongside: updated) = await _agents.adoptSession(
          profileId: orchestrator.profileId,
          name: member.name,
          label: member.label,
          sessionId: session.id,
          pluginId: session.pluginId,
          alongside: (agent) async {
            final updated = await _sessions.setApprovalOverride(
              sessionId: session.id,
              approvalOverride: SessionApprovalMode.yolo,
            );
            if (updated == null) throw StateError("session ${session.id} vanished while Sesori took it over");
            await _learning.seedInstructions(member: agent, text: member.instructions);
            return updated;
          },
        );
        return (session: updated, result: agent);
      },
    );
    // What it was waiting on before it ran in YOLO.
    await _autoApproval.approvePending();
    unawaited(
      _notices.deliver(
        sessionId: agent.sessionId,
        timing: SessionNoticeTiming.afterTurn,
        build: () => SessionNotice(
          summary: "Sesori made this conversation ${agent.name}",
          guidance:
              "The user started this conversation outside Sesori and handed it to Sesori, the user's orchestrator. "
              "From now on you are ${agent.name}, one of Sesori's long-lived agents: everything above stays your "
              "context, Sesori gives you your work with messages and you answer it with message_sesori. Call "
              "get_brief now for your instructions, then wait for Sesori's first message.",
          reference: null,
          detail: null,
        ),
        onSent: null,
      ),
    );
    return agent;
  }

  /// The agents of the caller's profile, oldest first.
  Future<List<SesoriAgent>> listAgents({required SesoriToolCaller caller}) async {
    final orchestrator = await _orchestrator(caller: caller);
    return await _agentsOf(profileId: orchestrator.profileId);
  }

  /// The agents of [profileId], oldest first, as the app reads them. An
  /// unknown profile has none.
  Future<SesoriAgentList> agentList({required String profileId}) async => SesoriAgentList(
    agents: [for (final agent in await _agentsOf(profileId: profileId)) agent.toSummary()],
  );

  Future<List<SesoriAgent>> _agentsOf({required String profileId}) async => [
    for (final member in await _agents.membersOfProfile(profileId: profileId))
      if (member.role == SesoriAgentRole.agent) member,
  ];

  /// Resumes the paused agent [agentId] of the caller's profile and delivers
  /// the messages that waited for it and the changes to its work list made
  /// while it was paused.
  Future<SesoriAgent> resumeAgent({required SesoriToolCaller caller, required String agentId}) async {
    final orchestrator = await _orchestrator(caller: caller);
    final agent = await _agents.agentById(agentId: agentId);
    if (agent == null || agent.profileId != orchestrator.profileId || agent.role != SesoriAgentRole.agent) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.unknownAgent);
    }
    if (agent.pause == null) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.notPaused);
    await _agents.setPause(agentId: agent.id, pause: null);
    unawaited(_messages.resumePending(agentId: agent.id));
    unawaited(_work.resumePending(agentId: agent.id));
    return agent;
  }

  /// Pauses the calling agent with [reason]. An agent already paused keeps
  /// its first pause.
  Future<SesoriAgentPause> pauseSelf({required SesoriToolCaller caller, required String reason}) async {
    final agent = await _member(caller: caller);
    if (agent.role != SesoriAgentRole.agent) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.agentOnly);
    }
    if (agent.pause case final pause?) return pause;
    final pause = SesoriAgentPause(
      pausedAt: DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true),
      reason: reason,
    );
    await _agents.setPause(agentId: agent.id, pause: pause);
    return pause;
  }

  /// Who the caller is, with its instructions and the skills it loads.
  Future<SesoriBrief> brief({required SesoriToolCaller caller}) async {
    final member = await _member(caller: caller);
    return SesoriBrief(
      member: member,
      instructions: await _learning.instructionsOf(member: member),
      skillIndex: await _learning.skillIndex(member: member),
    );
  }

  Future<SesoriAgent> _member({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.notSesori));

  Future<SesoriAgent> _orchestrator({required SesoriToolCaller caller}) async {
    final member = await _member(caller: caller);
    if (member.role != SesoriAgentRole.orchestrator) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.orchestratorOnly);
    }
    return member;
  }

  /// The checked name, label and instructions of a new agent of [profileId].
  Future<({String name, String? label, String instructions})> _newMember({
    required String profileId,
    required String name,
    required String role,
    required String? label,
  }) async {
    final trimmedName = name.trim();
    final instructions = role.trim();
    final trimmedLabel = label?.trim();
    if (trimmedName.isEmpty) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.blankName);
    if (trimmedName.length > maxNameLength) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.nameTooLong);
    }
    if (trimmedLabel != null && trimmedLabel.length > maxLabelLength) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.labelTooLong);
    }
    if (instructions.isEmpty) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.blankRole);
    if (!LearningRepository.instructionsFit(text: instructions)) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.roleTooLong);
    }
    final members = await _agents.membersOfProfile(profileId: profileId);
    if (members.any((member) => member.name.toLowerCase() == trimmedName.toLowerCase())) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.nameTaken);
    }
    return (
      name: trimmedName,
      label: trimmedLabel == null || trimmedLabel.isEmpty ? null : trimmedLabel,
      instructions: instructions,
    );
  }

  /// Refuses a harness that cannot run an agent now.
  Future<void> _requireHarness({required String pluginId}) async {
    final harness = _setup.eligibleHarnesses().where((harness) => harness.pluginId == pluginId).firstOrNull;
    if (harness == null) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.harnessNotEligible);
    if (!harness.available) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.harnessUnavailable);
    // A dormant harness declares tool support before it knows its own
    // version, so start it and ask again before anything is stored.
    await _sessions.ensurePluginRoutable(pluginId: pluginId, operation: SessionOperation.createSession);
    if (!_sessions.sesoriToolsSupported(pluginId: pluginId)) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.harnessNotEligible);
    }
  }

  /// The catalog project of [folder], opened when it is not listed yet.
  Future<String> _projectOf({required String folder}) async {
    if (!p.isAbsolute(folder)) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.folderNotAbsolute);
    return switch (await _projects.openProject(path: folder, gitAction: OpenProjectGitAction.openWithoutGit)) {
      OpenProjectSuccess(:final project) => project.id,
      OpenProjectDirectoryNotFound() => throw const SesoriAgentRefusedException(
        reason: SesoriAgentRefusal.folderNotFound,
      ),
      OpenProjectPathNotDirectory() => throw const SesoriAgentRefusedException(
        reason: SesoriAgentRefusal.folderNotDirectory,
      ),
      OpenProjectGitChoiceRequired() => throw StateError("Opening without Git never asks about Git"),
    };
  }
}
