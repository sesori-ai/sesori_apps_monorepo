import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show containsSessionNoticeMarker;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotice;

import "../repositories/duty_state_repository.dart";
import "../repositories/models/kept_notice.dart";
import "../repositories/models/scheduled_command_result.dart";
import "../repositories/models/sesori_duty.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/stored_secret.dart";
import "../repositories/network_reachability_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "duty_service.dart";
import "kept_notice_service.dart";
import "permission_auto_approval_service.dart";
import "scheduled_command_service.dart";
import "secret_output_masker.dart";
import "secret_run_service.dart";
import "secret_service.dart";
import "session_notice_service.dart";

/// Runs the scripts of script duties, each in its owner's folder with its
/// own state folder, and fires a duty when its script exits 0 and prints
/// something. Three failed runs in a row tell the profile's orchestrator once;
/// it hears again only after a run that went well. A run that failed while
/// the computer was offline is no failure: it runs again once the computer is
/// back online, once however many runs it missed. The counts live in memory
/// and start over with the bridge.
///
/// A duty with a secret runs with it in its environment, as run_with_secret
/// does, when the user allows the secret without asking. Otherwise a run asks the
/// user through the same approval and does not run; runs that come due
/// while it waits are skipped, and once the user denied one, none asks
/// until its script or secret changes. The secret is hidden in all the
/// script printed before anything keeps or shows it.
class DutyScriptService({
  required final DutyService _duties,
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final DutyStateRepository _states,
  required final ScheduledCommandService _commands,
  required final KeptNoticeService _notices,
  required final PermissionAutoApprovalService _autoApproval,
  required final NetworkReachabilityRepository _network,
  required final SecretService _secrets,
  required final SecretRunService _secretRuns,
}) {
  static const Duration timeout = Duration(seconds: 60);
  static const SecretOutputMasker _masker = SecretOutputMasker();

  /// Why a run with a removed secret could not start.
  static const String secretGone =
      "the secret is gone: the user removed it. Ask the user for it again, then give the duty the new secret_id "
      "with update_duty";

  /// Why a run could not start while the secret store is locked.
  static const String secretLocked =
      "the secret store is locked: the secret is saved, but this computer's secret store wasn't available when "
      "Sesori started; it becomes usable after Sesori restarts with the store unlocked";

  /// The most of a script's output a fire carries, in UTF-8 bytes.
  static const int maxOutputBytes = 4096;
  static const int failuresBeforeNotice = 3;
  static const int _noticeLines = 10;

  /// The running scripts, by duty id.
  final Map<String, Future<void>> _running = {};

  /// The names of the duties whose script process runs now, by duty id.
  final Map<String, String> _runningNames = {};

  /// Failed runs in a row, by duty id.
  final Map<String, int> _failures = {};

  /// The duties whose last run failed while the computer was offline.
  final Set<String> _offline = {};
  bool _disposing = false;

  /// Withdraws the approval To-dos the duties asked for before a restart:
  /// their runs went with the bridge, and each duty asks again when next
  /// due. Runs before [SecretRunService.start], which would take them for
  /// run_with_secret runs. Never throws.
  Future<void> start() async {
    try {
      for (final duty in await _duties.waitingOnSecret()) {
        if (duty.secretApproval case DutySecretApprovalWaiting(:final todoId)) {
          try {
            await _secretRuns.withdrawDutyApproval(todoId: todoId, reason: "The bridge restarted.");
            await _duties.secretAnswered(dutyId: duty.id, todoId: todoId, denied: false);
          } on Object catch (error, stackTrace) {
            Log.w("Withdrawing approval To-do $todoId of duty ${duty.id} after a restart failed", error, stackTrace);
          }
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Listing the duty approvals a restart left failed", error, stackTrace);
    }
  }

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
      _running[due.duty.id] = _run(due: due, approved: false).whenComplete(() => _running.remove(due.duty.id));
    }
  }

  /// Waits for the running scripts, which the command service's own dispose
  /// stops; a stopped script neither fires nor counts as failed.
  Future<void> dispose() async {
    _disposing = true;
    await Future.wait(_running.values.toList());
  }

  /// The duties whose script a restart would stop now, by name.
  List<String> get runningNames => _runningNames.values.toList();

  /// Runs [due]'s script; [approved] when the user approved this run with
  /// its secret.
  Future<void> _run({required DueScript due, required bool approved}) async {
    final duty = due.duty;
    try {
      // Null while the run waits for the user.
      final ran = await _runScript(due: due, approved: approved);
      if (ran == null || _disposing) return;
      final (:result, :secret) = ran;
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
        case ScheduledCommandExited() || ScheduledCommandTimedOut() || ScheduledCommandCouldNotStart():
          final failures = (_failures[duty.id] ?? 0) + 1;
          _failures[duty.id] = failures;
          if (failures == failuresBeforeNotice) {
            // The notice waits for Sesori's turn to end, which the next run
            // does not wait for.
            unawaited(
              _tellFailing(
                duty: duty,
                lastLines: _lastLines(result: result, secret: secret),
              ),
            );
          }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Duty ${duty.id} of profile ${duty.profileId} could not fire from its script", error, stackTrace);
    }
  }

  /// How [due]'s script ran, and the secret it ran with; null when it did
  /// not run because it waits for the user to approve a run with its
  /// secret, the user denied one, or its owner was retired or the permission
  /// ended meanwhile. [approved] when the user approved this run.
  Future<({ScheduledCommandResult result, SecretValue? secret})?> _runScript({
    required DueScript due,
    required bool approved,
  }) async {
    final duty = due.duty;
    ({ScheduledCommandResult result, SecretValue? secret}) couldNotStart({required String error}) =>
        (result: ScheduledCommandCouldNotStart(error: error), secret: null);
    try {
      // Counts as a failed run, so Sesori hears of a script that stopped.
      if (!await _autoApproval.isYolo(sessionId: due.owner.sessionId)) {
        return couldNotStart(error: "its owner's session no longer approves everything");
      }
      final session =
          await _sessions.getStoredSession(sessionId: due.owner.sessionId) ??
          (throw StateError("the session ${due.owner.sessionId} of ${due.owner.id} is gone"));
      final folder = session.worktreePath ?? session.directory;
      StoredSecret? secret;
      switch (duty.secretId) {
        case null:
          secret = null;
        case final secretId:
          final found = _secrets.find(id: secretId);
          if (found == null) {
            return couldNotStart(error: _secrets.findLocked(id: secretId) == null ? secretGone : secretLocked);
          }
          // Only a session that received the secret may run with it; a
          // harness move carries it to the owner's new session. The duty
          // keeps it, so sharing it again fixes this.
          if (!found.receiverSessionIds.contains(due.owner.sessionId)) {
            return couldNotStart(
              error:
                  "“${duty.name}” can't use the secret “${found.title}” since ${due.owner.name}'s session never "
                  "received it; ask Sesori to share the secret with it again",
            );
          }
          final allowed = await _secrets.runsWithoutAsking(id: secretId, agentId: due.owner.id);
          switch (duty.secretApproval) {
            // The user's denial holds even once the secret is allowed without asking.
            case DutySecretApprovalDenied():
              return null;
            case DutySecretApprovalWaiting() when !allowed:
              return null;
            // The user allows the secret without asking since, so the
            // question is moot: it leaves the inbox and the run goes ahead.
            case DutySecretApprovalWaiting(:final todoId):
              await _duties.secretAnswered(dutyId: duty.id, todoId: todoId, denied: false);
              await _secretRuns.withdrawDutyApproval(
                todoId: todoId,
                reason: "The user now allows the secret without asking.",
              );
            case DutySecretApprovalNone() when !allowed && !approved:
              await _ask(due: due, secret: found, folder: folder);
              return null;
            case DutySecretApprovalNone():
              break;
          }
          secret = found;
      }
      final stateDirectory = await _states.prepare(profileId: duty.profileId, dutyId: duty.id);
      final outputKey = "duty-script-${duty.id}";
      if (secret != null) await _markUsed(secretId: secret.id);
      final outputFolder = await _commands.reserveOutput(outputKey: outputKey);
      if (secret != null) {
        // The last thing awaited before the script starts.
        final cleared = await _secretRuns.secretToStartWith(
          agentId: due.owner.id,
          secretId: secret.id,
          approved: approved,
        );
        if (cleared == null) {
          await _commands.deleteOutput(outputKey: outputKey);
          // The next run asks for a new owner, or says the secret is gone.
          final asksAgain =
              await _agents.agentById(agentId: due.owner.id) != null && _secrets.find(id: secret.id) != null;
          if (asksAgain) await _ask(due: due, secret: secret, folder: folder);
          return null;
        }
        secret = cleared;
      }
      _runningNames[duty.id] = duty.name;
      final result = await _commands
          .runForResult(
            outputKey: outputKey,
            folder: outputFolder,
            command: due.script,
            workingDirectory: folder,
            timeout: timeout,
            environment: {
              "SESORI_DUTY_STATE_DIR": stateDirectory,
              "SESORI_DUTY_ID": duty.id,
              ...?secret?.value.environment,
            },
            // Output never reaches the disk or memory with the secret in it.
            redactor: switch (secret) {
              null => null,
              final secret => SecretOutputRedactor(value: secret.value),
            },
          )
          .whenComplete(() => _runningNames.remove(duty.id));
      return (result: result, secret: secret?.value);
    } on Object catch (error, stackTrace) {
      // Nothing that throws here holds the secret: the command runner never
      // throws.
      Log.w("Duty ${duty.id} of profile ${duty.profileId} could not run its script", error, stackTrace);
      return couldNotStart(error: "$error");
    }
  }

  /// Asks the user to approve one run of [due] with [secret].
  Future<void> _ask({required DueScript due, required StoredSecret secret, required String folder}) async {
    final duty = due.duty;
    final asked = await _secretRuns.askForDuty(
      owner: due.owner,
      secret: secret,
      dutyName: duty.name,
      everyMinutes: due.everyMinutes,
      script: due.script,
      folder: folder,
    );
    if (!await _duties.secretAsked(asked: duty, todoId: asked.todoId)) {
      await _secretRuns.withdrawDutyApproval(
        todoId: asked.todoId,
        reason: "The duty's script, secret or owner changed meanwhile.",
      );
      return;
    }
    Log.i("Duty ${duty.id} asks the user to approve a run with secret ${secret.id}: To-do ${asked.todoId}");
    unawaited(
      asked.decision.then((decision) => _answered(dutyId: duty.id, todoId: asked.todoId, decision: decision)),
    );
  }

  /// Acts on the user's [decision] on the duty [dutyId]'s approval To-do
  /// [todoId] once the duty's script is not running, holding its place
  /// meanwhile so no pass asks again. Never throws.
  Future<void> _answered({
    required String dutyId,
    required String todoId,
    required DutySecretDecision decision,
  }) async {
    for (var running = _running[dutyId]; running != null; running = _running[dutyId]) {
      await running;
    }
    if (_disposing) return;
    _running[dutyId] = _settle(dutyId: dutyId, todoId: todoId, decision: decision).whenComplete(
      () => _running.remove(dutyId),
    );
  }

  /// Records the [decision] on the approval To-do [todoId], then runs the
  /// duty [dutyId] once with its secret when the user approved, or tells its
  /// owner the user denied it. Nothing happens when a change of its script,
  /// secret or owner came first. Never throws.
  Future<void> _settle({required String dutyId, required String todoId, required DutySecretDecision decision}) async {
    try {
      final denied = decision == DutySecretDecision.deny;
      final due = await _duties.secretAnswered(dutyId: dutyId, todoId: todoId, denied: denied);
      Log.i("Duty $dutyId's approval To-do $todoId: ${decision.name}");
      if (due == null || decision == DutySecretDecision.withdrawn) return;
      if (denied) {
        await _tellDenied(due: due);
      } else {
        // A covered run asks anew when the permission ended before its turn.
        await _run(due: due, approved: decision == DutySecretDecision.approve);
      }
    } on Object catch (error, stackTrace) {
      Log.w("Acting on the answer to duty $dutyId's approval To-do $todoId failed", error, stackTrace);
    }
  }

  /// Records that the secret [secretId] ran now. A failed write is logged,
  /// as the run goes on without it.
  Future<void> _markUsed({required String secretId}) async {
    try {
      await _secrets.markUsed(id: secretId, at: clock.now());
    } on Object catch (error, stackTrace) {
      Log.w("Saving the state of secret $secretId failed: ${error.runtimeType}", null, stackTrace);
    }
  }

  /// What [stdout] printed, cut to [maxOutputBytes]; null when it printed
  /// nothing. Output too large to keep whole reads as its last lines. A
  /// run with a secret was redacted as it streamed.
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
  /// it wrote nothing to stderr. A run with a secret was redacted as it
  /// streamed, so only an error from starting it is masked, with [secret].
  static List<String> _lastLines({required ScheduledCommandResult result, required SecretValue? secret}) {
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
      ScheduledCommandCouldNotStart(:final error) => [
        "Could not start: ${secret == null ? error : _masker.mask(text: error, value: secret)}",
      ],
    };
    return [for (final line in lines) _unframed(text: line)];
  }

  /// Tells [due]'s owner after its turn that the user denied a run of its
  /// duty with the secret.
  Future<void> _tellDenied({required DueScript due}) async {
    final duty = due.duty;
    await _notices.deliver(
      sessionId: due.owner.sessionId,
      timing: SessionNoticeTiming.afterTurn,
      kind: KeptNoticeKind.dutyScript,
      notice: _deniedNotice(duty: duty),
      secretId: null,
    );
    Log.i("Telling ${due.owner.id} that the user denied duty ${duty.id} its secret");
  }

  static SessionNotice _deniedNotice({required SesoriDuty duty}) {
    return SessionNotice(
      summary: "The user denied duty “${duty.name}” a run with its secret.",
      guidance:
          "The user denied a run of your duty “${duty.name}” (id: ${duty.id}) with its secret, so its script did not "
          "run. It neither runs nor asks again until its script or secret changes with update_duty. Don't change "
          "them only to ask again unless the user tells you to.",
      reference: null,
      detail: null,
    );
  }

  /// Tells the profile's orchestrator after its turn that [duty]'s script
  /// keeps failing.
  Future<void> _tellFailing({required SesoriDuty duty, required List<String> lastLines}) async {
    try {
      final orchestrator = await _agents.orchestratorOf(profileId: duty.profileId);
      // The profile's recovery logs a missing orchestrator.
      if (orchestrator == null) return;
      await _notices.deliver(
        sessionId: orchestrator.sessionId,
        timing: SessionNoticeTiming.afterTurn,
        kind: KeptNoticeKind.dutyScript,
        notice: _failingNotice(duty: duty, lastLines: lastLines),
        secretId: duty.secretId,
      );
      Log.i("Telling Sesori of profile ${duty.profileId} that the script of duty ${duty.id} fails");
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
