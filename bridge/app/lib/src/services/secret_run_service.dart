import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart";
import "package:sesori_tool_interface/sesori_tool_interface.dart" show SesoriToolCaller;

import "../repositories/ephemeral_secret_repository.dart";
import "../repositories/models/secret_command_result.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/models/stored_secret.dart";
import "../repositories/models/todo.dart";
import "../repositories/secret_command_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "inbox_service.dart";
import "scheduled_task_change_description_builder.dart";
import "secret_output_masker.dart";
import "secret_run_notice_builder.dart";
import "session_notice_service.dart";

/// Why a run_with_secret or forget_secret call was refused.
enum SecretRunRefusal() {
  /// Only Sesori's orchestrators and agents use secrets.
  notSesori,

  /// No secret of that id was given to the calling session.
  unknownSecret,
  emptyCommand,
  commandTooLong,

  /// The calling session is no longer stored.
  sessionGone,
}

class const SecretRunRefusedException({required final SecretRunRefusal reason}) implements Exception;

/// How a run_with_secret call went on.
enum SecretRunStart() {
  /// The secret is always allowed, so the command runs now.
  started,

  /// The user was asked to approve the run.
  waiting,
}

/// Runs commands with a secret for the sessions that received it, once the
/// user approves each run or always allows the secret. Each run's result,
/// with every form of the secret masked, or the user's denial goes to the
/// asking session as a notice. The secret reaches only the command's
/// environment: never a log, the database, a To-do or a notice.
class SecretRunService({
  required final EphemeralSecretRepository _secrets,
  required final SecretCommandRepository _commands,
  required final InboxService _inbox,
  required final SesoriAgentRepository _agents,
  required final SessionRepository _sessions,
  required final SessionNoticeService _notices,
}) {
  static const Duration timeout = Duration(minutes: 2);

  /// The most characters of each output stream a notice shows.
  static const int outputLimit = 64 * 1024;
  static const int maxCommandLength = 4000;

  static const SecretOutputMasker _masker = SecretOutputMasker();
  static const SecretRunNoticeBuilder _builder = SecretRunNoticeBuilder();

  /// The runs waiting for the user, by their approval To-do's id. Held only
  /// in memory, like the secrets: [start] withdraws what a restart left.
  final Map<String, _Run> _waiting = <String, _Run>{};
  final Completer<void> _stop = Completer<void>();

  /// Withdraws the approval To-dos an earlier bridge left open: their
  /// secrets went with it.
  Future<void> start() async {
    for (final todo in await _inbox.openApprovals()) {
      await _inbox.withdrawApproval(todoId: todo.id, reason: "The bridge restarted, so the secret is gone.");
      if (todo.kind case TodoApproval(
        approval: SesoriApprovalSecretRun(:final sessionId, :final secretTitle, :final command),
      )) {
        _notify(
          sessionId: sessionId,
          notice: _builder.cancelled(
            secretTitle: secretTitle,
            command: command,
            reason: "the bridge restarted before the user answered, so the secret is gone. Ask the user for it again.",
          ),
        );
      }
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
      return SecretRunStart.started;
    }
    final todo = await _inbox.fileApproval(
      asker: asker,
      title: "Run a command with “${secret.title}”",
      details: _details(run: run),
      approval: SesoriInboxApproval.secretRun(
        command: command,
        folder: run.folder,
        secretId: secretId,
        secretTitle: secret.title,
        form: secret.value.form,
        retention: PageSecretRetention.ephemeral,
        sessionId: caller.sessionId,
        sessionTitle: await _sessions.getSessionTitle(sessionId: caller.sessionId),
      ),
    );
    _waiting[todo.id] = run;
    return SecretRunStart.waiting;
  }

  /// The user answered the approval To-do [todoId]. Null when there is no
  /// such approval.
  Future<TodoSettleResult?> answer({required String todoId, required SesoriApprovalDecision decision}) async {
    final approved = switch (decision) {
      SesoriApprovalDecision.approve || SesoriApprovalDecision.alwaysAllow => true,
      SesoriApprovalDecision.deny => false,
      SesoriApprovalDecision.unknown => throw ArgumentError.value(decision, "decision"),
    };
    final result = await _inbox.settleApproval(todoId: todoId, approved: approved);
    if (result is! TodoSettleAccepted) return result;
    final run = _waiting.remove(todoId);
    if (run == null) {
      Log.w("Approval To-do $todoId had no waiting run");
      return result;
    }
    if (!approved) {
      _notify(
        sessionId: run.sessionId,
        notice: _builder.denied(secretTitle: run.secretTitle, command: run.command),
      );
      return result;
    }
    if (decision == SesoriApprovalDecision.alwaysAllow) {
      if (_secrets.find(id: run.secretId) case final secret?) {
        _secrets.update(secret: secret.copyWith(alwaysAllowed: true, lastUsedAt: secret.lastUsedAt));
        Log.i("The user always allows secret ${run.secretId}");
      }
    }
    unawaited(_start(run: run));
    return result;
  }

  /// Forgets the secret [secretId], which the calling session received, and
  /// withdraws its runs still waiting for the user. Returns how many.
  Future<int> forget({required SesoriToolCaller caller, required String secretId}) async {
    _receivedSecret(caller: caller, secretId: secretId);
    _secrets.delete(id: secretId);
    Log.i("Session ${caller.sessionId} forgot secret $secretId");
    return await _withdrawWaiting(secretId: secretId, reason: "The agent forgot the secret.", tellSession: false);
  }

  /// The secret [secretId] expired: its waiting runs are withdrawn and their
  /// sessions told.
  Future<void> secretExpired({required String secretId}) async {
    await _withdrawWaiting(secretId: secretId, reason: "The secret expired.", tellSession: true);
  }

  /// Stops the runs still going.
  void dispose() {
    if (!_stop.isCompleted) _stop.complete();
  }

  StoredSecret _receivedSecret({required SesoriToolCaller caller, required String secretId}) {
    return switch (_secrets.find(id: secretId)) {
      final secret? when secret.receiverSessionIds.contains(caller.sessionId) => secret,
      _ => throw const SecretRunRefusedException(reason: SecretRunRefusal.unknownSecret),
    };
  }

  Future<int> _withdrawWaiting({required String secretId, required String reason, required bool tellSession}) async {
    final ids = [
      for (final MapEntry(:key, :value) in _waiting.entries)
        if (value.secretId == secretId) key,
    ];
    for (final id in ids) {
      final run = _waiting.remove(id);
      await _inbox.withdrawApproval(todoId: id, reason: reason);
      if (run != null && tellSession) {
        _notify(
          sessionId: run.sessionId,
          notice: _builder.cancelled(
            secretTitle: run.secretTitle,
            command: run.command,
            reason: "the secret expired before the user answered. Ask the user for it again if you still need it.",
          ),
        );
      }
    }
    return ids.length;
  }

  Future<void> _start({required _Run run}) async {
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
    _secrets.update(
      secret: secret.copyWith(alwaysAllowed: secret.alwaysAllowed, lastUsedAt: clock.now()),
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
    String masked({required CapturedOutput output}) => output.cut
        ? _masker.maskCut(text: output.text, value: secret.value)
        : _masker.mask(text: output.text, value: secret.value);
    _notify(
      sessionId: run.sessionId,
      notice: switch (result) {
        SecretCommandEnded(:final ending, :final stdout, :final stderr) => _builder.ran(
          secretTitle: run.secretTitle,
          command: run.command,
          ending: ending,
          stdout: masked(output: stdout),
          stderr: masked(output: stderr),
          cut: stdout.cut || stderr.cut,
        ),
        SecretCommandCouldNotStart(:final error) => _builder.couldNotStart(
          secretTitle: run.secretTitle,
          command: run.command,
          error: _masker.mask(text: error, value: secret.value),
        ),
      },
    );
  }

  String _details({required _Run run}) {
    final fence = ScheduledTaskChangeDescriptionBuilder.fence(text: run.command);
    return [
      "An agent asks to run this command with your secret “${run.secretTitle}”:",
      "$fence\n${run.command}\n$fence",
      "In ${run.folder}",
      "Approve or deny it in an updated Sesori app.",
    ].join("\n\n");
  }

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
