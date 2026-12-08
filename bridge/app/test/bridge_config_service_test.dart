import 'package:sesori_bridge/src/repositories/bridge_settings.dart';
import 'package:sesori_bridge/src/repositories/bridge_settings_repository.dart';
import 'package:sesori_bridge/src/services/bridge_config_service.dart';
import 'package:sesori_bridge/src/updater/foundation/release_track.dart';
import 'package:sesori_shared/sesori_shared.dart';
import 'package:sesori_tool_interface/sesori_tool_interface.dart' show SesoriToolGroupId;
import 'package:test/test.dart';

void main() {
  group('BridgeConfigService', () {
    test('openConfigFile ensures settings exist, opens config file, and returns its path', () async {
      final bridgeSettingsRepository = _FakeBridgeSettingsRepository(
        configFilePath: '/tmp/custom-config.json',
      );
      final service = BridgeConfigService(bridgeSettingsRepository: bridgeSettingsRepository);

      final configFilePath = await service.openConfigFile();

      expect(bridgeSettingsRepository.ensureConfigExistsCallCount, equals(1));
      expect(bridgeSettingsRepository.openInDefaultEditorCallCount, equals(1));
      expect(configFilePath, equals('/tmp/custom-config.json'));
    });

    test('lists known and preserved unknown disabled plugins', () async {
      final repository = _FakeBridgeSettingsRepository(
        configFilePath: '/tmp/config.json',
        settings: const BridgeSettings(
          plugins: BridgePluginSettings(disabledPluginIds: {'cursor', 'future'}),
        ),
      );
      final service = BridgeConfigService(bridgeSettingsRepository: repository);

      final snapshot = await service.listPlugins(knownPluginIds: const ['cursor', 'opencode']);

      expect(snapshot.plugins, [
        (pluginId: 'cursor', enabled: false),
        (pluginId: 'opencode', enabled: true),
      ]);
      expect(snapshot.unknownDisabledPluginIds, ['future']);
    });

    test('rejects unknown plugin mutations before persistence', () async {
      final repository = _FakeBridgeSettingsRepository(configFilePath: '/tmp/config.json');
      final service = BridgeConfigService(bridgeSettingsRepository: repository);

      await expectLater(
        service.setPluginEnabled(pluginId: 'typo', enabled: false, knownPluginIds: const {'opencode'}),
        throwsA(isA<UnknownPluginConfigException>()),
      );
      expect(repository.pluginUpdates, isEmpty);
    });
  });
}

class _FakeBridgeSettingsRepository({
  @override required final String configFilePath,
  var BridgeSettings settings = const BridgeSettings(),
}) implements BridgeSettingsRepository {
  int ensureConfigExistsCallCount = 0;
  int openInDefaultEditorCallCount = 0;
  final List<({String pluginId, bool disabled})> pluginUpdates = [];

  @override
  BridgeSettings get currentSettings => settings;

  @override
  Stream<BridgeSettingsChange> get settingsChanges => const Stream<BridgeSettingsChange>.empty();

  @override
  Future<void> ensureConfigExists() async {
    ensureConfigExistsCallCount += 1;
  }

  @override
  Future<void> openInDefaultEditor() async {
    openInDefaultEditorCallCount += 1;
  }

  @override
  Future<BridgeSettings> loadSettings() async {
    return settings;
  }

  @override
  Future<BridgeSettings> readCommittedSettings() async => settings;

  @override
  Future<BridgeSettingsResponse> readCommittedResponse() async => BridgeSettingsResponse(
    pullRequestRefresh: PullRequestRefreshSettingsResponse(
      intervalSeconds: settings.pullRequestRefreshIntervalSeconds,
    ),
    yolo: YoloSettingsResponse(enabled: settings.yolo),
    warmUpPluginsOnSessionOpen: settings.warmUpPluginsOnSessionOpen,
    agentToolsEnabled: settings.agentTools,
    releaseTrack: null,
    preventSleep: null,
    checkIns: settings.checkIns,
  );

  @override
  Future<BridgeSettings> mutateSettings({
    required BridgeSettings Function({required BridgeSettings current}) mutation,
  }) async {
    return settings = mutation(current: settings);
  }

  @override
  Future<void> dispose() async {}

  @override
  Future<BridgeSettings> updatePluginDisabled({required String pluginId, required bool disabled}) async {
    pluginUpdates.add((pluginId: pluginId, disabled: disabled));
    return settings = settings.copyWith(
      plugins: settings.plugins.withPluginDisabled(pluginId: pluginId, disabled: disabled),
    );
  }

  @override
  Future<BridgeSettings> updateReleaseTrack({required ReleaseTrack track}) async {
    return settings = settings.copyWith(releaseTrack: track);
  }

  @override
  Future<BridgeSettings> updatePreventSleep({required bool enabled}) async {
    return settings = settings.copyWith(
      sleepPrevention: enabled ? SleepPreventionMode.always : SleepPreventionMode.off,
    );
  }

  @override
  Future<void> updateYolo({required bool enabled}) async {}

  @override
  Future<BridgeSettings> updateAgentTools({required bool enabled}) async {
    return settings = settings.copyWith(agentTools: enabled);
  }

  @override
  Future<BridgeSettings> updateToolGroup({required SesoriToolGroupId id, required bool enabled}) async {
    return settings = settings.copyWith(
      agentToolGroups: settings.agentToolGroups.withGroupEnabled(id: id, enabled: enabled),
    );
  }

  @override
  Future<BridgeSettings> updateWarmUpPluginsOnSessionOpen({required bool enabled}) async {
    return settings = settings.copyWith(warmUpPluginsOnSessionOpen: enabled);
  }

  @override
  Future<BridgeSettings> updateCheckIns({required CheckInSettings checkIns}) async {
    return settings = settings.copyWith(checkIns: checkIns);
  }
}
