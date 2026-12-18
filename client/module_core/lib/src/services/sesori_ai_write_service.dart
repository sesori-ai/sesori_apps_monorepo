import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/agent_account_switch.dart";
import "../repositories/models/agent_harness_switch.dart";

/// Hands out the AI sheet's write queue for each agent or Sesori. The queue
/// outlives the sheet: a level pick closes it at once, and a pick made after
/// reopening must still land after the one before.
@lazySingleton
class SesoriAiWriteService() {
  final Map<String, SesoriAiWrites> _byTarget = {};

  /// The queue for [target], the id of the agent or Sesori the sheet sets up.
  SesoriAiWrites of({required String target}) => _byTarget.putIfAbsent(target, SesoriAiWrites.new);
}

/// What an agent or Sesori runs on now: its harness, its model and effort
/// (null while its session has none stored), and its added account (null on
/// the computer's own login).
typedef SesoriAiCurrent = ({String pluginId, AgentModel? model, String? accountId});

/// Moves an agent or Sesori to a new conversation on the harness [pluginId],
/// on [model] (null for the harness's default) and the added account
/// [accountId] (null for the computer's own login).
typedef SesoriHarnessSwitch = Future<AgentHarnessSwitchOutcome> Function({
  required String pluginId,
  required AgentModel? model,
  required String? accountId,
});

/// What the AI sheet shows: what the computer runs on, with the picks still
/// waiting on its harness over it. [accountPending]: an account pick waits or
/// is being written. [moving]: a move to another harness waits or runs.
typedef SesoriAiShown = ({SesoriAiCurrent current, bool accountPending, bool moving});

/// One write waiting in [SesoriAiWrites], made for the harness [pluginId].
sealed class _Op({required final String pluginId}) {
  /// Answers the caller without writing anything.
  void drop();
}

final class _ModelOp({
  required super.pluginId,
  required final AgentModel model,
  required final Future<bool> Function({required AgentModel model}) write,
  required final Completer<bool?> done,
}) extends _Op {
  @override
  void drop() => done.complete(null);
}

final class _AccountOp({
  required super.pluginId,
  required final String? accountId,
  required final Future<AgentAccountSwitchOutcome> Function({required String? accountId}) write,
  required final Completer<AgentAccountSwitchOutcome?> done,
}) extends _Op {
  @override
  void drop() => done.complete(null);
}

final class _MoveOp({
  required super.pluginId,
  required final SesoriAiCurrent to,
  required final SesoriHarnessSwitch write,
  required final Completer<AgentHarnessSwitchOutcome?> done,
}) extends _Op {
  @override
  void drop() => done.complete(null);
}

/// One agent's or Sesori's model, account and harness writes, run one at a
/// time in pick order. Each write is made for the harness the agent ran on
/// when it was picked; one whose harness the agent left by the time its turn
/// comes is dropped. A pick replaces an older one of its field still waiting.
/// Every write answers its caller once: null when it was dropped, replaced,
/// followed by a newer pick of its field, or had nothing to write.
class SesoriAiWrites() {
  /// What the computer runs on, as the writes left it. Set by [open].
  SesoriAiCurrent? _stored;

  /// The writes not yet answered; while [_running], the first one runs.
  final List<_Op> _ops = [];
  bool _running = false;

  final StreamController<SesoriAiShown> _changes = StreamController.broadcast(sync: true);

  /// What the sheet shows, after every change.
  Stream<SesoriAiShown> get changes => _changes.stream;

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

  /// Writes [model] on [pluginId] with [write]. Answers whether the computer
  /// took it.
  Future<bool?> writeModel({
    required String pluginId,
    required AgentModel model,
    required Future<bool> Function({required AgentModel model}) write,
  }) {
    final done = Completer<bool?>();
    _queue(
      op: _ModelOp(pluginId: pluginId, model: model, write: write, done: done),
      replaces: true,
    );
    return done.future;
  }

  /// Writes [accountId] (null for the computer's login) on [pluginId] with
  /// [write]. Answers the write's outcome.
  Future<AgentAccountSwitchOutcome?> writeAccount({
    required String pluginId,
    required String? accountId,
    required Future<AgentAccountSwitchOutcome> Function({required String? accountId}) write,
  }) {
    final done = Completer<AgentAccountSwitchOutcome?>();
    _queue(
      op: _AccountOp(pluginId: pluginId, accountId: accountId, write: write, done: done),
      replaces: true,
    );
    return done.future;
  }

  /// Moves from [pluginId] to [to] with [write]. Answers the move's outcome.
  Future<AgentHarnessSwitchOutcome?> writeMove({
    required String pluginId,
    required SesoriAiCurrent to,
    required SesoriHarnessSwitch write,
  }) {
    final done = Completer<AgentHarnessSwitchOutcome?>();
    _queue(
      op: _MoveOp(pluginId: pluginId, to: to, write: write, done: done),
      replaces: false,
    );
    return done.future;
  }

  Future<void> _drain() async {
    if (_running) return;
    _running = true;
    while (_ops.isNotEmpty) {
      final op = _ops.first;
      final answer = await _run(op: op);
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
      case _ModelOp(:final model, :final write, :final done):
        final saved = await write(model: model);
        if (saved) _stored = (pluginId: stored.pluginId, model: model, accountId: stored.accountId);
        return () => done.complete(followed() ? null : saved);
      case _AccountOp(:final accountId, :final write, :final done):
        // Back to the account it runs on, after a failed write: nothing to do.
        if (accountId == stored.accountId) return op.drop;
        final outcome = await write(accountId: accountId);
        if (outcome == AgentAccountSwitchOutcome.done) {
          _stored = (pluginId: stored.pluginId, model: stored.model, accountId: accountId);
        }
        return () => done.complete(followed() ? null : outcome);
      case _MoveOp(:final to, :final write, :final done):
        final outcome = await write(pluginId: to.pluginId, model: to.model, accountId: to.accountId);
        if (outcome == AgentHarnessSwitchOutcome.done) _stored = to;
        return () => done.complete(outcome);
    }
  }
}
