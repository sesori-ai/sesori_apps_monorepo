import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../runtime/plugin_runtime.dart";

class PluginLifecycleRepository({required final PluginRuntime _runtime}) {
  Future<Map<String, PluginSetupStatus>> inspect({
    required Set<String> pluginIds,
    required bool markUnselectedNotInspected,
  }) {
    return _runtime.inspectSetup(
      pluginIds: pluginIds,
      markUnselectedNotInspected: markUnselectedNotInspected,
    );
  }

  /// Checks [pluginId] again while it waits for its sign-in, see
  /// [PluginRuntimeSnapshot.signInCheckDue].
  Future<void> recheckSignIn({required String pluginId}) => _runtime.recheckSignIn(pluginId: pluginId);

  /// Checks [pluginIds] for a bridge start. Answers once all are checked, but
  /// at the latest after [onlineAfter] or once [aborted] completes: a harness
  /// still being checked is then [PluginSetupNotInspected], and its result
  /// arrives through [snapshots].
  Future<Map<String, PluginSetupStatus>> inspectAtStart({
    required Set<String> pluginIds,
    required Duration onlineAfter,
    required Future<void> aborted,
  }) async {
    await inspect(pluginIds: const {}, markUnselectedNotInspected: true);
    final checks = Future.wait([
      for (final pluginId in pluginIds) inspect(pluginIds: {pluginId}, markUnselectedNotInspected: false),
    ]);
    await Future.any([checks.timeout(onlineAfter, onTimeout: () => const []), aborted]);
    return Map.unmodifiable({for (final plugin in snapshot) plugin.pluginId: plugin.setup});
  }

  void applyAccess({
    required Set<String> eligiblePluginIds,
    required Set<String> startAllowedPluginIds,
  }) {
    _runtime.applyAccess(
      entries: [
        for (final snapshot in _runtime.snapshot)
          PluginRuntimeAccess(
            pluginId: snapshot.pluginId,
            gate: eligiblePluginIds.contains(snapshot.pluginId)
                ? PluginRuntimeAccessGate.enabled
                : PluginRuntimeAccessGate.disabled,
            startAllowed: startAllowedPluginIds.contains(snapshot.pluginId),
          ),
      ],
    );
  }

  Future<PluginRuntimeCommandResult> start({required String pluginId}) => _runtime.start(pluginId: pluginId);

  Stream<RuntimeProvisionProgress> installRuntime({required String pluginId, required bool isUpgrade}) =>
      _runtime.installRuntime(pluginId: pluginId, isUpgrade: isUpgrade);

  Future<bool> needsManagedRuntimeUpgrade({required String pluginId}) =>
      _runtime.needsManagedRuntimeUpgrade(pluginId: pluginId);

  Future<String?> accountEmail({required String pluginId, required String? accountId}) =>
      _runtime.accountEmail(pluginId: pluginId, accountId: accountId);

  Future<void> forgetAccount({required String pluginId, required String accountId}) =>
      _runtime.forgetAccount(pluginId: pluginId, accountId: accountId);

  PluginRuntimeAuthenticationOperation authenticate({
    required String pluginId,
    required PluginAuthenticationTarget target,
    required bool acceptsBrowserReturn,
  }) => _runtime.authenticate(pluginId: pluginId, target: target, acceptsBrowserReturn: acceptsBrowserReturn);

  Future<PluginRuntimeAuthenticationContinuationResult> submitAuthenticationRedirect({
    required String pluginId,
    required int generation,
    required Uri redirectUri,
  }) => _runtime.submitAuthenticationRedirect(
    pluginId: pluginId,
    generation: generation,
    redirectUri: redirectUri,
  );

  Future<PluginRuntimeAuthenticationContinuationResult> submitAuthenticationCode({
    required String pluginId,
    required int generation,
    required String code,
  }) => _runtime.submitAuthenticationCode(pluginId: pluginId, generation: generation, code: code);

  Future<PluginRuntimeCommandResult> prepareDisable({
    required String pluginId,
    required PluginStopIntent intent,
  }) => _runtime.prepareDisable(pluginId: pluginId, intent: intent);

  void commitDisable({required String pluginId}) => _runtime.commitDisable(pluginId: pluginId);

  void rollbackDisable({required String pluginId}) => _runtime.rollbackDisable(pluginId: pluginId);

  Future<PluginRuntimeCommandResult> stopSafely({required String pluginId}) {
    return _runtime.stop(pluginId: pluginId, intent: PluginStopIntent.safe);
  }

  Future<PluginRuntimeCommandResult> restart({
    required String pluginId,
    required PluginStopIntent intent,
  }) => _runtime.restart(pluginId: pluginId, intent: intent);

  Future<PluginRuntimeCommandResult> restartAfterSignInAgain({required String pluginId}) =>
      _runtime.restartAfterSignInAgain(pluginId: pluginId);

  Stream<List<PluginRuntimeSnapshot>> get snapshots => _runtime.snapshots;
  List<PluginRuntimeSnapshot> get snapshot => _runtime.snapshot;
}
