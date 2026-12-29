import "dart:async";

import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;
import "package:sesori_shared/sesori_shared.dart" show SesoriNotificationKind;

import "../push/push_dispatcher.dart";
import "../push/push_send_outcome.dart";
import "../repositories/agent_outage_repository.dart";
import "../repositories/models/agent_outage.dart";
import "../repositories/models/sesori_agent.dart";
import "../repositories/models/session_notice.dart";
import "../repositories/sesori_agent_repository.dart";
import "../repositories/session_repository.dart";
import "agent_outage_text_builder.dart";
import "harness_account_service.dart";
import "plugin_lifecycle_service.dart";
import "session_notice_service.dart";
import "session_view_service.dart";

/// Tells Sesori once when one of its agents can't work, because its account's
/// allowance is used up or its last turn failed, and once when a turn ends
/// well again. The outage is stored, so a restart does not tell it again, and
/// ends without a word once the agent is moved to another login.
/// Sesori's own used-up allowance goes to the user's phone instead.
///
/// Whether a turn failed is judged [settleAfter] later: an agent that works
/// again by then is in no outage. A turn the user stopped, or one that failed
/// for a missing sign-in, which `UnreachableAgentService` tells, says nothing.
class AgentOutageService({
  required final SesoriAgentRepository _agents,
  required final AgentOutageRepository _outages,
  required final SessionRepository _sessions,
  required final SessionViewService _views,
  required final HarnessAccountService _accounts,
  required final PluginLifecycleService _plugins,
  required final SessionNoticeService _notices,
  required final PushDispatcher _push,
  required final AgentOutageTextBuilder _texts,
}) {
  static const Duration settleAfter = Duration(minutes: 1);

  /// The latest turn of each of Sesori's and its agents' sessions since the bridge started.
  final Map<String, _Turn> _turns = {};

  /// The sessions a notice under way is about, which no other one names, and
  /// whether a [settle] of theirs waits for its end.
  final Map<String, bool> _telling = {};

  _Turn? _turnOf({required String sessionId}) =>
      _agents.isPivotSession(sessionId: sessionId) ? _turns.putIfAbsent(sessionId, _Turn.new) : null;

  /// Notes that [sessionId] works, in a new turn when the last one ended.
  void noteTurnRuns({required String sessionId}) {
    if (_turnOf(sessionId: sessionId)?.ended ?? false) _turns[sessionId] = _Turn()..ended = false;
  }

  /// Notes a reply of [sessionId]'s own agent.
  void noteReply({required String sessionId}) => _turnOf(sessionId: sessionId)?.replied = true;

  /// Notes that the turn of [sessionId] is not to be judged.
  void ignoreTurn({required String sessionId}) => _turnOf(sessionId: sessionId)
    ?..isIgnored = true
    ..failure = null
    ..wentWell = false;

  /// Notes that the turn of [sessionId] ended. A harness may report one end
  /// twice, or its failure only after it. True when [settle] is due.
  bool noteTurnEnded({required String sessionId}) {
    final turn = _turnOf(sessionId: sessionId);
    if (turn == null) return false;
    turn.ended = true;
    if (turn.isIgnored) return false;
    if (turn.replied) {
      turn
        ..replied = false
        ..failure = null
        ..wentWell = true;
    }
    return turn.wentWell || turn.failure != null;
  }

  /// Notes that the turn of [sessionId] reported an error, which a harness may
  /// still retry. True when [settle] is due.
  bool noteError({required String sessionId}) => _noteFailure(sessionId: sessionId, isUsedUp: false, resetAt: null);

  /// Notes that the turn of [sessionId] failed because the allowance is used
  /// up until [resetAt], if the harness said when. True when [settle] is due.
  /// Stored right away, so the notice on another agent of that login names
  /// this one too.
  bool noteUsedUp({required String sessionId, required DateTime? resetAt}) {
    if (!_noteFailure(sessionId: sessionId, isUsedUp: true, resetAt: resetAt?.toUtc())) return false;
    unawaited(
      _guarded(
        sessionId: sessionId,
        body: () async {
          final agent = await _agents.agentForSession(sessionId: sessionId);
          if (_turns[sessionId]?.failure case final failure? when agent != null) {
            await _store(agent: agent, failure: failure);
          }
        },
      ),
    );
    return true;
  }

  bool _noteFailure({required String sessionId, required bool isUsedUp, required DateTime? resetAt}) {
    final turn = _turnOf(sessionId: sessionId);
    if (turn == null || turn.isIgnored) return false;
    // The used-up allowance says more than the plain error beside it.
    if (!(turn.failure?.isUsedUp ?? false)) {
      // Its error, if any, reaches [_store].
      final accountId = _accountIdOf(sessionId: sessionId)..ignore();
      turn.failure = _Failure(isUsedUp: isUsedUp, resetAt: resetAt, accountId: accountId);
    }
    turn
      ..replied = false
      ..wentWell = false;
    return true;
  }

  /// Judges the last turn of [sessionId] and tells Sesori what changed. While
  /// another turn runs, its end decides instead. Never throws.
  Future<void> settle({required String sessionId}) => _guarded(
    sessionId: sessionId,
    body: () async {
      final turn = _turns[sessionId];
      if (turn == null || !turn.ended) return;
      final agent = await _agents.agentForSession(sessionId: sessionId);
      if (agent == null || agent.pause != null) return;
      if (agent.role == SesoriAgentRole.orchestrator) return await _settleSesori(sesori: agent, turn: turn);
      if (_telling.containsKey(sessionId)) {
        _telling[sessionId] = true;
        return;
      }
      if (turn.failure case final failure?) {
        await _store(agent: agent, failure: failure);
        return await _tell(agent: agent, build: _outageNotice, record: _markTold);
      }
      if (!turn.wentWell) return;
      final known = (await _outageOf(agent: agent))?.told ?? false;
      if (!known) return await _outages.remove(sessionId: sessionId);
      await _tell(agent: agent, build: _worksAgainNotice, record: _outages.remove);
    },
  );

  Future<void> _settleSesori({required SesoriAgent sesori, required _Turn turn}) async {
    final sessionId = sesori.sessionId;
    if (turn.wentWell) return await _outages.remove(sessionId: sessionId);
    final failure = turn.failure;
    if (failure == null || !failure.isUsedUp) return;
    await _store(agent: sesori, failure: failure);
    if ((await _outageOf(agent: sesori))?.told ?? true) return;
    final (:title, :body) = _texts.sesoriUsedUp(
      resetAt: failure.resetAt,
      end: _endOf(sessionId: sessionId, resetAt: failure.resetAt),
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
    // The next failed turn tries it again.
    if (outcome case PushNotDelivered(reason: PushUndeliveredReason.pushError)) return;
    await _markTold(sessionId: sessionId);
  }

  Future<void> _guarded({required String sessionId, required Future<void> Function() body}) async {
    try {
      await body();
    } on Object catch (error, stackTrace) {
      // Only the error's type: a database error quotes its values.
      Log.w("Could not follow up on the last turn of session $sessionId: ${error.runtimeType}", null, stackTrace);
    }
  }

  /// Stores [failure] of [agent], unless its stored outage already covers it or
  /// the agent was put on another login since.
  Future<void> _store({required SesoriAgent agent, required _Failure failure}) async {
    final accountId = await failure.accountId;
    if (accountId != await _accountIdOf(sessionId: agent.sessionId)) return;
    final isCovered = switch (await _outageOf(agent: agent)) {
      null => false,
      AgentOutageFailed() => !failure.isUsedUp,
      final AgentOutageUsedUp outage => _isOut(outage: outage),
    };
    if (isCovered) return;
    await _outages.write(
      sessionId: agent.sessionId,
      outage: failure.isUsedUp
          ? AgentOutage.usedUp(pluginId: agent.pluginId, accountId: accountId, resetAt: failure.resetAt, told: false)
          : AgentOutage.failed(pluginId: agent.pluginId, accountId: accountId, told: false),
    );
  }

  /// The stored outage of [agent], if it is on the login [agent] runs on now.
  Future<AgentOutage?> _outageOf({required SesoriAgent agent}) async {
    final outage = await _outages.read(sessionId: agent.sessionId);
    if (outage == null || outage.pluginId != agent.pluginId) return null;
    return outage.accountId == await _accountIdOf(sessionId: agent.sessionId) ? outage : null;
  }

  /// Tells what is stored and Sesori does not know yet, such as after a
  /// restart. Never throws.
  Future<void> resumePending() async {
    try {
      for (final agent in await _agents.activeMembers()) {
        if (agent.role != SesoriAgentRole.agent) continue;
        if ((await _outageOf(agent: agent))?.told ?? true) continue;
        unawaited(
          _guarded(
            sessionId: agent.sessionId,
            body: () => _tell(agent: agent, build: _outageNotice, record: _markTold),
          ),
        );
      }
    } on Object catch (error, stackTrace) {
      Log.w("Could not resume the notices on agents' outages: ${error.runtimeType}", null, stackTrace);
    }
  }

  /// Whether the reset of [outage], if known, is still to come.
  static bool _isOut({required AgentOutageUsedUp outage}) => switch (outage.resetAt) {
    final resetAt? => clock.now().isBefore(resetAt),
    null => true,
  };

  /// Sends the notice [build] makes, right before the send, of [agent] and any
  /// other one it fits, and runs [record] for each once it is sent.
  Future<void> _tell({
    required SesoriAgent agent,
    required Future<({SessionNotice notice, List<SesoriAgent> agents})?> Function({
      required SesoriAgent agent,
      required List<_Outage> outages,
    })
    build,
    required Future<void> Function({required String sessionId}) record,
  }) async {
    final orchestrator = await _agents.orchestratorOf(profileId: agent.profileId);
    if (orchestrator == null) return;
    final told = <String>{};
    final outcome = await _notices.deliver(
      sessionId: orchestrator.sessionId,
      timing: SessionNoticeTiming.derived,
      build: () async {
        told
          ..forEach(_telling.remove)
          ..clear();
        final built = await build(
          agent: agent,
          outages: await _outagesOf(profileId: agent.profileId),
        );
        if (built == null) return null;
        told.addAll([for (final agent in built.agents) agent.sessionId]);
        _telling.addAll({for (final sessionId in told) sessionId: false});
        return built.notice;
      },
      onSent: () async {
        for (final sessionId in told) {
          await record(sessionId: sessionId);
        }
      },
    );
    Log.i("Notice on the last turn of agent ${agent.id}: ${outcome.name}");
    // A harness may take long to confirm a notice, and a turn may end meanwhile.
    for (final sessionId in told) {
      if (_telling.remove(sessionId) ?? false) await settle(sessionId: sessionId);
    }
  }

  /// The running agents of [profileId] in an outage no notice under way names.
  Future<List<_Outage>> _outagesOf({required String profileId}) async => [
    for (final agent in await _agents.membersOfProfile(profileId: profileId))
      if (agent.role == SesoriAgentRole.agent && agent.pause == null && !_telling.containsKey(agent.sessionId))
        if (await _outageOf(agent: agent) case final outage?) (agent: agent, outage: outage),
  ];

  Future<({SessionNotice notice, List<SesoriAgent> agents})?> _outageNotice({
    required SesoriAgent agent,
    required List<_Outage> outages,
  }) async {
    final untold = [
      for (final entry in outages)
        if (!entry.outage.told) entry,
    ];
    final own = untold.where((entry) => entry.agent.id == agent.id).firstOrNull;
    if (own == null) return null;
    final harness = _plugins.displayName(pluginId: agent.pluginId);
    final account = await _accountName(pluginId: agent.pluginId, accountId: own.outage.accountId);
    final now = clock.now();
    switch (own.outage) {
      case AgentOutageFailed():
        return (notice: _texts.failed(agent: agent, harness: harness, account: account), agents: [agent]);
      case AgentOutageUsedUp(:final resetAt, :final accountId):
        // Only the ones it says the truth about: the same login and time.
        final words = _texts.outOfUsage(resetAt: resetAt, now: now);
        final agents = [
          for (final (agent: other, :outage) in untold)
            if (outage is AgentOutageUsedUp &&
                other.pluginId == agent.pluginId &&
                outage.accountId == accountId &&
                _texts.outOfUsage(resetAt: outage.resetAt, now: now) == words)
              other,
        ];
        return (
          notice: _texts.usedUp(
            agents: agents,
            harness: harness,
            account: account,
            resetAt: resetAt,
            end: _endOf(sessionId: agent.sessionId, resetAt: resetAt),
            canMove: await _canMove(pluginId: agent.pluginId),
            now: now,
          ),
          agents: agents,
        );
    }
  }

  Future<({SessionNotice notice, List<SesoriAgent> agents})?> _worksAgainNotice({
    required SesoriAgent agent,
    required List<_Outage> outages,
  }) async {
    final agents = [
      for (final (agent: other, :outage) in outages)
        if (outage.told && (_turns[other.sessionId]?.wentWell ?? false)) other,
    ];
    if (agents.every((other) => other.id != agent.id)) return null;
    return (notice: _texts.worksAgain(agents: agents), agents: agents);
  }

  Future<void> _markTold({required String sessionId}) async {
    final outage = await _outages.read(sessionId: sessionId);
    if (outage != null) await _outages.write(sessionId: sessionId, outage: outage.copyWith(told: true));
  }

  /// The added account the agent of [sessionId] runs on; null on the
  /// computer's own login.
  Future<String?> _accountIdOf({required String sessionId}) async =>
      (await _sessions.getCatalogSession(sessionId: sessionId))?.accountId;

  Future<String> _accountName({required String pluginId, required String? accountId}) async {
    final accounts = await _accounts.accountsOf(pluginId: pluginId);
    final account = accounts.where((account) => account.id == accountId).firstOrNull;
    return account == null ? "the computer's own login" : "the account “${account.label}”";
  }

  /// Whether an agent on [pluginId] has another login or harness to go to.
  Future<bool> _canMove({required String pluginId}) async =>
      // Beside an added account there is always the computer's own login.
      (await _accounts.accountsOf(pluginId: pluginId)).isNotEmpty ||
      _plugins.metadataSnapshot.any(
        (harness) => harness.id != pluginId && _plugins.startBlocker(pluginId: harness.id) == null,
      );

  AgentOutageEnd _endOf({required String sessionId, required DateTime? resetAt}) {
    if (resetAt == null) return AgentOutageEnd.resetUnknown;
    return _views.continuesAfterQuota(sessionId: sessionId, enabled: false)
        ? AgentOutageEnd.continuesByItself
        : AgentOutageEnd.continuingIsOff;
  }

  /// What list_agents says of [agent]'s login, and of its outage if any.
  Future<({String account, String? outage})> statusOf({required SesoriAgent agent}) async {
    final accountId = await _accountIdOf(sessionId: agent.sessionId);
    return (
      account: await _accountName(pluginId: agent.pluginId, accountId: accountId),
      outage: switch (await _outageOf(agent: agent)) {
        final AgentOutageUsedUp outage when !_isOut(outage: outage) => null,
        final outage? => _texts.status(outage: outage, now: clock.now()),
        null => null,
      },
    );
  }

  /// What becomes of a message to [agent] while it is out of usage; null when
  /// it is not known to be.
  Future<String?> messageWaits({required SesoriAgent agent}) async {
    final outage = await _outageOf(agent: agent);
    if (outage is! AgentOutageUsedUp || !_isOut(outage: outage)) return null;
    return _texts.messageWaits(
      name: agent.name,
      resetAt: outage.resetAt,
      end: _endOf(sessionId: agent.sessionId, resetAt: outage.resetAt),
      now: clock.now(),
    );
  }
}

typedef _Outage = ({SesoriAgent agent, AgentOutage outage});

/// What one turn of an agent showed so far.
final class _Turn() {
  bool ended = true;

  /// The user stopped it, or its failure is told elsewhere.
  bool isIgnored = false;

  /// Whether the agent replied since the turn's last error.
  bool replied = false;

  _Failure? failure;

  /// Whether it ended after a reply with no error since.
  bool wentWell = false;
}

/// An error that ended a turn, and the account it ran on, which a move of the
/// agent may change before the failure is judged.
final class _Failure({
  required final bool isUsedUp,
  required final DateTime? resetAt,
  required final Future<String?> accountId,
});
