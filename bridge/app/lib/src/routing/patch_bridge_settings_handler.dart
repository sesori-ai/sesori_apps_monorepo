import "package:sesori_shared/sesori_shared.dart";

import "../repositories/models/sesori_tool_group_ids.dart";
import "../services/check_in_service.dart";
import "../services/plugin_warmup_settings_service.dart";
import "../services/pull_request_refresh_settings_service.dart";
import "../services/release_track_settings_service.dart";
import "../services/sleep_prevention_service.dart";
import "../services/tool_group_settings_service.dart";
import "../services/yolo_settings_service.dart";
import "request_handler.dart";

class PatchBridgeSettingsHandler({
  required final PullRequestRefreshSettingsService _pullRequestRefreshSettingsService,
  required final YoloSettingsService _yoloSettingsService,
  required final PluginWarmupSettingsService _pluginWarmupSettingsService,
  required final ToolGroupSettingsService _toolGroupSettingsService,
  required final ReleaseTrackSettingsService _releaseTrackSettingsService,
  required final SleepPreventionService _sleepPreventionService,
  required final CheckInService _checkInService,
}) extends BodyRequestHandler<BridgeSettingUpdate, BridgeSettingUpdate> {
  this
    : super(
        method: HttpMethod.patch,
        path: "/settings",
        fromJson: BridgeSettingUpdate.fromJson,
      );

  @override
  Future<BridgeSettingUpdate> handle({
    required RelayRequest request,
    required BridgeSettingUpdate body,
  }) async {
    switch (body) {
      // COMPATIBILITY 2026-10-25 (v1.10.0): Released apps still save the pull request refresh interval, which is
      // persisted but no longer has any effect. Remove once public apps older than v1.10.1 are unsupported.
      case PullRequestRefreshIntervalSettingUpdate(:final intervalSeconds):
        try {
          final committed = await _pullRequestRefreshSettingsService.update(
            intervalSeconds: intervalSeconds,
          );
          return BridgeSettingUpdate.pullRequestRefreshInterval(
            intervalSeconds: committed.intervalSeconds,
          );
        } on PullRequestRefreshIntervalOutOfRangeException catch (error) {
          throw buildJsonErrorResponse(
            request: request,
            status: 400,
            body: BridgeSettingUpdateRejection.pullRequestRefreshIntervalOutOfRange(
              minimumIntervalSeconds: error.minimumIntervalSeconds,
              maximumIntervalSeconds: error.maximumIntervalSeconds,
            ).toJson(),
          );
        }
      case YoloSettingUpdate(:final enabled):
        final committed = await _yoloSettingsService.update(enabled: enabled);
        return BridgeSettingUpdate.yolo(enabled: committed.enabled);
      case WarmUpPluginsOnSessionOpenSettingUpdate(:final enabled):
        final committed = await _pluginWarmupSettingsService.update(enabled: enabled);
        return BridgeSettingUpdate.warmUpPluginsOnSessionOpen(enabled: committed);
      case AgentToolsSettingUpdate(:final enabled):
        final committed = await _toolGroupSettingsService.updateAgentTools(enabled: enabled);
        return BridgeSettingUpdate.agentTools(enabled: committed);
      case ToolGroupSettingUpdate(:final id, :final enabled):
        final groupId = SesoriToolGroupIds.parse(value: id);
        if (groupId == null) {
          throw buildJsonErrorResponse(
            request: request,
            status: 400,
            body: const BridgeSettingUpdateRejection.unknown().toJson(),
          );
        }
        final committed = await _toolGroupSettingsService.update(id: groupId, enabled: enabled);
        return BridgeSettingUpdate.toolGroup(id: id, enabled: committed);
      case ReleaseTrackSettingUpdate(:final track):
        final committed = await _releaseTrackSettingsService.update(track: track);
        if (committed == null) {
          throw buildJsonErrorResponse(
            request: request,
            status: 400,
            body: const BridgeSettingUpdateRejection.unknown().toJson(),
          );
        }
        return BridgeSettingUpdate.releaseTrack(track: committed);
      case PreventSleepSettingUpdate(:final enabled):
        return BridgeSettingUpdate.preventSleep(enabled: await _sleepPreventionService.update(enabled: enabled));
      case CheckInsSettingUpdate(:final settings):
        final committed = await _checkInService.updateSettings(settings: settings);
        if (committed == null) {
          throw buildJsonErrorResponse(
            request: request,
            status: 400,
            body: const BridgeSettingUpdateRejection.unknown().toJson(),
          );
        }
        return BridgeSettingUpdate.checkIns(settings: committed);
      case UnknownBridgeSettingUpdate():
        throw buildJsonErrorResponse(
          request: request,
          status: 400,
          body: const BridgeSettingUpdateRejection.unknown().toJson(),
        );
    }
  }
}
