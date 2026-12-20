import "package:freezed_annotation/freezed_annotation.dart";

part "host_update.freezed.dart";
part "host_update.g.dart";

/// Where a client-started update check of the connected computer stands
/// (`GET /host-update`, `POST /host-update/check` and the `hostUpdate.changed`
/// event). The computer is the command-line bridge, or Sesori Desktop for a
/// bridge it supervises. A Desktop update that is ready to restart into is
/// reported separately, as the `DesktopUpdateOffer`.
///
/// A status this client doesn't know reads as [HostUpdateUnknown], which the
/// client reports and shows as unreadable instead of guessing.
@Freezed(unionKey: "status", fallbackUnion: "unknown", fromJson: true, toJson: true)
sealed class HostUpdateStatus with _$HostUpdateStatus {
  /// The computer can check for an update and has nothing to report.
  const factory idle() = HostUpdateIdle;

  /// A client-started check, download or install is running.
  const factory checking() = HostUpdateChecking;

  /// The last client-started check found nothing newer.
  @FreezedUnionValue("up_to_date")
  const factory upToDate() = HostUpdateUpToDate;

  /// The command-line bridge installed [version]; it starts the next time the
  /// bridge starts. [restartable] when systemd brings the bridge back after a
  /// clean exit, so a client can restart it (`POST /host-update/restart`).
  const factory installed({required String version, @Default(false) bool restartable}) = HostUpdateInstalled;

  /// Sesori Desktop was installed from a Linux system package, so the system's
  /// software updates deliver new versions.
  @FreezedUnionValue("system_managed")
  const factory systemManaged() = HostUpdateSystemManaged;

  /// This install can't update itself.
  @FreezedUnionValue("cannot_update")
  const factory cannotUpdate({
    @JsonKey(unknownEnumValue: HostUpdateBlocker.unknown) required HostUpdateBlocker reason,
  }) = HostUpdateCannotUpdate;

  /// Installing the update needs authorization on the computer (a password on
  /// a Mac whose app bundle the account can't write), so a remote check stops
  /// before downloading and the user installs it there.
  @FreezedUnionValue("needs_action_on_computer")
  const factory needsActionOnComputer() = HostUpdateNeedsActionOnComputer;

  /// The last client-started check failed; [detail] is the computer's own
  /// human-readable reason.
  const factory failed({required String detail}) = HostUpdateFailed;

  /// A status a newer bridge reports that this client doesn't know.
  const factory unknown() = HostUpdateUnknown;

  factory fromJson(Map<String, dynamic> json) => _$HostUpdateStatusFromJson(json);
}

/// Why an install can't update itself.
enum HostUpdateBlocker() {
  /// A Sesori Desktop development build.
  @JsonValue("development_build")
  developmentBuild,

  /// A command-line bridge that isn't the managed install: a source run, a dev
  /// build or a copied binary.
  @JsonValue("not_managed_install")
  notManagedInstall,

  /// A command-line bridge run directly from an npm package payload.
  @JsonValue("npm_package_payload")
  npmPackagePayload,

  /// A reason a newer bridge reports that this client doesn't know.
  @JsonValue("unknown")
  unknown,
}
