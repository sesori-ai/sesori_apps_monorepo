import "package:freezed_annotation/freezed_annotation.dart";

part "secret_permission.freezed.dart";
part "secret_permission.g.dart";

/// Which runs with a secret go ahead without asking the user.
sealed class const SecretPermission();

/// Every run of the sessions that received it.
final class const SecretAlwaysAllowed() extends SecretPermission;

/// None, but those of the agents in [times], by agent id, while their time
/// runs.
final class const SecretAsks({required final Map<String, SecretTimePermission> times}) extends SecretPermission;

/// The [SecretAsks.times] of a secret as its database row keeps them.
@Freezed(fromJson: true, toJson: true)
sealed class SecretTimePermissions with _$SecretTimePermissions {
  const factory({required Map<String, SecretTimePermission> byAgentId}) = _SecretTimePermissions;

  factory fromJson(Map<String, dynamic> json) => _$SecretTimePermissionsFromJson(json);
}

/// The user let an agent use a secret without asking [from] a moment [until]
/// another, in UTC milliseconds.
@Freezed(fromJson: true, toJson: true)
sealed class SecretTimePermission with _$SecretTimePermission {
  const factory({
    required int from,
    required int until,

    /// When the bridge saw that it was over; null while it runs. An ended one
    /// never runs again, whatever the clock says later.
    required int? endedAt,
  }) = _SecretTimePermission;

  factory fromJson(Map<String, dynamic> json) => _$SecretTimePermissionFromJson(json);
}
