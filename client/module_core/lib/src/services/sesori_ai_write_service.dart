import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../logging/logging.dart";
import "../repositories/models/agent_account_switch.dart";
import "../repositories/models/agent_harness_switch.dart";
import "sesori_agents_service.dart";

/// Hands out the AI sheet's write queue for each agent, which writes through
/// [SesoriAgentsService]. The queue outlives the sheet and the agent's page:
/// a level pick closes the sheet at once, and a pick made after reopening
/// must still land after the one before.
@lazySingleton
class SesoriAiWriteService({required final SesoriAgentsService _agentsService}) {
  final Map<String, SesoriAiWrites> _byTarget = {};

  /// The queue for the agent [target].
  SesoriAiWrites of({required String target}) => _byTarget.putIfAbsent(
    target,
    () => SesoriAiWrites(
      setModel: ({required model}) async {
        switch (await _agentsService.setModel(agentId: target, model: model)) {
          case SuccessResponse():
            return true;
          case ErrorResponse(:final error):
            logw("Could not set the model of Sesori's agent $target", error);
            return false;
        }
      },
      setAccount: ({required accountId}) async =>
          switch (await _agentsService.setAccount(agentId: target, accountId: accountId)) {
            AgentAccountSwitched() => AgentAccountSwitchOutcome.done,
            AgentAccountSwitchNotDone(:final outcome) => outcome,
          },
      move: ({required pluginId, required model, required accountId}) =>
          _agentsService.setHarness(agentId: target, pluginId: pluginId, model: model, accountId: accountId),
    ),
  );
}

/// What an agent runs on now: its harness, its model and effort (null while
/// its session has none stored), and its added account (null on the
/// computer's own login).
typedef SesoriAiCurrent = ({String pluginId, AgentModel? model, String? accountId});

/// Moves an agent to a new conversation on the harness [pluginId], on [model]
/// (null for the harness's default) and the added account [accountId] (null
/// for the computer's own login).
typedef SesoriHarnessSwitch = Future<AgentHarnessSwitch> Function({
  required String pluginId,
  required AgentModel? model,
  required String? accountId,
});

/// What the AI sheet shows: what the computer runs on, with the picks still
/// waiting on its harness over it. [accountPending]: an account pick waits or
/// is being written. [moving]: a move to another harness waits or runs.
typedef SesoriAiShown = ({SesoriAiCurrent current, bool accountPending, bool moving});

/// A write the computer took, for the agent's page to show.
sealed class const SesoriAiWritten();

final class const SesoriAiModelSet({required final AgentModel model}) extends SesoriAiWritten;

final class const SesoriAiAccountSet({required final String pluginId, required final String? accountId})
    extends SesoriAiWritten;

/// The agent moved to [to], in its new session [agent].
final class const SesoriAiMoved({required final SesoriAgentSummary agent, required final SesoriAiCurrent to})
    extends SesoriAiWritten;

/// One write waiting in [SesoriAiWrites], made for the harness [pluginId].
sealed class _Op({required final String pluginId}) {
  /// Answers the caller without writing anything.
  void drop();

  /// Answers the caller that the write failed.
  void fail();
}

final class _ModelOp({
  required super.pluginId,
  required final AgentModel model,
  required final Completer<bool?> done,
}) extends _Op {
  @override
  void drop() => done.complete(null);

  @override
  void fail() => done.complete(false);
}

final class _AccountOp({
  required super.pluginId,
  required final String? accountId,
  required final Completer<AgentAccountSwitchOutcome?> done,
}) extends _Op {
  @override
  void drop() => done.complete(null);

  @override
  void fail() => done.complete(AgentAccountSwitchOutcome.failed);
}

final class _MoveOp({
  required super.pluginId,
  required final SesoriAiCurrent to,
  required final Completer<AgentHarnessSwitchOutcome?> done,
}) extends _Op {
  @override
  void drop() => done.complete(null);

  @override
  void fail() => done.complete(AgentHarnessSwitchOutcome.failed);
}

