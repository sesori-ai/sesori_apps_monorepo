import 'dart:async';
import 'dart:convert';

import 'package:sesori_bridge_foundation/sesori_bridge_foundation.dart' show ParallelLock;
import 'package:sesori_plugin_interface/sesori_plugin_interface.dart' show Log;
import 'package:sesori_shared/sesori_shared.dart'
    show
        BridgeSettingsResponse,
        CheckInSettings,
        PullRequestRefreshSettingsResponse,
        YoloSettingsResponse,
        jsonDecodeMap;
import 'package:sesori_tool_interface/sesori_tool_interface.dart' show SesoriToolGroupId;

import '../api/bridge_settings_api.dart';
import '../api/default_editor_api.dart';
import '../updater/foundation/release_track.dart';
import 'bridge_settings.dart';

class BridgeSettingsRepository({
  required final BridgeSettingsApi _api,
  required final DefaultEditorApi? _defaultEditorApi,
}) {
  static const JsonEncoder _jsonEncoder = JsonEncoder.withIndent('  ');

  final StreamController<BridgeSettingsChange> _settingsChanges = StreamController<BridgeSettingsChange>.broadcast(
    sync: true,
  );
  BridgeSettings? _currentSettings;
  final ParallelLock _mutationLock = ParallelLock(maxParallelOperations: 1);
  Future<void>? _disposeFuture;
  bool _disposed = false;

  String get configFilePath => _api.configFilePath;

  Stream<BridgeSettingsChange> get settingsChanges => _settingsChanges.stream;

  BridgeSettings get currentSettings {
    final settings = _currentSettings;
    if (settings == null) throw StateError('Bridge settings have not been loaded.');
    return settings;
  }

  Future<BridgeSettings> readCommittedSettings() async {
    await _mutationLock.idle;
    return currentSettings;
  }

  Future<BridgeSettingsResponse> readCommittedResponse() async {
    final settings = await readCommittedSettings();
    return BridgeSettingsResponse(
      // COMPATIBILITY 2026-10-25 (v1.10.0): v1.9.1 apps fail to load the whole bridge-settings card without this
      // inert interval. Remove once public apps older than v1.10.1 are unsupported.
      pullRequestRefresh: PullRequestRefreshSettingsResponse(
        intervalSeconds: settings.pullRequestRefreshIntervalSeconds,
      ),
      yolo: YoloSettingsResponse(enabled: settings.yolo, supportsSessionOverride: true),
      warmUpPluginsOnSessionOpen: settings.warmUpPluginsOnSessionOpen,
      agentToolsEnabled: settings.agentTools,
      // ReleaseTrackSettingsService adds it for an install that updates itself.
      releaseTrack: null,
      // SleepPreventionService adds it, with whether the wake lock holds.
      preventSleep: null,
      checkIns: settings.checkIns,
    );
  }

  Future<void> ensureConfigExists() async {
    if (await _api.readConfig() == null) {
      await _api.writeConfig(jsonContent: _jsonEncoder.convert(const BridgeSettings().toJson()));
    }
  }

  Future<void> openInDefaultEditor() {
    final defaultEditorApi = _defaultEditorApi;
    if (defaultEditorApi == null) throw StateError('Default editor is unavailable.');
    return defaultEditorApi.openFile(filePath: configFilePath);
  }

  Future<BridgeSettings> loadSettings() async {
    final storedConfig = await _api.readConfig();
    if (storedConfig == null) {
      const defaults = BridgeSettings();
      await _api.writeConfig(jsonContent: _jsonEncoder.convert(defaults.toJson()));
      _currentSettings = defaults;
      return defaults;
    }

    final json = jsonDecodeMap(storedConfig);
    final parsed = _parseSettings(json);
    final settings = parsed.settings;
    if (parsed.repairErrors.isNotEmpty ||
        parsed.missingPullRequestRefreshInterval ||
        parsed.missingWarmUpPluginsOnSessionOpen) {
      for (final repairError in parsed.repairErrors) {
        Log.w(
          '[bridge-settings] invalid config at $configFilePath',
          repairError.error,
          repairError.stackTrace,
        );
      }
      try {
        await _api.writeConfig(jsonContent: _jsonEncoder.convert(settings.toJson()));
      } on Object catch (error, stackTrace) {
        Log.w('[bridge-settings] failed to repair config at $configFilePath', error, stackTrace);
      }
    }
    _currentSettings = settings;
    return settings;
  }

  Future<BridgeSettings> mutateSettings({
    required BridgeSettings Function({required BridgeSettings current}) mutation,
  }) {
    if (_disposed) return Future<BridgeSettings>.error(StateError('Bridge settings repository has been disposed.'));

    return _mutationLock.use(
      operation: () async {
        final current = _currentSettings ?? await loadSettings();
        final updated = mutation(current: current);
        if (identical(updated, current)) return current;
        if (updated.pullRequestRefreshIntervalSeconds < minimumPullRequestRefreshIntervalSeconds ||
            updated.pullRequestRefreshIntervalSeconds > maximumPullRequestRefreshIntervalSeconds) {
          throw const PullRequestRefreshIntervalFormatException();
        }
        if (!updated.checkIns.isValid) throw const CheckInSettingsFormatException(cause: null);
        await _api.writeConfig(jsonContent: _jsonEncoder.convert(updated.toJson()));
        _currentSettings = updated;
        _settingsChanges.add(BridgeSettingsChange(previous: current, current: updated));
        return updated;
      },
    );
  }

  Future<BridgeSettings> updateReleaseTrack({required ReleaseTrack track}) {
    return mutateSettings(
      mutation: ({required current}) => current.releaseTrack == track ? current : current.copyWith(releaseTrack: track),
    );
  }

  Future<BridgeSettings> updatePreventSleep({required bool enabled}) {
    final mode = enabled ? SleepPreventionMode.always : SleepPreventionMode.off;
    return mutateSettings(
      mutation: ({required current}) =>
          current.sleepPrevention == mode ? current : current.copyWith(sleepPrevention: mode),
    );
  }

  Future<void> updateYolo({required bool enabled}) async {
    await mutateSettings(mutation: ({required current}) => current.copyWith(yolo: enabled));
  }

  Future<BridgeSettings> updateAgentTools({required bool enabled}) {
    return mutateSettings(
      mutation: ({required current}) => current.agentTools == enabled ? current : current.copyWith(agentTools: enabled),
    );
  }

  Future<BridgeSettings> updateToolGroup({required SesoriToolGroupId id, required bool enabled}) {
    return mutateSettings(
      mutation: ({required current}) => current.copyWith(
        agentToolGroups: current.agentToolGroups.withGroupEnabled(id: id, enabled: enabled),
      ),
    );
  }

  Future<BridgeSettings> updateWarmUpPluginsOnSessionOpen({required bool enabled}) async {
    return await mutateSettings(
      mutation: ({required current}) => current.warmUpPluginsOnSessionOpen == enabled
          ? current
          : current.copyWith(warmUpPluginsOnSessionOpen: enabled),
    );
  }

  /// Replaces the check-in settings.
  Future<BridgeSettings> updateCheckIns({required CheckInSettings checkIns}) {
    return mutateSettings(
      mutation: ({required current}) => current.checkIns == checkIns ? current : current.copyWith(checkIns: checkIns),
    );
  }

  Future<BridgeSettings> updatePluginDisabled({required String pluginId, required bool disabled}) async {
    return await mutateSettings(
      mutation: ({required current}) => current.copyWith(
        plugins: current.plugins.withPluginDisabled(pluginId: pluginId, disabled: disabled),
      ),
    );
  }

  Future<void> dispose() => _disposeFuture ??= _dispose();

  Future<void> _dispose() async {
    _disposed = true;
    await _mutationLock.idle;
    await _settingsChanges.close();
  }

  ({
    BridgeSettings settings,
    List<({FormatException error, StackTrace stackTrace})> repairErrors,
    bool missingPullRequestRefreshInterval,
    bool missingWarmUpPluginsOnSessionOpen,
  })
  _parseSettings(
    Map<String, dynamic> json,
  ) {
    final repaired = Map<String, dynamic>.of(json);
    final missingPullRequestRefreshInterval = !repaired.containsKey('pullRequestRefreshIntervalSeconds');
    if (missingPullRequestRefreshInterval) {
      repaired['pullRequestRefreshIntervalSeconds'] = defaultPullRequestRefreshIntervalSeconds;
    }
    final missingWarmUpPluginsOnSessionOpen = !repaired.containsKey('warmUpPluginsOnSessionOpen');
    if (missingWarmUpPluginsOnSessionOpen) {
      repaired['warmUpPluginsOnSessionOpen'] = defaultWarmUpPluginsOnSessionOpen;
    }
    final rawPlugins = repaired['plugins'];
    if (rawPlugins is Map) {
      repaired['plugins'] = <String, dynamic>{
        for (final MapEntry(:key, :value) in rawPlugins.entries)
          if (key is String) key: value is Map ? Map<String, dynamic>.from(value.cast<String, dynamic>()) : value,
      };
    }
    final errors = <({FormatException error, StackTrace stackTrace})>[];
    while (true) {
      try {
        return (
          settings: BridgeSettings.fromJson(repaired),
          repairErrors: List.unmodifiable(errors),
          missingPullRequestRefreshInterval: missingPullRequestRefreshInterval,
          missingWarmUpPluginsOnSessionOpen: missingWarmUpPluginsOnSessionOpen,
        );
      } on PluginIdleTimeoutFormatException catch (error, stackTrace) {
        final plugins = repaired['plugins'];
        if (plugins is! Map<String, dynamic>) rethrow;
        final entry = plugins[error.entryName];
        if (entry is! Map<String, dynamic> || !entry.containsKey('idleTimeoutMins')) rethrow;
        entry.remove('idleTimeoutMins');
        if (entry.isEmpty && error.entryName != 'default') plugins.remove(error.entryName);
        errors.add((error: error, stackTrace: stackTrace));
      } on PullRequestRefreshIntervalFormatException catch (error, stackTrace) {
        repaired['pullRequestRefreshIntervalSeconds'] = defaultPullRequestRefreshIntervalSeconds;
        errors.add((error: error, stackTrace: stackTrace));
      } on CheckInSettingsFormatException catch (error, stackTrace) {
        repaired.remove('checkIns');
        errors.add((error: error, stackTrace: stackTrace));
      } on WarmUpPluginsOnSessionOpenFormatException catch (error, stackTrace) {
        repaired['warmUpPluginsOnSessionOpen'] = defaultWarmUpPluginsOnSessionOpen;
        errors.add((error: error, stackTrace: stackTrace));
      }
    }
  }
}

class const BridgeSettingsChange({required final BridgeSettings previous, required final BridgeSettings current});
