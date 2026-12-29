import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/sesori_agent_loads.dart";
import "../../services/sesori_ai_write_service.dart";

part "sesori_settings_state.freezed.dart";

/// Sesori's settings: the check-ins of the whole computer, and the open
/// profile's AI, agents and skills.
@Freezed()
sealed class SesoriSettingsState with _$SesoriSettingsState {
  /// No profile is open: Sesori is not set up or not reachable on this
  /// computer.
  const factory closed() = SesoriSettingsClosed;

  const factory open({
    required String profileName,

    /// The harness Sesori runs on in the open profile.
    required String pluginId,

    /// How its AI sheet opens.
    required SesoriSettingsAi ai,
    required SesoriCheckIns checkIns,
    required SesoriSettingsAgents agents,

    /// Whether the computer's Sesori has Settings › MCP servers.
    required bool supportsAddedMcpServers,
  }) = SesoriSettingsOpen;
}

/// How Settings reaches Sesori's AI sheet in the open profile. What Sesori
/// runs on comes from its [SesoriAiWrites], shared with its agent page.
@Freezed()
sealed class SesoriSettingsAi with _$SesoriSettingsAi {
  /// The computer's Sesori cannot move Sesori or set its model.
  const factory olderBridge() = SesoriSettingsAiOlderBridge;

  /// The open profile has no Sesori chat now.
  const factory missing() = SesoriSettingsAiMissing;

  const factory ready({
    /// Sesori's agent id, the target of its [SesoriAiWrites].
    required String agentId,

    /// The project Sesori's chat runs in, whose models the sheet lists.
    required String projectId,

    /// The harnesses Sesori can move to, its own included.
    required List<SesoriEligibleHarness> harnesses,
  }) = SesoriSettingsAiReady;
}

/// The check-in settings of the whole computer.
@Freezed()
sealed class SesoriCheckIns with _$SesoriCheckIns {
  const factory loading() = SesoriCheckInsLoading;

  /// The first load failed; settings already shown stay through later
  /// failures.
  const factory loadFailed() = SesoriCheckInsLoadFailed;

  const factory loaded({
    /// As last edited. An edit saves once the edits settle.
    required CheckInSettings settings,

    /// Why the settings shown are not saved, or null when they are or soon
    /// will be.
    required SesoriCheckInsProblem? problem,
  }) = SesoriCheckInsLoaded;
}

enum SesoriCheckInsProblem() {
  /// The bridge refused the last edit, so the saved settings are back.
  saveFailed,

  /// The quiet hours start when they end, which the bridge refuses, so the
  /// edit is not saved.
  emptyWindow,
}

/// The open profile's agents and its skills, grouped by who loads them.
@Freezed()
sealed class SesoriSettingsAgents with _$SesoriSettingsAgents {
  const factory loading() = SesoriSettingsAgentsLoading;

  /// The first load failed; what is already shown stays through later
  /// failures.
  const factory loadFailed() = SesoriSettingsAgentsLoadFailed;

  const factory loaded({required SesoriProfileSkills skills}) = SesoriSettingsAgentsLoaded;
}
