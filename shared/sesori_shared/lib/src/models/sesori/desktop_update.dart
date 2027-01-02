import "package:freezed_annotation/freezed_annotation.dart";

import "restart_impact.dart";

part "desktop_update.freezed.dart";
part "desktop_update.g.dart";

/// An update Sesori Desktop has already downloaded and verified. Clients only
/// display it: a restart request never names a version.
@Freezed(fromJson: true, toJson: true)
sealed class DesktopUpdateVersion with _$DesktopUpdateVersion {
  const factory({
    required String version,

    /// The internal build number, shown beside [version] on internal builds.
    required int? internalBuildNumber,
  }) = _DesktopUpdateVersion;

  factory fromJson(Map<String, dynamic> json) => _$DesktopUpdateVersionFromJson(json);
}

/// What a Desktop-supervised bridge offers clients about Desktop's ready
/// update (`GET /desktop-update` and the `desktopUpdate.changed` event).
///
/// A status this client doesn't know reads as [DesktopUpdateOfferNone], so a
/// newer bridge's state hides the row instead of breaking it.
@Freezed(unionKey: "status", fallbackUnion: "none", fromJson: true, toJson: true)
sealed class DesktopUpdateOffer with _$DesktopUpdateOffer {
  /// Desktop has no verified update ready.
  const factory none() = DesktopUpdateOfferNone;

  /// [update] is ready and Desktop can restart into it.
  const factory ready({required DesktopUpdateVersion update}) = DesktopUpdateOfferReady;

  /// A client asked to restart into [update] once the restart loses nothing.
  /// [waitingFor] is null until the bridge has looked, and from bridges that
  /// wait until no session has run for 15 minutes.
  @FreezedUnionValue("restart_when_idle")
  const factory restartWhenIdle({
    required DesktopUpdateVersion update,
    required RestartWait? waitingFor,
  }) = DesktopUpdateOfferRestartWhenIdle;

  factory fromJson(Map<String, dynamic> json) => _$DesktopUpdateOfferFromJson(json);
}

/// What holds up a restart that waits until it loses nothing.
@Freezed(fromJson: true, toJson: true)
sealed class RestartWait with _$RestartWait {
  const factory({
    /// What the restart would stop now. Its secrets and agent turn don't hold
    /// it up.
    required RestartImpact impact,

    /// The sessions in the middle of a turn that aren't Sesori's or an agent's,
    /// so nobody goes on with them after the restart.
    required int sessionCount,

    /// The harnesses that can't tell about their commands and haven't been
    /// quiet for 15 minutes yet.
    required List<String> quietPluginIds,

    /// True when a plugin's activity could not be read, so the snapshot may be
    /// missing a running turn. The wait then depends on the read recovering,
    /// not on any of the fields above, which can all be empty in this case.
    required bool activityUnavailable,
  }) = _RestartWait;

  factory fromJson(Map<String, dynamic> json) => _$RestartWaitFromJson(json);
}

extension RestartWaitHoldsNothing on RestartWait {
  /// Whether nothing holds the restart up, so it happens at once. A secret kept
  /// only until a restart would hold it up for good, so it doesn't count. An
  /// activity read that couldn't be established may be missing a running turn,
  /// so it does.
  bool get holdsNothing =>
      !activityUnavailable &&
      impact.copyWith(secretCount: 0).stopsNothing &&
      sessionCount == 0 &&
      quietPluginIds.isEmpty;
}

/// When a [RestartToUpdateRequest] restarts Desktop.
enum DesktopRestartTiming() {
  @JsonValue("now")
  now,

  /// Once the restart loses nothing.
  @JsonValue("when_idle")
  whenIdle,
}

/// Body of `POST /desktop-update/restart`.
@Freezed(fromJson: true, toJson: true)
sealed class RestartToUpdateRequest with _$RestartToUpdateRequest {
  const factory({required DesktopRestartTiming timing}) = _RestartToUpdateRequest;

  factory fromJson(Map<String, dynamic> json) => _$RestartToUpdateRequestFromJson(json);
}

/// How a check a client started through the helper bridge ended in Sesori
/// Desktop. Lockstep, so this closed set needs no unknown fallback.
enum DesktopUpdateCheckResult() {
  /// An update is downloaded, verified and ready to restart into.
  @JsonValue("ready")
  ready,

  /// The check finished and found nothing newer.
  @JsonValue("up_to_date")
  upToDate,

  /// A system-package install found no newly installed package; the system's
  /// software updates deliver new versions.
  @JsonValue("system_managed")
  systemManaged,

  /// A development build, which never updates.
  @JsonValue("development_build")
  developmentBuild,

  /// Installing would need authorization the computer can't ask for
  /// unattended, so Desktop answered without checking or downloading.
  @JsonValue("needs_authorization")
  needsAuthorization,

  /// The check failed.
  @JsonValue("failed")
  failed,
}
