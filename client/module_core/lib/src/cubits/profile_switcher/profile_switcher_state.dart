import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "profile_switcher_state.freezed.dart";

/// The Sesori profiles the user can switch between on the computer the app
/// works on.
@Freezed()
sealed class const ProfileSwitcherState._() with _$ProfileSwitcherState {
  /// Sesori is not ready on the computer, so there is nothing to switch.
  const factory unavailable() = ProfileSwitcherUnavailable;

  /// The computer's [profiles], oldest first, each with how many of its
  /// questions and To-dos wait now as its `openCount`, and the one open,
  /// [openProfileId].
  const factory ready({required List<SesoriProfileSummary> profiles, required String openProfileId}) =
      ProfileSwitcherReady;

  /// Whether a profile other than the open one has something waiting.
  bool get othersWaiting => switch (this) {
    ProfileSwitcherReady(:final profiles, :final openProfileId) => profiles.any(
      (profile) => profile.id != openProfileId && profile.openCount > 0,
    ),
    ProfileSwitcherUnavailable() => false,
  };
}
