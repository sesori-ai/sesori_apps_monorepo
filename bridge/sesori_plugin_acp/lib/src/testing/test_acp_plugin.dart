import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../acp_plugin.dart";

/// Neutral ACP adapter for testing the reusable base behavior: every policy
/// keeps the [AcpPlugin] stock default, and the option catalog is empty.
class TestAcpPlugin({
  required super.id,
  required super.agentDisplayName,
  required super.launchSpec,
  required super.launchDirectory,
  required super.eventMapper,
  required super.childSessionTracker,
  required super.commandTracker,
  required super.processFactory,
  required super.sesoriMcp,
}) extends AcpPlugin {
  /// Partial, the stock assumption for an unverified agent; enumeration tests
  /// switch it to cover a harness whose unfiltered list is complete.
  @override
  AcpUnfilteredListCoverage get unfilteredListCoverage => _unfilteredListCoverage;
  AcpUnfilteredListCoverage _unfilteredListCoverage = AcpUnfilteredListCoverage.partial;
  set unfilteredListCoverage(AcpUnfilteredListCoverage coverage) => _unfilteredListCoverage = coverage;

  @override
  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) async => PluginSessionOptionsDiscoveryResult.observed(
    options: PluginSessionOptions(
      agents: await getAgents(projectId: projectId),
      providers: await getProviders(projectId: projectId),
      commands: await getCommands(projectId: projectId),
      completeness: PluginSessionOptionsCompleteness.complete,
    ),
  );

  @override
  Future<List<PluginAgent>> getAgents({required String projectId}) async => const [];

  @override
  Future<PluginProvidersResult> getProviders({required String projectId}) async =>
      const PluginProvidersResult(providers: []);
}
