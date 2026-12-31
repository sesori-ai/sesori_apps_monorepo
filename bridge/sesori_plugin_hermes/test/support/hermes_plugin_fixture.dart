import "package:acp_plugin/acp_plugin.dart";
import "package:acp_plugin/acp_testing.dart";
import "package:hermes_plugin/hermes_plugin.dart";
import "package:hermes_plugin/src/api/hermes_acp_api.dart";
import "package:hermes_plugin/src/api/hermes_gateway_api.dart";
import "package:hermes_plugin/src/api/hermes_profile_api.dart";
import "package:hermes_plugin/src/hermes_event_mapper.dart";
import "package:hermes_plugin/src/repositories/hermes_catalog_repository.dart";
import "package:hermes_plugin/src/repositories/hermes_gateway_repository.dart";
import "package:hermes_plugin/src/repositories/hermes_started_session_repository.dart";
import "package:hermes_plugin/src/services/hermes_gateway_turn_service.dart";
import "package:hermes_plugin/src/services/hermes_sesori_tools_gate.dart";
import "package:hermes_plugin/src/services/hermes_session_options_service.dart";
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "memory_host_json_store.dart";

/// A [HermesPlugin] over [fake]. [gateway] and [startedSessions] outlive it, as
/// Hermes's gateway and Sesori's files outlive one bridge run.
HermesPlugin buildHermesPlugin({
  required FakeAcpProcess fake,
  String? configuredModelId,
  String? configuredProviderId,
  CommandExecutor gateway = const _UnusedCommandExecutor(),
  HostJsonStore? startedSessions,
  bool canAttach = false,
}) {
  final configurationTracker = AcpSessionConfigurationTracker()
    ..setProcessDefaults(
      modelId: configuredModelId,
      providerId: configuredProviderId,
    );
  final commandTracker = AcpCommandTracker(selectionCommands: const {});
  final childSessionTracker = AcpChildSessionTracker();
  final repository = HermesCatalogRepository(
    api: HermesAcpApi(
      binaryPath: HermesBinary.defaultBinary,
      processFactory: (_) async => throw StateError("scratch discovery not expected"),
      commandExecutor: const _UnusedCommandExecutor(),
      environment: const {},
    ),
  );
  final optionsService = HermesSessionOptionsService(
    repository: repository,
    configurationTracker: configurationTracker,
    commandTracker: commandTracker,
    launchDirectory: "/repo",
    pluginId: "hermes",
    agentDisplayName: "Hermes Agent",
    discoveryTimeout: const Duration(seconds: 2),
  );
  return HermesPlugin(
    sesoriMcp: null,
    launchSpec: HermesBinary.launchSpec(
      binary: HermesBinary.defaultBinary,
      cwd: "/repo",
      environment: const {},
    ),
    launchDirectory: "/repo",
    childSessionTracker: childSessionTracker,
    hermesEventMapper: HermesEventMapper(
      launchDirectory: "/repo",
      pluginId: "hermes",
      configurationTracker: configurationTracker,
      childSessions: childSessionTracker,
      clock: const ServerClock(),
    ),
    commandTracker: commandTracker,
    processFactory: (_) async => fake,
    hermesSessionOptionsService: optionsService,
    sesoriToolsGate: HermesSesoriToolsGate(
      support: HermesSesoriToolsSupport.none,
      profile: HermesProfileApi(environment: const {}),
    ),
    gatewayTurnService: HermesGatewayTurnService(
      gateway: HermesGatewayRepository(
        acpApi: HermesAcpApi(
          binaryPath: "/fixture/hermes",
          processFactory: (_) async => throw StateError("no scratch process expected"),
          commandExecutor: gateway,
          environment: const {},
        ),
        gatewayApi: HermesGatewayApi(pingInterval: const Duration(seconds: 60)),
        pluginId: "hermes",
      ),
      startedSessions: HermesStartedSessionRepository(store: startedSessions ?? MemoryHostJsonStore()),
      pluginId: "hermes",
      canAttach: canAttach,
    ),
  );
}

class const _UnusedCommandExecutor() implements CommandExecutor {
  @override
  Future<CommandResult> run({
    required String executable,
    required List<String> arguments,
    required String? workingDirectory,
    required Map<String, String>? environment,
    required Duration? timeout,
  }) => throw StateError("command execution not expected");
}
