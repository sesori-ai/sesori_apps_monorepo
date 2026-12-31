import "dart:async";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginOperationException;

import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "permission_auto_approval_service.dart";
import "plugin_lifecycle_service.dart";
import "session_notice_service.dart";

/// Identifies one permission request. Request IDs are only unique within a
/// plugin and session, so all three are needed.
typedef PermissionRequestKey = ({String pluginId, String sessionId, String requestId});

/// A permission request whose YOLO auto-approval failed.
class const UnapprovedPermission({
  required final String pluginId,
  required final String requestId,

  /// The session the request is answered on.
  required final String sessionId,

  /// The root session it shows under.
  required final String rootSessionId,
  required final String tool,
  required final String description,
}) {
  PermissionRequestKey get key => (pluginId: pluginId, sessionId: sessionId, requestId: requestId);
}

/// How [PermissionApprovalRetryService.retry] ended.
enum PermissionRetryOutcome() {
  /// A retry approved the request.
  approved,

  /// The request was answered elsewhere, is already being retried, or the
  /// bridge is stopping: nothing more to do.
  dropped,

  /// YOLO was switched off meanwhile, so the request is the user's to answer.
  userToAnswer,

  /// Every retry failed.
  gaveUp,

  /// The request was given up on before and is asked again, e.g. after a
  /// plugin restart: show it again. Sesori hears about it only if it has not
  /// yet, as when the restart kept it from being shown the first time.
  alreadyShown;

  /// Whether the request still waits and must be shown to the clients.
  bool get surfaces => this == userToAnswer || this == gaveUp || this == alreadyShown;
}