/// One agent's model, account and harness writes, run one at a time in pick
/// order. Each write is made for the harness the agent ran on when it was
/// picked; one whose harness the agent left by the time its turn comes is
/// dropped. A pick replaces an older one of its field still waiting. Every
/// write answers its caller once, even when it throws: null when it was
/// dropped, replaced, followed by a newer pick of its field, or had nothing
/// to write. The writes the computer took go out on [written].
class SesoriAiWrites({
  required final Future<bool> Function({required AgentModel model}) _setModel,
  required final Future<AgentAccountSwitchOutcome> Function({required String? accountId}) _setAccount,
  required final SesoriHarnessSwitch _move,
}) {
  /// What the computer runs on, as the writes left it. Set by [open].
  SesoriAiCurrent? _stored;

  /// The writes not yet answered; while [_running], the first one runs.
  final List<_Op> _ops = [];
  bool _running = false;

  final StreamController<SesoriAiShown> _changes = StreamController.broadcast(sync: true);
  // Delivered apart from the write, so nothing a listener does reaches the queue.
  final StreamController<SesoriAiWritten> _written = StreamController.broadcast();

  /// What the sheet shows, after every change.
  Stream<SesoriAiShown> get changes => _changes.stream;

  /// Each write the computer took, as it answers.
  Stream<SesoriAiWritten> get written => _written.stream;

  /// What a sheet opened on [current] shows: [current] when nothing waits,
  /// else what the computer runs on as the writes left it, with theirs over it.
  SesoriAiShown open({required SesoriAiCurrent current}) {
    final stored = _ops.isEmpty ? current : (_stored ?? current);
    _stored = stored;
    return _shownOver(stored: stored);
  }

  SesoriAiShown _shownOver({required SesoriAiCurrent stored}) {
    bool own(_Op op) => op.pluginId == stored.pluginId;
    final model = _ops.whereType<_ModelOp>().where(own).lastOrNull;
    final account = _ops.whereType<_AccountOp>().where(own).lastOrNull;
    return (
      current: (
        pluginId: stored.pluginId,
        model: model?.model ?? stored.model,
        accountId: account == null ? stored.accountId : account.accountId,
      ),
      accountPending: account != null,
      moving: _ops.any((op) => op is _MoveOp),
    );
  }

  void _changed() {
    if (_stored case final stored?) _changes.add(_shownOver(stored: stored));
  }

  /// Queues [op], dropping the ones of its field on its harness still waiting
  /// when it [replaces] them.
  void _queue({required _Op op, required bool replaces}) {
    if (replaces) {
      // While [_running], the first write runs and stays.
      final waiting = _ops.skip(_running ? 1 : 0);
      for (final replaced in waiting.where((queued) => _sameField(queued, op)).toList()) {
        _ops.remove(replaced);
        replaced.drop();
      }
    }
    _ops.add(op);
    _changed();
    unawaited(_drain());
  }

  static bool _sameField(_Op a, _Op b) => a.runtimeType == b.runtimeType && a.pluginId == b.pluginId;

  /// Writes [model] on [pluginId]. Answers whether the computer took it.
  Future<bool?> writeModel({required String pluginId, required AgentModel model}) {
    final done = Completer<bool?>();
    _queue(
      op: _ModelOp(pluginId: pluginId, model: model, done: done),
      replaces: true,
    );
    return done.future;
  }

  /// Writes [accountId] (null for the computer's login) on [pluginId].
  /// Answers the write's outcome.
  Future<AgentAccountSwitchOutcome?> writeAccount({required String pluginId, required String? accountId}) {
    final done = Completer<AgentAccountSwitchOutcome?>();
    _queue(
      op: _AccountOp(pluginId: pluginId, accountId: accountId, done: done),
      replaces: true,
    );
    return done.future;
  }

  /// Moves from [pluginId] to [to]. Answers the move's outcome.
  Future<AgentHarnessSwitchOutcome?> writeMove({required String pluginId, required SesoriAiCurrent to}) {
    final done = Completer<AgentHarnessSwitchOutcome?>();
    _queue(
      op: _MoveOp(pluginId: pluginId, to: to, done: done),
      replaces: false,
    );
    return done.future;
  }

  Future<void> _drain() async {
    if (_running) return;
    _running = true;
    while (_ops.isNotEmpty) {
      final op = _ops.first;
      void Function() answer;
      try {
        answer = await _run(op: op);
      } on Object catch (error, stackTrace) {
        loge("An AI sheet write threw", error, stackTrace);
        answer = op.fail;
      }
      _ops.removeAt(0);
      _changed();
      answer();
    }
    _running = false;
  }

  /// Runs [op], the first write, and returns how to answer its caller.
  Future<void Function()> _run({required _Op op}) async {
    final stored = _stored;
    if (stored == null || op.pluginId != stored.pluginId) return op.drop;
    // A newer pick of the same field, queued while this one ran, answers
    // instead. Asked once [op] has left the queue.
    bool followed() => _ops.any((queued) => _sameField(queued, op));
    switch (op) {
      case _ModelOp(:final model, :final done):
        final saved = await _setModel(model: model);
        if (saved) {
          _stored = (pluginId: stored.pluginId, model: model, accountId: stored.accountId);
          _written.add(SesoriAiModelSet(model: model));
        }
        return () => done.complete(followed() ? null : saved);
      case _AccountOp(:final accountId, :final done):
        // Back to the account it runs on, after a failed write: nothing to do.
        if (accountId == stored.accountId) return op.drop;
        final outcome = await _setAccount(accountId: accountId);
        if (outcome == AgentAccountSwitchOutcome.done) {
          _stored = (pluginId: stored.pluginId, model: stored.model, accountId: accountId);
          _written.add(SesoriAiAccountSet(pluginId: stored.pluginId, accountId: accountId));
        }
        return () => done.complete(followed() ? null : outcome);
      case _MoveOp(:final to, :final done):
        switch (await _move(pluginId: to.pluginId, model: to.model, accountId: to.accountId)) {
          case AgentHarnessSwitched(:final agent):
            _stored = to;
            _written.add(SesoriAiMoved(agent: agent, to: to));
            return () => done.complete(AgentHarnessSwitchOutcome.done);
          case AgentHarnessSwitchNotDone(:final outcome):
            return () => done.complete(outcome);
        }
    }
  }
}
