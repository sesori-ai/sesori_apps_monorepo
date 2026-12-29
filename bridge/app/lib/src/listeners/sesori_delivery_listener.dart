import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../services/agent_outage_service.dart";
import "../services/inbox_service.dart";
import "../services/kept_notice_service.dart";
import "../services/legacy_task_adoption_service.dart";
import "../services/sesori_agent_service.dart";
import "../services/sesori_message_service.dart";
import "../services/work_list_service.dart";

/// Delivers what waits for a session in the bridge's stores: once at
/// startup, then each time a harness becomes ready, such as after a sign-in,
/// an install or being turned on, since sends to it were refused until then.
/// An idle stop or a restart keeps a harness ready, so neither triggers it.
///
/// A harness that is ready but failed to start stays ready too: treating its
/// next start as a return would have each refused send trigger another one.
class SesoriDeliveryListener({
  /// Replays the harnesses ready now to a new subscriber.
  required final Stream<List<String>> _readyPluginIds,
  required final SesoriAgentService _agents,
  required final SesoriMessageService _messages,
  required final WorkListService _work,
  required final InboxService _inbox,
  required final LegacyTaskAdoptionService _legacyTasks,
  required final KeptNoticeService _keptNotices,
  required final AgentOutageService _outages,
}) {
  StreamSubscription<List<String>>? _subscription;

  /// Null until the first value, which is the startup delivery.
  Set<String>? _previousReadyIds;
  bool _disposed = false;

  void start() {
    if (_disposed || _subscription != null) return;
    _subscription = _readyPluginIds.listen(
      _handleReadyPluginIds,
      onError: (Object error, StackTrace stackTrace) {
        Log.w("Sesori delivery readiness stream failed", error, stackTrace);
      },
    );
  }

  void _handleReadyPluginIds(List<String> pluginIds) {
    final previous = _previousReadyIds;
    _previousReadyIds = pluginIds.toSet();
    if (previous != null && previous.containsAll(pluginIds)) return;
    // Each reads what is still unsent right before its send and leaves out
    // what another delivery is sending, so overlapping runs send nothing
    // twice. None of them throws. An agent's messages wait while its opening
    // notice does, and follow it once it is sent.
    unawaited(_agents.resumeOpeningNotices(agentId: null));
    unawaited(_messages.resumePending(agentId: null));
    unawaited(_work.resumePending(agentId: null));
    unawaited(_inbox.resumePending());
    unawaited(_legacyTasks.resumePending());
    unawaited(_keptNotices.resumePending());
    unawaited(_outages.resumePending());
  }

  Future<void> dispose() async {
    _disposed = true;
    await _subscription?.cancel();
  }
}
