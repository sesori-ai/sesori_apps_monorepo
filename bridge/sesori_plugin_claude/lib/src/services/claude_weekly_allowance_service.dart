import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/claude_stream_client.dart";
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
}) {
  static const _mapper = ClaudeWeeklyAllowanceMapper();

  final StreamController<PluginWeeklyAllowance> _readings = StreamController.broadcast();

  /// The last weekly `rate_limit_event` of the turn in progress.
  PluginWeeklyAllowance? _turnRateLimit;

  /// The probe on its way, shared by requests that arrive meanwhile.
  Future<PluginWeeklyAllowance?>? _probe;

  /// Readings after turns.
  Stream<PluginWeeklyAllowance> get readings => _readings.stream;

  Future<PluginWeeklyAllowance?> read() {
    final sessionId = _processes.anyResidentSessionId;
    if (sessionId != null) return _readUsage(sessionId: sessionId);
    return _probe ??= _readWithProbe().whenComplete(() => _probe = null);
  }

  void observeRateLimit({required ClaudeRateLimitEventMessage message}) {
    final reading = _mapper.fromRateLimitEvent(message: message);
    if (reading != null) _turnRateLimit = reading;
  }

  Future<void> refreshAfterTurn({required String sessionId}) async {
    final fallback = _turnRateLimit;
    _turnRateLimit = null;
    final reading = await _readUsage(sessionId: sessionId) ?? fallback;
    if (reading != null && !_readings.isClosed) _readings.add(reading);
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
      return _mapper.fromUsage(usage: await _processes.getUsage(sessionId: sessionId));
    } on ClaudeControlException catch (error) {
      // A CLI before `get_usage`, or a session process that just ended.
      Log.d("[claude] get_usage unavailable: $error");
      return null;
    } on Object catch (error, stackTrace) {
      Log.w("[claude] reading the weekly allowance failed", error, stackTrace);
      return null;
    }
  }
}
