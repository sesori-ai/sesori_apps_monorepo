import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/agent_account_switch.dart";

/// Hands out the AI sheet's write queue for each agent or Sesori. The queue
/// outlives the sheet: a level pick closes it at once, and a pick made after
/// reopening must still land after the one before.
@lazySingleton
class SesoriAiWriteService() {
  final Map<String, SesoriAiWrites> _byTarget = {};

  /// The queue for [target], the id of the agent or Sesori the sheet sets up.
  SesoriAiWrites of({required String target}) => _byTarget.putIfAbsent(target, SesoriAiWrites.new);
}

/// A model write's end: whether the computer took it, and the model it runs
/// on now.
typedef SesoriAiModelWritten = ({bool saved, AgentModel? stored});

/// An account write's end: the account the computer runs on now, and the
/// write's outcome, null when there was nothing to write.
typedef SesoriAiAccountWritten = ({String? stored, AgentAccountSwitchOutcome? outcome});

/// One agent's or Sesori's model and account writes and harness moves, run
/// one at a time so the newest pick of each field is also the last the
/// computer stores. A pick made while a write runs waits, replacing an older
/// one of its field; the replaced pick answers null. A move waits for the
/// write in flight and drops every pick still waiting, which was made for the
/// harness it leaves.
class SesoriAiWrites() {
  /// What the computer runs on, as these writes left it.
  AgentModel? _storedModel;
  String? _storedAccountId;

  ({
    AgentModel model,
    Future<bool> Function({required AgentModel model}) write,
    Completer<SesoriAiModelWritten?> done,
  })?
  _queuedModel;
  ({
    String? accountId,
    Future<AgentAccountSwitchOutcome> Function({required String? accountId}) write,
    Completer<SesoriAiAccountWritten?> done,
  })?
  _queuedAccount;
  Future<void> Function()? _queuedMove;

  /// A write is in flight, and the pick it writes.
  bool _writing = false;
  ({AgentModel model})? _modelInFlight;
  ({String? accountId})? _accountInFlight;

  /// Callers waiting for a field to have nothing left to write.
  final List<Completer<AgentModel?>> _modelWaiters = [];
  final List<Completer<String?>> _accountWaiters = [];

  /// The newest model picked and not yet written, if any: what a sheet
  /// opened meanwhile shows.
  ({AgentModel model})? get pendingModel => switch (_queuedModel) {
    final queued? => (model: queued.model),
    null => _modelInFlight,
  };

  /// The newest account picked and not yet written, if any.
  ({String? accountId})? get pendingAccount => switch (_queuedAccount) {
    final queued? => (accountId: queued.accountId),
    null => _accountInFlight,
  };

  /// Whether picking [accountId] changes anything: it differs from the
  /// newest pending pick, or with none pending, from what the computer runs
  /// on. [current] is what the caller saw the computer on.
  bool changesAccount({required String? accountId, required String? current}) => switch (pendingAccount) {
    final pending? => pending.accountId != accountId,
    null => current != accountId,
  };

  /// The model the computer runs on once no model write is left here;
  /// [current] when none is.
  Future<AgentModel?> settledModel({required AgentModel? current}) {
    if (pendingModel == null) return Future.value(current);
    final waiter = Completer<AgentModel?>();
    _modelWaiters.add(waiter);
    return waiter.future;
  }

  /// The account the computer runs on once no account write is left here.
  Future<String?> settledAccount({required String? current}) {
    if (pendingAccount == null) return Future.value(current);
    final waiter = Completer<String?>();
    _accountWaiters.add(waiter);
    return waiter.future;
  }

  /// Writes [model] with [write] after any write in flight. [current] is the
  /// model the caller saw the computer on, taken while no model write is
  /// under way here.
  Future<SesoriAiModelWritten?> writeModel({
    required AgentModel model,
    required AgentModel? current,
    required Future<bool> Function({required AgentModel model}) write,
  }) {
    if (pendingModel == null) _storedModel = current;
    _queuedModel?.done.complete(null);
    final done = Completer<SesoriAiModelWritten?>();
    _queuedModel = (model: model, write: write, done: done);
    unawaited(_drain());
    return done.future;
  }

  /// Writes [accountId] (null for the computer's login) with [write] after
  /// any write in flight. [current] is as for [writeModel].
  Future<SesoriAiAccountWritten?> writeAccount({
    required String? accountId,
    required String? current,
    required Future<AgentAccountSwitchOutcome> Function({required String? accountId}) write,
  }) {
    if (pendingAccount == null) _storedAccountId = current;
    _queuedAccount?.done.complete(null);
    final done = Completer<SesoriAiAccountWritten?>();
    _queuedAccount = (accountId: accountId, write: write, done: done);
    unawaited(_drain());
    return done.future;
  }

  /// Runs [move], a move to another harness, after the write in flight, and
  /// drops the picks still waiting: they were made for the harness it leaves.
  Future<T> writeMove<T>({required Future<T> Function() move}) {
    if (_queuedModel case final dropped?) {
      _queuedModel = null;
      dropped.done.complete(null);
      if (_modelInFlight == null) _settle(waiters: _modelWaiters, value: _storedModel);
    }
    if (_queuedAccount case final dropped?) {
      _queuedAccount = null;
      dropped.done.complete(null);
      if (_accountInFlight == null) _settle(waiters: _accountWaiters, value: _storedAccountId);
    }
    final done = Completer<T>();
    _queuedMove = () async => done.complete(await move());
    unawaited(_drain());
    return done.future;
  }

  Future<void> _drain() async {
    if (_writing) return;
    _writing = true;
    while (true) {
      // Picks waiting next to a move were made after it: it goes first.
      if (_queuedMove case final move?) {
        _queuedMove = null;
        await move();
      } else if (_queuedModel case final pick?) {
        _queuedModel = null;
        _modelInFlight = (model: pick.model);
        final saved = await pick.write(model: pick.model);
        _modelInFlight = null;
        if (saved) _storedModel = pick.model;
        pick.done.complete(_queuedModel != null ? null : (saved: saved, stored: _storedModel));
        if (_queuedModel == null) _settle(waiters: _modelWaiters, value: _storedModel);
      } else if (_queuedAccount case final pick?) {
        _queuedAccount = null;
        // Back to the account it runs on, after a failed write: nothing to do.
        if (pick.accountId == _storedAccountId) {
          pick.done.complete((stored: _storedAccountId, outcome: null));
        } else {
          _accountInFlight = (accountId: pick.accountId);
          final outcome = await pick.write(accountId: pick.accountId);
          _accountInFlight = null;
          if (outcome == AgentAccountSwitchOutcome.done) _storedAccountId = pick.accountId;
          pick.done.complete(_queuedAccount != null ? null : (stored: _storedAccountId, outcome: outcome));
        }
        if (_queuedAccount == null) _settle(waiters: _accountWaiters, value: _storedAccountId);
      } else {
        break;
      }
    }
    _writing = false;
  }

  void _settle<T>({required List<Completer<T>> waiters, required T value}) {
    for (final waiter in waiters) {
      waiter.complete(value);
    }
    waiters.clear();
  }
}
