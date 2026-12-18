import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/sesori_agent_loads.dart";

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

    /// What Sesori runs on in the open profile, which its AI sheet changes.
    required SesoriSettingsAi ai,
    required SesoriCheckIns checkIns,
    required SesoriSettingsAgents agents,
  }) = SesoriSettingsOpen;
}

/// The harness, model, effort and account Sesori runs on in the open
/// profile.
@Freezed()
sealed class SesoriSettingsAi with _$SesoriSettingsAi {
  const factory loading() = SesoriSettingsAiLoading;

  /// The last load failed, or the profile has no orchestrator now.
  const factory loadFailed() = SesoriSettingsAiLoadFailed;

  /// The computer's Sesori cannot move Sesori or set its model.
  const factory olderBridge() = SesoriSettingsAiOlderBridge;

  const factory loaded({
    required SesoriOrchestratorAi ai,

    /// The harnesses Sesori can move to, its own included.
    required List<SesoriEligibleHarness> harnesses,
  }) = SesoriSettingsAiLoaded;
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
