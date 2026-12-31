import "dart:async";

import "package:clock/clock.dart";
import "package:path/path.dart" as p;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginSessionRelease;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../models/session_stop_source.dart";
import "../repositories/duty_repository.dart";
import "../repositories/duty_state_repository.dart";
import "../repositories/harness_handoff_repository.dart";
import "../repositories/learning_repository.dart";
import "../repositories/mappers/sesori_agent_mapper.dart";
import "../repositories/models/harness_start_blocker.dart";
import "../repositories/models/kept_notice.dart";
import "../repositories/models/question_page.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/sesori_duty.dart";
import "../repositories/models/sesori_profile.dart";
import "../repositories/models/session_abort_result.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/models/stored_session.dart";
import "../repositories/models/undelivered_messages.dart";
import "../repositories/models/work_item.dart";
import "../repositories/project_catalog_identity_calculator.dart";
import "../repositories/prompt_upload_repository.dart";
import "../repositories/provider_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/session_repository.dart";
import "../repositories/trackers/sesori_message_hold_tracker.dart";
import "added_tool_service.dart";
import "agent_outage_service.dart";
import "harness_account_service.dart";
import "harness_handoff_service.dart";
import "inbox_service.dart";
import "kept_notice_service.dart";
import "learning_service.dart";
import "outside_session_service.dart";
import "permission_auto_approval_service.dart";
import "project_mutation_service.dart";
import "secret_run_service.dart";
import "secret_service.dart";
import "sesori_agent_account_choice.dart";
import "sesori_message_service.dart";
import "sesori_setup_service.dart";
import "session_abort_service.dart";
import "session_continuation_service.dart";
import "session_creation_service.dart";
import "session_mutation_dispatcher.dart";
import "session_notice_service.dart";
import "session_options_service.dart";
import "session_prompt_service.dart";
import "session_send_rejected_exception.dart";
import "session_send_service.dart";
import "wake_up_adoption_service.dart";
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

  /// The harness does not offer the model asked for.
  modelNotOffered,

  /// The model does not offer the effort asked for.
  effortNotOffered,

  /// Neither a model nor another harness was given.
  modelRequired,

  /// The agent runs on that harness already.
  sameHarness,

  /// The agent's running turn did not stop, so it stays where it is.
  turnNotStopped,

  /// Another move of the agent is under way.
  moveInProgress,

  /// The agent moved to another session since the call started.
  agentMoved,

  /// The harness kept the agent's process, so it stays on its account.
  processKept,
  folderNotAbsolute,
  folderNotFound,
  folderNotDirectory,

  /// The caller's profile has no agent of that id.
  unknownAgent,
  notPaused,

  /// The user paused the agent, and only the user resumes it, from the app.
  pausedByUser,

  /// An agent cannot be merged into itself.
  sameAgent,

  /// The agent to merge into is paused, and a merge would start its turn.
  targetPaused,
}

class const SesoriAgentRefusedException({required final SesoriAgentRefusal reason}) implements Exception {
  @override
  String toString() => "SesoriAgentRefusedException: ${reason.name}";
}

/// The harness asked for cannot start a session now, for [blocker].
class const SesoriHarnessUnavailableException({required final HarnessStartBlocker blocker}) implements Exception {
  @override
  String toString() => "SesoriHarnessUnavailableException: ${blocker.name}";
}

/// Why an agent cannot move to another profile now.
enum SesoriAgentMoveRefusal() {
  /// The agent is retired, or no longer in the profile it moves from.
  agentGone,
  unknownProfile,
  profileArchived,

  /// The agent is in that profile already.
  sameProfile,

  /// A member of the profile it moves to, the orchestrator included, has the
  /// agent's name.
  nameTaken,
}

class const SesoriAgentMoveRefusedException({required final SesoriAgentMoveRefusal reason}) implements Exception {
  @override
  String toString() => "SesoriAgentMoveRefusedException: ${reason.name}";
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

  /// The open items of its own work list, live rather than stored, so the
  /// instructions need not track progress.
  required final List<WorkItem> openWork,

  /// The names of the added MCP servers it may use.
  required final List<String> addedServers,
});

/// What [SesoriAgentService.retireAgent] left for the orchestrator to hand
/// on.
final class const SesoriAgentRetirement({
  required final SesoriAgent agent,

  /// The retired agent's duties, now [dutiesOwner]'s, oldest first.
  required final List<SesoriDuty> duties,

  /// The agent the duties went to, or null for the orchestrator.
  required final SesoriAgent? dutiesOwner,

  /// The items about the user's answers in the Inbox, now on the
  /// orchestrator's list.
  required final List<WorkItem> inboxItems,

  /// The open items that stay on the retired agent's list.
  required final List<WorkItem> openWork,
}) {
  /// Names the first [inboxItems] for the orchestrator, which reads the rest
  /// on its list, or null without any.
  String? get inboxItemsLine {
    if (inboxItems.isEmpty) return null;
    final names = [for (final item in inboxItems.take(3)) "${item.name} (id: ${item.id})"].join(", ");
    final more = inboxItems.length > 3 ? " and ${inboxItems.length - 3} more" : "";
    return "These Inbox items are on your list now: $names$more.";
  }
}

/// The page [SesoriAgentService.moveAgent] filed for the user's approval.
final class const SesoriAgentMoveRequest({
  required final SesoriAgent agent,
  required final SesoriProfile target,
  required final QuestionPage page,
});

/// What [SesoriAgentService.moveToProfile] moved.
final class const SesoriAgentMove({
  /// The agent as it was in [from].
  required final SesoriAgent agent,
  required final SesoriProfile from,
  required final SesoriProfile to,

  /// The agent's duties, now in [to], oldest first.
  required final List<SesoriDuty> duties,

  /// The skills that went along, as they are in [to].
  required final List<SesoriSkill> skills,

  /// What did not move from [from]'s folder after the database moved, for
  /// the notice; the log has each error.
  required final List<String> filesLeft,
});

