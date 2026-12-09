import "dart:async";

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
/// sub-agent) counts as active, so its idle time starts when that work ends.
class CodexIdleThreadReleaser({
  required final Duration _idleTimeout,
  required final Set<String> Function() _loadedThreadIds,
  required final bool Function({required String threadId}) _holdsWork,
  required final Future<void> Function({required String threadId}) _release,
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

  void start() {
    _sweepTimer?.cancel();
    _sweepTimer = Timer.periodic(_sweepInterval, (_) => _sweep());
  }

  void stop() {
    _sweepTimer?.cancel();
    _sweepTimer = null;
    _lastActivity.clear();
  }

  void noteActivity({required String threadId}) => _lastActivity[threadId] = _clock.elapsed;

  /// Whether [threadId] has gone without activity for the idle timeout.
  bool isIdle({required String threadId}) {
    final lastActivity = _lastActivity[threadId];
    return lastActivity != null && _clock.elapsed - lastActivity >= _idleTimeout;
  }

  void _sweep() {
    final loaded = _loadedThreadIds();
    _lastActivity.removeWhere((threadId, _) => !loaded.contains(threadId));
    for (final threadId in loaded) {
      if (_releasing.contains(threadId)) continue;
      // A thread first seen loaded starts its idle time now.
      if (_holdsWork(threadId: threadId) || !_lastActivity.containsKey(threadId)) {
        noteActivity(threadId: threadId);
        continue;
      }
      if (!isIdle(threadId: threadId)) continue;
      _releasing.add(threadId);
      unawaited(_release(threadId: threadId).whenComplete(() => _releasing.remove(threadId)));
    }
  }
}
