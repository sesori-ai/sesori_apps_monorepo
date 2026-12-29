import "dart:async";

import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log;

import "../repositories/plugin_lifecycle_repository.dart";
import "../runtime/plugin_runtime.dart";

/// Checks a harness that reports a missing sign-in again by itself, because a
/// harness can say so for a moment while its login is fine. It stops after
/// [checkDelays], so a harness that stays signed out isn't checked forever.
class SignInRecheckListener({required final PluginLifecycleRepository _pluginLifecycleRepository}) {
  static const List<Duration> checkDelays = [Duration(seconds: 3), Duration(seconds: 30)];

  StreamSubscription<List<PluginRuntimeSnapshot>>? _subscription;

  /// By plugin, the timer of the next check, kept while that check runs.
  final Map<String, Timer> _timers = {};
  final Map<String, int> _checksDone = {};
  bool _disposed = false;

  void start() {
    _subscription ??= _pluginLifecycleRepository.snapshots.listen(_observe);
  }

  void _observe(List<PluginRuntimeSnapshot> snapshots) {
    if (_disposed) return;
    for (final PluginRuntimeSnapshot(:pluginId, :signInCheckDue) in snapshots) {
      if (!signInCheckDue) {
        _timers.remove(pluginId)?.cancel();
        _checksDone.remove(pluginId);
        continue;
      }
      final checksDone = _checksDone[pluginId] ?? 0;
      if (checksDone >= checkDelays.length || _timers.containsKey(pluginId)) continue;
      _timers[pluginId] = Timer(checkDelays[checksDone], () => unawaited(_check(pluginId: pluginId)));
    }
  }

  Future<void> _check({required String pluginId}) async {
    _checksDone[pluginId] = (_checksDone[pluginId] ?? 0) + 1;
    try {
      await _pluginLifecycleRepository.recheckSignIn(pluginId: pluginId);
    } on Object catch (error, stackTrace) {
      Log.w('Plugin "$pluginId" could not be checked for its sign-in again', error, stackTrace);
    }
    _timers.remove(pluginId);
    _observe(_pluginLifecycleRepository.snapshot);
  }

  Future<void> dispose() async {
    _disposed = true;
    for (final timer in _timers.values) {
      timer.cancel();
    }
    _timers.clear();
    await _subscription?.cancel();
  }
}
