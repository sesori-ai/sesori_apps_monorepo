import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show ParallelLock;
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/session_operation.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/sesori_profile_repository.dart";
import "../repositories/session_repository.dart";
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
}) {
  // One setup at a time, so two cannot both see no profile.
  final ParallelLock _lock = ParallelLock(maxParallelOperations: 1);

  /// The profiles in use and the harnesses an orchestrator can run on.
  Future<SesoriState> state() async {
    final withOrchestrator = await _agents.profileIdsWithOrchestrator();
    return SesoriState(
      profiles: [
        for (final profile in await _profiles.listProfiles())
          if (profile.archivedAt == null)
            SesoriProfileSummary(
              id: profile.id,
              name: profile.name,
              // Nothing is counted until the inbox exists.
              openCount: 0,
              orchestratorMissing: !withOrchestrator.contains(profile.id),
            ),
      ],
      eligibleHarnesses: eligibleHarnesses(),
    );
  }

  /// Creates the first profile and its orchestrator on [pluginId], then
  /// sends the orchestrator its opening brief.
  ///
  /// The profile row comes first, so the orchestrator's launch is minted
  /// Sesori's tools. Should a later step fail, the profile is left with its
  /// orchestrator missing, which [state] reports.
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
      final session = await _sessionCreation.createSesoriSession(
        pluginId: pluginId,
        projectId: null,
        model: null,
        // With the session row, so the orchestrator never exists outside the
        // roster or outside YOLO, and the brief's turn already runs in YOLO.
        register: ({required sessionId}) async {
          await _sessions.setApprovalOverride(sessionId: sessionId, approvalOverride: SessionApprovalMode.yolo);
          await _agents.addAgent(
            profileId: profile.id,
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
          summary: "Sesori now runs on ${harness.name}",
          guidance:
              "You are Sesori, the user's orchestrator on this computer. The user talks to you here from the "
              "Sesori app. Sesori's tools are your interface to the user and their work: list them and read their "
              "guides before you act.",
          reference: null,
          detail: SesoriNotice.harnessSet(pluginId: pluginId, harnessName: harness.name),
        ),
        timing: SessionNoticeTiming.afterTurn,
        onSent: null,
      );
    },
  );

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
