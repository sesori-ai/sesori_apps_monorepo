import "package:clock/clock.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/agent_worktree_repository.dart";
import "../repositories/sesori_agent_repository.dart";
import "agent_worktree_service.dart";

/// Removes the tracked worktrees whose agents are done with them and whose
/// pull requests merged, at most once an hour, so `gh` calls stay rare.
class AgentWorktreeCleanupService({
  required final AgentWorktreeRepository _agentWorktrees,
  required final SesoriAgentRepository _agents,
  required final AgentWorktreeService _worktrees,
  required final Clock _clock,
}) {
  static const Duration interval = Duration(hours: 1);

  DateTime? _lastStartedAt;
  Future<void>? _pass;
  bool _disposed = false;

  /// Starts a pass when none started in the last [interval], or none since
  /// the bridge started. The future completes when that pass ends, or at
  /// once when none is due; it never fails.
  Future<void> runDue() {
    if (_disposed || _pass != null) return Future.value();
    final now = _clock.now();
    final last = _lastStartedAt;
    if (last != null && now.difference(last) < interval) return Future.value();
    _lastStartedAt = now;
    final pass = _run().whenComplete(() => _pass = null);
    _pass = pass;
    return pass;
  }

  Future<void> _run() async {
    try {
      for (final worktree in await _agentWorktrees.all()) {
        if (_disposed) return;
        try {
          // Rows go with their agent, so a missing one is only a race.
          final agent = await _agents.agentIncludingRetired(agentId: worktree.agentId);
          if (agent == null) continue;
          await _worktrees.cleanUp(worktree: worktree, agent: agent, checkLiveness: true);
        } on Object catch (error, stackTrace) {
          Log.w("Could not clean up worktree ${worktree.path}", error, stackTrace);
        }
      }
    } on Object catch (error, stackTrace) {
      Log.w("Worktree cleanup pass failed", error, stackTrace);
    }
  }

  /// Stops the pass after the worktree in hand, without waiting for it: a
  /// `gh` call can take a minute. A removal cut short only leaves a row whose
  /// folder is gone, which the next pass forgets.
  void dispose() {
    _disposed = true;
  }
}
