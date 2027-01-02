import "package:freezed_annotation/freezed_annotation.dart";

part "when_idle_restart.freezed.dart";

/// Whether a computer's Sesori Desktop can restart into its update later, and
/// what its bridge then waits for.
@Freezed()
sealed class WhenIdleRestart with _$WhenIdleRestart {
  const factory notOffered() = WhenIdleRestartNotOffered;

  /// A bridge before 2.0.4: until no session has run for 15 minutes, whatever
  /// else a restart stops.
  const factory afterQuietWindow() = WhenIdleRestartAfterQuietWindow;

  /// Until a restart loses nothing, and until the harnesses [quietPluginIds],
  /// which can't tell about their commands, were quiet for 15 minutes.
  const factory untilNothingIsLost({required List<String> quietPluginIds}) = WhenIdleRestartUntilNothingIsLost;
}
