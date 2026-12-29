import "package:injectable/injectable.dart";
import "package:sesori_auth/sesori_auth.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../api/bridge_settings_api.dart";
import "../capabilities/server_connection/request_computer.dart";
import "models/bridge_settings_result.dart";

@lazySingleton
class BridgeSettingsRepository({required final BridgeSettingsApi _bridgeSettingsApi}) {
  Future<BridgeSettingsLoadResult> load() async {
    return switch (await _bridgeSettingsApi.getBridgeSettings()) {
      SuccessResponse(:final data) => BridgeSettingsLoadSupported(response: data),
      ErrorResponse(error: NonSuccessCodeError(errorCode: 404)) => const BridgeSettingsLoadUnsupported(),
      ErrorResponse(:final error) => BridgeSettingsLoadFailure(error: error),
    };
  }

  Future<YoloSettingsMutationResult> updateYolo({required OnlyComputer computer, required bool enabled}) async {
    return switch (await _bridgeSettingsApi.update(
      update: BridgeSettingUpdate.yolo(enabled: enabled),
      computer: computer,
    )) {
      BridgeSettingUpdateApiCommitted(update: YoloSettingUpdate(:final enabled)) => YoloSettingsMutationCommitted(
        response: YoloSettingsResponse(enabled: enabled),
      ),
      BridgeSettingUpdateApiCommitted() => const YoloSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(error: NonSuccessCodeError(errorCode: 404)) =>
        const YoloSettingsMutationUnsupported(),
      BridgeSettingUpdateApiFailure(isCommitUncertain: true) => const YoloSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(:final error) => YoloSettingsMutationFailure(error: error),
    };
  }

  /// Turns Sesori's tools on or off as a whole.
  Future<AgentToolsSettingsMutationResult> updateAgentTools({
    required OnlyComputer computer,
    required bool enabled,
  }) async {
    final result = await _bridgeSettingsApi.update(
      update: BridgeSettingUpdate.agentTools(enabled: enabled),
      computer: computer,
    );
    return switch (result) {
      BridgeSettingUpdateApiCommitted(update: AgentToolsSettingUpdate(:final enabled)) =>
        AgentToolsSettingsMutationCommitted(enabled: enabled),
      BridgeSettingUpdateApiCommitted() || BridgeSettingUpdateApiFailure() => _agentToolsUncommitted(result: result),
    };
  }

  /// Turns the tool group [id] on or off. Its switch keeps its state while
  /// Sesori's tools are off as a whole.
  Future<AgentToolsSettingsMutationResult> updateToolGroup({
    required OnlyComputer computer,
    required String id,
    required bool enabled,
  }) async {
    final result = await _bridgeSettingsApi.update(
      update: BridgeSettingUpdate.toolGroup(id: id, enabled: enabled),
      computer: computer,
    );
    return switch (result) {
      BridgeSettingUpdateApiCommitted(update: ToolGroupSettingUpdate(id: final committedId, :final enabled))
          when committedId == id =>
        AgentToolsSettingsMutationCommitted(enabled: enabled),
      BridgeSettingUpdateApiCommitted() || BridgeSettingUpdateApiFailure() => _agentToolsUncommitted(result: result),
    };
  }

  /// Makes the bridge's auto-updater follow internal pre-releases too, or
  /// stable releases only, from its next start. The app offers this only to
  /// bridges that report their track, which all take the update, so any
  /// refusal is a plain failure.
  Future<ReleaseTrackSettingsMutationResult> updateReleaseTrack({
    required OnlyComputer computer,
    required bool internalBuilds,
  }) async {
    final track = internalBuilds ? BridgeReleaseTrack.internal : BridgeReleaseTrack.stable;
    return switch (await _bridgeSettingsApi.update(
      update: BridgeSettingUpdate.releaseTrack(track: track),
      computer: computer,
    )) {
      BridgeSettingUpdateApiCommitted(update: ReleaseTrackSettingUpdate(track: BridgeReleaseTrack.internal)) =>
        const ReleaseTrackSettingsMutationCommitted(internalBuilds: true),
      BridgeSettingUpdateApiCommitted(update: ReleaseTrackSettingUpdate(track: BridgeReleaseTrack.stable)) =>
        const ReleaseTrackSettingsMutationCommitted(internalBuilds: false),
      BridgeSettingUpdateApiCommitted() => const ReleaseTrackSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(isCommitUncertain: true) => const ReleaseTrackSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(:final error) => ReleaseTrackSettingsMutationFailure(error: error),
    };
  }

  /// Keeps the bridge's computer awake, or lets it sleep, right away. The app
  /// offers this only to bridges that report the setting, which all take the
  /// update, so any refusal is a plain failure.
  Future<PreventSleepSettingsMutationResult> updatePreventSleep({
    required OnlyComputer computer,
    required bool enabled,
  }) async {
    return switch (await _bridgeSettingsApi.update(
      update: BridgeSettingUpdate.preventSleep(enabled: enabled),
      computer: computer,
    )) {
      BridgeSettingUpdateApiCommitted(update: PreventSleepSettingUpdate(:final enabled)) =>
        PreventSleepSettingsMutationCommitted(enabled: enabled),
      BridgeSettingUpdateApiCommitted() => const PreventSleepSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(isCommitUncertain: true) => const PreventSleepSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(:final error) => PreventSleepSettingsMutationFailure(error: error),
    };
  }

  /// Replaces the check-in settings of the whole computer. The app offers
  /// them only to bridges that report them, which all take the update, so
  /// any refusal is a plain failure.
  Future<CheckInsSettingsMutationResult> updateCheckIns({
    required OnlyComputer computer,
    required CheckInSettings settings,
  }) async {
    return switch (await _bridgeSettingsApi.update(
      update: BridgeSettingUpdate.checkIns(settings: settings),
      computer: computer,
    )) {
      BridgeSettingUpdateApiCommitted(update: CheckInsSettingUpdate(:final settings)) =>
        CheckInsSettingsMutationCommitted(settings: settings),
      BridgeSettingUpdateApiCommitted() => const CheckInsSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(isCommitUncertain: true) => const CheckInsSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(:final error) => CheckInsSettingsMutationFailure(error: error),
    };
  }

  /// The app offers these switches only to bridges that send the master
  /// switch, which all take both updates, so any refusal is a plain failure.
  AgentToolsSettingsMutationResult _agentToolsUncommitted({required BridgeSettingUpdateApiResult result}) {
    return switch (result) {
      BridgeSettingUpdateApiCommitted() => const AgentToolsSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(isCommitUncertain: true) => const AgentToolsSettingsMutationUncertain(),
      BridgeSettingUpdateApiFailure(:final error) => AgentToolsSettingsMutationFailure(error: error),
    };
  }
}
