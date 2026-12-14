import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../api/models/claude_stream_message.dart";
import "../models/claude_process_purpose.dart";
import "../repositories/claude_session_process_repository.dart";
import "../repositories/mappers/claude_weekly_allowance_mapper.dart";

// The cache's whole rule, applied in [_accept] and [_lookup]:
// - Held: the newest real reading by read start, and when the last empty answer's read started.
// - A real reading replaces the held one unless that one started later; an empty answer never replaces it.
// - A reading counts as absent from its own reset on, an empty answer from 60 s after its read started.
// - No read starts while the held reading or the last empty answer is under 60 s old, or a probe is on its way
//   (it is joined); after a turn its session is always read. Published: after-turn readings that become held.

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

  /// How long a reading, or an empty answer, saves a new read.
  static const _maxAge = Duration(seconds: 60);

  /// The newest real reading; changed only by [_accept].
  PluginWeeklyAllowance? _held;

  /// When the read behind the last empty answer started; changed only by
  /// [_accept].
  DateTime? _emptyAt;

  final StreamController<PluginWeeklyAllowance> _readings = StreamController.broadcast();

  /// The last weekly `rate_limit_event` of the turn in progress.
  PluginWeeklyAllowance? _turnRateLimit;

  /// The probe on its way, shared by requests that arrive meanwhile.
  Future<PluginWeeklyAllowance?>? _probe;

  /// Readings after turns.
  Stream<PluginWeeklyAllowance> get readings => _readings.stream;

  /// The held reading, read anew only when the rule allows it.
  Future<PluginWeeklyAllowance?> read() async {
    final lookup = _lookup();
    if (!lookup.mayRead) return lookup.reading;
    // A probe on its way is a resident process too: join it, as the first
    // caller tears it down.
    final probe = _probe;
    if (probe != null) {
      await probe;
      return _lookup().reading;
    }
    final startedAt = _clock.now();
    final sessionId = _processes.anyResidentSessionId;
    final reading = await switch (sessionId) {
      final sessionId? => _readUsage(sessionId: sessionId, startedAt: startedAt),
      null => _probe = _readWithProbe(startedAt: startedAt).whenComplete(() => _probe = null),
    };
    _accept(reading: reading, startedAt: startedAt);
    return _lookup().reading;
  }

  void observeRateLimit({required ClaudeRateLimitEventMessage message}) {
    final reading = _mapper.fromRateLimitEvent(message: message, receivedAt: _clock.now());
    if (reading != null) _turnRateLimit = reading;
  }

  /// Reads the turn's session, falling back to the turn's weekly event, and
  /// publishes the reading if it becomes the held one.
  Future<void> refreshAfterTurn({required String sessionId}) async {
    final fallback = _turnRateLimit;
    _turnRateLimit = null;
    final startedAt = _clock.now();
    final reading = await _readUsage(sessionId: sessionId, startedAt: startedAt) ?? fallback;
    if (_accept(reading: reading, startedAt: startedAt) && reading != null && !_readings.isClosed) {
      _readings.add(reading);
    }
  }

  /// What reads answer now, and whether one may start a read.
  ({PluginWeeklyAllowance? reading, bool mayRead}) _lookup() {
    final now = _clock.now();
    final held = _held;
    final reading = held != null && _isCurrent(reading: held, now: now) ? held : null;
    final emptyAt = _emptyAt;
    final fresh =
        (reading != null && now.difference(reading.readStartedAt) < _maxAge) ||
        (emptyAt != null && now.difference(emptyAt) < _maxAge);
    return (reading: reading, mayRead: !fresh);
  }

  /// True when [reading] became the held one. An empty answer is only noted.
  bool _accept({required PluginWeeklyAllowance? reading, required DateTime startedAt}) {
    final now = _clock.now();
    if (reading == null) {
      final emptyAt = _emptyAt;
      if (emptyAt == null || startedAt.isAfter(emptyAt)) _emptyAt = startedAt;
      return false;
    }
    if (!_isCurrent(reading: reading, now: now)) return false;
    final held = _lookup().reading;
    if (held != null && reading.readStartedAt.isBefore(held.readStartedAt)) return false;
    _held = reading;
    return true;
  }

  bool _isCurrent({required PluginWeeklyAllowance reading, required DateTime now}) {
    final resetsAt = reading.resetsAt;
    return resetsAt == null || now.isBefore(resetsAt);
  }

  Future<void> dispose() => _readings.close();

  Future<PluginWeeklyAllowance?> _readWithProbe({required DateTime startedAt}) async {
    final probeSessionId = _generateProbeSessionId();
    try {
      await _processes.ensureResident(
        // The allowance is the computer login's.
        accountId: null,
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
