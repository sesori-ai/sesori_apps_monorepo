import "dart:async";

import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../capabilities/server_connection/connection_service.dart";
import "../capabilities/server_connection/models/connection_status.dart";
import "../capabilities/server_connection/models/sse_event.dart";
import "../capabilities/server_connection/request_computer.dart";
import "../logging/logging.dart";
import "../repositories/models/agent_account_switch.dart";
import "../repositories/models/agent_harness_switch.dart";
import "../utils/model_filter/model_catalog_names.dart";
import "models/sesori_agent_loads.dart";
import "sesori_agents_service.dart";

/// Holds each agent's AI state, the one every page and AI sheet shows, and
/// its write queue, which writes through [SesoriAgentsService]. Both outlive
/// the sheet and the agent's page: a level pick closes the sheet at once, and
/// a pick made after reopening must still land after the one before.
@lazySingleton
class SesoriAiWriteService({
  required final SesoriAgentsService _agentsService,
  required final ConnectionService _connectionService,
}) {
  final Map<String, SesoriAiWrites> _byTarget = {};

  /// Follows model and account changes made outside the queue: Sesori's
  /// set_agent_model, a composer, or another device.
  late final StreamSubscription<SseEvent> _sessionChanges;

  /// Follows each agent's chat as the bridge reports it, which moves when it
  /// switches harness, here or on another device.
  late final StreamSubscription<SesoriAgentChat> _agentChats;

  /// Changes made while the app was away are not replayed, so each agent
  /// already read is read again on a reconnect.
  late final StreamSubscription<ConnectionStatus> _reconnects;

  this {
    _sessionChanges = _connectionService.events.listen((event) {
      switch (event.data) {
        case SesoriSessionPromptDefaultsChanged(:final sessionID, :final promptDefaults):
          for (final writes in _byTarget.values) {
            writes.modelChanged(sessionId: sessionID, model: promptDefaults.model);
          }
        case SesoriSessionUpdated(:final info):
          for (final writes in _byTarget.values) {
            writes.accountChanged(sessionId: info.id, accountId: info.accountId);
          }
        case SesoriServerConnected() ||
            SesoriServerHeartbeat() ||
            SesoriServerInstanceDisposed() ||
            SesoriGlobalDisposed() ||
            SesoriCatalogImportProgress() ||
            SesoriPluginManagementChanged() ||
            SesoriMcpInventoryChanged() ||
            SesoriMcpAuthenticationChanged() ||
            SesoriScheduledTasksChanged() ||
            SesoriPullRequestWatchesChanged() ||
            SesoriWorkListChanged() ||
            SesoriInboxCounts() ||
            SesoriProfilesChanged() ||
            SesoriDesktopUpdateChanged() ||
            SesoriDesktopUpdateRestartStarted() ||
            SesoriHostUpdateChanged() ||
            SesoriPluginInstallProgress() ||
            SesoriWeeklyAllowanceChanged() ||
            SesoriPluginAuthenticationProgress() ||
            SesoriSessionOptionsUpdated() ||
            SesoriSessionCreated() ||
            SesoriSessionDeleted() ||
            SesoriSessionError() ||
            SesoriSessionCompacted() ||
            SesoriSessionPromptSettled() ||
            SesoriSessionHistoryRefreshed() ||
            SesoriSessionStatus() ||
            SesoriCommandExecuted() ||
            SesoriSessionQueuedPrompts() ||
            SesoriSessionEditsAutoAccepted() ||
            SesoriMessageUpdated() ||
            SesoriMessageRemoved() ||
            SesoriMessagePartUpdated() ||
            SesoriMessagePartDelta() ||
            SesoriMessagePartRemoved() ||
            SesoriPermissionAsked() ||
            SesoriPermissionReplied() ||
            SesoriPermissionUpdated() ||
            SesoriQuestionAsked() ||
            SesoriQuestionReplied() ||
            SesoriQuestionRejected() ||
            SesoriTodoUpdated() ||
            SesoriProjectsSummary() ||
            SesoriProjectUpdated() ||
            SesoriVcsBranchUpdated() ||
            SesoriSessionUnseenChanged() ||
            SesoriFileEdited() ||
            SesoriInstallationUpdateAvailable() ||
            SesoriTuiToastShow():
          break;
      }
    });
    _agentChats = _agentsService.agentChats.listen(
      (chat) => _byTarget[chat.agentId]?.chatSeen(chat: (sessionId: chat.sessionId, sessionNumber: chat.sessionNumber)),
    );
    _reconnects = _connectionService.status.skip(1).where((status) => status is ConnectionConnected).listen((_) {
      for (final writes in _byTarget.values) {
        if (writes.shown != null) unawaited(writes.reload());
      }
    });
  }

  @disposeMethod
  Future<void> dispose() async {
    await _sessionChanges.cancel();
    await _agentChats.cancel();
    await _reconnects.cancel();
  }

  /// The AI state and write queue of the agent [target].
  SesoriAiWrites of({required String target}) => _byTarget.putIfAbsent(target, () {
    // The computer the agent was last read on. Its writes wait here longer
    // than its page is open.
    OnlyComputer? foundOn;
    OnlyComputer computer() => foundOn ?? _connectionService.currentComputer;
    return SesoriAiWrites(
      read: ({required known}) async {
        final askedOn = _connectionService.currentComputer;
        final read = await _agentsService.loadAi(agentId: target, known: known);
        if (read != null) foundOn = askedOn;
        return read;
      },
      loadModels: _agentsService.loadModels,
      setModel: ({required model}) async {
        switch (await _agentsService.setModel(computer: computer(), agentId: target, model: model)) {
          case SuccessResponse():
            return true;
          case ErrorResponse(:final error):
            logw("Could not set the model of Sesori's agent $target", error);
            return false;
        }
      },
      setAccount: ({required accountId}) async =>
          switch (await _agentsService.setAccount(computer: computer(), agentId: target, accountId: accountId)) {
            AgentAccountSwitched() => AgentAccountSwitchOutcome.done,
            AgentAccountSwitchNotDone(:final outcome) => outcome,
          },
      move: ({required pluginId, required model, required accountId}) => _agentsService.setHarness(
        computer: computer(),
        agentId: target,
        pluginId: pluginId,
        model: model,
        accountId: accountId,
      ),
    );
  });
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
/// [modelName]: what the harness's catalog calls the model, or the model's id
/// when the catalog does not list it; null without a model, and until the
/// catalog is read.
typedef SesoriAiShown = ({SesoriAiCurrent current, String? modelName, bool accountPending, bool moving});

/// One write waiting in [SesoriAiWrites], made for the harness [pluginId] in
/// the chat [sessionId].
sealed class _Op({required final String pluginId, required final String? sessionId}) {
  /// Answers the caller without writing anything.
  void drop();

  /// Answers the caller that the write failed.
  void fail();
}

final class _ModelOp({
  required super.pluginId,
  required super.sessionId,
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
  required super.sessionId,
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
  required super.sessionId,
  required final SesoriAiCurrent to,
  required final Completer<AgentHarnessSwitchOutcome?> done,
}) extends _Op {
  @override
  void drop() => done.complete(null);

  @override
  void fail() => done.complete(AgentHarnessSwitchOutcome.failed);
}

/// One agent's model, account and harness writes, run one at a time in pick
/// order. Each write is made for the harness and chat the agent ran on when
/// it was picked; one whose harness or chat the agent left by the time its
/// turn comes is dropped, and a result that comes back once the agent left
/// its chat changes nothing. A pick replaces an older one of its field still waiting. Every
/// write answers its caller once, even when it throws: null when it was
/// dropped, replaced, followed by a newer pick of its field, or had nothing
/// to write.
///
/// It is the one source of the agent's AI state: read from the bridge by
/// [reload], then changed by the writes the computer takes and by the model,
/// account and chat changes the bridge reports. The agent's chat is the
/// newest one reported, by its session number, whatever order the reports
/// come in. A read reads that chat and lands under the picks still waiting;
/// one that a change or a newer chat overtook reads again.
class SesoriAiWrites({
  /// Reads the newer of chat `known` and the one the bridge names now.
  required final Future<SesoriAiRead?> Function({required SesoriChat? known}) _read,

  /// Reads the catalog that names the models, or null when it cannot load.
  required final Future<List<ProviderInfo>?> Function({required String projectId, required String pluginId})
  _loadModels,
  required final Future<bool> Function({required AgentModel model}) _setModel,
  required final Future<AgentAccountSwitchOutcome> Function({required String? accountId}) _setAccount,
  required final SesoriHarnessSwitch _move,
}) {
  /// What the computer runs on; null until the first [reload] lands.
  SesoriAiCurrent? _stored;

  /// The agent's chat now, the newest reported: reads read it and only its
  /// changes and results count. Null until one is reported or read.
  String? _sessionId;

  /// [_sessionId]'s session number; 0 until one is reported or read.
  int _sessionNumber = 0;

  /// The project the agent's chats belong to, which a move keeps; null until
  /// one is read.
  String? _projectId;

  /// Each harness's catalog as last read, by plugin id; empty when it could
  /// not load.
  final Map<String, List<ProviderInfo>> _catalogs = {};

  /// The harnesses whose catalog is being read.
  final Set<String> _catalogReads = {};

  /// Bumped by every pick and every change, so a read begun before one reads
  /// again rather than land over it.
  int _changes = 0;

  /// The reads begun so far, and the newest one that landed, so a slower
  /// older read never lands over a newer one.
  int _readsBegun = 0;
  int _readLanded = 0;

  /// The writes not yet answered; while [_running], the first one runs.
  final List<_Op> _ops = [];
  bool _running = false;

  final StreamController<SesoriAiShown> _shownChanges = StreamController.broadcast(sync: true);
  // Delivered apart from the write, so nothing a listener does reaches the queue.
  final StreamController<SesoriAgentSummary> _moved = StreamController.broadcast();

  /// What the agent runs on with the picks still waiting over it; null until
  /// the first [reload] lands.
  SesoriAiShown? get shown => switch (_stored) {
    final stored? => _shownOver(stored: stored),
    null => null,
  };

  /// [shown], after every change.
  Stream<SesoriAiShown> get changes => _shownChanges.stream;

  /// The agent's new session, after each move the computer took.
  Stream<SesoriAgentSummary> get moved => _moved.stream;

  /// Reads what the agent runs on from the bridge, under the picks still
  /// waiting. A read that a pick or a change overtook reads again; nothing
  /// changes when it fails or a read begun later already landed.
  Future<void> reload() async {
    while (true) {
      final changes = _changes;
      final known = switch (_sessionId) {
        final sessionId? => (sessionId: sessionId, sessionNumber: _sessionNumber),
        null => null,
      };
      final begun = ++_readsBegun;
      final SesoriAiRead? read;
      try {
        read = await _read(known: known);
      } on Object catch (error, stackTrace) {
        logw("Could not read what an agent runs on", error, stackTrace);
        return;
      }
      if (read == null || begun < _readLanded) return;
      // A newer chat was reported, or the state changed, while this read was out.
      if (read.sessionNumber < _sessionNumber || changes != _changes) continue;
      _readLanded = begun;
      _sessionId = read.sessionId;
      _sessionNumber = read.sessionNumber;
      _projectId = read.projectId;
      _stored = (pluginId: read.pluginId, model: read.model, accountId: read.accountId);
      _changed();
      return;
    }
  }

  /// The bridge reports session [sessionId] now runs on [model].
  void modelChanged({required String sessionId, required AgentModel? model}) {
    final stored = _stored;
    // Before the first read the agent's session is unknown: a read on its
    // way reads again.
    if (stored == null) {
      _changes++;
      return;
    }
    if (sessionId != _sessionId) return;
    _changes++;
    _stored = (pluginId: stored.pluginId, model: model, accountId: stored.accountId);
    _changed();
  }

  /// The bridge reports session [sessionId] now runs on the added account
  /// [accountId], or on the computer's own login when it is null.
  void accountChanged({required String sessionId, required String? accountId}) {
    final stored = _stored;
    if (stored == null) {
      _changes++;
      return;
    }
    if (sessionId != _sessionId || accountId == stored.accountId) return;
    _changes++;
    _stored = (pluginId: stored.pluginId, model: stored.model, accountId: accountId);
    _changed();
  }

  /// The bridge reports [chat] as the agent's. Only a newer chat than the
  /// current one counts: what the agent runs on there is unknown until read,
  /// and the picks still waiting, made for the chat it left, are dropped
  /// when their turn comes.
  void chatSeen({required SesoriChat chat}) {
    if (chat.sessionNumber <= _sessionNumber) return;
    final left = _sessionId;
    _sessionId = chat.sessionId;
    _sessionNumber = chat.sessionNumber;
    _changes++;
    // Before anything was read, a read on its way reads again.
    if (left == null) return;
    _stored = null;
    unawaited(reload());
  }

  SesoriAiShown _shownOver({required SesoriAiCurrent stored}) {
    bool own(_Op op) => op.pluginId == stored.pluginId;
    final model = _ops.whereType<_ModelOp>().where(own).lastOrNull;
    final account = _ops.whereType<_AccountOp>().where(own).lastOrNull;
    final shownModel = model?.model ?? stored.model;
    return (
      current: (
        pluginId: stored.pluginId,
        model: shownModel,
        accountId: account == null ? stored.accountId : account.accountId,
      ),
      modelName: switch ((shownModel, _catalogs[stored.pluginId])) {
        (final shownModel?, final catalog?) => catalog.nameOf(model: shownModel) ?? shownModel.modelID,
        _ => null,
      },
      accountPending: account != null,
      moving: _ops.any((op) => op is _MoveOp),
    );
  }

  void _changed() {
    if (shown case final shown?) {
      _shownChanges.add(shown);
      unawaited(_nameModel(current: shown.current));
    }
  }

  /// Reads the catalog of [current]'s harness, unless the one held already
  /// names its model.
  Future<void> _nameModel({required SesoriAiCurrent current}) async {
    final (:pluginId, :model, accountId: _) = current;
    final projectId = _projectId;
    if (projectId == null || model == null) return;
    if (_catalogs[pluginId]?.nameOf(model: model) != null || !_catalogReads.add(pluginId)) return;
    List<ProviderInfo>? catalog;
    try {
      catalog = await _loadModels(projectId: projectId, pluginId: pluginId);
    } on Object catch (error, stackTrace) {
      logw("Could not read what harness $pluginId calls its models", error, stackTrace);
    }
    _catalogReads.remove(pluginId);
    _catalogs[pluginId] = catalog ?? _catalogs[pluginId] ?? const [];
    if (shown case final shown?) _shownChanges.add(shown);
  }

  /// Queues [op], dropping the ones of its field on its harness still waiting
  /// when it [replaces] them.
  void _queue({required _Op op, required bool replaces}) {
    if (replaces) {
      // While [_running], the first write runs and stays.
      final waiting = _ops.skip(_running ? 1 : 0);
      for (final replaced in waiting.where((queued) => _sameField(a: queued, b: op)).toList()) {
        _ops.remove(replaced);
        replaced.drop();
      }
    }
    _changes++;
    _ops.add(op);
    _changed();
    unawaited(_drain());
  }

  static bool _sameField({required _Op a, required _Op b}) =>
      a.runtimeType == b.runtimeType && a.pluginId == b.pluginId;

  /// Writes [model] on [pluginId]. Answers whether the computer took it.
  Future<bool?> writeModel({required String pluginId, required AgentModel model}) {
    final done = Completer<bool?>();
    _queue(
      op: _ModelOp(pluginId: pluginId, sessionId: _sessionId, model: model, done: done),
      replaces: true,
    );
    return done.future;
  }

  /// Writes [accountId] (null for the computer's login) on [pluginId].
  /// Answers the write's outcome.
  Future<AgentAccountSwitchOutcome?> writeAccount({required String pluginId, required String? accountId}) {
    final done = Completer<AgentAccountSwitchOutcome?>();
    _queue(
      op: _AccountOp(pluginId: pluginId, sessionId: _sessionId, accountId: accountId, done: done),
      replaces: true,
    );
    return done.future;
  }

  /// Moves from [pluginId] to [to]. Answers the move's outcome.
  Future<AgentHarnessSwitchOutcome?> writeMove({required String pluginId, required SesoriAiCurrent to}) {
    final done = Completer<AgentHarnessSwitchOutcome?>();
    _queue(
      op: _MoveOp(pluginId: pluginId, sessionId: _sessionId, to: to, done: done),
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
    final chat = op.sessionId;
    if (stored == null || op.pluginId != stored.pluginId || chat != _sessionId) return op.drop;
    // A result counts only while the agent is still in the chat it was
    // written for: a move meanwhile made it the old chat's.
    bool stillIn() => _sessionId == chat;
    // A newer pick of the same field, queued while this one ran, answers
    // instead. Asked once [op] has left the queue.
    bool followed() => _ops.any((queued) => _sameField(a: queued, b: op));
    switch (op) {
      case _ModelOp(:final model, :final done):
        final saved = await _setModel(model: model);
        // Only the model changes, on what the agent runs on now: a change
        // the bridge reported meanwhile stays.
        if (_stored case final latest? when saved && stillIn()) {
          _changes++;
          _stored = (pluginId: latest.pluginId, model: model, accountId: latest.accountId);
        }
        return () => done.complete(followed() ? null : saved);
      case _AccountOp(:final accountId, :final done):
        // Back to the account it runs on, after a failed write: nothing to do.
        if (accountId == stored.accountId) return op.drop;
        final outcome = await _setAccount(accountId: accountId);
        // Only the account changes, on what the agent runs on now: a model
        // the bridge reported meanwhile stays.
        if (_stored case final latest? when outcome == AgentAccountSwitchOutcome.done && stillIn()) {
          _changes++;
          _stored = (pluginId: latest.pluginId, model: latest.model, accountId: accountId);
        }
        return () => done.complete(followed() ? null : outcome);
      case _MoveOp(:final to, :final done):
        switch (await _move(pluginId: to.pluginId, model: to.model, accountId: to.accountId)) {
          case AgentHarnessSwitched(:final agent):
            // The new chat is current at once, ahead of the profile that
            // names it. When that profile came first, the move only fills in
            // what is not loaded yet; a newer chat reported meanwhile makes
            // the move old news, which answers its caller and nothing more.
            if (agent.sessionNumber < _sessionNumber) return () => done.complete(AgentHarnessSwitchOutcome.done);
            if (agent.sessionNumber > _sessionNumber || _stored == null) {
              _changes++;
              _stored = to;
              _sessionId = agent.sessionId;
              _sessionNumber = agent.sessionNumber;
            }
            _moved.add(agent);
            return () => done.complete(AgentHarnessSwitchOutcome.done);
          case AgentHarnessSwitchNotDone(:final outcome):
            return () => done.complete(outcome);
        }
    }
  }
}
