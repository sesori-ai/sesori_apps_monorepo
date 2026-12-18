import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/models/secret_command_result.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/stored_secret.dart";
import "../repositories/models/todo.dart";
import "../repositories/secret_command_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "inbox_service.dart";
import "secret_output_masker.dart";
import "secret_run_text_builder.dart";
import "secret_service.dart";
import "session_notice_service.dart";

/// Why a run_with_secret, forget_secret or withdraw_secret_run call was
/// refused.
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
}

class const SecretRunRefusedException({required final SecretRunRefusal reason}) implements Exception;

/// The persistent secret titled [secretTitle] is kept, but this computer's
/// secret store did not open on this start, as when the keychain is locked.
/// It is never reported as missing: the user must not enter it twice.
class const SecretStoreLockedException({required final String secretTitle}) implements Exception;

/// How a run_with_secret call went on.
sealed class const SecretRunStart();

/// The secret is always allowed, so the command runs now.
final class const SecretRunStarted() extends SecretRunStart;

/// The user was asked to approve the run [runId], its approval To-do's id,
/// which withdraw_secret_run takes while it waits.
final class const SecretRunWaiting({required final String runId}) extends SecretRunStart;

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
  required final SessionNoticeService _notices,
}) {
  static const int timeoutMinutes = 2;
  static const Duration timeout = Duration(minutes: timeoutMinutes);

  /// The most characters of each output stream a notice shows.
  static const int outputLimit = 64 * 1024;
  static const int maxCommandLength = 4000;

  /// The approval's push text. The push passes the auth server unencrypted,
  /// so it never names the secret; the To-do itself does.
  static const String approvalPushTitle = "An agent wants to run a command with a secret";

  static const SecretOutputMasker _masker = SecretOutputMasker();
  static const SecretRunTextBuilder _builder = SecretRunTextBuilder();

  /// The runs waiting for the user, by their approval To-do's id. Held only
  /// in memory, like the secrets: [start] withdraws what a restart left.
  final Map<String, _Run> _waiting = <String, _Run>{};

  /// Characters a command may not hold: controls but tab and newline, bidi
  /// controls and zero-width characters.
  static final RegExp _hiddenCharacters = RegExp(
    "[\u0000-\u0008\u000B-\u001F\u007F-\u009F\u200B-\u200F\u202A-\u202E\u2060-\u2064\u2066-\u2069\uFEFF]",
  );
  final Completer<void> _stop = Completer<void>();

  /// Withdraws the secret run approval To-dos an earlier bridge left open:
  /// their runs went with it, and so did their secrets unless persistent.
  /// Never throws.
  Future<void> start() async {
    try {
      for (final todo in await _inbox.openApprovals()) {
        if (todo.kind case TodoApproval(
          approval: SesoriApprovalSecretRun(:final sessionId, :final secretTitle, :final command, :final retention),
        )) {
          final kept = retention == PageSecretRetention.persistent;
          await _inbox.withdrawApproval(
            todoId: todo.id,
            reason: kept ? "The bridge restarted." : "The bridge restarted, so the secret is gone.",
          );
          _notify(
            sessionId: sessionId,
            notice: _builder.cancelled(
              secretTitle: secretTitle,
              command: command,
              reason: kept
                  ? "the bridge restarted before the user answered. Call run_with_secret again if you still need it."
                  : "the bridge restarted before the user answered, so the secret is gone. Ask the user for it again.",
            ),
          );
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Withdrawing the approvals a restart left failed", error, stackTrace);
    }
  }

  /// Runs [command] with the secret [secretId] in the calling session's
  /// folder: now when the user always allows the secret, otherwise once
  /// they approve it.
  Future<SecretRunStart> run({
    required SesoriToolCaller caller,
    required String secretId,
    required String command,
  }) async {
    final asker =
        await _agents.agentForSession(sessionId: caller.sessionId) ??
        (throw const SecretRunRefusedException(reason: SecretRunRefusal.notSesori));
    final secret = _receivedSecret(caller: caller, secretId: secretId);
    if (command.trim().isEmpty) throw const SecretRunRefusedException(reason: SecretRunRefusal.emptyCommand);
    if (command.length > maxCommandLength) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.commandTooLong);
    }
    if (_hiddenCharacters.hasMatch(command)) {
      throw const SecretRunRefusedException(reason: SecretRunRefusal.hiddenCharacters);
    }
    final session =
        await _sessions.getStoredSession(sessionId: caller.sessionId) ??
        (throw const SecretRunRefusedException(reason: SecretRunRefusal.sessionGone));
    final run = _Run(
      secretId: secretId,
      secretTitle: secret.title,
      sessionId: caller.sessionId,
      command: command,
      folder: session.worktreePath ?? session.directory,
    );
    if (secret.alwaysAllowed) {
      Log.i("Running an always-allowed command with secret $secretId for session ${caller.sessionId}");
      unawaited(_start(run: run));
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
      ),
    );
    _waiting[todo.id] = run;
    await _inbox.announceApproval(todo: todo, pushTitle: approvalPushTitle);
    return SecretRunWaiting(runId: todo.id);
  }

  /// The user's [decision] on the secret run approval To-do [todoId]: its
  /// command runs, or its session hears the denial.
  void approvalAnswered({required String todoId, required SesoriApprovalDecision decision}) {
    final run = _waiting.remove(todoId);
    if (run == null) return;
    switch (decision) {
      // The inbox never accepts an unknown decision.
      case SesoriApprovalDecision.unknown:
        return;
      case SesoriApprovalDecision.deny:
        _notify(
          sessionId: run.sessionId,
          notice: _builder.denied(secretTitle: run.secretTitle, command: run.command),
        );
        return;
      case SesoriApprovalDecision.alwaysAllow:
        unawaited(_alwaysAllowAndStart(run: run));
      case SesoriApprovalDecision.approve:
        unawaited(_start(run: run));
    }
  }

  /// Saves that the user always allows [run]'s secret, then runs it, so the
  /// next run, which may come as soon as this one ends, needs no approval.
  /// Never throws.
  Future<void> _alwaysAllowAndStart({required _Run run}) async {
    await _save(
      secretId: run.secretId,
      write: () => _secrets.setAlwaysAllowed(id: run.secretId, alwaysAllowed: true),
    );
    Log.i("The user always allows secret ${run.secretId}");
    await _start(run: run);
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
    Log.i("Session ${caller.sessionId} forgot secret $secretId");
    return await _withdrawWaiting(
      runIds: _waitingRunIds(secretId: secretId),
      reason: "The agent forgot the secret.",
      sessionReason:
          "another session forgot the secret before the user answered. Ask the user for it again if you "
          "still need it.",
      callerSessionId: caller.sessionId,
    );
  }

  /// Withdraws the run [runId] the calling session asked for while it still
  /// waits for the user's approval, so its To-do leaves the inbox. The
  /// caller learns it from its tool result.
  Future<void> withdraw({required SesoriToolCaller caller, required String runId}) async {
    if (_waiting[runId]?.sessionId != caller.sessionId) {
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
      runIds: _waitingRunIds(secretId: secretId),
      reason: "The secret expired.",
      sessionReason: "the secret expired before the user answered. Ask the user for it again if you still need it.",
      callerSessionId: null,
    );
  }

  /// The secrets usable on this start as Settings › Secrets lists them,
  /// newest first, without their values.
  Future<SesoriSecretList> list() async => SesoriSecretList(
    secrets: _secrets.summaries(
      askedBy: {for (final secret in _secrets.all()) secret.id: await _askedBy(secret: secret)},
    ),
  );

  /// The user removed the secret [secretId]: it is deleted, and its runs
  /// still waiting for approval are withdrawn and their sessions told.
  /// Nothing happens when it is already gone.
  Future<void> remove({required String secretId}) async {
    if (_secrets.find(id: secretId) == null) return;
    await _secrets.delete(id: secretId);
    Log.i("The user removed secret $secretId");
    await _withdrawWaiting(
      runIds: _waitingRunIds(secretId: secretId),
      reason: "The user removed the secret.",
      sessionReason: "the user removed the secret before answering. Ask the user for it again if you still need it.",
      callerSessionId: null,
    );
  }

  /// Sets whether runs with the secret [secretId] skip approval. Nothing
  /// happens when it is already gone.
  Future<void> setAlwaysAllowed({required String secretId, required bool alwaysAllowed}) async {
    if (_secrets.find(id: secretId) == null) return;
    await _secrets.setAlwaysAllowed(id: secretId, alwaysAllowed: alwaysAllowed);
    Log.i("The user ${alwaysAllowed ? "always allows" : "no longer always allows"} secret $secretId");
  }

  /// Stops the runs still going.
  void dispose() {
    if (!_stop.isCompleted) _stop.complete();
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

  /// The ids of the runs of [secretId] still waiting for the user.
  List<String> _waitingRunIds({required String secretId}) => [
    for (final MapEntry(:key, :value) in _waiting.entries)
      if (value.secretId == secretId) key,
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
      if (run != null && run.sessionId != callerSessionId) {
        _notify(
          sessionId: run.sessionId,
          notice: _builder.cancelled(
            secretTitle: run.secretTitle,
            command: run.command,
            reason: sessionReason,
          ),
        );
      }
    }
    return withdrawn;
  }

  /// The name of the agent that asked for [secret]: the agent among its
  /// receivers, else Sesori's orchestrator; null when none is left.
  Future<String?> _askedBy({required StoredSecret secret}) async {
    final receivers = [
      for (final sessionId in secret.receiverSessionIds) ?await _agents.agentForSession(sessionId: sessionId),
    ];
    final asker =
        receivers.where((agent) => agent.role != SesoriAgentRole.orchestrator).firstOrNull ?? receivers.firstOrNull;
    return asker?.name;
  }

  /// Runs [run] in the background. Never throws, so a failure can't end the
  /// bridge.
  Future<void> _start({required _Run run}) async {
    try {
      await _run(run: run);
    } on Object catch (error, stackTrace) {
      // Only the error's type: its text could hold the secret or the output.
      Log.e(
        "A command with secret ${run.secretId} for session ${run.sessionId} failed: ${error.runtimeType}",
        null,
        stackTrace,
      );
      _notify(
        sessionId: run.sessionId,
        notice: _builder.couldNotStart(
          secretTitle: run.secretTitle,
          command: run.command,
          error: "the bridge hit an unexpected error",
        ),
      );
    }
  }

  Future<void> _run({required _Run run}) async {
    final secret = _secrets.find(id: run.secretId);
    if (secret == null) {
      _notify(
        sessionId: run.sessionId,
        notice: _builder.cancelled(
          secretTitle: run.secretTitle,
          command: run.command,
          reason: "the secret is gone. Ask the user for it again if you still need it.",
        ),
      );
      return;
    }
    await _save(
      secretId: run.secretId,
      write: () => _secrets.markUsed(id: run.secretId, at: clock.now()),
    );
    final result = await _commands.run(
      command: run.command,
      workingDirectory: run.folder,
      environment: switch (secret.value) {
        SecretKeyValue(:final key) => {"SESORI_SECRET": key},
        SecretLoginValue(:final username, :final password) => {
          "SESORI_USERNAME": username,
          "SESORI_PASSWORD": password,
        },
      },
      timeout: timeout,
      captureLimit: outputLimit,
      stop: _stop.future,
    );
    Log.i("A command with secret ${run.secretId} for session ${run.sessionId} ended");
    if (_stop.isCompleted) return;
    _notify(
      sessionId: run.sessionId,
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
    );
  }

  /// [output] masked; one cut short, or from a killed command that may have
  /// stopped mid-secret, first loses the tail a secret could start in.
  static String _masked({required CapturedOutput output, required bool killed, required SecretValue value}) =>
      output.cut || killed
      ? _masker.maskCut(text: output.text, value: value)
      : _masker.mask(text: output.text, value: value);

  void _notify({required String sessionId, required SessionNotice notice}) {
    unawaited(
      _notices.deliver(
        sessionId: sessionId,
        timing: SessionNoticeTiming.derived,
        build: () => notice,
        onSent: null,
      ),
    );
  }
}

final class const _Run({
  required final String secretId,
  required final String secretTitle,
  required final String sessionId,
  required final String command,
  required final String folder,
});
