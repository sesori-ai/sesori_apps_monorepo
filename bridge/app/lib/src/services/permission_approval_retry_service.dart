import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "permission_auto_approval_service.dart";
import "plugin_lifecycle_service.dart";
import "session_notice_service.dart";

/// A permission request whose YOLO auto-approval failed.
class const UnapprovedPermission({
  required final String requestId,

  /// The session the request is answered on.
  required final String sessionId,

  /// The root session it shows under.
  required final String rootSessionId,
  required final String tool,
  required final String description,
});

/// How [PermissionApprovalRetryService.retry] ended.
enum PermissionRetryOutcome() {
  /// A retry approved the request.
  approved,

  /// The request was answered elsewhere, is already being retried or was
  /// already shown, or the bridge is stopping: nothing more to do.
  dropped,

  /// YOLO was switched off meanwhile, so the request is the user's to answer.
  userToAnswer,

  /// Every retry failed; Sesori was told when one of its agents waits on it.
  gaveUp;

  /// Whether the request still waits and must be shown to the clients.
  bool get surfaces => this == userToAnswer || this == gaveUp;
}

/// Retries a failed YOLO approval a few times, so a request YOLO cannot
/// approve never waits unseen: its caller shows it to the clients, and Sesori
/// hears once about one of its agents waiting on it.
class PermissionApprovalRetryService({
  required final PermissionAutoApprovalService _autoApproval,
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
  required final PluginLifecycleService _plugins,
  required final List<Duration> _retryDelays,
}) {
  static const defaultRetryDelays = [Duration(seconds: 2), Duration(seconds: 5), Duration(seconds: 15)];

  final Set<String> _retrying = {};
  final Set<String> _surfaced = {};
  bool _disposed = false;

  /// Retries approving [permission] with a bounded backoff. A request already
  /// retrying or given up on is [PermissionRetryOutcome.dropped], so it is
  /// shown and reported at most once.
  Future<PermissionRetryOutcome> retry({required UnapprovedPermission permission}) async {
    final requestId = permission.requestId;
    if (_disposed || _surfaced.contains(requestId) || !_retrying.add(requestId)) return PermissionRetryOutcome.dropped;
    for (final delay in _retryDelays) {
      await Future<void>.delayed(delay);
      if (_disposed || !_retrying.contains(requestId)) return PermissionRetryOutcome.dropped;
      try {
        if (!await _autoApproval.isYolo(sessionId: permission.sessionId)) {
          return _giveUp(requestId: requestId, outcome: PermissionRetryOutcome.userToAnswer);
        }
        await _autoApproval.approve(requestId: requestId, sessionId: permission.sessionId);
        _retrying.remove(requestId);
        return PermissionRetryOutcome.approved;
      } on Object catch (error, stackTrace) {
        Log.w("[permissions] retrying the auto-approval of request $requestId failed", error, stackTrace);
      }
    }
    final outcome = _giveUp(requestId: requestId, outcome: PermissionRetryOutcome.gaveUp);
    if (outcome == PermissionRetryOutcome.gaveUp) {
      Log.e("[permissions] could not auto-approve request $requestId; showing it for a manual answer");
      await _tellSesori(permission: permission);
    }
    return outcome;
  }

  /// The request was answered, by the retry or anyone else: stop retrying it.
  void settled({required String requestId}) => _retrying.remove(requestId);

  PermissionRetryOutcome _giveUp({required String requestId, required PermissionRetryOutcome outcome}) {
    if (_disposed || !_retrying.remove(requestId)) return PermissionRetryOutcome.dropped;
    _surfaced.add(requestId);
    return outcome;
  }

  Future<void> _tellSesori({required UnapprovedPermission permission}) async {
    try {
      if (_agents.roleOfSession(sessionId: permission.rootSessionId) != SesoriAgentRole.agent) return;
      final agent = await _agents.agentForSession(sessionId: permission.rootSessionId);
      if (agent == null) return;
      final orchestrator = await _agents.orchestratorOf(profileId: agent.profileId);
      if (orchestrator == null) {
        Log.w("[permissions] agent ${agent.id} waits on request ${permission.requestId}, but has no Sesori to tell");
        return;
      }
      final harness =
          _plugins.metadataSnapshot.where((metadata) => metadata.id == agent.pluginId).firstOrNull?.displayName ??
          agent.pluginId;
      final what = permission.description.isEmpty ? permission.tool : "${permission.tool} (${permission.description})";
      final outcome = await _notices.deliver(
        sessionId: orchestrator.sessionId,
        timing: SessionNoticeTiming.derived,
        build: () => SessionNotice(
          summary: "${agent.name} is waiting for approval of $what",
          guidance:
              "Your agent ${agent.name} on $harness asked for permission to use $what. YOLO could not approve it "
              "after several tries, so the agent's turn waits until the request is answered in $harness. You cannot "
              "answer it; message the agent, or file a To-do asking the user to answer it.",
          reference: null,
          detail: null,
        ),
        onSent: null,
      );
      Log.i("[permissions] told Sesori about unapproved request ${permission.requestId}: ${outcome.name}");
    } on Object catch (error, stackTrace) {
      Log.w("[permissions] could not tell Sesori about request ${permission.requestId}", error, stackTrace);
    }
  }

  void dispose() {
    _disposed = true;
    _retrying.clear();
  }
}
