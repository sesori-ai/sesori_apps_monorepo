import "dart:async";

import "../services/agent_outage_service.dart";
import "../services/harness_account_service.dart";

/// Ends the outage of each session whose harness account was removed: it was
/// that account's, not the computer's own login's.
class HarnessAccountRemovalListener({
  required final HarnessAccountService _harnessAccountService,
  required final AgentOutageService _agentOutageService,
}) {
  StreamSubscription<String>? _subscription;

  void start() {
    _subscription ??= _harnessAccountService.sessionsOffRemovedAccounts.listen(
      (sessionId) => unawaited(_agentOutageService.forget(sessionId: sessionId)),
    );
  }

  Future<void> dispose() async => await _subscription?.cancel();
}
