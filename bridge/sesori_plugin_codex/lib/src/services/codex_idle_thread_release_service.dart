import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "codex_session_service.dart";

/// Lets go of the Codex threads this connection has left idle, so Codex
/// Desktop, the CLI and other Codex apps can write to them again.
///
/// A Codex app-server is the "active writer" of every thread it has loaded,
/// and another app-server's `thread/resume` of that thread fails until it
/// unloads it. Codex unloads a thread once no client is subscribed and the
/// thread has been inactive for its `thread_unload_delay_secs` (60 s by
/// default). The bridge stays subscribed to every thread it starts or resumes,
/// so without a release a session it wrote to stays locked to it until the
/// app-server exits.
///
/// Each sweep releases the loaded threads that saw no activity for the idle
/// timeout. A thread holding work (a running turn, a pending prompt, a busy
/// sub-agent, a background command) counts as active, so its idle time starts
/// when that work ends.
class CodexIdleThreadReleaseService({
  required final Duration _idleTimeout,
  required final CodexSessionService _sessionService,
}) {
  /// How long a thread goes without activity before the bridge lets go of it.
  /// Long enough that a user reading a reply, or an orchestrator waiting on
  /// its agents, keeps the thread warm, so the next prompt skips a resume and
  /// keeps the subscription that delivers its live events. Short enough that
  /// a session left alone in Sesori opens for writing in Codex Desktop within
  /// a coffee break: Codex unloads the thread one minute after the release.
  static const Duration idleTimeout = Duration(minutes: 10);

  final Stopwatch _clock = Stopwatch()..start();
  final Map<String, Duration> _lastActivity = {};
  final Set<String> _releasing = {};
  Timer? _sweepTimer;

  /// A tenth of the timeout: a thread is released at most this long after it
  /// became idle enough.
  Duration get _sweepInterval => _idleTimeout ~/ 10;

  /// Starts sweeping for the connection now established. [holdsWork] tells
  /// whether a thread, or a sub-agent in its tree, has work a release would
  /// interrupt.
  void start({required bool Function({required String threadId}) holdsWork}) {
    _sweepTimer?.cancel();
    _sweepTimer = Timer.periodic(_sweepInterval, (_) => _sweep(holdsWork: holdsWork));
  }

  void stop() {
    _sweepTimer?.cancel();
    _sweepTimer = null;
    _lastActivity.clear();
  }

  void noteActivity({required String threadId}) => _lastActivity[threadId] = _clock.elapsed;

  bool _isIdle({required String threadId}) {
    final lastActivity = _lastActivity[threadId];
    return lastActivity != null && _clock.elapsed - lastActivity >= _idleTimeout;
  }

  void _sweep({required bool Function({required String threadId}) holdsWork}) {
    final loaded = _sessionService.loadedThreadIds;
    _lastActivity.removeWhere((threadId, _) => !loaded.contains(threadId));
    for (final threadId in loaded) {
      if (_releasing.contains(threadId)) continue;
      // A thread first seen loaded starts its idle time now.
      if (holdsWork(threadId: threadId) || !_lastActivity.containsKey(threadId)) {
        noteActivity(threadId: threadId);
        continue;
      }
      if (!_isIdle(threadId: threadId)) continue;
      _releasing.add(threadId);
      unawaited(
        _release(threadId: threadId, holdsWork: holdsWork).whenComplete(() => _releasing.remove(threadId)),
      );
    }
  }

  /// Lets go of the idle [threadId] unless a command its turns started still
  /// runs in the background: Codex kills those when it unloads the thread.
  Future<void> _release({
    required String threadId,
    required bool Function({required String threadId}) holdsWork,
  }) async {
    final bool hasBackgroundTerminals;
    try {
      hasBackgroundTerminals = await _sessionService.hasBackgroundTerminals(threadId: threadId);
    } on Object catch (error, stackTrace) {
      // Without the list a release could kill a background command, so the
      // thread is kept for another idle timeout.
      Log.w("[codex] kept idle thread $threadId: listing its background terminals failed", error, stackTrace);
      noteActivity(threadId: threadId);
      return;
    }
    if (hasBackgroundTerminals) {
      noteActivity(threadId: threadId);
      return;
    }
    // A turn, prompt or event may have arrived while Codex answered, or the
    // connection may have dropped, which clears every activity mark.
    if (!_isIdle(threadId: threadId) || holdsWork(threadId: threadId)) return;
    Log.d("[codex] releasing thread $threadId after ${_idleTimeout.inMinutes} idle minutes");
    await _sessionService.releaseThread(threadId: threadId);
  }
}
