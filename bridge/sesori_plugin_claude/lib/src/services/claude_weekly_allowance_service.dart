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

  /// The last read's answer and when it came.
  ({PluginWeeklyAllowance? reading, DateTime at})? _last;

  /// Bumped as each read starts, so a slow older read never replaces the
  /// answer of a newer one in [_last].
  int _reads = 0;
  int _lastRead = 0;

  final StreamController<PluginWeeklyAllowance> _readings = StreamController.broadcast();

  /// The last weekly `rate_limit_event` of the turn in progress.
  PluginWeeklyAllowance? _turnRateLimit;

  /// The probe on its way, shared by requests that arrive meanwhile.
  Future<PluginWeeklyAllowance?>? _probe;

  /// Readings after turns.
  Stream<PluginWeeklyAllowance> get readings => _readings.stream;

  Future<PluginWeeklyAllowance?> read() async {
    if (_last case (:final reading, :final at) when _clock.now().difference(at) < _maxReadingAge) return reading;
    // Join a probe on its way first: once started it is a resident process
    // too, and the first caller tears it down.
    final probe = _probe;
    if (probe != null) return await probe;
    final sessionId = _processes.anyResidentSessionId;
    final read = ++_reads;
    final reading = await switch (sessionId) {
      final sessionId? => _readUsage(sessionId: sessionId),
      null => _probe = _readWithProbe().whenComplete(() => _probe = null),
    };
    _remember(reading: reading, read: read);
    return reading;
  }

  void observeRateLimit({required ClaudeRateLimitEventMessage message}) {
    final reading = _mapper.fromRateLimitEvent(message: message);
    if (reading != null) _turnRateLimit = reading;
  }

  Future<void> refreshAfterTurn({required String sessionId}) async {
    final fallback = _turnRateLimit;
    _turnRateLimit = null;
    final read = ++_reads;
    final reading = await _readUsage(sessionId: sessionId) ?? fallback;
    if (reading == null) return;
    _remember(reading: reading, read: read);
    if (!_readings.isClosed) _readings.add(reading);
  }

  void _remember({required PluginWeeklyAllowance? reading, required int read}) {
    if (read < _lastRead) return;
    _lastRead = read;
    _last = (reading: reading, at: _clock.now());
  }

  Future<void> dispose() => _readings.close();

  Future<PluginWeeklyAllowance?> _readWithProbe() async {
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
      return await _readUsage(sessionId: probeSessionId);
    } on Object catch (error, stackTrace) {
      Log.w("[claude] starting a process to read the weekly allowance failed", error, stackTrace);
      return null;
    } finally {
      await _processes.teardown(sessionId: probeSessionId);
    }
  }

  Future<PluginWeeklyAllowance?> _readUsage({required String sessionId}) async {
    try {
      return await _processes.readWeeklyAllowance(sessionId: sessionId);
    } on Object catch (error, stackTrace) {
      Log.w("[claude] reading the weekly allowance failed", error, stackTrace);
      return null;
    }
  }
}
