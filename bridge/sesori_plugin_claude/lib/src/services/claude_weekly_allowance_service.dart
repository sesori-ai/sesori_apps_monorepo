import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/claude_stream_message.dart";
import "../models/claude_process_purpose.dart";
import "../repositories/claude_session_process_repository.dart";
import "../repositories/mappers/claude_weekly_allowance_mapper.dart";

/// Reads the computer login's weekly allowance: on request, and after every
/// turn from the process that ran it. A CLI without `get_usage` falls back,
/// after a turn, to a weekly `rate_limit_event` that turn brought.
final class ClaudeWeeklyAllowanceService({
  required final ClaudeSessionProcessRepository _processes,
  required final String Function() _generateProbeSessionId,

  /// Where a probe process runs when no session process does; it reads no
  /// project.
  required final String _probeDirectory,
  required final ServerClock _clock,
}) {
  static const _mapper = ClaudeWeeklyAllowanceMapper();

  /// How long a reading, or the lack of one, answers later reads, so opening
  /// the screen again does not start another process.
  static const _maxReadingAge = Duration(seconds: 60);

  /// The newest answer by the time its read started, which reads within
  /// [_maxReadingAge] of it reuse. Kept only through [_accept].
  ({PluginWeeklyAllowance? reading, DateTime startedAt})? _held;

  final StreamController<PluginWeeklyAllowance> _readings = StreamController.broadcast();

  /// The last weekly `rate_limit_event` of the turn in progress.
  PluginWeeklyAllowance? _turnRateLimit;

  /// The probe on its way, shared by requests that arrive meanwhile.
  Future<PluginWeeklyAllowance?>? _probe;

  /// Readings after turns.
  Stream<PluginWeeklyAllowance> get readings => _readings.stream;

  /// The newest reading, which may be newer than this read's own.
  Future<PluginWeeklyAllowance?> read() async {
    if (_held case (:final reading, :final startedAt) when _clock.now().difference(startedAt) < _maxReadingAge) {
      return reading;
    }
    // A probe on its way is a resident process too: join it rather than
    // start a second read, as the first caller tears it down.
    final probe = _probe;
    if (probe == null) {
      final startedAt = _clock.now();
      final sessionId = _processes.anyResidentSessionId;
      final reading = await switch (sessionId) {
        final sessionId? => _readUsage(sessionId: sessionId, startedAt: startedAt),
        null => _probe = _readWithProbe(startedAt: startedAt).whenComplete(() => _probe = null),
      };
      _accept(reading: reading, startedAt: startedAt);
    } else {
      await probe;
    }
    return _held?.reading;
  }

  void observeRateLimit({required ClaudeRateLimitEventMessage message}) {
    final reading = _mapper.fromRateLimitEvent(message: message, receivedAt: _clock.now());
    if (reading != null) _turnRateLimit = reading;
  }

  /// Publishes the turn's reading unless a newer one is already held.
  Future<void> refreshAfterTurn({required String sessionId}) async {
    final fallback = _turnRateLimit;
    _turnRateLimit = null;
    final reading = await _readUsage(sessionId: sessionId, startedAt: _clock.now()) ?? fallback;
    if (reading == null || !_accept(reading: reading, startedAt: reading.readStartedAt)) return;
    if (!_readings.isClosed) _readings.add(reading);
  }

  /// The one rule for what is held and published. False when dropped.
  ///
  /// - A miss (no reading) never replaces a real reading. It is held only
  ///   while there is none, so reads within [_maxReadingAge] skip the probe.
  /// - A real reading always replaces a held miss.
  /// - Otherwise the reading whose read started later wins, whichever
  ///   finished last.
  bool _accept({required PluginWeeklyAllowance? reading, required DateTime startedAt}) {
    final held = _held;
    if (held != null) {
      final heldIsReal = held.reading != null;
      if (reading == null && heldIsReal) return false;
      if ((reading != null) == heldIsReal && startedAt.isBefore(held.startedAt)) return false;
    }
    _held = (reading: reading, startedAt: startedAt);
    return true;
  }

  Future<void> dispose() => _readings.close();

  Future<PluginWeeklyAllowance?> _readWithProbe({required DateTime startedAt}) async {
    final probeSessionId = _generateProbeSessionId();
    try {
      await _processes.ensureResident(
        sessionId: probeSessionId,
        directory: _probeDirectory,
        createNew: true,
        purpose: ClaudeProcessPurpose.catalogProbe,
        model: null,
        effort: null,
        permissionMode: null,
        fastMode: false,
        allowedTools: const [],
      );
      return await _readUsage(sessionId: probeSessionId, startedAt: startedAt);
    } on Object catch (error, stackTrace) {
      Log.w("[claude] starting a process to read the weekly allowance failed", error, stackTrace);
      return null;
    } finally {
      await _processes.teardown(sessionId: probeSessionId);
    }
  }

  Future<PluginWeeklyAllowance?> _readUsage({required String sessionId, required DateTime startedAt}) async {
    try {
      return await _processes.readWeeklyAllowance(sessionId: sessionId, readStartedAt: startedAt);
    } on Object catch (error, stackTrace) {
      Log.w("[claude] reading the weekly allowance failed", error, stackTrace);
      return null;
    }
  }
}