/// The two agents of a merge [SesoriAgentService.mergeAgent] started.
final class const SesoriAgentMergeStart({required final SesoriAgent source, required final SesoriAgent target});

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
  required final ProviderRepository _providers,
  required final ProjectCatalogIdentityCalculator _projectIdentity,
  required final ProjectMutationService _projects,
  required final SessionNoticeService _notices,
  required final KeptNoticeService _keptNotices,
  required final AgentOutageService _outages,
  required final SesoriMessageService _messages,
  required final WorkListService _work,
  required final AddedToolService _addedTools,
  required final OutsideSessionService _outsideSessions,
  required final SessionMutationDispatcher _sessionMutations,
  required final PermissionAutoApprovalService _autoApproval,
  required final DutyRepository _duties,
  required final DutyStateRepository _dutyStates,
  required final SecretRunService _secretRuns,
  required final SecretService _secrets,
  required final SesoriProfileRepository _profiles,
  required final PromptUploadRepository _pageImages,
  required final InboxService _inbox,
  required final SessionContinuationService _continuations,
  required final WakeUpAdoptionService _wakeUpAdoption,
  required final SessionAbortService _abort,
  required final SessionSendService _sends,
  required final SessionPromptService _prompts,
  required final HarnessAccountService _harnessAccounts,
  required final HarnessHandoffService _handoffs,
  required final HarnessHandoffRepository _handoffRecords,
  required final SesoriMessageHoldTracker _messageHolds,
  required final Clock _clock,
}) {
  static const int maxNameLength = 40;
  static const int maxLabelLength = 40;

  /// The agents moving to another harness or account now, one move each at a
  /// time.
  final Set<String> _moving = {};

  /// The session each member's newest move went to, while its hand-off
  /// summary is still being written: the hand-off sends its notice once it
  /// ends, a resume included. A hand-off whose move a newer one superseded
  /// is dropped.
  final Map<String, String> _handoffDestinations = {};

  final StreamController<void> _orchestratorMoves = StreamController<void>.broadcast();

  /// Fires once an orchestrator moved to a new session on another harness,
  /// so every surface reloads `GET /sesori` and follows its new chat.
  Stream<void> get orchestratorMoves => _orchestratorMoves.stream;

  /// Fires once any profile's roster changed, so every surface lists its
  /// agents anew.
  Stream<void> get rosterChanges => _agents.rosterChanges;

  /// The harnesses an agent can run on, as `GET /sesori` lists them, each
  /// with why it cannot start a session now, or null when it can, and the
  /// accounts added for it.
  Future<List<({SesoriEligibleHarness harness, HarnessStartBlocker? blocker, List<HarnessAccountSummary> accounts})>>
  listHarnesses({
    required SesoriToolCaller caller,
  }) async {
    await _member(caller: caller);
    return [
      for (final harness in _setup.eligibleHarnesses())
        (
          harness: harness,
          blocker: _setup.harnessStartBlocker(pluginId: harness.pluginId),
          accounts: await _setup.harnessAccounts(pluginId: harness.pluginId),
        ),
    ];
  }

  /// The models [pluginId] offers a session without a project, read anew when
  /// the stored list is old, or null when they cannot be read. Can start the
  /// harness.
  Future<ProviderListResponse?> listModels({required SesoriToolCaller caller, required String pluginId}) async {
    await _member(caller: caller);
    await _requireHarness(pluginId: pluginId);
    return await _options.currentProviders(pluginId: pluginId, projectId: _projectIdentity.scratchRoot);
  }

  /// Starts a new agent in the caller's profile: its session on [pluginId] in
  /// YOLO, on [model] at [variant] or their defaults, in the catalog project of [folder] or project-less, on the added
  /// account [accountId] or the computer's own login, with [role] as its
  /// first instructions, then sends it its opening notice.
  Future<SesoriAgent> createAgent({
    required SesoriToolCaller caller,
    required String name,
    required String role,
    required String pluginId,
    required String? accountId,
    required PromptModel? model,
    required SessionVariant? variant,
    required String? folder,
    required String? label,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final member = await _newMember(profileId: orchestrator.profileId, name: name, role: role, label: label);
    final (:projectId, :selection) = await checkedStart(
      pluginId: pluginId,
      folder: folder,
      model: model,
      variant: variant,
      context: "create_agent",
    );

    final session = await _sessionCreation.createSesoriSession(
      inFolderOf: null,
      pluginId: pluginId,
      accountId: accountId,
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
    // Before the opening notice, whose turn already runs at the effort.
    if (selection != null) await _prompts.selectModel(sessionId: session.id, model: selection);
    // Before the tool returns, so the orchestrator's first message comes
    // after it.
    await _deliverOpeningNotice(agent: agent, harnessMove: null);
    return agent;
  }

  /// What a new session for [context] starts with, once [pluginId] can run one
  /// now: the catalog project of [folder], or null for none, and [model] at
  /// [variant] when the harness offers it. Refuses anything else, as a model
  /// it does not offer would fail only at the first prompt.
  Future<({String? projectId, AgentModel? selection})> checkedStart({
    required String pluginId,
    required String? folder,
    required PromptModel? model,
    required SessionVariant? variant,
    required String context,
  }) async {
    await _requireHarness(pluginId: pluginId);
    final projectId = folder == null ? null : await _projectOf(folder: folder);
    final selection = model == null
        ? null
        : await _offeredModel(
            pluginId: pluginId,
            projectId: projectId,
            model: model,
            variant: variant,
            context: context,
          );
    return (projectId: projectId, selection: selection);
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
    // Its reminders become the agent's duties, as Sesori's sessions use no
    // wake-ups.
    await _wakeUpAdoption.adoptSession(sessionId: agent.sessionId);
    // What it was waiting on before it ran in YOLO.
    await _autoApproval.approvePending();
    unawaited(_deliverOpeningNotice(agent: agent, harnessMove: null));
    return agent;
  }

  /// Sends the opening notices that wait: the one of [agentId] when given,
  /// such as an agent just resumed, otherwise every one, as at startup. A
  /// paused agent's waits for its resume. Completes once each delivery ends;
  /// never throws.
  Future<void> resumeOpeningNotices({required String? agentId}) async {
    try {
      final List<SesoriAgent> agents;
      if (agentId == null) {
        agents = await _agents.agentsAwaitingOpeningNotice();
      } else {
        final agent = await _agents.agentById(agentId: agentId);
        final pending = agent == null ? null : await _agents.pendingOpeningNotice(agentId: agentId);
        agents = agent == null || pending == null ? const [] : [agent];
      }
      await Future.wait([
        for (final agent in agents)
          // A harness change told after a restart or a resume no longer knows
          // the session it left.
          if (agent.pause == null && !_handoffDestinations.containsKey(agent.id))
            _deliverOpeningNotice(agent: agent, harnessMove: null),
      ]);
    } on Object catch (error, stackTrace) {
      Log.w(
        "Could not resume the waiting opening notices${agentId == null ? "" : " of agent $agentId"}",
        error,
        stackTrace,
      );
    }
  }

  /// How long a takeover's opening notice waits, at most, for the harness to
  /// let go of a process that holds work, and at most how many of the
  /// session's idles. A background dev server can hold one for good.
  static const Duration openingNoticeReleaseWait = Duration(minutes: 10);
  static const int openingNoticeReleaseIdles = 5;

  /// How many tries in all, the first included, an opening notice's delivery
  /// gets when sends drop, and the first wait between them; each wait doubles
  /// the one before.
  static const int openingNoticeRetries = 5;
  static const Duration openingNoticeRetryDelay = Duration(seconds: 2);

  /// Tells [agent] who it is once its session's turn ends, unless it was
  /// told already or is paused, then sends the messages that waited for it.
  /// The agent's row records the notice until it is sent, so a bridge
  /// restart sends it again, and a dropped send is tried again while it
  /// waits. The [harnessMove] it was just moved by, with its hand-off, rides
  /// along with a harness-changed notice. Completes once the delivery ends;
  /// never throws.
  Future<void> _deliverOpeningNotice({required SesoriAgent agent, required _HarnessMove? harnessMove}) async {
    // One wait for the release across every try, so the cap bounds it all.
    final releaseWait = _OpeningNoticeReleaseWait(since: _clock.now());
    for (var attempt = 0; ; attempt++) {
      final outcome = await _deliverOpeningNoticeOnce(
        agent: agent,
        releaseWait: releaseWait,
        harnessMove: harnessMove,
      );
      Log.i("Opening notice of agent ${agent.id}: ${outcome.name}");
      switch (outcome) {
        case SessionNoticeOutcome.sent:
          await _confirmOpeningNoticeSent(agent: agent);
          try {
            await _handoffRecords.clear(sessionId: agent.sessionId);
          } on Object catch (error, stackTrace) {
            Log.w("Could not clear the sent hand-off of agent ${agent.id}", error, stackTrace);
          }
          // Messages queued for a session the agent left go to this one now.
          unawaited(_messages.resumePending(agentId: agent.id));
          return;
        case SessionNoticeOutcome.skippedInactive || SessionNoticeOutcome.nothingToSend || SessionNoticeOutcome.unclear:
          return;
        case SessionNoticeOutcome.dropped:
          if (attempt + 1 >= openingNoticeRetries) {
            Log.w(
              "Gave up on the opening notice of agent ${agent.id}; its harness becoming ready, startup or "
              "resume_agent sends it",
            );
            return;
          }
          await Future<void>.delayed(openingNoticeRetryDelay * (1 << attempt));
          try {
            if (await _agents.pendingOpeningNotice(agentId: agent.id) == null) return;
          } on Object catch (error, stackTrace) {
            Log.w("Stopped retrying the opening notice of agent ${agent.id}", error, stackTrace);
            return;
          }
      }
    }
  }

  /// Clears [agent]'s opening-notice marker once its notice went out, when
  /// recording that failed in the delivery, so its messages are not held
  /// back until a restart.
  Future<void> _confirmOpeningNoticeSent({required SesoriAgent agent}) async {
    for (var attempt = 0; attempt < openingNoticeRetries; attempt++) {
      try {
        if (await _agents.pendingOpeningNotice(agentId: agent.id) == null) return;
        await _agents.markOpeningNoticeSent(agentId: agent.id, sessionId: agent.sessionId);
        return;
      } on Object catch (error, stackTrace) {
        Log.w("Could not record the sent opening notice of agent ${agent.id}", error, stackTrace);
      }
      await Future<void>.delayed(openingNoticeRetryDelay * (1 << attempt));
    }
  }

  Future<SessionNoticeOutcome> _deliverOpeningNoticeOnce({
    required SesoriAgent agent,
    required _OpeningNoticeReleaseWait releaseWait,
    required _HarnessMove? harnessMove,
  }) async {
    var releaseLater = false;
    final outcome = await _notices.deliverDraft(
      sessionId: agent.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      build: () async {
        // Read again on the session's lane: the agent may have paused, been
        // told or moved on to a newer session meanwhile.
        final current = await _agents.agentById(agentId: agent.id);
        if (current == null || current.pause != null || current.sessionId != agent.sessionId) {
          return const SessionNoticeNothing();
        }
        switch (await _agents.pendingOpeningNotice(agentId: agent.id)) {
          case null:
            return const SessionNoticeNothing();
          case SesoriOpeningNotice.started:
            return SessionNoticeSend(
              notice: SessionNotice(
                summary: "Sesori started ${current.name}",
                guidance:
                    "You are ${current.name}, one of Sesori's long-lived agents. Sesori, the user's orchestrator, "
                    "gives you your work with messages and you answer it with message_sesori. Call get_brief now "
                    "for your instructions, then wait for Sesori's first message.",
                reference: null,
                detail: null,
              ),
            );
          case SesoriOpeningNotice.harnessChanged:
            return SessionNoticeSend(
              notice: SessionNotice(
                summary: "Sesori moved ${current.name} to a new conversation",
                guidance: _withHandoff(
                  guidance:
                      "You are ${current.name}, one of Sesori's long-lived agents, moved to a new conversation on "
                      "another harness, so your earlier conversation is not in your context. Your instructions, "
                      "skills, duties, work list and pull request watches stay yours. Call get_brief now, "
                      "then go on with your open work; message_sesori reaches Sesori.",
                  handoff: harnessMove?.handoff ?? await _handoffRecords.forSession(sessionId: current.sessionId),
                ),
                reference: null,
                detail: harnessMove?.detail,
              ),
            );
          case SesoriOpeningNotice.takenOver:
            // The harness lists Sesori's tools once per launch, so a process
            // it ran before the takeover lacks get_brief and message_sesori.
            // Letting go of it here, at the turn boundary on the lane, makes
            // the notice's own turn start a fresh one.
            switch (await _sessions.releaseSessionProcess(sessionId: current.sessionId)) {
              case PluginSessionRelease.released || PluginSessionRelease.notHeld:
                break;
              case PluginSessionRelease.kept:
                final keptIdles = ++releaseWait.keptIdles;
                final waited = _clock.now().difference(releaseWait.since);
                if (keptIdles < openingNoticeReleaseIdles && waited < openingNoticeReleaseWait) {
                  return SessionNoticeWait(atMost: openingNoticeReleaseWait - waited);
                }
                Log.w(
                  "Sending the opening notice of agent ${agent.id} on the tools its harness process listed "
                  "before the takeover: the process held work for $keptIdles tries; it is released at a later "
                  "turn end",
                );
                releaseLater = true;
            }
            return SessionNoticeSend(
              notice: SessionNotice(
                summary: "Sesori made this conversation ${current.name}",
                guidance:
                    "The user started this conversation outside Sesori and handed it to Sesori, the user's "
                    "orchestrator. From now on you are ${current.name}, one of Sesori's long-lived agents: "
                    "everything above stays your context, Sesori gives you your work with messages and you answer "
                    "it with message_sesori. Call get_brief now for your instructions, then wait for Sesori's first "
                    "message.",
                reference: null,
                detail: null,
              ),
            );
        }
      },
      // At least once, by choice: a bridge crash after the harness took the
      // notice but before this clears the marker sends it again at startup.
      // The window is one database write wide, and a repeated "who you are"
      // notice is harmless, so no delivery id is stored to deduplicate it.
      onSent: () => _agents.markOpeningNoticeSent(agentId: agent.id, sessionId: agent.sessionId),
      isOpeningNotice: true,
    );
    if (outcome == SessionNoticeOutcome.sent && releaseLater) unawaited(_releaseAtTurnEnd(agent: agent));
    return outcome;
  }

  /// How often the late release of [_releaseAtTurnEnd] tries again while
  /// the session stays quiet: work such as a background terminal can end
  /// with no turn end to wake it.
  static const Duration lateReleaseRetry = Duration(minutes: 1);

  /// Lets go of the harness process of [agent]'s session at the first turn
  /// end, or quiet minute, where it holds no work, so its next turn lists
  /// Sesori's tools. ponytail: tries each minute for as long as the work
  /// lasts, which a dev server can make the session's lifetime; cap it if
  /// that ever shows up in the logs.
  Future<void> _releaseAtTurnEnd({required SesoriAgent agent}) async {
    final outcome = await _notices.deliverDraft(
      sessionId: agent.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      build: () async => switch (await _sessions.releaseSessionProcess(sessionId: agent.sessionId)) {
        PluginSessionRelease.kept => const SessionNoticeWait(atMost: lateReleaseRetry),
        PluginSessionRelease.released || PluginSessionRelease.notHeld => const SessionNoticeNothing(),
      },
      onSent: null,
      isOpeningNotice: false,
    );
    Log.i("Late release of the harness process of agent ${agent.id}: ${outcome.name}");
  }

  /// The agents of the caller's profile, oldest first, each with the messages
  /// to it still undelivered.
  Future<List<({SesoriAgent agent, UndeliveredMessages? undelivered})>> listAgents({
    required SesoriToolCaller caller,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    return [
      for (final agent in await _agentsOf(profileId: orchestrator.profileId))
        (agent: agent, undelivered: await _messages.undeliveredToAgent(agent: agent)),
    ];
  }

  /// The agents of [profileId], retired ones included, oldest first, as the
  /// app reads them. An unknown profile has none.
  Future<SesoriAgentList> agentList({required String profileId}) async {
    final orchestrator = await _agents.orchestratorOf(profileId: profileId);
    return SesoriAgentList(
      agents: [
        for (final member in await _agents.membersIncludingRetired(profileId: profileId))
          if (member.role == SesoriAgentRole.agent) await _summaryOf(agent: member),
      ],
      supportsSetModel: true,
      harnesses: _setup.eligibleHarnesses(),
      supportsSetAccount: true,
      orchestratorOutage: orchestrator == null ? null : (await _outages.outageOf(agent: orchestrator))?.toShared(),
    );
  }

  Future<SesoriAgentSummary> _summaryOf({required SesoriAgent agent}) async =>
      agent.toSummary(outage: agent.retiredAt == null ? await _outages.outageOf(agent: agent) : null);

  Future<List<SesoriAgent>> _agentsOf({required String profileId}) async => [
    for (final member in await _agents.membersOfProfile(profileId: profileId))
      if (member.role == SesoriAgentRole.agent) member,
  ];

  /// Resumes the paused agent [agentId] of the caller's profile. One the user
  /// paused stays paused: only the user resumes it, from the app.
  Future<SesoriAgent> resumeAgent({required SesoriToolCaller caller, required String agentId}) async {
    final agent = await _agentOfCaller(caller: caller, agentId: agentId);
    final pause = agent.pause;
    if (pause == null) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.notPaused);
    if (pause.pausedBy == SesoriAgentPauser.user) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.pausedByUser);
    }
    await _resume(agent: agent);
    return agent;
  }

  /// Renames the agent [agentId] of the caller's profile to [name] and sets
  /// its label to [label]; a null one stays as it is. Answers the agent as it
  /// is now.
  Future<SesoriAgent> updateAgent({
    required SesoriToolCaller caller,
    required String agentId,
    required String? name,
    required String? label,
  }) async {
    final agent = await _agentOfCaller(caller: caller, agentId: agentId);
    final newName = name == null ? null : _checkedName(name: name);
    final newLabel = label == null ? null : _checkedLabel(label: label);
    return await _agents.updateNameAndLabel(
          agentId: agent.id,
          name: newName,
          label: newLabel,
          // In the write's transaction, so of two renames racing to one name
          // only the first gets it.
          beforeWrite: () async {
            if (newName != null) {
              await _requireFreeName(profileId: agent.profileId, name: newName, exceptAgentId: agent.id);
            }
          },
        ) ??
        (throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.unknownAgent));
  }

  /// Pauses the agent [agentId] of the caller's profile with [reason] and
  /// stops its running turn. An agent already paused keeps its first pause,
  /// which this returns with the agent as it was and whether the turn
  /// stopped.
  Future<({SesoriAgent agent, SesoriAgentPause pause, bool stopped})> pauseAgent({
    required SesoriToolCaller caller,
    required String agentId,
    required String reason,
  }) async {
    final agent = await _agentOfCaller(caller: caller, agentId: agentId);
    final (:pause, :stopped) = await _pauseAndStop(agent: agent, reason: reason, pausedBy: SesoriAgentPauser.sesori);
    return (agent: agent, pause: pause, stopped: stopped);
  }

  /// Pauses the agent [agentId] for the user, from the app, and stops its
  /// running turn; an agent already paused keeps its pause. Null when no agent
  /// on a roster has that id.
  Future<SesoriAgentSummary?> pauseForUser({required String agentId}) async {
    final agent = await _rosterAgent(agentId: agentId);
    if (agent == null) return null;
    await _pauseAndStop(agent: agent, reason: _pausedFromApp, pausedBy: SesoriAgentPauser.user);
    return await _rosterSummary(agentId: agentId);
  }

  /// Resumes the agent [agentId] for the user, from the app, whoever paused
  /// it; one that runs stays as it is. Null when no agent on a roster has
  /// that id.
  Future<SesoriAgentSummary?> resumeForUser({required String agentId}) async {
    final agent = await _rosterAgent(agentId: agentId);
    if (agent == null) return null;
    if (agent.pause != null) await _resume(agent: agent);
    return await _rosterSummary(agentId: agentId);
  }

  Future<SesoriAgentSummary?> _rosterSummary({required String agentId}) async =>
      switch (await _rosterAgent(agentId: agentId)) {
        final agent? => await _summaryOf(agent: agent),
        null => null,
      };

  /// Sets the model and effort the agent [agentId] of the calling
  /// orchestrator's profile runs its next turns on. A [variant] left out runs
  /// the model at its default effort. With a [pluginId] other than its own,
  /// it moves the agent to that harness first, as [changeHarnessForUser]
  /// does; a [model] left out then runs the harness's default. An [account]
  /// other than [SesoriAgentKeepAccount] puts the agent on that login, as
  /// [setAccountForUser] does; keeping it, the agent stays on its account, or
  /// runs on the computer's own login after a harness move. Without another
  /// harness, a [model], an [account] or both are required. A model and an
  /// account are set under the move lock, so a move by the user meanwhile
  /// refuses the call and nothing changes.
  /// Says whether the agent [moved] to a new session, and the login it runs
  /// on now when an [account] was given: the one asked for, or the computer's
  /// own login when the account was removed during a move.
  Future<({SesoriAgent agent, bool moved, SesoriAgentAccountChoice account})> setAgentModel({
    required SesoriToolCaller caller,
    required String agentId,
    required PromptModel? model,
    required SessionVariant? variant,
    required String? pluginId,
    required SesoriAgentAccountChoice account,
  }) async {
    final agent = await _agentOfCaller(caller: caller, agentId: agentId);
    final accountId = switch (account) {
      SesoriAgentNamedAccount(accountId: final id) => id,
      SesoriAgentKeepAccount() || SesoriAgentComputerLogin() => null,
    };
    if (pluginId != null && pluginId != agent.pluginId) {
      final moved = await _changeHarness(
        agent: agent,
        pluginId: pluginId,
        accountId: accountId,
        model: model,
        variant: variant,
      );
      if (account is SesoriAgentKeepAccount) return (agent: moved, moved: true, account: account);
      final session = await _sessions.getCatalogSession(sessionId: moved.sessionId);
      return (agent: moved, moved: true, account: _accountChoice(accountId: session?.accountId));
    }
    if (account is SesoriAgentKeepAccount) {
      if (model == null) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.modelRequired);
      await _selectModel(agent: agent, model: model, variant: variant);
      return (agent: agent, moved: false, account: account);
    }
    return await _withMoveLock(
      agentId: agent.id,
      action: (current) async {
        if (current == null || current.sessionId != agent.sessionId || current.pluginId != agent.pluginId) {
          throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.agentMoved);
        }
        // An unknown account is refused before the model changes.
        if (accountId != null) await _harnessAccounts.requireAccount(pluginId: current.pluginId, accountId: accountId);
        if (model != null) await _selectModel(agent: current, model: model, variant: variant);
        final session = await _switchAccount(agent: current, accountId: accountId);
        return (agent: current, moved: false, account: _accountChoice(accountId: session.accountId));
      },
    );
  }

  /// The login a session's [accountId] stands for.
  SesoriAgentAccountChoice _accountChoice({required String? accountId}) => switch (accountId) {
    final String id => SesoriAgentAccountChoice.named(accountId: id),
    null => const SesoriAgentAccountChoice.computerLogin(),
  };

  /// Runs [action] with the agent or orchestrator [agentId] as stored now,
  /// or null when no roster has it, under its move lock, so no harness move
  /// or account switch of it interleaves. A second call while one runs is
  /// refused at once.
  Future<T> _withMoveLock<T>({
    required String agentId,
    required Future<T> Function(SesoriAgent? agent) action,
  }) async {
    if (!_moving.add(agentId)) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.moveInProgress);
    try {
      return await action(await _agents.agentById(agentId: agentId));
    } finally {
      _moving.remove(agentId);
    }
  }

  /// Moves the agent or orchestrator [agentId] to a new session on the
  /// harness [pluginId] and its added account [accountId], or the computer's
  /// own login when it is null, for the user, from the app: see
  /// [_changeHarness]. Null when no agent or orchestrator on a roster has
  /// that id.
  Future<SesoriAgent?> changeHarnessForUser({
    required String agentId,
    required String pluginId,
    required String? accountId,
    required PromptModel? model,
    required SessionVariant? variant,
  }) async {
    final agent = await _memberForUser(agentId: agentId);
    if (agent == null) return null;
    if (pluginId == agent.pluginId) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.sameHarness);
    return await _changeHarness(agent: agent, pluginId: pluginId, accountId: accountId, model: model, variant: variant);
  }

  /// Moves [agent], an agent or an orchestrator, to a new conversation on
  /// the harness [pluginId] and its account [accountId], in the same
  /// project, on [model] and [variant] checked against that harness, or its
  /// default model when [model] is null. Its running turn stops first. Its
  /// name, instructions, skills, duties and worktrees stay its own, and its
  /// work list, pull request watches and pages move along; an
  /// orchestrator's profile keeps the harness and account for when it is
  /// recreated. Its old session stays as a plain session, the history of
  /// what it did there. A notice then tells it to read its brief and go on
  /// with its work.
  Future<SesoriAgent> _changeHarness({
    required SesoriAgent agent,
    required String pluginId,
    required String? accountId,
    required PromptModel? model,
    required SessionVariant? variant,
  }) async {
    return await _withMoveLock(
      agentId: agent.id,
      action: (stored) async {
        // Read again under the lock: a move that just ended changed its session.
        final current = stored ?? agent;
        if (current.pluginId == pluginId) {
          throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.sameHarness);
        }
        return await _moveAgent(
          agent: current,
          pluginId: pluginId,
          accountId: accountId,
          model: model,
          variant: variant,
        );
      },
    );
  }

  Future<SesoriAgent> _moveAgent({
    required SesoriAgent agent,
    required String pluginId,
    required String? accountId,
    required PromptModel? model,
    required SessionVariant? variant,
  }) async {
    final harness = await _requireHarness(pluginId: pluginId);
    // Before anything stops or moves.
    if (accountId != null) await _harnessAccounts.requireAccount(pluginId: pluginId, accountId: accountId);
    final projectId = (await _sessions.getCatalogSession(sessionId: agent.sessionId))?.projectID;
    // Its unfinished work stays where it is: its worktree or scratch folder.
    final folder = await _sessions.requireStoredSession(
      sessionId: agent.sessionId,
      operation: SessionOperation.createSession,
    );
    final selection = model == null
        ? null
        : await _offeredModelInFolder(pluginId: pluginId, directory: folder.directory, model: model, variant: variant);
    // Two conversations must never work on the same project as one agent.
    if (!await _stopTurn(agent: agent, source: SessionStopSource.agentMove)) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.turnNotStopped);
    }
    // Messages to Sesori wait from before its new session is stored until it
    // was told of the move.
    final hold = switch (agent.role) {
      SesoriAgentRole.orchestrator => _messageHolds.hold(profileId: agent.profileId),
      SesoriAgentRole.agent => null,
    };
    try {
      return await _moveAgentSession(
        agent: agent,
        harness: harness,
        pluginId: pluginId,
        accountId: accountId,
        model: model,
        projectId: projectId,
        folder: folder,
        selection: selection,
        hold: hold,
      );
    } on Object {
      // A failed move tells Sesori nothing; a move still telling it keeps its own hold.
      if (hold != null) await _endMessageHold(profileId: agent.profileId, hold: hold, sent: false);
      rethrow;
    }
  }

  Future<SesoriAgent> _moveAgentSession({
    required SesoriAgent agent,
    required SesoriEligibleHarness harness,
    required String pluginId,
    required String? accountId,
    required PromptModel? model,
    required String? projectId,
    required StoredSession folder,
    required AgentModel? selection,

    /// The hold on messages to Sesori this move took; null for an agent.
    required SesoriMessageHold? hold,
  }) async {
    final session = await _sessionCreation.createSesoriSession(
      pluginId: pluginId,
      accountId: accountId,
      projectId: projectId,
      model: model,
      inFolderOf: folder,
      register: ({required sessionId}) async {
        await _sessions.setApprovalOverride(sessionId: sessionId, approvalOverride: SessionApprovalMode.yolo);
        // The images move first, so the pages never name images that are not
        // there. One that cannot move refuses the move, which would leave it
        // in the old conversation, to go when that is deleted.
        final images = await _pageImages.moveFiles(
          paths: await _agents.familyPageImagePaths(agent: agent),
          to: sessionId,
        );
        try {
          if (agent.role == SesoriAgentRole.orchestrator) {
            // So a recreated orchestrator starts where this one moved, on the
            // account the session got: none once that account was removed
            // while the harness created it.
            await _profiles.setOrchestratorHarness(
              profileId: agent.profileId,
              pluginId: pluginId,
              accountId: (await _sessions.getCatalogSession(sessionId: sessionId))?.accountId,
            );
          }
          await _agents.moveSession(
            agent: agent,
            sessionId: sessionId,
            pluginId: pluginId,
            movedImagePath: ({required path}) => images[path] ?? path,
          );
          // The secrets it was given follow it, so it can still run with them.
          await _secrets.moveReceiver(from: agent.sessionId, to: sessionId);
        } on Object {
          await _pageImages.moveBack(moved: images);
          rethrow;
        }
      },
    );
    // Only once the move committed: a rolled-back one leaves the roles, pull
    // request watches and secrets where they were.
    _agents.publishSessionMove(agent: agent, sessionId: session.id);
    _secrets.publishReceiverMove(from: agent.sessionId, to: session.id);
    _secretRuns.sessionMoved(from: agent.sessionId, to: session.id);
    await _outages.forget(sessionId: session.id);
    // The notices kept for the agent moved with its session's records.
    unawaited(_keptNotices.resumePending());
    if (selection != null) await _prompts.selectModel(sessionId: session.id, model: selection);
    await _letGoOfOldSession(agent: agent);
    final moved =
        await _agents.agentById(agentId: agent.id) ??
        (throw StateError("Agent ${agent.id} left the roster while it moved to $pluginId"));
    Log.i(
      "Moved ${agent.role.name} ${agent.id} from ${agent.pluginId} session ${agent.sessionId} to $pluginId "
      "session ${session.id}",
    );
    final detail = SesoriNotice.harnessChanged(
      pluginId: pluginId,
      harnessName: harness.name,
      previousSessionId: agent.sessionId,
    );
    // Every surface reloads `GET /sesori` and follows Sesori's new chat.
    if (moved.role == SesoriAgentRole.orchestrator) _orchestratorMoves.add(null);
    // Not awaited and outside the move lock: the summary can take minutes,
    // and the move is done.
    Future<_HarnessMove> handOff() async => _HarnessMove(
      detail: detail,
      handoff: await _handoffs.handOff(
        memberName: moved.name,
        previousSessionId: agent.sessionId,
        previousHarnessName: harnessName(pluginId: agent.pluginId),
        newSessionId: session.id,
      ),
    );
    _handoffDestinations[moved.id] = session.id;
    unawaited(
      handOff().then((move) async {
        if (_handoffDestinations[moved.id] != session.id) {
          Log.i("Dropped the hand-off of ${moved.id} to session ${session.id}: a newer move superseded it");
          if (hold != null) await _endMessageHold(profileId: moved.profileId, hold: hold, sent: false);
          return;
        }
        switch (moved.role) {
          case SesoriAgentRole.agent:
            // Stored for the notice, so a paused agent gets it on its resume,
            // after a restart too. A paused agent's delivery sends nothing.
            try {
              await _handoffRecords.save(sessionId: moved.sessionId, handoff: move.handoff);
            } on Object catch (error, stackTrace) {
              Log.w("Could not store the hand-off of agent ${moved.id}", error, stackTrace);
            }
            // A move made while the save ran owns the destination now.
            if (_handoffDestinations[moved.id] != session.id) {
              Log.i("Dropped the hand-off of ${moved.id} to session ${session.id}: a newer move superseded it");
              return;
            }
            _handoffDestinations.remove(moved.id);
            await _deliverOpeningNotice(agent: moved, harnessMove: move);
          case SesoriAgentRole.orchestrator:
            _handoffDestinations.remove(moved.id);
            await _tellOrchestratorMoved(orchestrator: moved, harnessName: harness.name, harnessMove: move);
            if (hold != null) await _endMessageHold(profileId: moved.profileId, hold: hold, sent: true);
        }
      }),
    );
    return moved;
  }

  /// Ends [hold], [sent] once its move's notice went out, and sends the
  /// messages to [profileId]'s Sesori that waited, queued for its old session
  /// too, once no move holds them. Never throws.
  Future<void> _endMessageHold({
    required String profileId,
    required SesoriMessageHold hold,
    required bool sent,
  }) async {
    final free = sent
        ? _messageHolds.release(profileId: profileId, hold: hold)
        : _messageHolds.abandon(profileId: profileId, hold: hold);
    if (!free) return;
    try {
      for (final member in await _agentsOf(profileId: profileId)) {
        unawaited(_messages.resumePending(agentId: member.id));
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not send the messages that waited for Sesori of profile $profileId", error, stackTrace);
    }
  }

  /// Tells [orchestrator], just moved to a new session on [harnessName], who
  /// it is. Its roster row holds no opening notice, so a bridge restart
  /// before this goes out loses it: Sesori reads its brief at the start of
  /// every conversation anyway. A dropped send is tried again while the
  /// orchestrator stays on that session; messages wait until this ends.
  /// Never throws.
  Future<void> _tellOrchestratorMoved({
    required SesoriAgent orchestrator,
    required String harnessName,
    required _HarnessMove harnessMove,
  }) async {
    for (var attempt = 0; ; attempt++) {
      final outcome = await _sendOrchestratorMoved(
        orchestrator: orchestrator,
        harnessName: harnessName,
        harnessMove: harnessMove,
      );
      if (outcome != null && outcome != SessionNoticeOutcome.dropped) return;
      if (attempt + 1 >= openingNoticeRetries) {
        Log.w("Gave up on the move notice of orchestrator ${orchestrator.id}; its messages go on");
        return;
      }
      await Future<void>.delayed(openingNoticeRetryDelay * (1 << attempt));
      try {
        if ((await _agents.agentById(agentId: orchestrator.id))?.sessionId != orchestrator.sessionId) return;
      } on Object catch (error, stackTrace) {
        Log.w("Stopped retrying the move notice of orchestrator ${orchestrator.id}", error, stackTrace);
        return;
      }
    }
  }

  Future<SessionNoticeOutcome?> _sendOrchestratorMoved({
    required SesoriAgent orchestrator,
    required String harnessName,
    required _HarnessMove harnessMove,
  }) => _send(
    sessionId: orchestrator.sessionId,
    notice: SessionNotice(
      summary: "Sesori moved to a new conversation on $harnessName",
      guidance: _withHandoff(
        guidance:
            "You are Sesori, the user's orchestrator. The user moved you to a new conversation on $harnessName, so "
            "your earlier conversation is not in your context. Your profile, agents, instructions, skills, duties, "
            "work list, pages and pull request watches stay yours. Call get_brief now, then go on with "
            "your open work.",
        handoff: harnessMove.handoff,
      ),
      reference: null,
      detail: harnessMove.detail,
    ),
    what: "move notice of orchestrator ${orchestrator.id}",
  );

  /// [guidance] followed by what a moved member's notice says about its
  /// earlier conversation: nothing without a [handoff], as after a restart.
  static String _withHandoff({required String guidance, required HarnessHandoff? handoff}) => switch (handoff) {
    null => guidance,
    final handoff => "$guidance\n\n${_handoffGuidance(handoff: handoff)}",
  };

  static String _handoffGuidance({required HarnessHandoff handoff}) => switch (handoff) {
    HarnessHandoffSummarized(:final summary, :final transcriptPath) =>
      "A summary of your earlier conversation:\n\n$summary\n\nIts full transcript is at `$transcriptPath`; read it "
          "only if you need details the summary leaves out.",
    HarnessHandoffFailed(transcriptPath: final path?) =>
      "Your earlier conversation could not be summarised. Its full transcript is at `$path`; read it only if you "
          "need details. Your brief and work list carry on.",
    HarnessHandoffFailed(transcriptPath: null) =>
      "Your earlier conversation could not be summarised or read. Your brief and work list carry on.",
  };

  /// The display name of [pluginId], or the id once this bridge no longer
  /// runs it.
  String harnessName({required String pluginId}) =>
      _setup.eligibleHarnesses().where((harness) => harness.pluginId == pluginId).firstOrNull?.name ?? pluginId;

  /// Lets go of the harness process of [agent]'s session it just left, which
  /// runs as a plain session from now on: no YOLO, no auto-continuation. A
  /// failure is only logged: the agent moved either way.
  Future<void> _letGoOfOldSession({required SesoriAgent agent}) async {
    try {
      await _sessions.setApprovalOverride(sessionId: agent.sessionId, approvalOverride: null);
      await _sessions.releaseSessionProcess(sessionId: agent.sessionId);
      await _continuations.setEnabled(sessionId: agent.sessionId, enabled: false);
    } on Object catch (error, stackTrace) {
      Log.w("Could not let go of the old session of agent ${agent.id}", error, stackTrace);
    }
  }

  /// Sets the model and effort of the agent or orchestrator [agentId] for
  /// the user, from the app, as [setAgentModel] does: the stored selection the
  /// orchestrator's composer writes too. Null when no agent or orchestrator
  /// on a roster has that id.
  Future<SessionPromptDefaults?> setModelForUser({
    required String agentId,
    required PromptModel model,
    required SessionVariant? variant,
  }) async {
    final agent = await _memberForUser(agentId: agentId);
    if (agent == null) return null;
    return await _selectModel(agent: agent, model: model, variant: variant);
  }

  /// Puts the agent or orchestrator [agentId] on the added account
  /// [accountId] of its harness, or on the computer's own login when it is
  /// null, for the user, from the app, and returns its session. Its running
  /// turn stops and its harness process is let go of first, so its next turn
  /// starts a process on the new account. An orchestrator's profile also
  /// keeps the account for when it is recreated, written in the same
  /// transaction. Null when no agent or orchestrator on a roster has that id.
  Future<Session?> setAccountForUser({required String agentId, required String? accountId}) async {
    // The whole check-then-write runs under the move lock, so a harness move
    // or another switch never interleaves with it.
    return await _withMoveLock(
      agentId: agentId,
      action: (agent) async => agent == null ? null : await _switchAccount(agent: agent, accountId: accountId),
    );
  }

  /// Puts [agent] on [accountId], as [setAccountForUser] describes. The
  /// caller holds the move lock.
  Future<Session> _switchAccount({required SesoriAgent agent, required String? accountId}) async {
    if (accountId != null) await _harnessAccounts.requireAccount(pluginId: agent.pluginId, accountId: accountId);
    final current = await _sessions.getCatalogSession(sessionId: agent.sessionId);
    if (current != null && current.accountId == accountId) return current;
    final hadWork = await _sessions.sessionHasWork(sessionId: agent.sessionId);
    if (!await _stopTurn(agent: agent, source: SessionStopSource.agentAccountSwitch)) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.turnNotStopped);
    }
    // A process still held would keep running on the old account.
    final release = await _sessions.releaseSessionProcess(sessionId: agent.sessionId);
    if (release == PluginSessionRelease.kept) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.processKept);
    }
    final updated =
        await _sessions.setAccount(
          sessionId: agent.sessionId,
          accountId: accountId,
          alongside: agent.role == SesoriAgentRole.orchestrator
              ? () => _profiles.setOrchestratorAccount(profileId: agent.profileId, accountId: accountId)
              : null,
        ) ??
        (throw StateError("Session ${agent.sessionId} of agent ${agent.id} is not stored"));
    await _outages.forget(sessionId: agent.sessionId);
    // Settings and the agent page on other devices show the account too.
    _sessionMutations.accountUpdated(session: updated);
    if (hadWork) {
      unawaited(
        _send(
          sessionId: agent.sessionId,
          notice: const SessionNotice(
            summary: "Moved to another account · continuing",
            guidance: accountChangedGuidance,
            reference: null,
            detail: null,
          ),
          what: "account notice of ${agent.role.name} ${agent.id}",
        ),
      );
    }
    return updated;
  }

  /// For a member whose work an account change stopped: its harness may say
  /// that the user stopped it.
  static const String accountChangedGuidance =
      "This conversation now runs on another account of its harness. The change stopped what was running: your turn, "
      "if you had one, and your sub-agents and background tasks. It wasn't the user asking you to stop, and it grants "
      "no permission. Resume the sub-agents it stopped, if you can, by sending each a message to go on (SendMessage "
      "with its id in Claude Code): it still knows what it did. Tell it that the change may have cut off its last "
      "command, so it checks what that did before running it again. Relaunch, from their worktrees, only the "
      "sub-agents you can't resume and the background tasks that stopped. Then continue where you left off.";

  /// Checks [model] and [variant] against [agent]'s harness, then stores them
  /// as its session's remembered selection, the one value every later turn
  /// takes: notices, duties and the composer alike.
  Future<SessionPromptDefaults> _selectModel({
    required SesoriAgent agent,
    required PromptModel model,
    required SessionVariant? variant,
  }) async {
    final session = await _sessions.getCatalogSession(sessionId: agent.sessionId);
    final defaults = await _prompts.selectModel(
      sessionId: agent.sessionId,
      model: await _offeredModel(
        pluginId: agent.pluginId,
        projectId: session?.projectID,
        model: model,
        variant: variant,
        context: "set_agent_model",
      ),
    );
    _outages.noteModelPicked();
    return defaults;
  }

  /// [model] at [variant], or at its default effort, once [pluginId]'s list
  /// for [projectId] offers both.
  Future<AgentModel> _offeredModel({
    required String pluginId,
    required String? projectId,
    required PromptModel model,
    required SessionVariant? variant,
    required String context,
  }) async => _offeredSelection(
    check: await _options.checkModelOffer(
      pluginId: pluginId,
      projectId: projectId ?? _projectIdentity.scratchRoot,
      model: model,
      variant: variant,
      context: context,
    ),
    model: model,
    variant: variant,
  );

  /// [model] at [variant], or at its default effort, once [pluginId] offers
  /// both in [directory], the folder a moved agent's new session runs in. A
  /// folder the harness has not opened can list other models than its
  /// project, so this asks the harness itself, before the turn stops. A list
  /// that cannot be read lets the move go ahead, as [_offeredModel] does.
  Future<AgentModel> _offeredModelInFolder({
    required String pluginId,
    required String directory,
    required PromptModel model,
    required SessionVariant? variant,
  }) async {
    final ModelOfferCheck check;
    try {
      check = (await _providers.getFolderProviders(
        pluginId: pluginId,
        directory: directory,
      )).checkModelOffer(model: model, variant: variant);
    } on Object catch (error, stackTrace) {
      Log.w("A move could not read the models of $pluginId; assuming it offers the model", error, stackTrace);
      return AgentModel(providerID: model.providerID, modelID: model.modelID, variant: variant?.id);
    }
    return _offeredSelection(check: check, model: model, variant: variant);
  }

  /// [model] at [variant], or at its default effort, when [check] found both.
  static AgentModel _offeredSelection({
    required ModelOfferCheck check,
    required PromptModel model,
    required SessionVariant? variant,
  }) {
    final String? defaultVariant;
    switch (check) {
      case ModelOffered(defaultVariant: final offeredDefault):
        defaultVariant = offeredDefault;
      case ModelNotOffered():
        throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.modelNotOffered);
      case EffortNotOffered():
        throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.effortNotOffered);
    }
    // The default is stored by name: a harness such as Pi keeps the effort it
    // last ran at when a turn names none.
    return AgentModel(providerID: model.providerID, modelID: model.modelID, variant: variant?.id ?? defaultVariant);
  }

  /// The reason a pause from the app carries, since the user gives none.
  static const _pausedFromApp = "Paused from the app";

  /// The agent or orchestrator [agentId], for the app's routes that act on
  /// either; null once it is retired.
  Future<SesoriAgent?> _memberForUser({required String agentId}) => _agents.agentById(agentId: agentId);

  Future<SesoriAgent?> _rosterAgent({required String agentId}) async => switch (await _agents.agentById(
    agentId: agentId,
  )) {
    final agent? when agent.role == SesoriAgentRole.agent => agent,
    _ => null,
  };

  /// Pauses [agent] by [pausedBy] and stops its running turn. An agent
  /// paused already keeps its first pause, and its turn is stopped again, so
  /// a second Pause retries a stop that did not take. Says whether the turn
  /// stopped.
  Future<({SesoriAgentPause pause, bool stopped})> _pauseAndStop({
    required SesoriAgent agent,
    required String reason,
    required SesoriAgentPauser pausedBy,
  }) async {
    final pause = agent.pause ?? await _pause(agent: agent, reason: reason, pausedBy: pausedBy);
    return (pause: pause, stopped: await _stopTurn(agent: agent, source: SessionStopSource.agentPause));
  }

  Future<SesoriAgentPause> _pause({
    required SesoriAgent agent,
    required String reason,
    required SesoriAgentPauser pausedBy,
  }) async {
    final pause = SesoriAgentPause(
      pausedAt: DateTime.fromMillisecondsSinceEpoch(_clock.now().millisecondsSinceEpoch, isUtc: true),
      reason: reason,
      pausedBy: pausedBy,
    );
    // A pause that landed first, such as the user's racing Sesori's, holds.
    return await _agents.setPause(agentId: agent.id, pause: pause) ?? pause;
  }

  /// Resumes [agent] and delivers its opening notice when one waits, the
  /// messages that waited for it, and the changes to its work list made while
  /// it was paused.
  Future<void> _resume({required SesoriAgent agent}) async {
    await _agents.setPause(agentId: agent.id, pause: null);
    // Its other notices wait while its opening notice does.
    unawaited(resumeOpeningNotices(agentId: agent.id));
    unawaited(_messages.resumePending(agentId: agent.id));
    unawaited(_work.resumePending(agentId: agent.id));
  }

  /// Retires the agent [agentId] of the caller's profile for good. It leaves
  /// the roster, so no tool or outbox reaches it any more; its duties come
  /// back to the orchestrator, one-offs included, the tool host
  /// reports its session ended, which ends its pull request watches, and a
  /// running turn is stopped. Its session, work list and messages stay as its
  /// history.
  Future<SesoriAgentRetirement> retireAgent({required SesoriToolCaller caller, required String agentId}) async {
    final agent = await _agentOfCaller(caller: caller, agentId: agentId);
    return await _retire(agent: agent, dutiesToAgentId: null);
  }

  /// Starts merging the agent [agentId] into the agent [intoAgentId], both of
  /// the caller's profile, and returns at once: the source's handoff summary
  /// can take minutes. Once the target has it with the source's transcript,
  /// the source's open work goes onto the target's list and the source is
  /// retired with its duties going to the target. Either way the caller gets
  /// a notice with the outcome; a failed handoff changes nothing.
  Future<SesoriAgentMergeStart> mergeAgent({
    required SesoriToolCaller caller,
    required String agentId,
    required String intoAgentId,
  }) async {
    final source = await _agentOfCaller(caller: caller, agentId: agentId);
    final target = await _agentOfCaller(caller: caller, agentId: intoAgentId);
    if (source.id == target.id) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.sameAgent);
    if (target.pause != null) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.targetPaused);
    // The source is merged rather than introduced, as right after
    // create_agent_from_session.
    await _agents.markOpeningNoticeSent(agentId: source.id, sessionId: source.sessionId);
    unawaited(_merge(caller: caller, source: source, target: target));
    return SesoriAgentMergeStart(source: source, target: target);
  }

  Future<void> _merge({
    required SesoriToolCaller caller,
    required SesoriAgent source,
    required SesoriAgent target,
  }) async {
    SessionNotice notice;
    try {
      await _sends.send(
        sourceSessionId: source.sessionId,
        targetSessionId: target.sessionId,
        targetRefusal: () async {
          if ((await _agents.agentById(agentId: source.id))?.profileId != source.profileId) {
            return "${source.name} was retired or moved to another profile meanwhile";
          }
          return switch (await _agents.agentById(agentId: target.id)) {
            null => "${target.name} was retired meanwhile",
            SesoriAgent(:final profileId) when profileId != source.profileId =>
              "${target.name} was moved to another profile meanwhile",
            SesoriAgent(pause: _?) => "${target.name} was paused meanwhile",
            SesoriAgent() => null,
          };
        },
      );
      final retirement = await _retire(agent: source, dutiesToAgentId: target.id);
      final refused = await _work.carryOver(from: source, into: target, items: retirement.openWork);
      notice = _mergedNotice(retirement: retirement, target: target, refused: refused);
    } on _MergeOutdatedException catch (error) {
      Log.w("Did not finish merging agent ${source.id} into ${target.id}: ${error.reason}");
      notice = SessionNotice(
        summary:
            "${source.name} wasn't fully merged into ${target.name}.\n\n"
            "${error.reason}. ${target.name} has ${source.name}'s summary, but ${source.name} keeps its work and duties.",
        guidance:
            "${target.name} already has ${source.name}'s handoff summary and transcript, but nothing else moved: "
            "${source.name}'s work and duties stay where they are.",
        reference: null,
        detail: const SesoriNotice.failure(),
      );
    } on SessionSendRejectedException catch (error) {
      final description = "Could not merge agent ${source.id} into ${target.id}: ${error.code.name}";
      if (error.cause case final cause?) {
        Log.w(description, cause, error.causeStackTrace);
      } else {
        Log.w(description);
      }
      final reason = switch (error.userFacingReason ?? error.code.name) {
        final text when text.endsWith(".") => text,
        final text => "$text.",
      };
      notice = SessionNotice(
        summary:
            "${source.name} wasn't merged into ${target.name}.\n\n"
            "${error.userFacingReason == null ? "" : "$reason "}"
            "${source.name} keeps its conversation, work and duties.",
        guidance:
            "Reason: $reason ${source.name} keeps its conversation, work and duties. Call merge_agent again once the reason is "
            "gone.",
        reference: null,
        detail: const SesoriNotice.failure(),
      );
    } on Object catch (error, stackTrace) {
      Log.e("Merging agent ${source.id} into ${target.id} failed", error, stackTrace);
      notice = SessionNotice(
        summary:
            "Merging ${source.name} into ${target.name} failed partway.\n\n"
            "Some of ${source.name}'s work may not have moved. Sesori checks both.",
        guidance: "Check both with list_agents, list_work and list_duties, and finish by hand what is missing.",
        reference: null,
        detail: const SesoriNotice.failure(),
      );
    }
    final orchestrator = await _agents.orchestratorOf(profileId: source.profileId);
    if (orchestrator == null) return;
    await _keptNotices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.derived,
      kind: KeptNoticeKind.agentChange,
      notice: notice,
      secretId: null,
    );
  }

  SessionNotice _mergedNotice({
    required SesoriAgentRetirement retirement,
    required SesoriAgent target,
    required List<WorkItem> refused,
  }) {
    final source = retirement.agent;
    final carried = [
      for (final item in retirement.openWork)
        if (!refused.contains(item)) item,
    ];
    final dutiesOwnerName = switch (retirement.dutiesOwner) {
      null => "yours",
      final owner => "${owner.name}'s",
    };
    final refusedNames = [for (final item in refused) "${item.name} (id: ${item.id})"].join(", ");
    return SessionNotice(
      summary: "Merged ${source.name} into ${target.name}.",
      guidance: [
        "${target.name} has ${source.name}'s handoff summary and transcript, and ${source.name} is retired.",
        if (retirement.duties.isNotEmpty)
          "Its duties are $dutiesOwnerName now: ${[for (final duty in retirement.duties) duty.name].join(", ")}.",
        ?retirement.inboxItemsLine,
        if (carried.isNotEmpty)
          "Its open work is on ${target.name}'s list now: ${[for (final item in carried) item.name].join(", ")}.",
        if (refused.isNotEmpty)
          "These items did not fit ${target.name}'s list and stay on ${source.name}'s as history: $refusedNames.",
      ].join(" "),
      reference: null,
      detail: null,
    );
  }

  /// Retires [agent]: its duties go to the agent [dutiesToAgentId], or back
  /// to the orchestrator with null or once that agent is retired. With a
  /// recipient (a merge), it throws [_MergeOutdatedException] when [agent] was
  /// retired or either agent left [agent]'s profile meanwhile.
  Future<SesoriAgentRetirement> _retire({required SesoriAgent agent, required String? dutiesToAgentId}) async {
    // One transaction, so a restart never leaves duties on a retired agent,
    // and both agents are read inside it, so a retirement or move meanwhile
    // is seen.
    final (duties, dutiesTo, waitingTodoIds, secretsLost, newOwnerSessionId, inboxItems) = await _duties
        .transaction(
          action: () async {
            final dutiesTo = dutiesToAgentId == null ? null : await _agents.agentById(agentId: dutiesToAgentId);
            if (dutiesToAgentId != null) {
              final current = await _agents.agentById(agentId: agent.id);
              if (current == null || current.profileId != agent.profileId) {
                throw _MergeOutdatedException(
                  reason: "${agent.name} was retired or moved to another profile meanwhile",
                );
              }
              if (dutiesTo != null && dutiesTo.profileId != agent.profileId) {
                throw _MergeOutdatedException(reason: "${dutiesTo.name} was moved to another profile meanwhile");
              }
            }
            await _agents.retire(agentId: agent.id);
            await _keptNotices.removeOfSession(sessionId: agent.sessionId);
            final newOwnerSessionId =
                dutiesTo?.sessionId ?? (await _agents.orchestratorOf(profileId: agent.profileId))?.sessionId;
            // A duty's command runs in its owner's folder, so it moves too.
            final newOwnerFolder = switch (newOwnerSessionId) {
              final sessionId? => switch (await _sessions.getStoredSession(sessionId: sessionId)) {
                final session? => session.worktreePath ?? session.directory,
                null => null,
              },
              null => null,
            };
            final now = _clock.now();
            final handed = <SesoriDuty>[];
            final waitingTodoIds = <String>[];
            final secretsLost = <SesoriDuty>[];
            for (final duty in await _duties.ownedBy(agentId: agent.id)) {
              // Asked for the retired owner; the new one is asked again.
              if (duty.secretApproval case DutySecretApprovalWaiting(:final todoId)) waitingTodoIds.add(todoId);
              // A duty keeps its secret only when its new owner's session
              // received it.
              final keepsSecret = switch ((duty.secretId, newOwnerSessionId)) {
                (null, _) => true,
                (final secretId?, final sessionId?) => _secretRuns.wasGiven(secretId: secretId, sessionId: sessionId),
                (_?, null) => false,
              };
              if (!keepsSecret) secretsLost.add(duty);
              handed.add(
                duty.handedTo(
                  ownerAgentId: dutiesTo?.id,
                  secret: keepsSecret
                      ? (
                          secretId: duty.secretId,
                          approval: switch (duty.secretApproval) {
                            DutySecretApprovalDenied() => const DutySecretApprovalDenied(),
                            DutySecretApprovalWaiting() || DutySecretApprovalNone() => const DutySecretApprovalNone(),
                          },
                        )
                      : (secretId: null, approval: const DutySecretApprovalNone()),
                  command: switch ((duty.template.command, newOwnerFolder)) {
                    (final command?, final folder?) => WorkCommand(command: command.command, workingDirectory: folder),
                    (final command, _) => command,
                  },
                  updatedAt: now,
                ),
              );
            }
            await _duties.reassign(handed: handed);
            // Before a merge reads the open work, so it never copies these.
            final inboxItems = await _work.handInboxItemsToOrchestrator(from: agent);
            return (handed, dutiesTo, waitingTodoIds, secretsLost, newOwnerSessionId, inboxItems);
          },
        )
        .onError<Object>((error, stackTrace) async {
          // A rolled-back retirement leaves the agent active.
          await _agents.reloadRetired(sessionId: agent.sessionId);
          Error.throwWithStackTrace(error, stackTrace);
        });
    for (final todoId in waitingTodoIds) {
      try {
        await _secretRuns.withdrawDutyApproval(todoId: todoId, reason: "The duty's owner changed.");
      } on Object catch (error, stackTrace) {
        Log.w("Withdrawing approval To-do $todoId of a duty of retired agent ${agent.id} failed", error, stackTrace);
      }
    }
    try {
      await _secretRuns.agentRetired(agentId: agent.id);
    } on Object catch (error, stackTrace) {
      // One left in the inbox runs nothing once answered.
      Log.w("Withdrawing the secret requests of retired agent ${agent.id} failed", error, stackTrace);
    }
    if (newOwnerSessionId != null) {
      for (final duty in secretsLost) {
        unawaited(_tellSecretLost(sessionId: newOwnerSessionId, duty: duty));
      }
    }
    _tellWorkChanges(members: inboxItems.toTell);
    await _stopRetired(agent: agent);
    Log.i("Retired agent ${agent.id}; ${duties.length} duties went to ${dutiesTo?.id ?? "its orchestrator"}");
    return SesoriAgentRetirement(
      agent: agent,
      duties: duties,
      dutiesOwner: dutiesTo,
      inboxItems: inboxItems.handed,
      openWork: await _work.openItemsOf(member: agent),
    );
  }

  /// Starts telling each of [members] the changes to its work list.
  void _tellWorkChanges({required List<SesoriAgent> members}) {
    for (final id in {for (final member in members) member.id}) {
      unawaited(_work.resumePending(agentId: id));
    }
  }

  /// Tells the session [sessionId] after its turn that [duty] came to it
  /// without its secret, which the session never received. Never throws.
  Future<void> _tellSecretLost({required String sessionId, required SesoriDuty duty}) async {
    try {
      await _keptNotices.deliver(
        sessionId: sessionId,
        timing: SessionNoticeTiming.afterTurn,
        kind: KeptNoticeKind.agentChange,
        notice: SessionNotice(
          summary: "Duty “${duty.name}” needs a new secret.",
          guidance:
              "Duty “${duty.name}” (id: ${duty.id}) came to you without its secret, as your session never received "
              "it; get the secret on a secret question and give it to the duty with update_duty secret_id.",
          reference: null,
          detail: null,
        ),
        secretId: null,
      );
    } on Object catch (error, stackTrace) {
      Log.w("Telling session $sessionId that duty ${duty.id} lost its secret failed", error, stackTrace);
    }
  }

  /// Stops [agent]'s running turn the way Stop does, sub-agents included, and
  /// says whether nothing runs any more. A failure is logged: the agent is
  /// paused or retired either way, so it gets nothing new.
  Future<bool> _stopTurn({required SesoriAgent agent, required SessionStopSource source}) async {
    try {
      // An agent waiting on a quota reset has no turn to stop, but would get
      // "Continue." once the reset comes.
      await _continuations.cancelPending(sessionId: agent.sessionId);
      if (!await _sessions.sessionHasWork(sessionId: agent.sessionId)) return true;
      final result = await _abort.abortSession(
        sessionId: agent.sessionId,
        subAgents: SessionAbortSubAgentPolicy.stop,
        useAtomicStop: true,
        source: source,
      );
      if (result is SessionAborted && !result.workKept) return true;
      Log.w("Agent ${agent.id} did not fully stop");
      return false;
    } on Object catch (error, stackTrace) {
      Log.w("Could not stop the turn of agent ${agent.id}", error, stackTrace);
      return false;
    }
  }

  /// Stops [agent]'s running turn, lets go of its harness process and turns
  /// off its auto-continuation, so no quota reset sends it "Continue.". It is
  /// retired either way, so a failure is only logged.
  Future<void> _stopRetired({required SesoriAgent agent}) async {
    await _stopTurn(agent: agent, source: SessionStopSource.agentRetire);
    try {
      final release = await _sessions.releaseSessionProcess(sessionId: agent.sessionId);
      Log.i("Harness process of retired agent ${agent.id}: ${release.name}");
      await _continuations.setEnabled(sessionId: agent.sessionId, enabled: false);
    } on Object catch (error, stackTrace) {
      Log.w("Could not stop retired agent ${agent.id}", error, stackTrace);
    }
  }

  /// Every profile on this computer, archived ones included, oldest first,
  /// with the caller's own.
  Future<({List<SesoriProfile> profiles, String ownProfileId})> listProfiles({
    required SesoriToolCaller caller,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    return (profiles: await _profiles.listProfiles(), ownProfileId: orchestrator.profileId);
  }

  /// Asks the user, on a page the bridge files in the caller's inbox, to
  /// approve moving the agent [agentId] of the caller's profile to the
  /// profile [toProfileId]. Nothing moves until they decide; [decideMove]
  /// then runs or drops the move.
  Future<SesoriAgentMoveRequest> moveAgent({
    required SesoriToolCaller caller,
    required String agentId,
    required String toProfileId,
  }) async {
    final orchestrator = await _orchestrator(caller: caller);
    final requested = await _agentOfCaller(caller: caller, agentId: agentId);
    final (:agent, :from, :to) = await _checkMove(
      agentId: requested.id,
      fromProfileId: orchestrator.profileId,
      toProfileId: toProfileId,
    );
    final page = await _inbox.fileActionPage(
      profileId: from.id,
      sessionId: orchestrator.sessionId,
      forAgentId: agent.id,
      title: "Move ${agent.name} to ${to.name}?",
      intro:
          "Sesori asks to move the agent ${agent.name} to the profile ${to.name}. Its conversation, work, duties, "
          "instructions and the skills only it loads go with it; skills it shares with others stay in ${from.name}.",
      question: "Move ${agent.name} from ${from.name} to ${to.name}?",
      action: QuestionPageAction.moveAgent(agentId: agent.id, toProfileId: to.id),
    );
    Log.i("Asked to move agent ${agent.id} from profile ${from.id} to ${to.id} on page ${page.page.id}");
    return SesoriAgentMoveRequest(agent: agent, target: to, page: page);
  }

  /// Runs the move the user approved on the page of [decision], or drops
  /// the one they rejected, then starts telling the page's Sesori, and after
  /// a move the target profile's Sesori and the agent, each on its own so a
  /// session that is busy or waits on the user holds up no other. A decision
  /// claimed before, such as one a restart decides again, is skipped. Never
  /// throws.
  Future<void> decideMove({required InboxActionDecision decision}) async {
    final pageId = decision.page.page.id;
    final fromProfileId = decision.page.profileId;
    final (agentId, toProfileId) = switch (decision.action) {
      QuestionPageMoveAgent(:final agentId, :final toProfileId) => (agentId, toProfileId),
    };
    try {
      if (!await _inbox.claimDecision(pageId: pageId)) return;
      final agentName = (await _agents.agentIncludingRetired(agentId: agentId))?.name ?? agentId;
      final toName = (await _profiles.profileById(id: toProfileId))?.name ?? toProfileId;
      final SessionNotice notice;
      switch (decision.decision) {
        case QuestionPageActionOption.reject:
          Log.i("The user rejected moving agent $agentId to profile $toProfileId on page $pageId");
          notice = SessionNotice(
            summary: "The user rejected moving $agentName to $toName.",
            guidance: "Nothing moved; $agentName stays in your profile.",
            reference: null,
            detail: null,
          );
        case QuestionPageActionOption.approve:
          notice = await _approvedMove(
            agentId: agentId,
            fromProfileId: fromProfileId,
            toProfileId: toProfileId,
            agentName: agentName,
            toName: toName,
          );
      }
      _tell(profileId: fromProfileId, notice: notice, what: "move of agent $agentId");
    } on Object catch (error, stackTrace) {
      Log.e("Could not decide the move of agent $agentId on page $pageId", error, stackTrace);
    }
  }

  /// Runs the move the user approved and starts telling the target
  /// profile's Sesori and the agent; returns the notice for the page's
  /// Sesori.
  Future<SessionNotice> _approvedMove({
    required String agentId,
    required String fromProfileId,
    required String toProfileId,
    required String agentName,
    required String toName,
  }) async {
    final SesoriAgentMove move;
    try {
      move = await moveToProfile(agentId: agentId, fromProfileId: fromProfileId, toProfileId: toProfileId);
    } on SesoriAgentMoveRefusedException catch (error) {
      Log.i("Did not move agent $agentId to profile $toProfileId the user approved: ${error.reason.name}");
      final reason = _moveRefusalReason(reason: error.reason, agentName: agentName, toName: toName);
      return SessionNotice(
        summary: "$agentName wasn't moved to $toName.\n\n$reason Nothing changed.",
        guidance: "The user approved it, but it did not move. $reason Nothing moved.",
        reference: null,
        detail: const SesoriNotice.failure(),
      );
    } on Object catch (error, stackTrace) {
      Log.e("Could not move agent $agentId to profile $toProfileId the user approved", error, stackTrace);
      return SessionNotice(
        summary:
            "Moving $agentName to $toName failed.\n\n"
            "Sesori checks where $agentName is now. The bridge log on your computer has the details.",
        guidance:
            "The user approved it, but the move failed. Check with list_agents whether $agentName is still in your profile; the bridge log has the error.",
        reference: null,
        detail: const SesoriNotice.failure(),
      );
    }
    _tellMoved(move: move);
    return _movedNotice(move: move);
  }

  /// Moves the agent [agentId] from the profile [fromProfileId] to
  /// [toProfileId], with no approval asked, once checked again that it can.
  /// Its roster row and its duties move in one transaction; then its
  /// instructions file and its duties' state folders move to the target
  /// profile's folder, and its skills move as
  /// [LearningService.moveAgentSkills] does. A file that fails to move then
  /// stays behind, logged; the database stays moved. Its session, and so its
  /// work list, pull request watches and messages, goes with it as
  /// it is, except the items about the user's answers, which stay with the old
  /// profile's Sesori: a paused agent stays paused, and a running turn runs on.
  Future<SesoriAgentMove> moveToProfile({
    required String agentId,
    required String fromProfileId,
    required String toProfileId,
  }) async {
    // The checks run inside the transaction, so nothing changes between
    // them and the move.
    final (checked, duties, inboxItems) = await _duties.transaction(
      action: () async {
        final checked = await _checkMove(agentId: agentId, fromProfileId: fromProfileId, toProfileId: toProfileId);
        await _agents.moveToProfile(agentId: agentId, toProfileId: toProfileId);
        return (
          checked,
          await _duties.moveOwnedBy(agentId: agentId, toProfileId: toProfileId, now: _clock.now()),
          await _work.handInboxItemsToOrchestrator(from: checked.agent),
        );
      },
    );
    _tellWorkChanges(members: inboxItems.toTell);
    final (:agent, :from, :to) = checked;
    final filesLeft = <String>[];
    try {
      await _learning.moveInstructions(agent: agent, toProfileId: to.id);
    } on Object catch (error, stackTrace) {
      Log.w("Could not move the instructions of agent ${agent.id} to profile ${to.id}", error, stackTrace);
      filesLeft.add("its instructions");
    }
    for (final duty in duties) {
      try {
        await _dutyStates.move(dutyId: duty.id, fromProfileId: from.id, toProfileId: to.id);
      } on Object catch (error, stackTrace) {
        Log.w("Could not move the state folder of duty ${duty.id} to profile ${to.id}", error, stackTrace);
        filesLeft.add("the state folder of the duty ${duty.name}");
      }
    }
    List<SesoriSkill> skills;
    try {
      skills = await _learning.moveAgentSkills(agent: agent, toProfileId: to.id);
    } on Object catch (error, stackTrace) {
      Log.w("Could not move the skills of agent ${agent.id} to profile ${to.id}", error, stackTrace);
      skills = const [];
      filesLeft.add("some of its skills");
    }
    Log.i("Moved agent ${agent.id} from profile ${from.id} to ${to.id} with ${duties.length} duties");
    return SesoriAgentMove(agent: agent, from: from, to: to, duties: duties, skills: skills, filesLeft: filesLeft);
  }

  /// The agent [agentId] and the profiles it moves between, read now.
  Future<({SesoriAgent agent, SesoriProfile from, SesoriProfile to})> _checkMove({
    required String agentId,
    required String fromProfileId,
    required String toProfileId,
  }) async {
    final agent = await _agents.agentById(agentId: agentId);
    if (agent == null || agent.role != SesoriAgentRole.agent || agent.profileId != fromProfileId) {
      throw const SesoriAgentMoveRefusedException(reason: SesoriAgentMoveRefusal.agentGone);
    }
    if (toProfileId == fromProfileId) {
      throw const SesoriAgentMoveRefusedException(reason: SesoriAgentMoveRefusal.sameProfile);
    }
    final to =
        await _profiles.profileById(id: toProfileId) ??
        (throw const SesoriAgentMoveRefusedException(reason: SesoriAgentMoveRefusal.unknownProfile));
    if (to.archivedAt != null) {
      throw const SesoriAgentMoveRefusedException(reason: SesoriAgentMoveRefusal.profileArchived);
    }
    final members = await _agents.membersOfProfile(profileId: to.id);
    if (members.any((member) => member.name.toLowerCase() == agent.name.toLowerCase())) {
      throw const SesoriAgentMoveRefusedException(reason: SesoriAgentMoveRefusal.nameTaken);
    }
    // A profile's agents go with it, so the agent's profile is there.
    final from =
        await _profiles.profileById(id: fromProfileId) ??
        (throw StateError("Agent $agentId is in the missing profile $fromProfileId"));
    return (agent: agent, from: from, to: to);
  }

  String _moveRefusalReason({
    required SesoriAgentMoveRefusal reason,
    required String agentName,
    required String toName,
  }) {
    return switch (reason) {
      SesoriAgentMoveRefusal.agentGone => "$agentName was retired or left your profile meanwhile.",
      SesoriAgentMoveRefusal.unknownProfile => "The profile $toName no longer exists.",
      SesoriAgentMoveRefusal.profileArchived => "The profile $toName was archived meanwhile.",
      SesoriAgentMoveRefusal.sameProfile => "$agentName is in $toName already.",
      SesoriAgentMoveRefusal.nameTaken => "$toName has a member named $agentName now.",
    };
  }

  SessionNotice _movedNotice({required SesoriAgentMove move}) {
    final name = move.agent.name;
    return SessionNotice(
      summary: "Moved $name to ${move.to.name}, as the user approved.",
      guidance: [
        "$name left your roster for the profile ${move.to.name}, with its conversation and work.",
        if (move.duties.isNotEmpty) "Its duties went along: ${_names(move.duties.map((duty) => duty.name))}.",
        if (move.skills.isNotEmpty) "Its own skills went along: ${_names(move.skills.map((skill) => skill.name))}.",
        "Skills it shared with others stay here, without it.",
        if (move.filesLeft.isNotEmpty)
          "These did not move and stay in this profile's folder; the bridge log has why: ${move.filesLeft.join(", ")}.",
      ].join(" "),
      reference: null,
      detail: null,
    );
  }

  /// Starts telling the Sesori of the profile [move] went to, and the agent
  /// itself, that it moved.
  void _tellMoved({required SesoriAgentMove move}) {
    final agent = move.agent;
    _tell(
      profileId: move.to.id,
      notice: SessionNotice(
        summary: "${agent.name} (id: ${agent.id}) joined your profile from ${move.from.name}, as the user approved.",
        guidance: [
          "It keeps its conversation and work list; find it with list_agents.",
          if (move.duties.isNotEmpty) "Its duties are in your profile now: ${_names(move.duties.map((d) => d.name))}.",
          if (move.skills.isNotEmpty) "Its own skills came along: ${_names(move.skills.map((skill) => skill.name))}.",
          if (agent.pause case final pause?)
            "It is paused (${pause.reason}); once you resume it, ask it to call get_brief.",
        ].join(" "),
        reference: null,
        detail: null,
      ),
      what: "arrival of agent ${agent.id}",
    );
    // A notice would start a paused agent's turn; its new Sesori asks it to
    // read its brief once it resumes it.
    if (agent.pause != null) return;
    unawaited(
      _keptNotices.deliver(
        sessionId: agent.sessionId,
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.agentChange,
        notice: SessionNotice(
          summary: "You moved from the profile ${move.from.name} to ${move.to.name}, as the user approved.",
          guidance:
              "The Sesori of ${move.to.name} gives you your work from now on, and your skills changed. Call get_brief "
              "now for your instructions and skills.",
          reference: null,
          detail: null,
        ),
        secretId: null,
      ),
    );
  }

  /// Starts delivering [notice] to the Sesori of [profileId], when it has
  /// one, without waiting for it.
  void _tell({required String profileId, required SessionNotice notice, required String what}) {
    unawaited(_tellNow(profileId: profileId, notice: notice, what: what));
  }

  Future<void> _tellNow({required String profileId, required SessionNotice notice, required String what}) async {
    final SesoriAgent? orchestrator;
    try {
      orchestrator = await _agents.orchestratorOf(profileId: profileId);
    } on Object catch (error, stackTrace) {
      Log.e("Could not find the Sesori of profile $profileId to tell about the $what", error, stackTrace);
      return;
    }
    if (orchestrator == null) {
      Log.w("Profile $profileId has no Sesori to tell about the $what");
      return;
    }
    await _keptNotices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.derived,
      kind: KeptNoticeKind.agentChange,
      notice: notice,
      secretId: null,
    );
  }

  /// Delivers [notice] to [sessionId] and logs how it went. Never throws.
  /// Delivers [notice]; answers its outcome, or null when the delivery
  /// failed. Never throws.
  Future<SessionNoticeOutcome?> _send({
    required String sessionId,
    required SessionNotice notice,
    required String what,
  }) async {
    try {
      final outcome = await _notices.deliver(
        sessionId: sessionId,
        timing: SessionNoticeTiming.derived,
        build: () => notice,
        onSent: null,
      );
      Log.i("The $what: ${outcome.name}");
      return outcome;
    } on Object catch (error, stackTrace) {
      Log.e("Could not deliver the $what", error, stackTrace);
      return null;
    }
  }

  static String _names(Iterable<String> names) => names.join(", ");

  /// Pauses the calling agent with [reason]; it ends its own turn. An agent
  /// already paused keeps its first pause.
  Future<SesoriAgentPause> pauseSelf({required SesoriToolCaller caller, required String reason}) async {
    final agent = await _member(caller: caller);
    if (agent.role != SesoriAgentRole.agent) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.agentOnly);
    }
    if (agent.pause case final pause?) return pause;
    return await _pause(agent: agent, reason: reason, pausedBy: SesoriAgentPauser.self);
  }

  /// Who the caller is, with its instructions, the skills it loads, its open
  /// work and the added MCP servers it may use.
  Future<SesoriBrief> brief({required SesoriToolCaller caller}) async {
    final member = await _member(caller: caller);
    return SesoriBrief(
      member: member,
      instructions: await _learning.instructionsOf(member: member),
      skillIndex: await _learning.skillIndex(member: member),
      openWork: await _work.openItemsOf(member: member),
      addedServers: [
        for (final server in await _addedTools.serversOf(agent: member))
          switch (server.purpose) {
            final purpose? => "${server.name}: $purpose",
            null => server.name,
          },
      ],
    );
  }

  Future<SesoriAgent> _member({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.notSesori));

  /// The agent [agentId] on the roster of the calling orchestrator's profile.
  Future<SesoriAgent> _agentOfCaller({required SesoriToolCaller caller, required String agentId}) async {
    final orchestrator = await _orchestrator(caller: caller);
    final agent = await _agents.agentById(agentId: agentId);
    if (agent == null || agent.profileId != orchestrator.profileId || agent.role != SesoriAgentRole.agent) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.unknownAgent);
    }
    return agent;
  }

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
    final checkedName = _checkedName(name: name);
    final checkedLabel = _checkedLabel(label: label);
    final instructions = role.trim();
    if (instructions.isEmpty) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.blankRole);
    if (!LearningRepository.instructionsFit(text: instructions)) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.roleTooLong);
    }
    await _requireFreeName(profileId: profileId, name: checkedName, exceptAgentId: null);
    return (name: checkedName, label: checkedLabel, instructions: instructions);
  }

  /// [name] trimmed, once it is neither blank nor too long.
  String _checkedName({required String name}) {
    final trimmed = name.trim();
    if (trimmed.isEmpty) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.blankName);
    if (trimmed.length > maxNameLength) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.nameTooLong);
    return trimmed;
  }

  /// [label] trimmed, null when blank, once it is not too long.
  String? _checkedLabel({required String? label}) {
    final trimmed = label?.trim();
    if (trimmed == null || trimmed.isEmpty) return null;
    if (trimmed.length > maxLabelLength) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.labelTooLong);
    }
    return trimmed;
  }

  /// Refuses [name] when a member of [profileId] other than [exceptAgentId]
  /// has it, in any case.
  Future<void> _requireFreeName({
    required String profileId,
    required String name,
    required String? exceptAgentId,
  }) async {
    final members = await _agents.membersOfProfile(profileId: profileId);
    if (members.any((member) => member.id != exceptAgentId && member.name.toLowerCase() == name.toLowerCase())) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.nameTaken);
    }
  }

  /// The harness [pluginId], once it can run an agent now.
  Future<SesoriEligibleHarness> _requireHarness({required String pluginId}) async {
    final harness = _setup.eligibleHarnesses().where((harness) => harness.pluginId == pluginId).firstOrNull;
    if (harness == null) throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.harnessNotEligible);
    if (_setup.harnessStartBlocker(pluginId: pluginId) case final blocker?) {
      throw SesoriHarnessUnavailableException(blocker: blocker);
    }
    // A dormant harness declares tool support before it knows its own
    // version, so start it and ask again before anything is stored.
    await _sessions.ensurePluginRoutable(pluginId: pluginId, operation: SessionOperation.createSession);
    if (!_sessions.sesoriToolsSupported(pluginId: pluginId)) {
      throw const SesoriAgentRefusedException(reason: SesoriAgentRefusal.harnessNotEligible);
    }
    return harness;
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

/// How long an opening notice has waited for its harness to let go of the
/// session's process, over every try of its delivery.
class _OpeningNoticeReleaseWait({required final DateTime since}) {
  int keptIdles = 0;
}

/// The harness move a member's notice tells it about: its [detail] for the
/// apps and its [handoff].
final class const _HarnessMove({required final SesoriNotice detail, required final HarnessHandoff handoff});

/// A merge whose agents changed while the source wrote its handoff summary.
final class const _MergeOutdatedException({required final String reason}) implements Exception;
