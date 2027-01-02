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
  /// [notRestarted] after an accepted restart into [update] never happened,
  /// until the next try or until the bridge goes offline. [lossAware] as in
  /// [DesktopRestartOfferState.scheduled].
  const factory ready({
    required DesktopUpdateVersion update,
    required int runningSessionCount,
    required bool busy,
    required bool notRestarted,
    required bool lossAware,
  }) = DesktopRestartOfferReady;

  /// A restart into [update] waits until it loses nothing. [waitingFor] is null
  /// while the computer hasn't said what for.
  ///
  /// [lossAware] is true when the connected bridge reports loss-aware holds
  /// (>= 2.0.4); a legacy bridge (which only waits a fixed 15 quiet minutes and
  /// never sends `waitingFor`) is false, so the row keeps the controls and
  /// wording that work against it.
  const factory scheduled({
    required DesktopUpdateVersion update,
    required RestartWait? waitingFor,
    required int runningSessionCount,
    required bool busy,
    required bool lossAware,
  }) = DesktopRestartOfferScheduled;

  /// The bridge accepted a restart now from here, and Desktop is at [stage] of
  /// it.
  ///
  /// [slow] once it takes longer than usual.
  const factory restarting({
    required DesktopUpdateVersion update,
    required DesktopRestartStage stage,
    required bool slow,
  }) = DesktopRestartOfferRestarting;

  /// The restart from here came back on [update]. It shows for a moment, then
  /// the row goes.
  const factory updated({required DesktopUpdateVersion update}) = DesktopRestartOfferUpdated;
}

/// Where a restart from here is, as this app can see it.
@Freezed()
sealed class DesktopRestartStage with _$DesktopRestartStage {
  /// The bridge is still connected while Desktop stops its
  /// [runningSessionCount] running agents and the [commandCount] background
  /// commands found when it was asked, 0 when it couldn't say.
  const factory stopping({required int runningSessionCount, required int commandCount}) = DesktopRestartStopping;

  /// The bridge went offline: Desktop installs the update and relaunches.
  const factory installing() = DesktopRestartInstalling;

  /// The bridge is back, but its new version hasn't reported yet.
  const factory reconnecting() = DesktopRestartReconnecting;
}

/// What a restart or cancel request from the UI came to.
enum DesktopRestartRequestOutcome() {
  accepted,

  /// Desktop no longer has the update ready.
  updateGone,
  failed,
}
