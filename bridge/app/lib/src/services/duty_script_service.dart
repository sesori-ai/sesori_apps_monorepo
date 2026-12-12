import "dart:async";
import "dart:convert";

import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

import "../repositories/duty_state_repository.dart";
import "../repositories/models/scheduled_command_result.dart";
import "../repositories/models/sesori_duty.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/network_reachability_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "duty_service.dart";
import "permission_auto_approval_service.dart";
import "scheduled_command_service.dart";
import "session_notice_service.dart";

/// Runs the scripts of script duties, each in its owner's folder with its
/// own state folder, and fires a duty when its script exits 0 and prints
/// something. Three failed runs in a row tell the profile's orchestrator once;
/// it hears again only after a run that went well. A run that failed while
/// the computer was offline is no failure: it runs again once the computer is
/// back online, once however many runs it missed. The counts live in memory
/// and start over with the bridge.
class DutyScriptService({
  required final DutyService _duties,
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final DutyStateRepository _states,
  required final ScheduledCommandService _commands,
  required final SessionNoticeService _notices,
  required final PermissionAutoApprovalService _autoApproval,
  required final NetworkReachabilityRepository _network,
}) {
  static const Duration timeout = Duration(seconds: 60);

  /// The most of a script's output a fire carries, in UTF-8 bytes.
  static const int maxOutputBytes = 4096;
  static const int failuresBeforeNotice = 3;
  static const int _noticeLines = 10;

  /// The running scripts, by duty id.
  final Map<String, Future<void>> _running = {};

  /// Failed runs in a row, by duty id.
  final Map<String, int> _failures = {};

  /// The duties whose last run failed while the computer was offline.
  final Set<String> _offline = {};
  bool _disposing = false;

  /// Starts the script of every due script duty without waiting for it, so
  /// the timer pass is never held; a duty whose script still runs skips this
  /// run. Once the computer is back online, the duties whose run failed
  /// while it was offline are due again first.
  Future<void> runDue() async {
    // Asked only while a run waits for the network, so no pass probes it
    // otherwise.
    if (_offline.isNotEmpty && await _network.isOnline()) {
      final dutyIds = {..._offline};
      _offline.clear();
      await _duties.makeScriptsDue(dutyIds: dutyIds);
    }
    for (final due in await _duties.takeDueScripts()) {
      if (_disposing || _running.containsKey(due.duty.id)) continue;
      // This run is the retry; an offline failure adds the duty back.
      _offline.remove(due.duty.id);
      _running[due.duty.id] = _run(due: due).whenComplete(() => _running.remove(due.duty.id));
    }
  }

  /// Waits for the running scripts, which the command service's own dispose
  /// stops; a stopped script neither fires nor counts as failed.
  Future<void> dispose() async {
    _disposing = true;
    await Future.wait(_running.values.toList());
  }

  Future<void> _run({required DueScript due}) async {
    final duty = due.duty;
    try {
      final result = await _runScript(due: due);
      if (_disposing) return;
      switch (result) {
        case ScheduledCommandExited(exitCode: 0, :final stdout):
          _failures.remove(duty.id);
          if (_output(stdout: stdout) case final output?) {
            await _duties.fire(dutyId: duty.id, output: output);
          }
        // A run cut by sleep says nothing about the script: it runs again
        // when next due, and the streak stays as it was.
        case ScheduledCommandStopped() || ScheduledCommandInterruptedBySleep():
          return;
        // Neither does one that failed offline; it runs again once online.
        case ScheduledCommandOffline():
          _offline.add(duty.id);
        case _:
          final failures = (_failures[duty.id] ?? 0) + 1;
          _failures[duty.id] = failures;
          if (failures == failuresBeforeNotice) {
            // The notice waits for Sesori's turn to end, which the next run
            // does not wait for.
            unawaited(
              _tellFailing(
                duty: duty,
                lastLines: _lastLines(result: result),
              ),
            );
          }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Duty ${duty.id} of profile ${duty.profileId} could not fire from its script", error, stackTrace);
    }
  }

  Future<ScheduledCommandResult> _runScript({required DueScript due}) async {
    final duty = due.duty;
    try {
      // Counts as a failed run, so Sesori hears of a script that stopped.
      if (!await _autoApproval.isYolo(sessionId: due.owner.sessionId)) {
        return const ScheduledCommandCouldNotStart(error: "its owner's session no longer approves everything");
      }
      final session =
          await _sessions.getStoredSession(sessionId: due.owner.sessionId) ??
          (throw StateError("the session ${due.owner.sessionId} of ${due.owner.id} is gone"));
      final stateDirectory = await _states.prepare(profileId: duty.profileId, dutyId: duty.id);
      return await _commands.runForResult(
        outputKey: "duty-script-${duty.id}",
        command: due.script,
        workingDirectory: session.worktreePath ?? session.directory,
        timeout: timeout,
        environment: {"SESORI_DUTY_STATE_DIR": stateDirectory, "SESORI_DUTY_ID": duty.id},
      );
    } on Object catch (error, stackTrace) {
      Log.w("Duty ${duty.id} of profile ${duty.profileId} could not run its script", error, stackTrace);
      return ScheduledCommandCouldNotStart(error: "$error");
    }
  }

  /// What [stdout] printed, cut to [maxOutputBytes]; null when it printed
  /// nothing. Output too large to keep whole reads as its last lines.
  static String? _output({required CommandStreamOutput stdout}) {
    if (stdout.wordCount == 0) return null;
    final text = switch ((stdout.text ?? stdout.lastLines.join("\n")).trim()) {
      // Its last lines were blank.
      "" => "(It printed more than 16 KB.)",
      final kept => kept,
    };
    final bytes = utf8.encode(text);
    if (bytes.length <= maxOutputBytes) return text;
    return "${utf8.decode(bytes.sublist(0, maxOutputBytes), allowMalformed: true)}…";
  }

  /// How a failed run ended, then its last lines: stderr's, or stdout's when
  /// it wrote nothing to stderr.
  static List<String> _lastLines({required ScheduledCommandResult result}) {
    List<String> tail({required CommandStreamOutput stdout, required CommandStreamOutput stderr}) {
      final lines = stderr.lastLines.isEmpty ? stdout.lastLines : stderr.lastLines;
      return lines.length <= _noticeLines ? lines : lines.sublist(lines.length - _noticeLines);
    }

    final lines = switch (result) {
      ScheduledCommandExited(:final exitCode, :final stdout, :final stderr) => [
        "Exited with code $exitCode.",
        ...tail(stdout: stdout, stderr: stderr),
      ],
      ScheduledCommandTimedOut(:final stdout, :final stderr) => [
        "Timed out after ${timeout.inSeconds} seconds.",
        ...tail(stdout: stdout, stderr: stderr),
      ],
      ScheduledCommandStopped(:final stdout, :final stderr) ||
      ScheduledCommandInterruptedBySleep(:final stdout, :final stderr) => [
        "Stopped.",
        ...tail(stdout: stdout, stderr: stderr),
      ],
      ScheduledCommandOffline(:final stdout, :final stderr) => [
        "Failed while the computer was offline.",
        ...tail(stdout: stdout, stderr: stderr),
      ],
      ScheduledCommandCouldNotStart(:final error) => ["Could not start: $error"],
    };
    return [for (final line in lines) _unframed(text: line)];
  }

  /// Tells the profile's orchestrator after its turn that [duty]'s script
  /// keeps failing.
  Future<void> _tellFailing({required SesoriDuty duty, required List<String> lastLines}) async {
    try {
      final orchestrator = await _agents.orchestratorOf(profileId: duty.profileId);
      // The profile's recovery logs a missing orchestrator.
      if (orchestrator == null) return;
      final outcome = await _notices.deliver(
        sessionId: orchestrator.sessionId,
        timing: SessionNoticeTiming.afterTurn,
        build: () async => _failingNotice(duty: duty, lastLines: lastLines),
        onSent: null,
      );
      Log.i("Told Sesori of profile ${duty.profileId} that the script of duty ${duty.id} fails: ${outcome.name}");
    } on Object catch (error, stackTrace) {
      Log.w("Could not tell Sesori that the script of duty ${duty.id} fails", error, stackTrace);
    }
  }

  static SessionNotice _failingNotice({required SesoriDuty duty, required List<String> lastLines}) {
    return SessionNotice(
      summary: "The script of duty “${duty.name}” failed $failuresBeforeNotice times in a row.",
      guidance:
          "The script of the duty “${duty.name}” (id: ${duty.id}) failed its last $failuresBeforeNotice runs, so the "
          "duty cannot fire. The last run ended:\n${lastLines.map((line) => "  $line").join("\n")}\n"
          "Fix the script with update_duty, or tell the duty's owner to. When it could not start because its owner's "
          "session no longer approves everything, the script is fine: only the user can set that session back to "
          "approving everything. You hear about this duty's script again only after it has run well once.",
      reference: null,
      detail: SesoriNotice.dutyScriptFailing(dutyId: duty.id, lastLines: lastLines),
    );
  }

  /// [text] with its brackets turned to parentheses when it holds a notice
  /// marker, so a script's output cannot break the notice's frame.
  static String _unframed({required String text}) {
    if (!containsSessionNoticeMarker(text: text)) return text;
    return text.replaceAll("[", "(").replaceAll("]", ")");
  }
}
