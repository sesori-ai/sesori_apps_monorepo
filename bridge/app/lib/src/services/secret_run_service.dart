import "dart:async";
import "dart:convert";

import "package:clock/clock.dart";
import "package:rxdart/rxdart.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/mappers/stored_secret_mapper.dart";
import "../repositories/models/approval_answer.dart";
import "../repositories/models/kept_notice.dart";
import "../repositories/models/secret_command_result.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/stored_secret.dart";
import "../repositories/models/todo.dart";
import "../repositories/persistent_secret_repository.dart"
    show SecretNotKeptException, SecretStoreRefusedException, SecretTooLongException;
import "../repositories/secret_command_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "inbox_service.dart";
import "kept_notice_service.dart";
import "secret_label.dart";
import "secret_output_masker.dart";
import "secret_run_text_builder.dart";
import "secret_service.dart";
import "session_notice_service.dart";

/// Why a run_with_secret, save_secret_from_command, forget_secret or
/// withdraw_secret_run call was refused.
enum SecretRunRefusal() {
  /// Only Sesori's orchestrators and agents use secrets.
  notSesori,

  /// No secret of that id was given to the calling session.
  unknownSecret,
  emptyCommand,
  commandTooLong,

  /// The command holds control, bidi or zero-width characters, which could
  /// hide part of it from the user who approves it.
  hiddenCharacters,

  /// The calling session is no longer stored.
  sessionGone,

  /// Only the user removes a persistent secret, in Settings › Secrets.
  persistentSecret,

  /// No run of that id is waiting for the user's approval in the calling
  /// session: it started, ended, was answered or withdrawn, or is another
  /// session's.
  notWaitingRun,

  /// A persistent secret was asked for, but this computer's secret store did
  /// not open on this start.
  persistentUnavailable,

  /// The time asked for is shorter than [SecretRunService.minAskedMinutes] or
  /// longer than [SecretRunService.maxAskedMinutes].
  invalidTime,

  /// A time was asked for without saying why.
  missingReason,

  /// The reason is too long, more than one line, or holds hidden characters.
  invalidReason,
}

class const SecretRunRefusedException({required final SecretRunRefusal reason}) implements Exception;

/// The persistent secret titled [secretTitle] is kept, but this computer's
/// secret store did not open on this start, as when the keychain is locked.
/// It is never reported as missing: the user must not enter it twice.
class const SecretStoreLockedException({required final String secretTitle}) implements Exception;

/// How a run_with_secret call went on.
sealed class const SecretRunStart();

/// The user allows the secret without asking, so the command runs now.
final class const SecretRunStarted() extends SecretRunStart;

/// The user was asked to approve the run [runId], its approval To-do's id,
/// which withdraw_secret_run takes while it waits.
final class const SecretRunWaiting({required final String runId}) extends SecretRunStart;

/// The user's answer to the approval a script duty asked for a run with its
/// secret.
enum DutySecretDecision() {
  /// Run this once with the secret; the next run asks again.
  approve,

  /// The user's answer to another request covers this one: run it if the
  /// secret is still allowed without asking by then.
  covered,
  deny,

  /// The approval left the inbox unanswered, as when the user removed the
  /// secret.
  withdrawn,
}

/// A script duty's approval waiting for the user: its To-do's id, and the
/// user's answer once given.
typedef DutySecretAsk = ({String todoId, Future<DutySecretDecision> decision});

