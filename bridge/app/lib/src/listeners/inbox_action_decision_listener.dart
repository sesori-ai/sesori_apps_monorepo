import "dart:async";

import "../services/inbox_service.dart";
import "../services/sesori_agent_service.dart";

/// Runs the action of each bridge page the user decides: a move of an agent
/// for now. Started before `InboxService.resumePending`, which emits the
/// decisions a restart left unclaimed.
class InboxActionDecisionListener({
  required final Stream<InboxActionDecision> _decisions,
  required final SesoriAgentService _agents,
}) {
  StreamSubscription<InboxActionDecision>? _subscription;

  void start() {
    if (_subscription != null) return;
    // decideMove never throws; it logs its own failures.
    _subscription = _decisions.listen((decision) => unawaited(_agents.decideMove(decision: decision)));
  }

  Future<void> dispose() async {
    await _subscription?.cancel();
  }
}
