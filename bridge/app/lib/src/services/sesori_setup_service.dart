import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show ParallelLock;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/session_repository.dart";
import "legacy_task_adoption_service.dart";
import "plugin_lifecycle_service.dart";
import "session_creation_service.dart";
import "session_notice_service.dart";

/// Why [SesoriSetupService.setUp] refused to set Sesori up.
enum SesoriSetupRefusal() {
  /// A profile exists already.
  alreadySetUp,

  /// The profile name is blank.
  blankName,

  /// The harness cannot serve Sesori's tools, or this bridge does not run it.
  harnessNotEligible,

  /// The harness cannot start a session now.
  harnessUnavailable,
}

class const SesoriSetupRefusedException({required final SesoriSetupRefusal reason}) implements Exception {
  @override
  String toString() => "SesoriSetupRefusedException: ${reason.name}";
}

/// Sets Sesori up on this computer and reports what is set up.
class SesoriSetupService({
  required final SesoriProfileRepository _profiles,
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final SessionCreationService _sessionCreation,
  required final SessionNoticeService _notices,
  required final PluginLifecycleService _plugins,
  required final LegacyTaskAdoptionService _legacyTasks,
}) {
  static const _brief =
      "You are Sesori, the user's orchestrator on this computer. The user talks to you here from the Sesori app. "
      "Sesori's tools are your interface to the user and their work: list them and read their guides before you act.";

  // One setup or recovery at a time, so two cannot both see a profile without
  // an orchestrator.
  final ParallelLock _lock = ParallelLock(maxParallelOperations: 1);

  /// The profiles in use and the harnesses an orchestrator can run on.
  Future<SesoriState> state() async {
    final orchestrators = await _agents.orchestratorsByProfile();
    return SesoriState(
      profiles: [
        for (final profile in await _profiles.listProfiles())
          if (profile.archivedAt == null)
            SesoriProfileSummary(
              id: profile.id,
              name: profile.name,
              // Nothing is counted until the inbox exists.
              openCount: 0,
              orchestrator: await _orchestratorSession(orchestrator: orchestrators[profile.id]),
            ),
      ],
      eligibleHarnesses: eligibleHarnesses(),
    );
  }

  /// Creates the first profile and its orchestrator on [pluginId], then
  /// sends the orchestrator its opening brief.
  ///
  /// The profile row comes first, so the orchestrator's launch is minted
  /// Sesori's tools. The scheduled tasks from before become the profile's
  /// duties next, and once the brief is sent the orchestrator is asked,
  /// after its turn, to give each an owner. Should a later step fail, the
  /// profile is left with its orchestrator missing, which [state] reports
  /// and [ensureOrchestrators] repairs at the next start, keeping the
  /// duties.
  Future<void> setUp({required String profileName, required String pluginId}) => _lock.use(
    operation: () async {
      if (_profiles.hasProfiles) throw const SesoriSetupRefusedException(reason: SesoriSetupRefusal.alreadySetUp);
      final name = profileName.trim();
      if (name.isEmpty) throw const SesoriSetupRefusedException(reason: SesoriSetupRefusal.blankName);
      final harness = eligibleHarnesses().where((harness) => harness.pluginId == pluginId).firstOrNull;
      if (harness == null) throw const SesoriSetupRefusedException(reason: SesoriSetupRefusal.harnessNotEligible);
      if (!harness.available) throw const SesoriSetupRefusedException(reason: SesoriSetupRefusal.harnessUnavailable);
      // A dormant harness declares tool support before it knows its own
      // version, so start it and ask again before anything is stored.
      await _sessions.ensurePluginRoutable(pluginId: pluginId, operation: SessionOperation.createSession);
      if (!_sessions.sesoriToolsSupported(pluginId: pluginId)) {
        throw const SesoriSetupRefusedException(reason: SesoriSetupRefusal.harnessNotEligible);
      }

      final profile = await _profiles.createProfile(name: name, orchestratorPluginId: pluginId);
      await _legacyTasks.adopt(profileId: profile.id);
      await _startOrchestrator(
        profileId: profile.id,
        pluginId: pluginId,
        summary: "Sesori now runs on ${harness.name}",
        guidance: _brief,
        detail: SesoriNotice.harnessSet(pluginId: pluginId, harnessName: harness.name),
      );
      // Waits for the brief's turn, so it never holds up setup's answer.
      unawaited(_legacyTasks.resumePending());
    },
  );

  /// Gives every profile that is not archived and has no orchestrator a new
  /// one, on the profile's harness, with a [SesoriNotice.sesoriRestarted]
  /// brief. The profile keeps everything keyed to it; only the lost
  /// orchestrator's own conversation and work list are gone.
  ///
  /// A profile whose harness cannot start a session now or carry Sesori's
  /// tools, or whose new orchestrator fails to start, is logged and tried
  /// again at the next start.
  Future<void> ensureOrchestrators() => _lock.use(
    operation: () async {
      final orchestrators = await _agents.orchestratorsByProfile();
      for (final profile in await _profiles.listProfiles()) {
        if (profile.archivedAt != null || orchestrators.containsKey(profile.id)) continue;
        final pluginId = profile.orchestratorPluginId;
        final harness = eligibleHarnesses().where((harness) => harness.pluginId == pluginId).firstOrNull;
        if (harness == null || !harness.available) {
          Log.w("Sesori profile ${profile.id} has no orchestrator, and its harness $pluginId cannot start one now");
          continue;
        }
        try {
          // As in setUp: a dormant harness knows its tool support only once
          // it runs.
          await _sessions.ensurePluginRoutable(pluginId: pluginId, operation: SessionOperation.createSession);
          if (!_sessions.sesoriToolsSupported(pluginId: pluginId)) {
            Log.w(
              "Sesori profile ${profile.id} has no orchestrator, and its harness $pluginId cannot carry Sesori's tools",
            );
            continue;
          }
          await _startOrchestrator(
            profileId: profile.id,
            pluginId: pluginId,
            summary: "Sesori restarted on ${harness.name}",
            guidance:
                "$_brief Your earlier conversation on this computer, if there was one, is gone; everything "
                "else Sesori's tools hold for you is kept.",
            detail: SesoriNotice.sesoriRestarted(pluginId: pluginId, harnessName: harness.name),
          );
          Log.i("Started a new orchestrator for Sesori profile ${profile.id}");
        } on Object catch (error, stackTrace) {
          Log.w("Could not start a new orchestrator for Sesori profile ${profile.id}", error, stackTrace);
        }
      }
    },
  );

  /// Where the app opens [orchestrator]'s chat, or null without one. The
  /// roster row cascades with its session, so a stored orchestrator has one.
  Future<SesoriOrchestratorSummary?> _orchestratorSession({required SesoriAgent? orchestrator}) async {
    if (orchestrator == null) return null;
    final session = await _sessions.getStoredSession(sessionId: orchestrator.sessionId);
    if (session == null) return null;
    return SesoriOrchestratorSummary(projectId: session.projectId, sessionId: session.id);
  }

  /// Starts [profileId]'s orchestrator in a new project-less session on
  /// [pluginId], in YOLO, and sends it the opening brief.
  Future<void> _startOrchestrator({
    required String profileId,
    required String pluginId,
    required String summary,
    required String guidance,
    required SesoriNotice detail,
  }) async {
    final session = await _sessionCreation.createSesoriSession(
      pluginId: pluginId,
      projectId: null,
      model: null,
      // With the session row, so the orchestrator never exists outside the
      // roster or outside YOLO, and the brief's turn already runs in YOLO.
      register: ({required sessionId}) async {
        await _sessions.setApprovalOverride(sessionId: sessionId, approvalOverride: SessionApprovalMode.yolo);
        await _agents.addAgent(
          profileId: profileId,
          role: SesoriAgentRole.orchestrator,
          name: "Sesori",
          label: null,
          sessionId: sessionId,
          pluginId: pluginId,
        );
      },
    );
    await _notices.deliver(
      sessionId: session.id,
      build: () => SessionNotice(
        summary: summary,
        guidance: guidance,
        reference: null,
        detail: detail,
      ),
      timing: SessionNoticeTiming.afterTurn,
      onSent: null,
    );
  }

  /// Every harness that serves Sesori's tools, and whether each can start a
  /// session now.
  List<SesoriEligibleHarness> eligibleHarnesses() => [
    for (final metadata in _plugins.metadataSnapshot)
      if (_sessions.sesoriToolsSupported(pluginId: metadata.id))
        SesoriEligibleHarness(
          pluginId: metadata.id,
          name: metadata.displayName,
          available: _plugins.canStartSessions(pluginId: metadata.id),
        ),
  ];
}