/// Runs commands with a secret for the sessions that received it, once the
/// user approves each run or always allows the secret. Each run's result,
/// with every form of the secret masked, or the user's denial goes to the
/// asking session as a notice. The secret reaches only the command's
/// environment: never a log, the database, a To-do or a notice.
class SecretRunService({
  required final SecretService _secrets,
  required final SecretCommandRepository _commands,
  required final InboxService _inbox,
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final KeptNoticeService _notices,
}) {
  static const int timeoutMinutes = 2;
  static const Duration timeout = Duration(minutes: timeoutMinutes);

  /// The most characters of each output stream a notice shows.
  static const int outputLimit = 64 * 1024;
  static const int maxCommandLength = 4000;

  /// The shortest and longest time an agent may ask for: 5 minutes to 7 days.
  static const int minAskedMinutes = 5;
  static const int maxAskedMinutes = 7 * 24 * 60;
  static const int maxReasonLength = 200;

  /// The most bytes a secret saved from a command's output may have.
  static const int maxSavedSecretBytes = 16 * 1024;

  /// The most characters of a failed save's stderr its notice shows.
  static const int saveErrorLimit = 2000;

  /// The approval's push text. The push passes the auth server unencrypted,
  /// so it never names the secret; the To-do itself does.
  static const String approvalPushTitle = "An agent wants to run a command with a secret";
  static const String saveApprovalPushTitle = "An agent wants to save a command's output as a secret";

  static const SecretOutputMasker _masker = SecretOutputMasker();
  static const SecretRunTextBuilder _builder = SecretRunTextBuilder();

  /// The runs waiting for the user, by their approval To-do's id. Held only
  /// in memory, like the secrets: [start] withdraws what a restart left.
  /// A script duty's run waits here too, so the user's answer, a withdrawal
  /// or the secret's removal reach it the same way.
  final Map<String, _Run> _waiting = <String, _Run>{};

  /// The approved runs, from the user's answer until they end, so a harness
  /// move can re-point them.
  final Set<_SessionRun> _running = <_SessionRun>{};

  /// The commands running with a secret now, which a restart stops.
  List<String> get runningCommands => [for (final run in _running) run.command];

  final Completer<void> _stop = Completer<void>();

  /// Completes, for each command running, once it ended and [_runCommand] is
  /// through with it.
  final Set<Future<void>> _commandEnds = {};

  /// Withdraws the secret run and save approval To-dos an earlier bridge
  /// left open: their runs went with it, and so did their secrets unless
  /// persistent. The agent or orchestrator that asked hears it in its
  /// session now; one retired since hears nothing. Never throws.
  Future<void> start() async {
    try {
      for (final todo in await _inbox.openApprovals()) {
        // Filed by this bridge, as a script duty may before this runs.
        if (_waiting.containsKey(todo.id)) continue;
        if (todo.kind case TodoApproval(
          approval: SesoriApprovalSecretRun(:final secretTitle, :final command, :final retention),
        )) {
          final kept = retention == PageSecretRetention.persistent;
          await _inbox.withdrawApproval(
            todoId: todo.id,
            reason: kept ? "The bridge restarted." : "The bridge restarted, so the secret is gone.",
          );
          if (await _askerSessionNow(todo: todo) case final sessionId?) {
            _notify(
              sessionId: sessionId,
              notice: _builder.cancelled(
                secretTitle: secretTitle,
                command: command,
                reason: kept
                    ? "the bridge restarted before the user answered. Call run_with_secret again if you still need it."
                    : "the bridge restarted before the user answered, so the secret is gone. Ask the user for it again.",
              ),
              secretId: null,
            );
          }
        }
        if (todo.kind case TodoApproval(
          approval: SesoriApprovalSecretSave(:final secretTitle, :final command),
        )) {
          await _inbox.withdrawApproval(todoId: todo.id, reason: "The bridge restarted.");
          if (await _askerSessionNow(todo: todo) case final sessionId?) {
            _notify(
              sessionId: sessionId,
              notice: _builder.saveCancelled(
                secretTitle: secretTitle,
                command: command,
                reason:
                    "the bridge restarted before the user answered. Call save_secret_from_command again if you still "
                    "need it.",
              ),
              secretId: null,
            );
          }
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Withdrawing the approvals a restart left failed", error, stackTrace);
    }
  }

  /// Runs [command] with the secret [secretId] in the calling session's
  /// folder: now when the user allows the secret without asking, always or for
  /// a time still running, otherwise once they approve it. The request shows
  /// them how long the agent wants to go on without asking,
  /// [allowForMinutes], and its [reason].
  Future<SecretRunStart> run({
    required SesoriToolCaller caller,
    required String secretId,
    required String command,
    required int? allowForMinutes,
    required String? reason,
  }) async {
    final asker = await _asker(caller: caller);
    final secret = _receivedSecret(caller: caller, secretId: secretId);
    _checkCommand(command: command);
    _checkTimeAsk(allowForMinutes: allowForMinutes, reason: reason);
    final session =
        await _sessions.getStoredSession(sessionId: caller.sessionId) ??
        (throw const SecretRunRefusedException(reason: SecretRunRefusal.sessionGone));
    final run = _CommandRun(
      agentId: asker.id,
      secretId: secretId,
      secretTitle: secret.title,
      sessionId: caller.sessionId,
      command: command,
      folder: session.worktreePath ?? session.directory,
    );
    if (await _secrets.runsWithoutAsking(id: secretId, agentId: asker.id)) {
      Log.i("Running an allowed command with secret $secretId for session ${caller.sessionId}");
      unawaited(_start(run: run, approved: false));
      return const SecretRunStarted();
    }
    final todo = await _inbox.fileApproval(
      asker: asker,
      title: "Run a command with “${secret.title}”",
      details: _builder.approvalDetails(secretTitle: secret.title, command: command, folder: run.folder),
      approval: SesoriInboxApproval.secretRun(
        command: command,
        folder: run.folder,
        secretId: secretId,
        secretTitle: secret.title,
        form: secret.value.form,
        retention: secret.retention,
        sessionId: caller.sessionId,
        sessionTitle: await _sessions.getSessionTitle(sessionId: caller.sessionId),
        reason: reason,
        timeOffer: secret.toTimeOffer(askedMinutes: allowForMinutes),
      ),
    );
    await _waitFor(todo: todo, run: run, asker: asker);
    await _inbox.announceApproval(todo: todo, pushTitle: approvalPushTitle);
    return SecretRunWaiting(runId: todo.id);
  }

  /// Runs [command] in the calling session's folder once the user approves
  /// it, and saves its output as a new key secret [title] with [note], kept for
  /// [retention], that only the calling session receives. Returns the run's
  /// id, its approval To-do's id. Its session hears the secret's id, title
  /// and length, never its value, or why nothing was saved.
  Future<String> saveFromCommand({
    required SesoriToolCaller caller,
    required String command,
    required String title,
    required String? note,
    required PageSecretRetention retention,
  }) async {
    final asker = await _asker(caller: caller);
    _checkCommand(command: command);
    _checkLabel(
      problem: await _secrets.labelProblem(id: null, title: title, note: note, sessionId: caller.sessionId),
    );
    if (retention == PageSecretRetention.persistent && !_secrets.canPersist) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.persistentUnavailable);
    }
    final session =
        await _sessions.getStoredSession(sessionId: caller.sessionId) ??
        (throw const SecretRunRefusedException(reason: SecretRunRefusal.sessionGone));
    final run = _SaveRun(
      agentId: asker.id,
      secretTitle: title,
      secretNote: note,
      retention: retention,
      sessionId: caller.sessionId,
      command: command,
      folder: session.worktreePath ?? session.directory,
    );
    final todo = await _inbox.fileApproval(
      asker: asker,
      title: _builder.saveApprovalTitle(secretTitle: title),
      details: _builder.saveApprovalDetails(
        secretTitle: title,
        retention: retention,
        command: command,
        folder: run.folder,
      ),
      approval: SesoriInboxApproval.secretSave(
        command: command,
        folder: run.folder,
        secretTitle: title,
        retention: retention,
        sessionId: caller.sessionId,
        sessionTitle: await _sessions.getSessionTitle(sessionId: caller.sessionId),
      ),
    );
    await _waitFor(todo: todo, run: run, asker: asker);
    await _inbox.announceApproval(todo: todo, pushTitle: saveApprovalPushTitle);
    Log.i("Session ${caller.sessionId} asked to save a command's output as a secret: run ${todo.id}");
    return todo.id;
  }

  /// The secret run or save approval To-do [todoId] closed with [answer]: its
  /// command runs, or its session hears the denial; a script duty's run hears
  /// it from [askForDuty].
  void approvalAnswered({required String todoId, required ApprovalAnswer answer}) {
    switch (_waiting.remove(todoId)) {
      case null:
        return;
      case final _DutyRun run:
        unawaited(_answerDuty(run: run, answer: answer));
      case final _CommandRun run:
        _answerCommand(run: run, answer: answer);
      case final _SaveRun run:
        _answerSave(run: run, answer: answer);
    }
  }

  void _answerSave({required _SaveRun run, required ApprovalAnswer answer}) {
    switch (answer) {
      case ApprovalDenied():
        _notify(
          sessionId: run.sessionId,
          notice: _builder.saveDenied(secretTitle: run.secretTitle, command: run.command),
          secretId: null,
        );
      // The app offers no Always allow or time for a save; one sent anyway approves only this run.
      case ApprovalApproved() || ApprovalAlwaysAllowed() || ApprovalAllowedForTime() || ApprovalCovered():
        unawaited(_startSave(run: run));
    }
  }

  void _answerCommand({required _CommandRun run, required ApprovalAnswer answer}) {
    switch (answer) {
      case ApprovalDenied():
        _notify(
          sessionId: run.sessionId,
          notice: _builder.denied(secretTitle: run.secretTitle, command: run.command),
          secretId: null,
        );
      case ApprovalAlwaysAllowed():
        unawaited(_allowAndStart(run: run, duration: null));
      case ApprovalAllowedForTime(:final duration):
        unawaited(_allowAndStart(run: run, duration: duration));
      case ApprovalApproved():
        unawaited(_start(run: run, approved: true));
      case ApprovalCovered():
        unawaited(_start(run: run, approved: false));
    }
  }

  /// Asks the user to approve one run of [script], the script of the duty
  /// [dutyName] that runs every [everyMinutes] minutes in [owner]'s
  /// [folder], with [secret]: the same approval To-do and push as
  /// run_with_secret, naming the duty and how often it runs. The answer
  /// comes on the returned future, a permission given with it saved before.
  Future<DutySecretAsk> askForDuty({
    required SesoriAgent owner,
    required StoredSecret secret,
    required String dutyName,
    required int everyMinutes,
    required String script,
    required String folder,
  }) async {
    final todo = await _inbox.fileApproval(
      asker: owner,
      title: _builder.dutyApprovalTitle(dutyName: dutyName, everyMinutes: everyMinutes, secretTitle: secret.title),
      details: _builder.dutyApprovalDetails(
        dutyName: dutyName,
        everyMinutes: everyMinutes,
        secretTitle: secret.title,
        script: script,
        folder: folder,
      ),
      approval: SesoriInboxApproval.secretRun(
        command: script,
        folder: folder,
        secretId: secret.id,
        secretTitle: secret.title,
        form: secret.value.form,
        retention: secret.retention,
        sessionId: owner.sessionId,
        sessionTitle: await _sessions.getSessionTitle(sessionId: owner.sessionId),
        reason: null,
        timeOffer: secret.toTimeOffer(askedMinutes: null),
      ),
    );
    final run = _DutyRun(agentId: owner.id, secretId: secret.id, decision: Completer<DutySecretDecision>());
    _waiting[todo.id] = run;
    await _inbox.announceApproval(todo: todo, pushTitle: approvalPushTitle);
    return (todoId: todo.id, decision: run.decision.future);
  }

  /// An agent moved from the session [from] to [to] and the move committed:
  /// the runs it asked for, waiting or going, tell [to] how they end. Their
  /// folder and command stay as the user approved them.
  void sessionMoved({required String from, required String to}) {
    for (final run in [..._waiting.values, ..._running]) {
      if (run case _SessionRun(:final sessionId) when sessionId == from) run.sessionId = to;
    }
  }

  /// Whether the session [sessionId] received the secret [secretId], usable
  /// or kept locked on this start.
  bool wasGiven({required String secretId, required String sessionId}) {
    final receivers =
        _secrets.find(id: secretId)?.receiverSessionIds ?? _secrets.findLocked(id: secretId)?.receiverSessionIds;
    return receivers?.contains(sessionId) ?? false;
  }

  /// Withdraws the approval To-do [todoId] a script duty asked for, for
  /// [reason]: a restart took its waiting run, or the duty was edited or
  /// deleted. Its waiting run, if any, hears it was withdrawn. Nothing
  /// happens once the user's answer settled it first.
  Future<void> withdrawDutyApproval({required String todoId, required String reason}) async {
    if (!await _inbox.withdrawApproval(todoId: todoId, reason: reason)) return;
    if (_waiting[todoId] case final _DutyRun run) {
      _waiting.remove(todoId);
      run.decision.complete(DutySecretDecision.withdrawn);
    }
  }

  /// Hands [answer] to the duty waiting in [run], once a permission given
  /// with it is saved. Never throws.
  Future<void> _answerDuty({required _DutyRun run, required ApprovalAnswer answer}) async {
    final DutySecretDecision decision;
    switch (answer) {
      case ApprovalAlwaysAllowed():
        await _allow(secretId: run.secretId, agentId: run.agentId, duration: null);
        decision = DutySecretDecision.approve;
      case ApprovalAllowedForTime(:final duration):
        await _allow(secretId: run.secretId, agentId: run.agentId, duration: duration);
        decision = DutySecretDecision.approve;
      case ApprovalApproved():
        decision = DutySecretDecision.approve;
      case ApprovalCovered():
        decision = DutySecretDecision.covered;
      case ApprovalDenied():
        decision = DutySecretDecision.deny;
    }
    run.decision.complete(decision);
  }

  /// Saves that the user allows [run]'s secret for [duration], or always when
  /// null, then runs it, so the next run, which may come as soon as this one
  /// ends, needs no approval. Never throws.
  Future<void> _allowAndStart({required _CommandRun run, required Duration? duration}) async {
    // Tracked while the permission saves, so a move meanwhile re-points it.
    _running.add(run);
    await _allow(secretId: run.secretId, agentId: run.agentId, duration: duration);
    await _start(run: run, approved: true);
  }

  /// Saves the user's answer that the secret [secretId] needs no approval: for
  /// [duration] and only for the agent [agentId], or always when null. A time
  /// never ends an Always allow given meanwhile. The
  /// agent's other requests for it still waiting go ahead too. Never throws.
  Future<void> _allow({required String secretId, required String agentId, required Duration? duration}) async {
    await _save(
      secretId: secretId,
      write: () => duration == null
          ? _secrets.setAlwaysAllowed(id: secretId, alwaysAllowed: true)
          : _secrets.allowForTime(id: secretId, agentIds: {agentId}, duration: duration, keepsAlways: true),
    );
    Log.i("The user allows secret $secretId ${duration == null ? "always" : "for ${duration.inMinutes} minutes"}");
    unawaited(_coverWaiting(secretId: secretId, agentId: agentId));
  }

  /// Closes the approvals still waiting for the secret [secretId] that the
  /// user's new permission covers, which start as [approvalAnswered] hears it. Only
  /// those of the agent [agentId] when a request was answered, those of every
  /// agent when null, for a permission set in Settings. Each needs the
  /// permission then: one not saved, ended or revoked meanwhile leaves it
  /// waiting, as does its agent's retirement, which withdraws it. An
  /// approval the user answers first keeps that answer. Never throws.
  Future<void> _coverWaiting({required String secretId, required String? agentId}) async {
    try {
      for (final todoId in _waitingRunIds(secretId: secretId, agentId: agentId)) {
        final String asker;
        switch (_waiting[todoId]) {
          case _CommandRun(:final agentId) || _DutyRun(:final agentId):
            asker = agentId;
          case _SaveRun() || null:
            continue;
        }
        if (await _agents.agentById(agentId: asker) == null) continue;
        if (!await _secrets.runsWithoutAsking(id: secretId, agentId: asker)) continue;
        await _inbox.answerApproval(
          todoId: todoId,
          answer: agentId == null ? const ApprovalCovered(inSettings: true) : const ApprovalCovered(inSettings: false),
        );
      }
    } on Object catch (error, stackTrace) {
      Log.w("Going on with the waiting runs of secret $secretId failed: ${error.runtimeType}", null, stackTrace);
    }
  }

  /// The one check right before a command or script starts with a secret, which
  /// it returns: whether the agent [agentId] may still run with [secretId] now.
  /// Null when the agent was retired, the secret is gone, or the user neither
  /// [approved] this very run nor allows the secret without asking any more.
  /// Await nothing between this and the start.
  Future<StoredSecret?> secretToStartWith({
    required String agentId,
    required String secretId,
    required bool approved,
  }) async {
    if (await _agents.agentById(agentId: agentId) == null) return null;
    // Nothing is awaited from here to a start.
    if (approved || _secrets.isAllowedNow(id: secretId, agentId: agentId)) return _secrets.find(id: secretId);
    await _secrets.endOverTimes(id: secretId);
    return null;
  }

  /// Whether the agent that asked for [run] was retired since, as when the
  /// user's answer and its retirement cross: nothing runs for it any more.
  Future<bool> _askerIsGone({required _SessionRun run}) async {
    if (await _agents.agentById(agentId: run.agentId) != null) return false;
    Log.i("Dropped a secret run of agent ${run.agentId}, which was retired");
    return true;
  }

  /// The agent [agentId] was retired: the runs and saves it still waits for
  /// the user with leave the inbox. Its script duties' runs are its duties'
  /// to withdraw.
  Future<void> agentRetired({required String agentId}) async {
    for (final MapEntry(key: todoId, value: run) in _waiting.entries.toList()) {
      if (run is! _SessionRun || run.agentId != agentId) continue;
      if (await _inbox.withdrawApproval(todoId: todoId, reason: "The agent that asked is gone.")) {
        _waiting.remove(todoId);
      }
    }
  }

  /// Forgets the ephemeral secret [secretId], which the calling session
  /// received, and withdraws its runs still waiting for the user. Returns
  /// how many; other sessions that received it are told of theirs.
  Future<int> forget({required SesoriToolCaller caller, required String secretId}) async {
    final secret = _receivedSecret(caller: caller, secretId: secretId);
    if (secret.retention == PageSecretRetention.persistent) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.persistentSecret);
    }
    await _secrets.delete(id: secretId);
    await _notices.removeOfSecret(secretId: secretId);
    Log.i("Session ${caller.sessionId} forgot secret $secretId");
    return await _withdrawWaiting(
      runIds: _waitingRunIds(secretId: secretId, agentId: null),
      reason: "The agent forgot the secret.",
      sessionReason:
          "another session forgot the secret before the user answered. Ask the user for it again if you "
          "still need it.",
      callerSessionId: caller.sessionId,
    );
  }

  /// Withdraws the run or save [runId] the calling session asked for while
  /// it still waits for the user's approval, so its To-do leaves the inbox.
  /// The caller learns it from its tool result.
  Future<void> withdraw({required SesoriToolCaller caller, required String runId}) async {
    final waiting = _waiting[runId];
    // A duty's run is no session's to withdraw.
    if (waiting is! _SessionRun || waiting.sessionId != caller.sessionId) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.notWaitingRun);
    }
    final withdrawn = await _withdrawWaiting(
      runIds: [runId],
      reason: "The agent withdrew the request.",
      // Unused: only the caller's own run is withdrawn.
      sessionReason: "the agent withdrew the request.",
      callerSessionId: caller.sessionId,
    );
    // The user's answer settled the To-do first; it goes on as answered.
    if (withdrawn == 0) throw const SecretRunRefusedException(reason: SecretRunRefusal.notWaitingRun);
    Log.i("Session ${caller.sessionId} withdrew secret run $runId");
  }

  /// The secret [secretId] expired: its waiting runs are withdrawn and their
  /// sessions told.
  Future<void> secretExpired({required String secretId}) async {
    await _withdrawWaiting(
      runIds: _waitingRunIds(secretId: secretId, agentId: null),
      reason: "The secret expired.",
      sessionReason: "the secret expired before the user answered. Ask the user for it again if you still need it.",
      callerSessionId: null,
    );
  }

  /// The secrets usable on this start as Settings › Secrets lists them,
  /// newest first, without their values.
  Future<SesoriSecretList> list() async {
    final users = <String, List<SesoriAgent>>{};
    for (final secret in _secrets.all()) {
      await _secrets.endOverTimes(id: secret.id);
      users[secret.id] = await _users(secret: secret);
    }
    return SesoriSecretList(secrets: _secrets.summaries(users: users));
  }

  /// Fires after a kept secret came, went, changed or ran, so an open
  /// Settings › Secrets reads its list again.
  Stream<void> get secretChanges => Rx.merge([_secrets.changes, _secrets.expired]);

  /// The secrets the calling session may see, with those that can't be used
  /// on this start apart: an agent those it received, Sesori those of every agent of its profile.
  Future<({List<SesoriSecretSummary> usable, List<LockedSecret> locked})> listFor({
    required SesoriToolCaller caller,
  }) async {
    final asker = await _asker(caller: caller);
    final visible = {
      for (final secret in _secrets.all())
        if (await _isVisible(receiverSessionIds: secret.receiverSessionIds, asker: asker)) secret.id,
    };
    return (
      usable: [
        for (final secret in (await list()).secrets)
          if (visible.contains(secret.id)) secret,
      ],
      locked: [
        for (final secret in _secrets.locked())
          if (await _isVisible(receiverSessionIds: secret.receiverSessionIds, asker: asker)) secret,
      ],
    );
  }

  /// Changes the name or note of the secret [secretId] for the calling
  /// session, which must be allowed to see it; a null [title] or [note]
  /// keeps it, a note of null takes it away. A name another secret has is
  /// refused: the user approves runs by it.
  Future<void> updateFor({
    required SesoriToolCaller caller,
    required String secretId,
    required String? title,
    required ({String? text})? note,
  }) async {
    final asker = await _asker(caller: caller);
    final secret = _secrets.find(id: secretId);
    if (secret == null || !await _isVisible(receiverSessionIds: secret.receiverSessionIds, asker: asker)) {
      _receivedSecret(caller: caller, secretId: secretId);
      throw const SecretRunRefusedException(reason: SecretRunRefusal.unknownSecret);
    }
    _checkLabel(
      problem: title == null
          ? secretLabelProblem(name: null, note: note?.text, maxNoteLength: maxAgentSecretNoteLength)
          : await _secrets.labelProblem(id: secretId, title: title, note: note?.text, sessionId: caller.sessionId),
    );
    await update(secretId: secretId, title: title, note: note);
  }

  /// Names the secret [secretId] [title] and sets its [note]. A null [title]
  /// or [note] keeps it, unchecked; a note of null takes it away. Nothing
  /// happens when it is already gone. Throws [SecretLabelRefusedException].
  Future<void> update({
    required String secretId,
    required String? title,
    required ({String? text})? note,
  }) async {
    final secret = _secrets.find(id: secretId);
    if (secret == null) return;
    _checkLabel(
      problem: secretLabelProblem(name: title, note: note?.text, maxNoteLength: UpdateSecretRequest.maxNoteLength),
    );
    await _secrets.setLabel(
      id: secretId,
      title: title ?? secret.title,
      note: note == null ? secret.note : note.text,
    );
    Log.i("Changed the name or note of secret $secretId");
  }

  Future<SesoriAgent> _asker({required SesoriToolCaller caller}) async =>
      await _agents.agentForSession(sessionId: caller.sessionId) ??
      (throw const SecretRunRefusedException(reason: SecretRunRefusal.notSesori));

  Future<bool> _isVisible({required Set<String> receiverSessionIds, required SesoriAgent asker}) async {
    if (receiverSessionIds.contains(asker.sessionId)) return true;
    if (asker.role != SesoriAgentRole.orchestrator) return false;
    for (final sessionId in receiverSessionIds) {
      final receiver = await _agents.agentForSession(sessionId: sessionId);
      if (receiver?.profileId == asker.profileId) return true;
    }
    return false;
  }

  static void _checkLabel({required SecretLabelProblem? problem}) {
    if (problem != null) throw SecretLabelRefusedException(problem: problem);
  }

  /// The user removed the secret [secretId]: it is deleted, and its runs
  /// still waiting for approval are withdrawn and their sessions told.
  /// Nothing happens when it is already gone.
  Future<void> remove({required String secretId}) async {
    if (_secrets.find(id: secretId) == null) return;
    await _secrets.delete(id: secretId);
    await _notices.removeOfSecret(secretId: secretId);
    Log.i("The user removed secret $secretId");
    await _withdrawWaiting(
      runIds: _waitingRunIds(secretId: secretId, agentId: null),
      reason: "The user removed the secret.",
      sessionReason: "the user removed the secret before answering. Ask the user for it again if you still need it.",
      callerSessionId: null,
    );
  }

  /// Sets whether runs with the secret [secretId] skip approval; when they do,
  /// those waiting go ahead, and when not, a time they were allowed for ends
  /// too. Nothing happens when it is already gone.
  Future<void> setAlwaysAllowed({required String secretId, required bool alwaysAllowed}) async {
    if (_secrets.find(id: secretId) == null) return;
    await _secrets.setAlwaysAllowed(id: secretId, alwaysAllowed: alwaysAllowed);
    Log.i("The user ${alwaysAllowed ? "always allows" : "no longer always allows"} secret $secretId");
    if (alwaysAllowed) unawaited(_coverWaiting(secretId: secretId, agentId: null));
  }

  /// Lets every agent that may use the secret [secretId] do so without asking
  /// for [duration] from now; their waiting runs go ahead. Nothing happens when it is already gone.
  Future<void> allowForTime({required String secretId, required Duration duration}) async {
    final secret = _secrets.find(id: secretId);
    if (secret == null) return;
    final users = await _users(secret: secret);
    await _secrets.allowForTime(
      id: secretId,
      agentIds: {for (final agent in users) agent.id},
      duration: duration,
      keepsAlways: false,
    );
    Log.i("The user allows secret $secretId for ${duration.inMinutes} minutes");
    unawaited(_coverWaiting(secretId: secretId, agentId: null));
  }

  /// Stops the commands still running, and waits until each ended. Their
  /// sessions hear it from the next bridge.
  Future<void> dispose() async {
    if (!_stop.isCompleted) _stop.complete();
    await Future.wait(_commandEnds.toList());
  }

  /// Puts [run], whose approval To-do [todo] was just filed, among the
  /// waiting runs, in the session [asker] is in now: a move while the To-do
  /// was filed went on without it. Withdraws the To-do and refuses once
  /// [asker] is gone.
  Future<void> _waitFor({required Todo todo, required _SessionRun run, required SesoriAgent asker}) async {
    final now = await _agents.agentById(agentId: asker.id);
    if (now == null) {
      await _inbox.withdrawApproval(todoId: todo.id, reason: "The agent that asked is gone.");
      throw const SecretRunRefusedException(reason: SecretRunRefusal.sessionGone);
    }
    run.sessionId = now.sessionId;
    _waiting[todo.id] = run;
  }

  /// The session the orchestrator or agent that filed the approval [todo]
  /// is in now, as a move may have taken it from the one the approval names;
  /// null once it is gone.
  Future<String?> _askerSessionNow({required Todo todo}) async {
    final asker = switch (todo.forAgentId) {
      final agentId? => await _agents.agentById(agentId: agentId),
      null => await _agents.orchestratorOf(profileId: todo.profileId),
    };
    return asker?.sessionId;
  }

  /// Refuses a [command] that is empty, too long, or could hide part of
  /// itself from the user who approves it.
  static void _checkCommand({required String command}) {
    if (command.trim().isEmpty) throw const SecretRunRefusedException(reason: SecretRunRefusal.emptyCommand);
    if (command.length > maxCommandLength) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.commandTooLong);
    }
    if (hasHiddenCharacters(text: command)) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.hiddenCharacters);
    }
  }

  /// Refuses a time an agent may not ask for, one without a [reason], and a
  /// [reason] the user could not read as one short line.
  static void _checkTimeAsk({required int? allowForMinutes, required String? reason}) {
    if (allowForMinutes != null && (allowForMinutes < minAskedMinutes || allowForMinutes > maxAskedMinutes)) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.invalidTime);
    }
    if (reason == null) {
      if (allowForMinutes == null) return;
      throw const SecretRunRefusedException(reason: SecretRunRefusal.missingReason);
    }
    if (reason.length > maxReasonLength || reason.contains(RegExp("[\t\n]")) || hasHiddenCharacters(text: reason)) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.invalidReason);
    }
  }

  StoredSecret _receivedSecret({required SesoriToolCaller caller, required String secretId}) {
    if (_secrets.find(id: secretId) case final secret? when secret.receiverSessionIds.contains(caller.sessionId)) {
      return secret;
    }
    if (_secrets.findLocked(id: secretId) case final locked?
        when locked.receiverSessionIds.contains(caller.sessionId)) {
      throw SecretStoreLockedException(secretTitle: locked.title);
    }
    throw const SecretRunRefusedException(reason: SecretRunRefusal.unknownSecret);
  }

  /// Saves one field of the secret [secretId]'s run state with [write]. A
  /// failed write is logged, as the run goes on without it.
  Future<void> _save({required String secretId, required Future<void> Function() write}) async {
    try {
      await write();
    } on Object catch (error, stackTrace) {
      Log.w("Saving the state of secret $secretId failed: ${error.runtimeType}", null, stackTrace);
    }
  }

  /// The ids of the runs of [secretId] still waiting for the user: those of
  /// the agent [agentId], or everyone's when null.
  List<String> _waitingRunIds({required String secretId, required String? agentId}) => [
    for (final MapEntry(:key, :value) in _waiting.entries)
      if (value
          case _CommandRun(secretId: final runSecretId, agentId: final runAgentId) ||
              _DutyRun(secretId: final runSecretId, agentId: final runAgentId)
          when runSecretId == secretId && (agentId == null || runAgentId == agentId))
        key,
  ];

  /// Withdraws the waiting runs [runIds] and tells their sessions, except
  /// [callerSessionId], which learns it from its tool result. Returns how
  /// many it withdrew. A run leaves [_waiting] only once its To-do's guarded
  /// withdrawal wrote: one the user's answer settled first stays for
  /// [approvalAnswered], and a failed write throws with the run still
  /// waiting.
  Future<int> _withdrawWaiting({
    required List<String> runIds,
    required String reason,
    required String sessionReason,
    required String? callerSessionId,
  }) async {
    var withdrawn = 0;
    for (final id in runIds) {
      if (!await _inbox.withdrawApproval(todoId: id, reason: reason)) continue;
      withdrawn++;
      final run = _waiting.remove(id);
      if (run is _DutyRun) run.decision.complete(DutySecretDecision.withdrawn);
      if (run is _CommandRun && run.sessionId != callerSessionId) {
        _notify(
          sessionId: run.sessionId,
          notice: _builder.cancelled(
            secretTitle: run.secretTitle,
            command: run.command,
            reason: sessionReason,
          ),
          secretId: null,
        );
      }
    }
    return withdrawn;
  }

  /// The agents that may use [secret], Sesori's orchestrators last, so the
  /// one that asked for it comes first.
  Future<List<SesoriAgent>> _users({required StoredSecret secret}) async {
    final users = [
      for (final sessionId in secret.receiverSessionIds) ?await _agents.agentForSession(sessionId: sessionId),
    ];
    return [
      ...users.where((agent) => agent.role != SesoriAgentRole.orchestrator),
      ...users.where((agent) => agent.role == SesoriAgentRole.orchestrator),
    ];
  }

  /// Runs [run] in the background. Never throws, so a failure can't end the
  /// bridge.
  Future<void> _start({required _CommandRun run, required bool approved}) async {
    _running.add(run);
    try {
      await _holdLost(
        run: run,
        notice: _builder.lostInCrash(secretTitle: run.secretTitle, command: run.command),
      );
      await _run(run: run, approved: approved);
    } on Object catch (error, stackTrace) {
      // Only the error's type: its text could hold the secret or the output.
      Log.e(
        "A command with secret ${run.secretId} for session ${run.sessionId} failed: ${error.runtimeType}",
        null,
        stackTrace,
      );
      await _tellEnd(
        run: run,
        notice: _builder.couldNotStart(
          secretTitle: run.secretTitle,
          command: run.command,
          error: "the bridge hit an unexpected error",
        ),
        secretId: run.secretId,
      );
    } finally {
      await _dropHeld(run: run);
      _running.remove(run);
    }
  }

  /// Stores [notice], what [run]'s session hears should the bridge end before
  /// the run does. After a crash nobody knows whether its command still runs;
  /// [_runCommand] changes it once a shutdown surely ended the command.
  Future<void> _holdLost({required _SessionRun run, required SessionNotice notice}) async =>
      run.heldNotice = await _notices.hold(sessionId: run.sessionId, kind: KeptNoticeKind.secretRun, notice: notice);

  /// Forgets what [_holdLost] stored, once [run] ended. A stopping bridge
  /// killed it instead, so then the next one tells its session.
  Future<void> _dropHeld({required _SessionRun run}) async {
    if (_stop.isCompleted) return;
    if (run.heldNotice case final key?) await _notices.dropHeld(key: key);
  }

  /// Tells [run]'s session how it ended, in place of what [_holdLost]
  /// stored. [secretId] is as for [_notify].
  Future<void> _tellEnd({required _SessionRun run, required SessionNotice notice, required String? secretId}) =>
      _notices.deliverResult(
        sessionId: run.sessionId,
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.secretRun,
        notice: notice,
        secretId: secretId,
        held: run.heldNotice,
      );

  /// Runs [run]'s command. Null when the bridge is stopping: the command has
  /// ended, and the next bridge tells [stopped].
  Future<SecretCommandResult?> _runCommand({
    required _SessionRun run,
    required Map<String, String> environment,
    required SessionNotice stopped,
  }) async {
    final ended = Completer<void>();
    _commandEnds.add(ended.future);
    try {
      final result = await _commands.run(
        command: run.command,
        workingDirectory: run.folder,
        environment: environment,
        timeout: timeout,
        captureLimit: outputLimit,
        stop: _stop.future,
      );
      if (!_stop.isCompleted) return result;
      if (run.heldNotice case final key?) await _notices.changeHeld(key: key, notice: stopped);
      return null;
    } finally {
      _commandEnds.remove(ended.future);
      ended.complete();
    }
  }

  Future<void> _run({required _CommandRun run, required bool approved}) async {
    await _save(
      secretId: run.secretId,
      write: () => _secrets.markUsed(id: run.secretId, at: clock.now()),
    );
    final secret = await secretToStartWith(agentId: run.agentId, secretId: run.secretId, approved: approved);
    if (secret == null) return await _tellNotStarted(run: run);
    final result = await _runCommand(
      run: run,
      environment: secret.value.environment,
      stopped: _builder.stoppedByRestart(secretTitle: run.secretTitle, command: run.command),
    );
    Log.i("A command with secret ${run.secretId} for session ${run.sessionId} ended");
    if (result == null) return;
    await _tellEnd(
      run: run,
      notice: switch (result) {
        SecretCommandRan() => _builder.ran(
          secretTitle: run.secretTitle,
          command: run.command,
          result: result,
          stdout: _masked(output: result.stdout, killed: result is! SecretCommandExited, value: secret.value),
          stderr: _masked(output: result.stderr, killed: result is! SecretCommandExited, value: secret.value),
        ),
        SecretCommandCouldNotStart(:final error) => _builder.couldNotStart(
          secretTitle: run.secretTitle,
          command: run.command,
          error: _masker.mask(text: error, value: secret.value),
        ),
      },
      secretId: run.secretId,
    );
  }

  /// Tells [run]'s session why its command did not start; a retired agent
  /// hears nothing.
  Future<void> _tellNotStarted({required _CommandRun run}) async {
    if (await _askerIsGone(run: run)) return;
    await _tellEnd(
      run: run,
      notice: _builder.cancelled(
        secretTitle: run.secretTitle,
        command: run.command,
        reason: _secrets.find(id: run.secretId) == null
            ? "the secret is gone. Ask the user for it again if you still need it."
            : "the user no longer allows the secret without asking. Call run_with_secret again if you still need it.",
      ),
      secretId: null,
    );
  }

  /// Runs [run] in the background and saves its output. Never throws, so a
  /// failure can't end the bridge.
  Future<void> _startSave({required _SaveRun run}) async {
    _running.add(run);
    try {
      await _holdLost(
        run: run,
        notice: _builder.saveLostInCrash(secretTitle: run.secretTitle, command: run.command),
      );
      await _runSave(run: run);
    } on Object catch (error, stackTrace) {
      // Only the error's type: its text could hold the output.
      Log.e(
        "Saving a command's output as a secret for session ${run.sessionId} failed: ${error.runtimeType}",
        null,
        stackTrace,
      );
      await _tellEnd(
        run: run,
        notice: _builder.notSaved(
          secretTitle: run.secretTitle,
          command: run.command,
          reason: "the bridge hit an unexpected error.",
        ),
        secretId: null,
      );
    } finally {
      await _dropHeld(run: run);
      _running.remove(run);
    }
  }

  /// Runs [run]'s command with nothing added to its environment and keeps
  /// its stdout, trimmed, as a new key secret. The output stays in memory:
  /// only the secret's id, title and length reach the session.
  Future<void> _runSave({required _SaveRun run}) async {
    if (await _askerIsGone(run: run)) return;
    final result = await _runCommand(
      run: run,
      environment: const {},
      stopped: _builder.saveStoppedByRestart(secretTitle: run.secretTitle, command: run.command),
    );
    Log.i("A save_secret_from_command run for session ${run.sessionId} ended");
    if (result == null) return;
    Future<void> refuse({required String reason}) => _tellEnd(
      run: run,
      notice: _builder.notSaved(secretTitle: run.secretTitle, command: run.command, reason: reason),
      secretId: null,
    );
    final String value;
    switch (result) {
      case SecretCommandExited(exitCode: 0, stdout: CapturedOutput(cut: true)):
        return await refuse(reason: "it printed more than $maxSavedSecretBytes bytes.");
      // Only text: changed bytes or a NUL would not come back as printed in an environment variable.
      case SecretCommandExited(exitCode: 0, :final stdout) when stdout.malformed || stdout.text.contains("\u0000"):
        return await refuse(reason: "its output is not text: it is not valid UTF-8 or holds a NUL character.");
      case SecretCommandExited(exitCode: 0, :final stdout):
        value = stdout.text.trim();
      case SecretCommandExited(:final exitCode, :final stdout, :final stderr):
        return await refuse(
          reason: _builder.exitedReason(
            exitCode: exitCode,
            stderr: _maskedError(stderr: stderr, stdout: stdout),
          ),
        );
      case SecretCommandTimedOut():
        return await refuse(reason: "it ran longer than $timeoutMinutes minutes and was stopped.");
      case SecretCommandStopped():
        return await refuse(reason: "it was stopped by a bridge shutdown.");
      case SecretCommandInterruptedBySleep():
        return await refuse(reason: "it was stopped because the computer slept while it ran.");
      case SecretCommandCouldNotStart(:final error):
        return await refuse(reason: "it could not start: $error");
    }
    if (value.isEmpty) return await refuse(reason: "it printed nothing but whitespace on stdout.");
    final bytes = utf8.encode(value).length;
    if (bytes > maxSavedSecretBytes) return await refuse(reason: "it printed more than $maxSavedSecretBytes bytes.");
    final StoredSecret? secret;
    try {
      // The receiver is read and the secret written in one transaction, so a
      // move commits wholly before, and gives it the new session, or wholly
      // after, and moves it with the rest.
      secret = await _agents.transaction(
        action: () async => switch (await _agents.agentById(agentId: run.agentId)) {
          null => null,
          final asker => await _secrets.keep(
            value: SecretKeyValue(key: value),
            title: run.secretTitle,
            note: run.secretNote,
            retention: run.retention,
            receiverSessionIds: {asker.sessionId},
          ),
        },
      );
    } on SecretNotKeptException catch (error) {
      return await refuse(
        reason: switch (error) {
          SecretStoreRefusedException(:final reason) => "this computer's secret store did not keep it: $reason.",
          SecretTooLongException(:final maxBytes) =>
            "it is longer than this computer's secret store keeps ($maxBytes bytes).",
        },
      );
    }
    if (secret == null) return await refuse(reason: "the agent that asked for it is gone.");
    // Read once the transaction ended: a move it waited on has committed.
    run.sessionId = (await _agents.agentById(agentId: run.agentId))?.sessionId ?? run.sessionId;
    Log.i("Session ${run.sessionId} saved secret ${secret.id} from a command's output");
    await _tellEnd(
      run: run,
      notice: _builder.saved(
        secretTitle: run.secretTitle,
        command: run.command,
        secretId: secret.id,
        bytes: bytes,
        retention: run.retention,
      ),
      secretId: secret.id,
    );
  }

  /// The start of a failed save's [stderr], with [stdout], the value it
  /// would have saved, masked in it in case it leaked there.
  static String _maskedError({required CapturedOutput stderr, required CapturedOutput stdout}) {
    final cut = stderr.cut || stderr.text.length > saveErrorLimit;
    final text = stderr.text.length > saveErrorLimit ? stderr.text.substring(0, saveErrorLimit) : stderr.text;
    final leaked = stdout.text.trim();
    if (leaked.isEmpty) return text;
    final value = SecretKeyValue(key: leaked);
    return cut ? _masker.maskCut(text: text, value: value) : _masker.mask(text: text, value: value);
  }

  /// [output] masked; one cut short, or from a killed command that may have
  /// stopped mid-secret, first loses the tail a secret could start in.
  static String _masked({required CapturedOutput output, required bool killed, required SecretValue value}) =>
      output.cut || killed
      ? _masker.maskCut(text: output.text, value: value)
      : _masker.mask(text: output.text, value: value);

  /// [secretId] names the secret whose removal also takes [notice] while it
  /// still waits.
  void _notify({required String sessionId, required SessionNotice notice, required String? secretId}) {
    unawaited(
      _notices.deliver(
        sessionId: sessionId,
        timing: SessionNoticeTiming.derived,
        kind: KeptNoticeKind.secretRun,
        notice: notice,
        secretId: secretId,
      ),
    );
  }
}

