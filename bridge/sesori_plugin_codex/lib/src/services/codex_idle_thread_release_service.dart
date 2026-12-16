import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginSessionRelease;

import "../models/codex_background_terminals.dart";
import "codex_session_service.dart";

/// Lets go of the Codex threads this connection has left idle, so Codex
/// Desktop, the CLI and other Codex apps can write to them again.
///
/// A Codex app-server is the "active writer" of every thread it has loaded,
/// and another app-server's `thread/resume` of that thread fails until it
/// unloads it. Codex unloads a thread once no client is subscribed and the
/// thread has been inactive for its `thread_unload_delay_secs`, which the
/// bridge sets to 0 for its threads. The bridge stays subscribed to every thread it starts or resumes,
/// so without a release a session it wrote to stays locked to it until the
/// app-server exits.
///
/// Each sweep releases the loaded threads that saw no activity for the idle
/// timeout. A thread holding work (a running turn, a pending prompt, a busy
/// sub-agent, a background command) counts as active, so its idle time starts
/// when that work ends.
///
/// Sub-agent threads are never released on their own: Codex subscribes this
/// connection to the sub-agents its threads spawn, and a sub-agent this
/// connection unsubscribed from stops sending its events here even after its
/// parent is resumed and messages it again (live-checked on Codex 0.174.0).
/// The cost is that a sub-agent thread stays locked to the bridge until the
/// app-server exits. Releasing the whole tree and re-subscribing it on resume
/// would lift that, but it is more code for a rare case (opening a sub-agent
/// session in another Codex app), so add it only if someone hits the lock.
class CodexIdleThreadReleaseService({
  required final Duration _idleTimeout,
  required final CodexSessionService _sessionService,
}) {
  /// How long a thread goes without activity before the bridge lets go of it.
  /// Long enough that a user reading a reply, or an orchestrator waiting on
  /// its agents, keeps the thread warm, so the next prompt skips a resume and
  /// keeps the subscription that delivers its live events. Short enough that
  /// a session left alone in Sesori opens for writing in Codex Desktop within
  /// a coffee break: Codex unloads the thread as soon as it is released.
  /// Needs `thread/backgroundTerminals/list`, added in Codex 0.140.0; on an
  /// older app-server no thread is released.
  static const Duration idleTimeout = Duration(minutes: 10);

  final Stopwatch _clock = Stopwatch()..start();
  final Map<String, Duration> _lastActivity = {};
  final Map<String, Future<PluginSessionRelease>> _releasing = {};
  Timer? _sweepTimer;

  /// Whether this connection's app-server predates
  /// `thread/backgroundTerminals/list`, so no release is safe.
  bool _terminalListUnsupported = false;

  /// A tenth of the timeout: a thread is released at most this long after it
  /// became idle enough.
  Duration get _sweepInterval => _idleTimeout ~/ 10;

  /// Starts sweeping for the connection now established. [holdsWork] tells
  /// whether a thread, or a sub-agent in its tree, has work a release would
  /// interrupt.
  void start({required bool Function({required String threadId}) holdsWork}) {
    _sweepTimer?.cancel();
    _terminalListUnsupported = false;
    _sweepTimer = Timer.periodic(_sweepInterval, (_) => _sweep(holdsWork: holdsWork));
  }

  void stop() {
    _sweepTimer?.cancel();
    _sweepTimer = null;
    _lastActivity.clear();
    // A release under way belongs to the connection that stopped; it must
    // neither be awaited by a later request nor unsubscribe on the next one.
    _releasing.clear();
    _connection++;
  }

  /// Counts the connections this service ran on, so a release started on
  /// one does nothing once it stopped.
  int _connection = 0;

  void noteActivity({required String threadId}) => _lastActivity[threadId] = _clock.elapsed;

  bool _isIdle({required String threadId}) {
    final lastActivity = _lastActivity[threadId];
    return lastActivity != null && _clock.elapsed - lastActivity >= _idleTimeout;
  }

  void _sweep({required bool Function({required String threadId}) holdsWork}) {
    final loaded = _sessionService.releasableThreadIds;
    _lastActivity.removeWhere((threadId, _) => !loaded.contains(threadId));
    for (final threadId in loaded) {
      if (_releasing.containsKey(threadId) || _sessionService.rootSessionId(sessionId: threadId) != null) continue;
      // A thread first seen loaded starts its idle time now.
      if (holdsWork(threadId: threadId) || !_lastActivity.containsKey(threadId)) {
        noteActivity(threadId: threadId);
        continue;
      }
      if (!_isIdle(threadId: threadId)) continue;
      unawaited(_track(threadId: threadId, holdsWork: holdsWork, afterIdleTimeout: true));
    }
  }

  /// Lets go of the root thread [threadId] now, however recently it was
  /// active, unless it holds work a sweep's release would keep it for. The
  /// next turn resumes it. Waits for a sweep's release already under way.
  /// Never throws.
  Future<PluginSessionRelease> releaseNow({
    required String threadId,
    required bool Function({required String threadId}) holdsWork,
  }) async {
    if (_releasing[threadId] case final inFlight?) return await inFlight;
    if (!_sessionService.releasableThreadIds.contains(threadId) ||
        _sessionService.rootSessionId(sessionId: threadId) != null) {
      return PluginSessionRelease.notHeld;
    }
    if (holdsWork(threadId: threadId)) return PluginSessionRelease.kept;
    return await _track(threadId: threadId, holdsWork: holdsWork, afterIdleTimeout: false);
  }

  /// Runs [_release] as the one release under way for [threadId].
  Future<PluginSessionRelease> _track({
    required String threadId,
    required bool Function({required String threadId}) holdsWork,
    required bool afterIdleTimeout,
  }) async {
    final release = () async {
      try {
        return await _release(threadId: threadId, holdsWork: holdsWork, afterIdleTimeout: afterIdleTimeout);
      } on Object catch (error, stackTrace) {
        Log.w("[codex] releasing thread $threadId failed", error, stackTrace);
        return PluginSessionRelease.kept;
      }
    }();
    _releasing[threadId] = release;
    try {
      return await release;
    } finally {
      if (identical(_releasing[threadId], release)) unawaited(_releasing.remove(threadId));
    }
  }

  /// Lets go of [threadId], once idle for the idle timeout when
  /// [afterIdleTimeout], unless a command its turns started still runs in the
  /// background: Codex kills those when it unloads the thread.
  Future<PluginSessionRelease> _release({
    required String threadId,
    required bool Function({required String threadId}) holdsWork,
    required bool afterIdleTimeout,
  }) async {
    final connection = _connection;
    final CodexBackgroundTerminals terminals;
    try {
      terminals = await _sessionService.backgroundTerminals(threadId: threadId);
    } on Object catch (error, stackTrace) {
      if (connection != _connection) return PluginSessionRelease.notHeld;
      // Without the list a release could kill a background command, so the
      // thread is kept for another idle timeout.
      Log.w("[codex] kept idle thread $threadId: listing its background terminals failed", error, stackTrace);
      noteActivity(threadId: threadId);
      return PluginSessionRelease.kept;
    }
    // The connection may have dropped while Codex answered, which clears every
    // activity mark; an answer from the old app-server must not change the
    // new connection's state. The thread is not loaded on a newer connection;
    // its next turn resumes it.
    if (connection != _connection) return PluginSessionRelease.notHeld;
    switch (terminals) {
      case CodexBackgroundTerminals.running:
        noteActivity(threadId: threadId);
        return PluginSessionRelease.kept;
      case CodexBackgroundTerminals.unsupported:
        // Without the list a release could kill a background command.
        if (_terminalListUnsupported) return PluginSessionRelease.kept;
        _terminalListUnsupported = true;
        _sweepTimer?.cancel();
        _sweepTimer = null;
        Log.w("[codex] idle threads stay loaded: this Codex predates thread/backgroundTerminals/list (0.140.0)");
        return PluginSessionRelease.kept;
      case CodexBackgroundTerminals.none:
        break;
    }
    // A turn, prompt or event may have arrived while Codex answered.
    if ((afterIdleTimeout && !_isIdle(threadId: threadId)) || holdsWork(threadId: threadId)) {
      return PluginSessionRelease.kept;
    }
    Log.d(
      afterIdleTimeout
          ? "[codex] releasing thread $threadId after ${_idleTimeout.inMinutes} idle minutes"
          : "[codex] releasing thread $threadId on request",
    );
    return await _sessionService.releaseThread(threadId: threadId);
  }
}