/// Retries a failed YOLO approval a few times, so a request YOLO cannot
/// approve never waits unseen: its caller shows it to the clients, then calls
/// [tellSesori] so Sesori hears once about one of its agents waiting on it.
class PermissionApprovalRetryService({
  required final PermissionAutoApprovalService _autoApproval,
  required final SesoriAgentRepository _agents,
  required final SessionNoticeService _notices,
  required final PluginLifecycleService _plugins,
  required final List<Duration> _retryDelays,
}) {
  static const defaultRetryDelays = [Duration(seconds: 2), Duration(seconds: 5), Duration(seconds: 15)];

  final Set<PermissionRequestKey> _retrying = {};
  final Set<PermissionRequestKey> _surfaced = {};
  final Set<PermissionRequestKey> _noticed = {};
  final Map<Timer, Completer<void>> _delays = {};
  bool _stopped = false;

  /// Retries approving [permission] with a bounded backoff. A request already
  /// retrying is [PermissionRetryOutcome.dropped], and one shown before is
  /// [PermissionRetryOutcome.alreadyShown].
  Future<PermissionRetryOutcome> retry({required UnapprovedPermission permission}) async {
    final key = permission.key;
    if (_stopped || !_retrying.add(key)) return PermissionRetryOutcome.dropped;
    if (_surfaced.contains(key)) {
      _retrying.remove(key);
      return PermissionRetryOutcome.alreadyShown;
    }
    final requestId = permission.requestId;
    for (final delay in _retryDelays) {
      if (_stopped) return PermissionRetryOutcome.dropped;
      await _delay(delay);
      if (_stopped || !_retrying.contains(key)) return PermissionRetryOutcome.dropped;
      try {
        final result = await _autoApproval.approve(requestId: requestId, sessionId: permission.sessionId);
        switch (result) {
          case YoloApproval.approved:
            _retrying.remove(key);
            return PermissionRetryOutcome.approved;
          case YoloApproval.notYolo:
            return _giveUp(key: key, outcome: PermissionRetryOutcome.userToAnswer);
          case YoloApproval.disposed:
            _retrying.remove(key);
            return PermissionRetryOutcome.dropped;
          case YoloApproval.inFlight:
            Log.d("[permissions] request $requestId is already being approved; checking again later");
        }
      } on Object catch (error, stackTrace) {
        Log.w("[permissions] retrying the auto-approval of request $requestId failed", error, stackTrace);
      }
    }
    final outcome = _giveUp(key: key, outcome: PermissionRetryOutcome.gaveUp);
    if (outcome == PermissionRetryOutcome.gaveUp) {
      Log.e("[permissions] could not auto-approve request $requestId; showing it for a manual answer");
    }
    return outcome;
  }

  /// The request was answered, by the retry or anyone else: stop retrying it.
  /// Returns whether it had been shown to the clients.
  bool settled({required PermissionRequestKey key}) {
    _retrying.remove(key);
    _noticed.remove(key);
    return _surfaced.remove(key);
  }

  /// Whether [key] was given up on and not answered since: the request still
  /// waits for an answer from the clients.
  bool stillWaits({required PermissionRequestKey key}) => !_stopped && _surfaced.contains(key);

  /// Tells Sesori, once per request and without waiting, that one of its
  /// agents waits on [permission]. Call it after showing the request. Nothing
  /// is sent when a last try approves the request, or when it was answered
  /// before the notice goes out.
  void tellSesori({required UnapprovedPermission permission, required PermissionRetryOutcome outcome}) {
    if (_stopped || !outcome.surfaces || !stillWaits(key: permission.key)) return;
    if (!_noticed.add(permission.key)) return;
    unawaited(
      _tellSesori(permission: permission).catchError((
        Object error,
        StackTrace stackTrace,
      ) {
        Log.w("[permissions] could not tell Sesori about request ${permission.requestId}", error, stackTrace);
      }),
    );
  }

  PermissionRetryOutcome _giveUp({required PermissionRequestKey key, required PermissionRetryOutcome outcome}) {
    if (_stopped || !_retrying.remove(key)) return PermissionRetryOutcome.dropped;
    _surfaced.add(key);
    return outcome;
  }

  Future<void> _delay(Duration delay) {
    final completer = Completer<void>();
    late final Timer timer;
    timer = Timer(delay, () {
      _delays.remove(timer);
      completer.complete();
    });
    _delays[timer] = completer;
    return completer.future;
  }

  Future<void> _tellSesori({required UnapprovedPermission permission}) async {
    if (_agents.roleOfSession(sessionId: permission.rootSessionId) != SesoriAgentRole.agent) return;
    final agent = await _agents.agentForSession(sessionId: permission.rootSessionId);
    if (agent == null || _stopped) return;
    final orchestrator = await _agents.orchestratorOf(profileId: agent.profileId);
    if (orchestrator == null) {
      Log.w("[permissions] agent ${agent.id} waits on request ${permission.requestId}, but has no Sesori to tell");
      return;
    }
    // Not in the notice's build: that holds Sesori's lane while it runs.
    final (:waits, :yoloOff) = await _lastTry(permission: permission);
    if (!waits) return;
    final harness =
        _plugins.metadataSnapshot.where((metadata) => metadata.id == agent.pluginId).firstOrNull?.displayName ??
        agent.pluginId;
    // The tool and description come from the agent's harness: they must not
    // break the notice's frame.
    final what = _unframed(
      text: permission.description.isEmpty ? permission.tool : "${permission.tool} (${permission.description.trim()})",
    );
    final why = yoloOff
        ? "YOLO was switched off before it could approve it"
        : "YOLO could not approve it after several tries";
    final outcome = await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.derived,
      build: () => stillWaits(key: permission.key)
          ? SessionNotice(
              summary: "${agent.name} is waiting for approval of $what",
              guidance:
                  "Your agent ${agent.name} on $harness asked for permission to use $what. $why, so the agent's turn "
                  "waits until the request is answered. The user can answer it from the agent's page in Sesori; if they "
                  "may not have seen it, file a To-do asking them to.",
              reference: null,
              detail: null,
            )
          : null,
      onSent: null,
    );
    Log.i("[permissions] told Sesori about unapproved request ${permission.requestId}: ${outcome.name}");
  }

  /// Tries once more to approve [permission], and says whether it still waits.
  Future<({bool waits, bool yoloOff})> _lastTry({required UnapprovedPermission permission}) async {
    const settled = (waits: false, yoloOff: false);
    if (!stillWaits(key: permission.key)) return settled;
    try {
      final result = await _autoApproval.approve(requestId: permission.requestId, sessionId: permission.sessionId);
      return switch (result) {
        YoloApproval.approved || YoloApproval.disposed => settled,
        YoloApproval.notYolo => (waits: true, yoloOff: true),
        YoloApproval.inFlight => (waits: true, yoloOff: false),
      };
    } on Object catch (error, stackTrace) {
      Log.w("[permissions] the last auto-approval of request ${permission.requestId} failed", error, stackTrace);
      // Not found: its harness no longer waits, only the reply's event is late.
      return (waits: !(error is PluginOperationException && error.isNotFound), yoloOff: false);
    }
  }

  /// [text] with its brackets turned to parentheses when it holds a notice
  /// marker, as for a duty script's output.
  static String _unframed({required String text}) {
    if (!containsSessionNoticeMarker(text: text)) return text;
    return text.replaceAll("[", "(").replaceAll("]", ")");
  }

  /// Stops every retry and notice, e.g. when the bridge shuts down.
  void stop() {
    _stopped = true;
    _retrying.clear();
    for (final MapEntry(key: timer, value: completer) in _delays.entries) {
      timer.cancel();
      completer.complete();
    }
    _delays.clear();
  }

  void dispose() => stop();
}
