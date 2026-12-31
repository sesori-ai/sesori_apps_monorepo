import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

import "../../services/models/sesori_agent_activity.dart";

part "agents_state.freezed.dart";

/// The open profile's Sesori and its agents.
@Freezed()
sealed class AgentsState with _$AgentsState {
  const factory loading() = AgentsLoading;

  /// The first load failed; a list already shown stays through later failures.
  const factory loadFailed() = AgentsLoadFailed;

  const factory loaded({
    /// What Sesori, the profile's orchestrator, is doing; null while it
    /// restarts.
    required SesoriAgentActivity? sesori,

    /// Why Sesori can't work right now, if the bridge knows of anything.
    required SesoriAgentOutage? sesoriOutage,

    /// The agents on the roster, oldest first.
    required List<AgentsRow> agents,

    /// The agents Sesori retired, oldest first; their pages still open.
    required List<SesoriAgentSummary> retired,
  }) = AgentsLoaded;
}

/// One agent of the list.
@Freezed()
sealed class AgentsRow with _$AgentsRow {
  const factory({
    required SesoriAgentSummary agent,
    required SesoriAgentActivity activity,

    /// When its next scheduled duty fires, in UTC milliseconds; null when it
    /// has none, or the calendar could not be read.
    required int? nextDueAt,
  }) = _AgentsRow;
}
