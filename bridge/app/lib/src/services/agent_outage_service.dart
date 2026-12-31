import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show AutoContinuationAvailability, SesoriNotificationKind;

import "../push/push_dispatcher.dart";
import "../push/push_send_outcome.dart";
import "../repositories/agent_outage_repository.dart";
import "../repositories/models/agent_outage.dart";
import "../repositories/models/kept_notice.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "agent_outage_text_builder.dart";
import "harness_account_service.dart";
import "kept_notice_service.dart";
import "plugin_lifecycle_service.dart";
import "session_notice_service.dart";
import "session_view_service.dart";

/// Tells Sesori once when one of its agents can't work, because its account's
/// allowance is used up or its last turn failed, and once when a turn ends
/// well again. The outage is stored, so a restart does not tell it again, and
/// ends without a word once the agent is on another login ([forget]).
/// Sesori's own used-up allowance goes to the user's phone instead.
///
/// Each session is judged by itself, [settleAfter] its last error or end: an
/// agent that works again by then is in no outage. Until then nothing is
/// stored, but what waits for the agent is held from the failure on
/// ([AgentOutageRepository.usedUp]). A turn the user stopped, or one that failed for a missing sign-in,
/// which `UnreachableAgentService` tells, says nothing.
class AgentOutageService({
  required final SesoriAgentRepository _agents,
  required final AgentOutageRepository _outages,
  required final SessionRepository _sessions,
  required final SessionViewService _views,
  required final HarnessAccountService _accounts,
  required final PluginLifecycleService _plugins,
  required final KeptNoticeService _notices,
  required final PushDispatcher _push,
  required final AgentOutageTextBuilder _texts,
}) {
  static const Duration settleAfter = Duration(minutes: 1);

  /// What the turns of Sesori's and its agents' sessions showed since the bridge started.
  final Map<String, _Watch> _watches = {};

  /// One write after the other, so a [settle] never brings back what [forget] deletes.
  Future<void> _lastWrite = Future.value();

  final StreamController<void> _changes = StreamController<void>.broadcast();

  /// Fires once the outage of Sesori or an agent began, ended or passed its
  /// reset, so every surface lists the agents anew.
  Stream<void> get changes => _changes.stream;

  /// Fires [changes] at the reset of each outage [outageOf] answered with last.
  final Map<String, Timer> _resets = {};

  Future<void> dispose() async {
    for (final timer in _resets.values) {
      timer.cancel();
    }
    _resets.clear();
    await _changes.close();
  }

  void _noteChange() {
    if (!_changes.isClosed) _changes.add(null);
  }

  /// Notes that the user or Sesori picked a model for a session: one model's
  /// limit may no longer cover its agent, or cover it again.
  void noteModelPicked() => _noteChange();

  _Watch? _watchOf({required String sessionId}) =>
      _agents.isPivotSession(sessionId: sessionId) ? _watches.putIfAbsent(sessionId, _Watch.new) : null;

  /// Notes that [sessionId] works, in a new turn when the last one ended.
  void noteTurnRuns({required String sessionId}) {
    final watch = _watchOf(sessionId: sessionId);
    if (watch == null || watch.runs) return;
    watch
      ..runs = true
      ..isIgnored = false
      ..replied = false
      ..failure = null;
  }

  /// Notes a reply of [sessionId]'s own agent.
  void noteReply({required String sessionId}) => _watchOf(sessionId: sessionId)?.replied = true;

  /// Notes that the turn of [sessionId] was stopped and is not to be judged:
  /// the running one, or a failed one that just ended. An earlier turn's
  /// result stays.
  void noteStop({required String sessionId}) {
    final watch = _watchOf(sessionId: sessionId);
    if (watch == null) return;
    if (!watch.runs && !watch.isIgnored && watch.finished?.failure != null) watch.finished = null;
    watch
      ..isIgnored = true
      ..failure = null;
    _outages.dropNoted(sessionId: sessionId);
  }

  /// Notes that the turn of [sessionId] failed for a missing sign-in.
  void noteSignInFailure({required String sessionId}) {
    noteStop(sessionId: sessionId);
    _watchOf(sessionId: sessionId)?.finished = null;
  }

  /// Notes that the turn of [sessionId] ended. A harness may report one end
  /// twice, or its failure only after it. True when [settle] is due.
  bool noteTurnEnded({required String sessionId}) {
    final watch = _watchOf(sessionId: sessionId);
    if (watch == null) return false;
    watch.runs = false;
    if (!watch.isIgnored && watch.replied) {
      // Otherwise the [settle] of an earlier good turn is still to come.
      final isFirst = watch.finished == null || watch.finished?.failure != null;
      watch
        ..replied = false
        ..failure = null
        ..finished = (failure: null);
      return isFirst;
    }
    if (watch.failure case final failure?) watch.finished = (failure: failure);
    return watch.finished?.failure != null;
  }

  /// Notes that the turn of [sessionId] reported [failure], which a harness
  /// may still retry while the turn runs. True when [settle] is due.
  bool noteFailure({required String sessionId, required AgentOutage failure}) {
    final watch = _watchOf(sessionId: sessionId);
    if (watch == null || watch.isIgnored) return false;
    if (failure is AgentOutageUsedUp) _outages.noteUsedUp(sessionId: sessionId, outage: failure);
    // The used-up allowance says more than the plain error beside it.
    final known = watch.failure is AgentOutageUsedUp ? watch.failure : failure;
    watch
      ..failure = known
      ..replied = false;
    if (watch.runs) return false;
    watch.finished = (failure: known);
    return true;
  }

  /// Judges how the last finished turn of [sessionId] went and tells what
  /// changed. After a failed one, a turn that runs decides at its end instead.
  /// [isCurrent] is asked once the writes before this one are done: false when
  /// a later [settle] is due by then. Never throws.
  Future<void> settle({required String sessionId, required bool Function() isCurrent}) => _write(
    sessionId: sessionId,
    body: () async {
      final watch = _watches[sessionId];
      final finished = watch?.finished;
      if (watch == null || finished == null || !isCurrent()) return;
      final failure = finished.failure;
      if (failure != null && watch.runs) return;
      watch.finished = null;
      if (failure == null) _outages.dropNoted(sessionId: sessionId);
      final agent = await _agents.agentForSession(sessionId: sessionId);
      if (agent == null || agent.pause != null) return;
      await (failure == null ? _endOutage(agent: agent) : _startOutage(agent: agent, outage: failure));
    },
  );

  /// Ends the outage of [sessionId] without a word: its agent was moved to
  /// another login, or its account was removed. Never throws.
  Future<void> forget({required String sessionId}) {
    _watches.remove(sessionId);
    return _write(
      sessionId: sessionId,
      body: () async {
        await _outages.remove(sessionId: sessionId);
        _noteChange();
      },
    );
  }

  Future<void> _write({required String sessionId, required Future<void> Function() body}) =>
      _lastWrite = _lastWrite.then((_) async {
        try {
          await body();
        } on Object catch (error, stackTrace) {
          Log.w("Could not update the outage of session $sessionId", error, stackTrace);
        }
      });

  Future<void> _startOutage({required SesoriAgent agent, required AgentOutage outage}) async {
    final known = await _outages.read(sessionId: agent.sessionId);
    final saysNoMore = switch ((known, outage)) {
      (null, _) || (AgentOutageFailed(), AgentOutageUsedUp()) => false,
      // One model's limit and the whole login's are two outages.
      (AgentOutageUsedUp(limitedModel: final before), AgentOutageUsedUp(limitedModel: final now)) => before == now,
      (AgentOutageFailed() || AgentOutageUsedUp(), AgentOutageFailed()) => true,
    };
    if (known != null && saysNoMore && await _isCurrent(agent: agent, outage: known)) {
      // A reset the harness names only now still counts after a restart.
      if (outage case AgentOutageUsedUp(resetAt: _?)) await _outages.write(sessionId: agent.sessionId, outage: outage);
      return;
    }
    // The allowance may have come back while this waited.
    if (!await _isCurrent(agent: agent, outage: outage)) return;
    switch (agent.role) {
      case SesoriAgentRole.orchestrator:
        // After a push that failed, the next failed turn tries it again.
        if (outage is! AgentOutageUsedUp || !await _notifyPhone(sesori: agent, outage: outage)) return;
        await _outages.write(sessionId: agent.sessionId, outage: outage);
        _noteChange();
      case SesoriAgentRole.agent:
        final notice = await _outageNotice(agent: agent, outage: outage);
        await _outages.write(sessionId: agent.sessionId, outage: outage);
        _noteChange();
        await _tell(agent: agent, notice: notice);
    }
  }

  Future<void> _endOutage({required SesoriAgent agent}) async {
    final known = await _outages.read(sessionId: agent.sessionId);
    if (known == null) return;
    await _outages.remove(sessionId: agent.sessionId);
    _noteChange();
    // On another model it never stopped working.
    if (known is AgentOutageUsedUp && !await _isCovered(agent: agent, limitedModel: known.limitedModel)) return;
    switch (agent.role) {
      case SesoriAgentRole.orchestrator:
        break;
      case SesoriAgentRole.agent:
        await _tell(
          agent: agent,
          notice: _texts.worksAgain(agent: agent),
        );
    }
  }

  /// Whether [outage] still keeps [agent] from working: its reset, if it has
  /// one, is to come and the agent is not on another model than the used-up one.
  Future<bool> _isCurrent({required SesoriAgent agent, required AgentOutage outage}) async => switch (outage) {
    AgentOutageUsedUp(:final resetAt, :final limitedModel) =>
      (resetAt == null || clock.now().isBefore(resetAt)) && await _isCovered(agent: agent, limitedModel: limitedModel),
    AgentOutageFailed() => true,
  };

  /// Whether the limit of [limitedModel] covers the model of [agent]'s next
  /// turn, as its harness says. True without one, or with no model picked.
  Future<bool> _isCovered({required SesoriAgent agent, required String? limitedModel}) async {
    final session = await _sessions.getCatalogSession(sessionId: agent.sessionId);
    return _sessions.modelLimitCovers(
      pluginId: agent.pluginId,
      limitedModel: limitedModel,
      modelId: session?.promptDefaults?.model?.modelID,
    );
  }

  Future<SessionNotice> _outageNotice({required SesoriAgent agent, required AgentOutage outage}) async {
    final harness = _plugins.displayName(pluginId: agent.pluginId);
    final account = await _accountName(agent: agent);
    return switch (outage) {
      AgentOutageFailed() => _texts.failed(agent: agent, harness: harness, account: account),
      AgentOutageUsedUp(:final resetAt, :final limitedModel) => _texts.usedUp(
        agent: agent,
        harness: harness,
        account: account,
        resetAt: resetAt,
        limitedModel: limitedModel,
        end: _endOf(agent: agent, resetAt: resetAt),
        // Beside an added account there is always the computer's own login.
        hasOtherAccount: (await _accounts.accountsOf(pluginId: agent.pluginId)).isNotEmpty,
        hasOtherHarness: _plugins.metadataSnapshot.any(
          (harness) => harness.id != agent.pluginId && _plugins.startBlocker(pluginId: harness.id) == null,
        ),
        now: clock.now(),
      ),
    };
  }

  Future<void> _tell({required SesoriAgent agent, required SessionNotice notice}) async {
    final orchestrator = await _agents.orchestratorOf(profileId: agent.profileId);
    if (orchestrator == null) return;
    await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.derived,
      kind: KeptNoticeKind.agentOutage,
      notice: notice,
      secretId: null,
    );
  }

  /// False when the push could not be sent.
  Future<bool> _notifyPhone({required SesoriAgent sesori, required AgentOutageUsedUp outage}) async {
    final (:title, :body) = _texts.sesoriUsedUp(
      resetAt: outage.resetAt,
      limitedModel: outage.limitedModel,
      end: _endOf(agent: sesori, resetAt: outage.resetAt),
      now: clock.now(),
    );
    final outcome = await _push.sendAgentNotification(
      todoId: "usage-${sesori.id}",
      kind: SesoriNotificationKind.urgent,
      agentId: null,
      senderName: "Sesori",
      title: title,
      body: body,
    );
    return outcome is! PushNotDelivered || outcome.reason != PushUndeliveredReason.pushError;
  }

  Future<String> _accountName({required SesoriAgent agent}) async {
    final accountId = (await _sessions.getCatalogSession(sessionId: agent.sessionId))?.accountId;
    final accounts = await _accounts.accountsOf(pluginId: agent.pluginId);
    final account = accounts.where((account) => account.id == accountId).firstOrNull;
    return account == null ? "the computer's own login" : "the account “${account.label}”";
  }

  AgentOutageEnd _endOf({required SesoriAgent agent, required DateTime? resetAt}) {
    if (resetAt == null) return AgentOutageEnd.resetUnknown;
    if (_sessions.quotaReportingAvailability(pluginId: agent.pluginId) == AutoContinuationAvailability.unavailable) {
      return AgentOutageEnd.cannotContinue;
    }
    return _views.continuesAfterQuota(sessionId: agent.sessionId, enabled: false)
        ? AgentOutageEnd.continuesByItself
        : AgentOutageEnd.continuingIsOff;
  }

  /// What keeps [agent] from working right now, if anything is known to.
  /// [changes] fires once its reset passes.
  Future<AgentOutage?> outageOf({required SesoriAgent agent}) async {
    final known = await _outages.read(sessionId: agent.sessionId);
    final outage = known != null && await _isCurrent(agent: agent, outage: known) ? known : null;
    _resets.remove(agent.sessionId)?.cancel();
    if (outage case AgentOutageUsedUp(:final resetAt?) when !_changes.isClosed) {
      _resets[agent.sessionId] = Timer(resetAt.difference(clock.now()), _noteChange);
    }
    return outage;
  }

  /// What list_agents says of [agent]'s login, and of its outage if any.
  Future<({String account, String? outage})> statusOf({required SesoriAgent agent}) async {
    final outage = await outageOf(agent: agent);
    return (
      account: await _accountName(agent: agent),
      outage: outage == null ? null : _texts.status(outage: outage, now: clock.now()),
    );
  }

  /// What becomes of a message to [agent] while it is out of usage; null when
  /// it is not known to be.
  Future<String?> messageWaits({required SesoriAgent agent}) async {
    final outage = await _outages.usedUp(sessionId: agent.sessionId);
    if (outage == null || !await _isCurrent(agent: agent, outage: outage)) return null;
    return _texts.messageWaits(
      name: agent.name,
      resetAt: outage.resetAt,
      limitedModel: outage.limitedModel,
      now: clock.now(),
    );
  }
}

/// What the turns of one session showed and [AgentOutageService.settle] has not judged yet.
final class _Watch() {
  bool runs = false;

  /// The user stopped the last turn, or its failure is told elsewhere.
  bool isIgnored = false;

  /// Whether the agent replied since the last turn's last error.
  bool replied = false;

  /// How the last turn failed so far.
  AgentOutage? failure;

  /// How the last turn that was not stopped ended, well without a failure,
  /// until [AgentOutageService.settle] judges it.
  ({AgentOutage? failure})? finished;
}
