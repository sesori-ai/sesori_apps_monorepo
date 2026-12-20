import "package:freezed_annotation/freezed_annotation.dart";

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

  /// A client asked to restart into [update] once no session has run for the
  /// bridge's idle window.
  @FreezedUnionValue("restart_when_idle")
  const factory restartWhenIdle({required DesktopUpdateVersion update}) = DesktopUpdateOfferRestartWhenIdle;

  factory fromJson(Map<String, dynamic> json) => _$DesktopUpdateOfferFromJson(json);
}

/// When a [RestartToUpdateRequest] restarts Desktop.
enum DesktopRestartTiming() {
  @JsonValue("now")
  now,

  /// Once no session has run for the bridge's idle window.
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