/// A run waiting for the user's approval: a run_with_secret command, a
/// save_secret_from_command command, or a script duty's run.
sealed class const _Run();

/// A run a session asked for, in its [folder].
sealed class _SessionRun({
  /// The orchestrator or agent that asked. A saved secret goes to its session
  /// as it is when the secret is kept.
  required final String agentId,
  required String sessionId,
  required final String command,
  required final String folder,
}) extends _Run {
  /// The session that hears how it ends; a harness move re-points it.
  String sessionId = sessionId;

  /// The stored notice that this run was cut short by a restart, while it runs.
  String? heldNotice;
}

final class _CommandRun({
  required final String secretId,
  required final String secretTitle,
  required super.agentId,
  required super.sessionId,
  required super.command,
  required super.folder,
}) extends _SessionRun;

/// A save_secret_from_command run, whose output becomes the secret
/// [secretTitle], kept for [retention].
final class _SaveRun({
  required final String secretTitle,
  required final String? secretNote,
  required final PageSecretRetention retention,
  required super.agentId,
  required super.sessionId,
  required super.command,
  required super.folder,
}) extends _SessionRun;

/// A script duty's run with [secretId], whose owner [agentId] learns the answer
/// from [decision].
final class const _DutyRun({
  required final String agentId,
  required final String secretId,
  required final Completer<DutySecretDecision> decision,
}) extends _Run;
