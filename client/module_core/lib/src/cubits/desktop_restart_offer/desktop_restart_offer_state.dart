import "package:freezed_annotation/freezed_annotation.dart";
import "package:sesori_shared/sesori_shared.dart";

part "desktop_restart_offer_state.freezed.dart";

/// Whether the connected computer's Sesori Desktop can be restarted into its
/// ready update from here.
@Freezed()
sealed class DesktopRestartOfferState with _$DesktopRestartOfferState {
  /// Nothing to offer: no Desktop-supervised remote bridge, or no update
  /// ready.
  const factory hidden() = DesktopRestartOfferHidden;

  /// [update] is ready. [runningSessionCount] is how many sessions a restart
  /// now would interrupt; [busy] while a request from here is on its way.
  const factory ready({
    required DesktopUpdateVersion update,
    required int runningSessionCount,
    required bool busy,
  }) = DesktopRestartOfferReady;

  /// A restart into [update] waits for the computer to be idle.
  const factory scheduled({
    required DesktopUpdateVersion update,
    required int runningSessionCount,
    required bool busy,
  }) = DesktopRestartOfferScheduled;

  /// The bridge accepted a restart now. It holds until the connection
  /// changes, which a restart brings.
  const factory restarting({required DesktopUpdateVersion update}) = DesktopRestartOfferRestarting;
}

/// What a restart or cancel request from the UI came to.
enum DesktopRestartRequestOutcome() {
  accepted,

  /// Desktop no longer has the update ready.
  updateGone,
  failed,
}
