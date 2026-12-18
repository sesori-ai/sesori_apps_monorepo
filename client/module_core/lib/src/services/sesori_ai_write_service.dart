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

/// One agent's or Sesori's model and account writes, run one at a time so
/// the newest pick of each field is also the last the computer stores. A
/// pick made while a write runs waits, replacing an older one of its field;
/// the replaced pick answers null.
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

  /// A write is in flight, and of which field.
  bool _writing = false;
  bool _writingModel = false;
  bool _writingAccount = false;

  /// Writes [model] with [write] after any write in flight. [current] is the
  /// model the caller saw the computer on, taken while no model write is
  /// under way here.
  Future<SesoriAiModelWritten?> writeModel({
    required AgentModel model,
    required AgentModel? current,
    required Future<bool> Function({required AgentModel model}) write,
  }) {
    if (!_writingModel && _queuedModel == null) _storedModel = current;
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
    if (!_writingAccount && _queuedAccount == null) _storedAccountId = current;
    _queuedAccount?.done.complete(null);
    final done = Completer<SesoriAiAccountWritten?>();
    _queuedAccount = (accountId: accountId, write: write, done: done);
    unawaited(_drain());
    return done.future;
  }

  Future<void> _drain() async {
    if (_writing) return;
    _writing = true;
    while (true) {
      if (_queuedModel case final pick?) {
        _queuedModel = null;
        _writingModel = true;
        final saved = await pick.write(model: pick.model);
        _writingModel = false;
        if (saved) _storedModel = pick.model;
        pick.done.complete(_queuedModel != null ? null : (saved: saved, stored: _storedModel));
      } else if (_queuedAccount case final pick?) {
        _queuedAccount = null;
        // Back to the account it runs on, after a failed write: nothing to do.
        if (pick.accountId == _storedAccountId) {
          pick.done.complete(_queuedAccount != null ? null : (stored: _storedAccountId, outcome: null));
          continue;
        }
        _writingAccount = true;
        final outcome = await pick.write(accountId: pick.accountId);
        _writingAccount = false;
        if (outcome == AgentAccountSwitchOutcome.done) _storedAccountId = pick.accountId;
        pick.done.complete(_queuedAccount != null ? null : (stored: _storedAccountId, outcome: outcome));
      } else {
        break;
      }
    }
    _writing = false;
  }
}
