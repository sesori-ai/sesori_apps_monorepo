import "package:acp_plugin/acp_plugin.dart" show AcpCommandTracker;
import "package:sesori_bridge_foundation/sesori_bridge_foundation.dart" show normalizeProjectDirectory;
import "package:sesori_plugin_interface/sesori_plugin_interface.dart";

import "../models/cursor_catalog_models.dart";
import "../trackers/cursor_catalog_tracker.dart";
import "cursor_catalog_service.dart";
import "cursor_workspace_trust_service.dart";

/// Owns Cursor's coherent command, mode, and model option snapshot.
class CursorSessionOptionsService({
  required final CursorCatalogService _catalogService,
  required final CursorCatalogTracker _catalogTracker,
  required final AcpCommandTracker _commandTracker,
  required final CursorWorkspaceTrustService _workspaceTrust,
  required String launchDirectory,
}) {
  static const String compactionCommandName = "compact";
  static const String _cursorCompactionCommandName = "summarize";
  static const String _providerId = "cursor";

  static final PluginCommand _compactionCommand = PluginCommand.compaction(name: compactionCommandName);

  final String _launchDirectory = normalizeProjectDirectory(directory: launchDirectory);

  Future<PluginSessionOptionsDiscoveryResult> getSessionOptions({
    required String projectId,
    required PluginSessionOptionsDiscoveryMode discoveryMode,
  }) async {
    final scope = await _trustedScope(projectId: projectId);
    switch (discoveryMode) {
      case PluginSessionOptionsDiscoveryMode.reuse:
        await _catalogService.ensureCatalog(scope: scope);
      case PluginSessionOptionsDiscoveryMode.refresh:
        final succeeded = await _catalogService.refreshCatalog(scope: scope);
        if (!succeeded) return const PluginSessionOptionsDiscoveryResult.failed();
    }
    return PluginSessionOptionsDiscoveryResult.observed(options: _snapshot());
  }

  Future<void> warmCatalog() => _catalogService.ensureCatalog(scope: _launchDirectory);

  Future<List<PluginCommand>> listCommands({required String? projectId}) async {
    await _catalogService.ensureCatalog(scope: await _trustedScope(projectId: projectId));
    return _commands();
  }

  Future<List<PluginAgent>> listAgents({required String projectId}) async {
    await _catalogService.ensureCatalog(scope: await _trustedScope(projectId: projectId));
    return _agents();
  }

  Future<PluginProvidersResult> listProviders({required String projectId}) async {
    await _catalogService.ensureCatalog(scope: await _trustedScope(projectId: projectId));
    return _providers();
  }

  String backendCommandFor({required String command}) =>
      command == compactionCommandName ? _cursorCompactionCommandName : command;

  PluginSessionOptions _snapshot() => PluginSessionOptions(
    agents: _agents(),
    providers: _providers(),
    commands: _commands(),
    completeness: _catalogTracker.isComplete && _commandTracker.hasSnapshot
        ? PluginSessionOptionsCompleteness.complete
        : PluginSessionOptionsCompleteness.partial,
  );

  List<PluginCommand> _commands() {
    final commands = _commandTracker.commands;
    if (commands.any((command) => command.name == compactionCommandName)) {
      return commands;
    }
    return [...commands, _compactionCommand];
  }

  List<PluginAgent> _agents() {
    final modes = _catalogTracker.modes;
    if (modes.isEmpty) {
      return const [
        PluginAgent(
          name: "Cursor",
          description: "Cursor CLI session",
          model: null,
          mode: PluginAgentMode.primary,
          hidden: false,
        ),
      ];
    }

    // Only the Agent mode is advertised: the CLI's other modes are harness
    // modes, not agents. The tracker's default follows the mode a new session
    // loads with, which can be one of those, so it is only the fallback.
    final mode =
        modes.where((mode) => mode.value == CursorMode.agent.id).firstOrNull ??
        modes.where((mode) => mode.value == _catalogTracker.defaultModeId).firstOrNull ??
        modes.first;
    return [
      PluginAgent(
        name: mode.name,
        description: mode.description,
        model: null,
        mode: PluginAgentMode.primary,
        hidden: false,
      ),
    ];
  }

  PluginProvidersResult _providers() {
    final models = _catalogTracker.models;
    if (models.isEmpty) return const PluginProvidersResult(providers: []);
    return PluginProvidersResult(
      providers: [
        PluginProvider(
          id: _providerId,
          name: "Cursor",
          authType: PluginProviderAuthType.unknown,
          models: CatalogStrengthOrder.models(
            [
              for (final model in models)
                PluginModel(
                  fastMode: null,
                  id: model.value,
                  name: model.name,
                  // Strongest first; Cursor's first-listed level stays the default.
                  variants: CatalogStrengthOrder.variants(_catalogTracker.variantsForModel(modelId: model.value)),
                  defaultVariant: CatalogStrengthOrder.backendDefault(
                    _catalogTracker.variantsForModel(modelId: model.value),
                  ),
                  family: null,
                  isAvailable: true,
                  releaseDate: null,
                ),
            ],
            idOf: (model) => model.id,
          ),
          defaultModelID: _catalogTracker.currentModelId ?? _catalogTracker.firstModelId,
        ),
      ],
    );
  }

  /// The selected project folder, trusted first: when Cursor's account
  /// catalog falls short, discovery loads sessions in it, and Cursor refuses
  /// those in an untrusted folder. Without a project it is the launch folder,
  /// which is not trusted.
  Future<String> _trustedScope({required String? projectId}) async {
    final trimmed = projectId?.trim();
    if (trimmed == null || trimmed.isEmpty) return _launchDirectory;
    final scope = normalizeProjectDirectory(directory: trimmed);
    await _workspaceTrust.trust(directory: scope);
    return scope;
  }
}
