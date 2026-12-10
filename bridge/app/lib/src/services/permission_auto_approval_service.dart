import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show PendingPermission, PermissionReply, SessionApprovalMode;

import "../repositories/bridge_settings_repository.dart";
import "../repositories/permission_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "pending_interaction_service.dart";

/// What [PermissionAutoApprovalService.approve] did.
enum YoloApproval() {
  /// The approval reached the backend.
  approved,

  /// The session is not in YOLO, so the request is the user's to answer.
  notYolo,

  /// An approval of the same request is already on its way or was sent.
  inFlight,

  /// The service is shutting down.
  disposed,
}

/// Owns YOLO approval: which sessions are in YOLO, and approving their
/// permission requests once.
class PermissionAutoApprovalService({
  required final SessionRepository _sessionRepository,
  required final PermissionRepository _permissionRepository,
  required final PendingInteractionService _pendingInteractionService,
  required final BridgeSettingsRepository _bridgeSettingsRepository,
  required final SesoriAgentRepository _sesoriAgents,
}) {
  final Set<({String requestId, String sessionId})> _approvedPermissions = {};

  /// Requests a snapshot served to a client: the client lists them, so it
  /// needs their reply even when a later approval of the bridge's answers them.
  // ponytail: an entry whose request never gets a reply stays until dispose.
  final Set<({String requestId, String sessionId})> _served = {};

  /// One set per snapshot being built, collecting the requests that settle
  /// meanwhile: a snapshot must not list a request whose reply already passed.
  final List<Set<({String requestId, String sessionId})>> _settledDuringSnapshots = [];

  bool _disposed = false;

  /// Whether to hide this reply from clients: it is the bridge's own approval,
  /// and no client listed the request while it waited.
  bool consumeReply({required String requestId, required String sessionId}) {
    final key = (requestId: requestId, sessionId: sessionId);
    for (final settled in _settledDuringSnapshots) {
      settled.add(key);
    }
    final served = _served.remove(key);
    return _approvedPermissions.remove(key) && !served;
  }

  /// Whether [sessionId] is an orchestrator's or an agent's session. Those
  /// always run in YOLO, whatever override is stored for them.
  bool isAlwaysYolo({required String sessionId}) => _sesoriAgents.isPivotSession(sessionId: sessionId);

  /// Whether [sessionId]'s permission requests are approved automatically:
  /// always for an orchestrator or agent, and for a child of one with no
  /// override of its own, which inherits YOLO through the ancestor walk;
  /// otherwise the session's own override, or its nearest ancestor's, when
  /// one is set; otherwise the bridge-wide YOLO setting.
  Future<bool> isYolo({required String sessionId}) async {
    if (isAlwaysYolo(sessionId: sessionId)) return true;
    return switch (await _sessionRepository.resolveApprovalOverride(sessionId: sessionId, alwaysYolo: isAlwaysYolo)) {
      SessionApprovalMode.yolo => true,
      SessionApprovalMode.ask => false,
      null => _bridgeSettingsRepository.currentSettings.yolo,
    };
  }

  /// Approves the request once when its session is in YOLO, and says whether
  /// it did. Throws when the reply fails.
  Future<YoloApproval> approve({required String requestId, required String sessionId}) async {
    if (_disposed) return YoloApproval.disposed;
    if (!await isYolo(sessionId: sessionId)) return YoloApproval.notYolo;
    if (_disposed) return YoloApproval.disposed;
    final key = (requestId: requestId, sessionId: sessionId);
    if (!_approvedPermissions.add(key)) return YoloApproval.inFlight;

    Log.i("[permissions] auto-approving request $requestId");
    try {
      await _pendingInteractionService.replyToPermission(
        requestId: requestId,
        sessionId: sessionId,
        reply: PermissionReply.once,
      );
      return YoloApproval.approved;
    } on Object {
      _approvedPermissions.remove(key);
      rethrow;
    }
  }

  /// Resolves a pending-permission snapshot under YOLO before it is served.
  ///
  /// A permission whose session is not in YOLO passes through untouched. Each
  /// other permission is auto-approved and the ones that could not be approved
  /// are returned, so a request YOLO cannot answer — one asked before YOLO was
  /// enabled while no phone listened, or one whose reply failed — surfaces for
  /// manual action instead of staying invisible behind an "awaiting input"
  /// badge forever.
  /// A request whose reply arrives while the snapshot is being built is left
  /// out: it is no longer pending, and its reply may already have been hidden.
  Future<List<PendingPermission>> resolveSnapshot({required List<PendingPermission> permissions}) async {
    if (_disposed || permissions.isEmpty) return permissions;
    final settled = <({String requestId, String sessionId})>{};
    _settledDuringSnapshots.add(settled);
    try {
      final unresolved = await _unresolved(permissions: permissions);
      final served = [
        for (final permission in unresolved)
          if (!settled.contains((requestId: permission.id, sessionId: permission.sessionID))) permission,
      ];
      _served.addAll([for (final permission in served) (requestId: permission.id, sessionId: permission.sessionID)]);
      return served;
    } finally {
      _settledDuringSnapshots.remove(settled);
    }
  }

  Future<List<PendingPermission>> _unresolved({required List<PendingPermission> permissions}) async {
    if (!await _anySessionMayBeYolo()) return permissions;
    final unresolved = <PendingPermission>[];
    for (final permission in permissions) {
      // Check per item: switching YOLO off mid-snapshot makes approve() a
      // no-op, and hiding the untouched remainder would leave it unanswerable.
      if (_disposed || !await isYolo(sessionId: permission.sessionID)) {
        unresolved.add(permission);
        continue;
      }
      try {
        // Kept unless this call answered it: YOLO may have been switched off
        // since the check above, or another approval may still fail.
        switch (await approve(requestId: permission.id, sessionId: permission.sessionID)) {
          case YoloApproval.approved:
            break;
          case YoloApproval.inFlight || YoloApproval.notYolo || YoloApproval.disposed:
            unresolved.add(permission);
        }
      } on Object catch (error, stackTrace) {
        Log.w(
          "[permissions] failed to auto-approve snapshot request ${permission.id}; leaving it visible",
          error,
          stackTrace,
        );
        unresolved.add(permission);
      }
    }
    return unresolved;
  }

  /// Approves every pending request whose session is in YOLO. Runs when YOLO
  /// is switched on, for the bridge or for one session, and when a backend
  /// reconnects or reports project activity.
  Future<void> approvePending() async {
    if (_disposed) return;

    List<String> rootSessionIds;
    try {
      if (!await _anySessionMayBeYolo()) return;
      rootSessionIds = [
        // An archived root's row can carry an active sub-agent's request; the
        // permission read below drops the archived session's own requests.
        for (final summary in await _sessionRepository.getProjectActivitySummaries(includeArchived: true))
          for (final session in summary.activeSessions)
            if (session.awaitingInput) session.id,
      ];
    } on Object catch (error, stackTrace) {
      Log.w("[permissions] failed to discover pending permissions for auto-approval", error, stackTrace);
      return;
    }

    for (final rootSessionId in rootSessionIds.toSet()) {
      if (_disposed) return;
      try {
        await _sessionRepository.getChildSessions(sessionId: rootSessionId);
      } on Object catch (error, stackTrace) {
        Log.w(
          "[permissions] failed to hydrate children for session $rootSessionId",
          error,
          stackTrace,
        );
      }

      if (_disposed) return;
      final List<PendingPermission> permissions;
      try {
        permissions = await _permissionRepository.getPendingPermissions(sessionId: rootSessionId);
      } on Object catch (error, stackTrace) {
        Log.w(
          "[permissions] failed to list pending permissions for session $rootSessionId",
          error,
          stackTrace,
        );
        continue;
      }

      for (final permission in permissions) {
        if (_disposed) return;
        try {
          await approve(
            requestId: permission.id,
            sessionId: permission.sessionID,
          );
        } on Object catch (error, stackTrace) {
          Log.w(
            "[permissions] failed to auto-approve pending request ${permission.id}",
            error,
            stackTrace,
          );
        }
      }
    }
  }

  /// A cheap gate that skips the pending-permission sweep while no session can
  /// be in YOLO.
  Future<bool> _anySessionMayBeYolo() async {
    return _bridgeSettingsRepository.currentSettings.yolo ||
        _sesoriAgents.hasPivotSessions ||
        await _sessionRepository.hasYoloApprovalOverride();
  }

  void dispose() {
    _disposed = true;
    _approvedPermissions.clear();
    _served.clear();
    _settledDuringSnapshots.clear();
  }
}
