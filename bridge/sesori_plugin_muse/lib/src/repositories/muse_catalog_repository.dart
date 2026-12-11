import "dart:async";

import "package:acp_plugin/acp_plugin.dart";
import "package:sesori_plugin_interface/sesori_plugin_interface.dart" show Log, PluginCommand;

import "../api/muse_catalog_probe_api.dart";
import "../models/muse_session_options.dart";
import "../muse_identity.dart";

enum MuseConfigOptionKind({required final String category}) {
  model(category: "model"),
  thoughtLevel(category: "thought_level"),
}

class MuseCatalogRepository({required final MuseCatalogProbeApi _api}) {
  /// Muse's `/manage-settings` changes the model and reasoning effort, which
  /// the session selection owns.
  static const Set<String> selectionCommands = {"manage-settings"};

  AcpCommandTracker? _commandTracker;
  StreamSubscription<AcpNotification>? _commandSubscription;
  Completer<void>? _commandSnapshot;

  List<PluginCommand> get commands => _commandTracker?.commands ?? const [];
  bool get hasCommandSnapshot => _commandTracker?.hasSnapshot ?? false;

  Future<void> open({required Duration timeout}) async {
    await _api.open(timeout: timeout);
    final tracker = AcpCommandTracker(selectionCommands: selectionCommands);
    _commandTracker = tracker;
    final snapshot = Completer<void>();
    _commandSnapshot = snapshot;
    _commandSubscription = _api.notifications.listen((notification) {
      tracker.consume(notification);
      if (tracker.hasSnapshot && !snapshot.isCompleted) snapshot.complete();
    });
  }

  Future<AcpNewSessionResult> createSession({required String cwd, required Duration timeout}) =>
      _api.newSession(cwd: cwd, timeout: timeout);

  Future<AcpNewSessionResult?> setConfigOption({
    required String sessionId,
    required String configId,
    required String value,
    required Duration timeout,
  }) => _api.setConfigOption(sessionId: sessionId, configId: configId, value: value, timeout: timeout);

  Future<void> waitForCommandSnapshot({required Duration timeout}) async {
    if (hasCommandSnapshot) return;
    await _commandSnapshot?.future.timeout(timeout);
  }

  /// Muse 1.4.28 has no `session/close`. Stopping the probe process ends its
  /// unprompted session, which a later process does not list.
  Future<void> settle() async {
    try {
      await _commandSubscription?.cancel();
    } on Object catch (error, stack) {
      Log.w("[${MusePluginIdentity.id}] failed to stop the catalog command listener", error, stack);
    }
    _commandSubscription = null;
    _commandSnapshot = null;
    _commandTracker = null;
    await _api.settle();
  }

  Future<void> dispose() async {
    await settle();
    await _api.dispose();
  }

  static MuseSessionConfigSnapshot mapSessionResult({required AcpNewSessionResult result}) {
    final model = _findConfig(result: result, kind: MuseConfigOptionKind.model);
    final thoughtLevel = _findConfig(result: result, kind: MuseConfigOptionKind.thoughtLevel);
    return MuseSessionConfigSnapshot(
      modelConfigId: AcpConfigOptionParser.id(config: model),
      models: _options(config: model),
      currentModelValue: AcpConfigOptionParser.currentValue(config: model),
      thoughtLevelConfigId: AcpConfigOptionParser.id(config: thoughtLevel),
      thoughtLevels: _options(config: thoughtLevel),
      currentThoughtLevelValue: AcpConfigOptionParser.currentValue(config: thoughtLevel),
    );
  }

  static Map<String, dynamic>? _findConfig({
    required AcpNewSessionResult result,
    required MuseConfigOptionKind kind,
  }) => AcpConfigOptionParser.find(
    configs: result.configOptions,
    category: kind.category,
    id: null,
  );

  static List<MuseCatalogOption> _options({required Map<String, dynamic>? config}) {
    return [
      for (final option in AcpConfigOptionParser.flattenedOptions(config: config))
        if (option["value"] case final String value when value.isNotEmpty)
          MuseCatalogOption(
            value: value,
            name: switch (option["name"]) {
              final String name when name.isNotEmpty => name,
              _ => value,
            },
            description: switch (option["description"]) {
              final String description when description.isNotEmpty => description,
              _ => null,
            },
          ),
    ];
  }
}
