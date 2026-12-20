import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "desktop_updated_notice_state.freezed.dart";

/// What the window says about the update it relaunched into.
@Freezed()
sealed class DesktopUpdatedNoticeState with _$DesktopUpdatedNoticeState {
  /// Nothing: not a launch after an update, or the notice has had its moment.
  const factory hidden() = DesktopUpdatedNoticeHidden;

  /// Relaunched on [version] and this computer's bridge is starting.
  const factory startingBridge({required DesktopUpdateVersion version}) = DesktopUpdatedNoticeStartingBridge;

  /// Relaunched on [version]; shown for a moment.
  const factory updated({required DesktopUpdateVersion version}) = DesktopUpdatedNoticeUpdated;
}
